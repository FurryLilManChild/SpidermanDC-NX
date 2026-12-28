# SpidermanDC-nx design

Status: **draft for the owner's review** (2026-12-20). Nothing was built at kickoff; every number below is
from the disc or from the base's earlier ports, and says which.

## Goal

Spider-Man (USA, Dreamcast) as a native Switch program: the game's own SH-4 code translated ahead
of time to C++ and compiled for the Switch's A57, game functions as host functions with real calls
and returns, game memory as plain memory, and only hardware registers (PVR, AICA, Maple, GD-ROM,
timers) through dream-recomp's hardware layer. The PC build is the development step.

The port's second goal is the base's: **full speed at stock clocks** (1020 MHz CPU, 307 MHz GPU in
handheld). Crazy Taxi 2 runs about 0.90x at stock in heavy play today (CTDC-nx switch-test10 and
the base's notes), so stock is not yet reached by any 60 fps port. Every speed change here is
written as a base patch (0050 onward) with Crazy Taxi 2 as its PC regression check; changes that
only fit this game are port patches (0100 onward).

## What is known about the game

| | Value | Source |
|---|---|---|
| Disc | T13008N V1.000, 2001-03-16, USA, GD-ROM, not Windows CE | IP.BIN, dcdisc info (2026-12-20) |
| Developer | Treyarch's port of Neversoft's 2000 PlayStation game | prior-art search, `docs/upstream.md` |
| Boot binary | `1ST_READ.BIN`, 3,851,620 bytes (3.67 MiB), stored plain | dcdisc |
| Code size | 7,091 `rts`, 9,309 prologue and 10,341 epilogue ops: roughly 7,000 to 9,000 functions before FP-mode copies. About 2.6 times Crazy Taxi 2's binary; Zombie Revenge's 10.3 MB was mostly data | dcdisc scan; function count is an estimate until the first translation |
| Code families | One: `1ST_READ.BIN` at 0x8C010000. No other file scores as SH-4 code, compressed or not (842 files scanned, PRS and zlib tried) | dcdisc shortlist (full), `out/logs/scan_all.log`, `scan_compressed.log` |
| Copied code | The exception and interrupt stubs, to VBR 0x8C000000 (+0, +0x100, +0x400, +0x600). The stubs and their copy routine are byte for byte Crazy Taxi 2's apart from pointers | `games/spiderman/spiderman.toml` |
| Libraries | Kamui (graphics), Shinobi (system), ADX and Sofdec (CRI), AICA driver `AUDIO64.DRV` | banners in `1ST_READ.BIN` |
| Frame rate | **30 fps** per one 2001 review; not measured yet. The PC boot test decides (the FPS line counts frames drawn) | Media Assault review, `docs/upstream.md` |
| Movies | 27 Sofdec `.SFD`: MPEG-1 video plus ADX audio, 567 MB, about 1,257 s (table below) | `out/logs/sfd_list.log` |
| Other streams | `SPEECH.STR` 72 MB (speech), `.VAB`/`.SFX`/`.KAT` sound banks | file list |
| Controls | Analog stick, both analog triggers, A B X Y, D-pad, Start; vibration pack and VMU supported | IP.BIN peripherals |
| Saves | VMU | IP.BIN; VMU image files on the disc |

### The movies

| Group | Files | Resolution | Frame rate | Length |
|---|---|---|---|---|
| Logos and legal | ATVILOGO, TREYARCH, NEVERSOFT, SOFDEC, LEGAL | 320x240 (NEVERSOFT 320x192) | 29.97 / 30 | 5 to 15 s each |
| Level movies | L1M1 to L8M5 (21 files) | 320x192 | 29.97 (two at 30) | 12 to 188 s; L1M1 (89 MB, 188 s), L8M5 (76 MB, 158 s), L3M1 (63 MB, 130 s), L6M1 (53 MB, 110 s) the longest |
| TTSLOGO | 1 | 160x128 | 29.97 | 32 s |

Bit rates in the sequence headers are 1.0 to 3.6 Mbit/s. All are MPEG-1 (sequence header followed
by a GOP header, no sequence extension; three files have one stray `00 00 01 B5` in their audio).
At 320x192 these are small pictures: a software MPEG-1 decode should cost little on an A57, so the
movie question is whether the game's own translated decoder keeps up at stock (step 7).

## Native or emulated, piece by piece

The list every build request repeats. No profile exists yet, so costs are the base's earlier ports'
numbers, marked as such.

| Piece | Today (base as copied) | Native or emulated | Cost in the latest profile | Plan |
|---|---|---|---|---|
| Code generation | Each guest function a C++ function, guest registers in host locals (`local_regs`), FP-mode copies, FR in locals, main RAM inline through `gld`/`gst` | **native** (calls and returns are real; a resume path through the dev interpreter for untranslated targets) | none yet. Crazy Taxi's vertex loop was 70% guest memory access | Seeds until 0 untranslated calls; then PGO plus LTO, the memory predictor, codegen passes (step 5) |
| Non-local returns | C++ exceptions, with the fast longjmp path (patch 0041) | native-ish | CT2-nx: about 4% unwinding | measure; Neversoft's engine may not longjmp per task switch as Crazy Taxi did |
| Interpreter | Dev interpreter for untranslated targets | **emulated** | Zombie Revenge's first boot: 164,032 interpreted calls, menus at 0.19x | to 0 in step 2; no interpreter in a release |
| Threads and scheduling | Game thread runs guest code; the scheduler advances a virtual clock and fires events | timing emulated, coarse | CT2-nx: scheduler `floor_` fast path, not a hot spot | keep |
| Interrupts and timing | Cooperative, polled at function entry and back-edges against `next_event`; SPG line events only where something happens | emulation-style but coarse | SA-nx: idle skips cost about 2% before the line-event fix | **idle skip** on this game's wait loop (found from the first Switch profile) |
| Memory | Main RAM as one host block, fast path inline; hardware ranges through handlers | native for RAM, emulated for registers (as it must be) | CTDC-nx: memory access 70% of the hot loop (cache misses, not machinery) | memory predictor (prefetch) in step 5 |
| GPU front end | The game writes the TA through store queues; the display list is moved to the render thread and decoded there. From patch 0069 the hottest writer (0x0C18CB20) is native and writes the list directly | emulated (the PVR's TA must be: the game builds its lists for it); the hottest writer **native**, run on the PC | switch-test13 at stock: the native writer saves 4.1 ms a drawing; the store-queue path is 10.8% of the awake game thread | keep on; PGO next |
| Switch renderer | dream-recomp's Vulkan renderer on NVK, render thread on core 0, no-wait present, accurate per-pixel translucency by default (menu row; owner 2026-12-20), two renders in flight (patch 0057: no render over 33 ms in play in switch-test7, against 101 of 232 heavy ones without), multi-pass TA lists (patch 0052), per-pixel lists filled a subgroup at a time and one or two layers resolved directly (patch 0056) | native API | CT2-nx: render thread 45 to 60% at 1x, GPU 1.2 to 2.8 ms a render | Vulkan for the first builds; deko3d measured with the frame probe in step 6 |
| Movies | A native player (patches 0054, 0055, `--sofdec-vtable`, `--sofdec-server`): the game's calls into Sofdec's player go to our own MPEG-1 and ADX decoders on a worker thread, which also converts each picture to RGBA at the movie's size; the GPU scales it onto the frame; the sound goes into the AICA output; the middleware's idle server loop ends each pass with a clock jump | **native** (switch-test2, the game's own Sofdec: 0.28 to 0.32x at stock) | switch-test3 (0054 only): 0.56 to 0.64x at stock, the game thread's present 38% (31% the CPU conversion and scaling) and the idle server loop about half; both removed in 0055. PC movie5: game thread median 8% | measure on the Switch (switch-test4) |
| Audio | AICA: the disc's ARM7 driver in an interpreter on its own thread (core 2), mixer, WSOLA stretch in the sink; ADX streams decoded by the game's own code | **emulated** (ARM7 interpreter) | SA-nx: off the game thread since the atomic interrupt line (lock 18.8% to 0.4%) | four-core mode: the sound thread to core 3 (step 5.5) |
| Input | Maple controller and VMU emulated at the bus level | emulated device, cheap | negligible in every port | keep; radial dead zone, digital triggers |
| Right-stick camera | Patch 0058, `--stick-camera`: native code round the game's own follow camera (0x0C0CA760), which runs a second time with the player's heading and pitch while the view is turned; off by default | **native** hook, the game's own camera code | not measured: one extra call of one function per game frame, only while the view is turned | Switch test; then the boss cameras |
| 16:9 | Patch 0059, `--widescreen`: the renderer draws a wider region; a wrapper widens the side planes of the game's own culling (0x0C1756C0) for that call; off by default | **native** wrapper, the game's own culling and projection | not measured: a third more pixels at the same resolution, a few more objects | Switch test at stock at 1x and 1.5x |
| HUD in 16:9 | Patch 0061, `--hud`: wrappers on the game's two 2D submit functions move the HUD to the edges | **native** wrapper round the game's own HUD code | not measured: a few additions for about 17 strips a frame | Timer and boss bars to be seen in play |
| Saves | VMU image file (`--vmu`), saved when quiet (patch 0031) | emulated device | ZombieRev-nx's per-block writes were 52% of slow samples before 0031 | keep |
| Disc | GD-ROM through a CHD worker thread, 256-sector LRU with read-ahead | emulated drive, native reads | SA-nx: disc reads up to 11% of the game thread before the cache | check `SPEECH.STR` and movie streaming in the first Switch profile |
| 60 FPS (TRIAL) | Patch 0067, `--half-step`: the game's own drawing runs twice for each pass of its logic, half way and in place | **native** hooks round the translated logic and drawing | PC: 2.25 ms a drawing, 0.5 ms the logic; Switch not measured | webs, effects and the HUD at 60 if the trial is kept |
| Vibration, autosave, cheats, auto-load | Patches 0062, 0063 and 0071 | **emulation** of the pack's protocol, native motors; autosave, cheats and auto-load work on the game's own memory; auto-load runs at the start and in the menus only | not measured | switch-test11, auto-load in switch-test14 |
| Switch button icons | Patch 0072, `--button-icons`: four of the game's pictures replaced as they are uploaded | **native** | one hash for each small texture uploaded, none a frame | see them in the game |
| Port menu | Minus on the Switch, F1 on the PC, the base's 0049 look; redrawn only on a change (patch 0060) | native | none in play | names and rows from port.cmake |

## How each piece is planned, and what it borrows

| Piece | Plan | Borrows from |
|---|---|---|
| Code generation | Translate `1ST_READ.BIN` with the base's options; split into parts (`PORT_PARTS_SWITCH` about 5 MB of C++ each); merge boot-report seeds with evidence until 0 untranslated calls | dream-recomp, SA-nx, CTDC-nx, CT2-nx patches |
| Threads | Base layout: game on core 1 (256 MB stack), render on core 0, sound and disc worker on core 2; later sound to core 3 | base, Chansey's four-core-mode (ideas) |
| Interrupts and timing | Base; find the Katana-style wait loop (an empty function called through a pointer until a counter moves) in the first Switch profile and add `--idle-skip` | CT, CT2, ZR, SA1 idle skips |
| GPU front end | Base | SA-nx, CT2-nx |
| Switch renderer | Base Vulkan; per-triangle translucency to start; a capture of gameplay for the frame probe | base, SA-nx |
| Movies | Native player (patch 0054): our own MPEG-1 decoder from the standard, ADX, demuxer; hooked at Sofdec's player table | the standard; Chansey's SFD design (ideas only, nothing copied) |
| Audio | Base AICA; check the disc's driver keys voices through the path patch 0019 covers | SA-nx |
| Input | Base; triggers digital; check whether the game uses the analog triggers for anything that needs a ramp | CTDC-nx 0024, SA-nx 0045 |
| Saves | Base `--vmu` | ZR 0031 |
| Port menu | Base 0049; banner "SPIDER-MAN" | base |

## Phases

1. **Kickoff** (this session): repo, base copy, disc read, toml, this document. Done once the owner
   approves.
2. **PC boot loop** (run by Claude, `docs/pc-test-loop.md`): `build_pc.ps1 -Game spiderman`,
   `run_pc.ps1 -Game spiderman -Name bootN`, read `summary.txt` and `sheet.png`; merge
   suggested seeds and relocations with evidence until 0 untranslated call targets in normal play.
   Measure the real frame rate here. Back out suggestions first when a build breaks after merging.
3. **First Switch build**: names, pacing and translucency from this review, `PORT_LAUNCH_ARGS`
   (`--whole-game`; the idle skip once found); `build_switch.ps1 -Game spiderman`; NRO checked
   (size, `vkCreateInstance`, version string), ELF kept.
4. **The benchmark** (before any speed change): `--record-input` once, then `--replay-input` (both
   in 51ca276) over a heavy stretch of real play; per-thread CPU seconds (game, render, sound),
   speed and frames over the fixed run at stock clocks. Written as a base tool (`tools/bench/` plus
   a base patch if the runtime needs one), not a Spider-Man one.
5. **Speed at stock**, each step measured with three or more benchmark rounds before and after, on
   the console at stock, kept or reverted:
   1. PGO plus LTO on the game units and runtime, trained on the benchmark replay.
   2. The memory predictor: prefetch for the hot guest loads (instrument `gld` call sites by guest
      PC, a miss census on the PC, rules that issue only prefetches, masked into the 16 MB RAM
      window so a wrong guess cannot fault).
   3. Universal codegen passes that fit SH-4 code (whole-program liveness for T, MACH/MACL, PR and
      FPSCR at calls; indirect-call promotion with a guard; silent stores; branch hints), each with a
      differential test.
   4. Machine and hand copies of the hottest functions behind a gate that runs them against the
      translated original and compares registers and stores.
   5. Four-core mode: the sound thread to core 3, checked with overlays open.
   6. BOLT last.
6. **deko3d as a second renderer**: first the frame probe on this game's gameplay captures (deko3d
   against NVK, render-thread CPU per frame); then, if worth it, a deko3d backend in the same NRO
   (menu choice, restart to apply; precompiled shader package with an uber-shader fallback;
   automatic fallback to Vulkan after two starts with no picture). Built for the base.
7. **Movies**: measure speed and dropped frames during each movie on the console. Then: check
   whether the Switch's hardware decoder takes the disc's MPEG-1 as it is (no re-encode); if so, a
   base feature that tags pictures and fills the game's frame from the hardware decoder; an H.265
   installer only if MPEG-1 cannot go to the hardware and software is too slow.
8. **Coverage and release**: checklist from the game's manual (looked up, not from memory), release
   build with the owner's version number, clean-install test, release notes with sha256s and the
   disc hash. `docs/base-candidates.md` lists every fix, tool and speed change for the base, each
   checked against Crazy Taxi 2's PC boot test.

## Risks seen at kickoff

- **Size**: about 2.6 times Crazy Taxi 2's code. With FP-mode copies, expect 300 to 450 MB of
  generated C++ (Crazy Taxi 2: 176 MB from 1.45 MB). A guess: the first translation tells. Switch
  parts may need to go from 32 to 64 or more, and the NRO may pass 150 MB.
- **A PlayStation engine on an SH-4**: the engine was written for a MIPS CPU with a GTE
  coprocessor; Treyarch's SH-4 version may do its transforms in C with FTRV or in hand assembly.
  Either way the vertex work is game-thread work, as in every earlier port.
- **30 fps**: if confirmed, the game has twice the time per frame of Crazy Taxi 2, which helps the
  stock-clock goal, and smooth pacing becomes a real option (SA-nx's case).
- **Speech and movie streaming** from a CHD at the same time as level loads: watch the disc worker.

## Decisions (the owner, 2026-12-20)

1. **Frame rate and pacing**: the owner would like a 60 fps option if it works properly, and
   asked about LSFG frame generation as in Chansey's base. Not decided until the PC runs measure
   the real frame rate. Options then: SA-nx's smooth pacing for a 30 fps game; a true 60 fps mode
   only if the game's timing allows it (to study, a player option, never a default); frame
   generation (LSFG needs the player's own copy of its shaders; Chansey's base keeps it a player
   choice and not exact).
   Studied 2026-12-22 (`docs/framerate-study.md`): a 60 trial on the PC first, LSFG second.
2. **Translucency**: accurate (per pixel) to start, and the menu row always
   (`PORT_TRANSLUCENCY_ROW ON`). Its GPU cost at stock is measured on the console.
3. **Clocks**: a fresh install starts at stock (`PORT_FIRST_RUN_CPU_MHZ 0`). The owner tests at
   stock and also tries the menu's clock rows, which is theirs to choose; every log records the
   real clocks.
4. **Stick**: SA-nx 0.6.0's, no dead zone and a square gate (`PORT_STICK_DEADZONE 0`,
   `PORT_STICK_SQUARE ON`), and the base's default should become the same
   (`docs/base-candidates.md`).
5. **Vibration**: the standard controller has no rumble of its own; the Puru Puru pack was a
   separate add-on in the controller's second slot, and the game supports it. Not an issue: an
   add-on the original needed. Planned here as a base feature: a Maple vibration device in the
   controller's second slot that drives the Switch's HD rumble, with a controls-menu row to turn
   it off. Built after the PC boot loop; it goes to the base if it works.
   Written in patch 0063, run on the PC (the pack gets effects), not felt on a controller yet.

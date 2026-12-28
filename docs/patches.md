# The patch set: every change to dream-recomp, where it came from, and its switch

dream-recomp stays on its pinned commit (phobos665/dream-recomp `51ca276`, 2026-10-29; the four
ports pinned `51a148c`, 2026-09-21, and the base moved on 2026-12-20, see "Moving to 51ca276"
below). Every change the ports made to it is a patch in `patches/dream-recomp/`, applied in order
by the build scripts to a fresh copy of the pin (`switch/build.sh`, `tools/win/common.ps1`
Apply-Patches). The set is **CT2-nx's 0001 to 0041** (rebased onto 51ca276; comments that named
the owner now say "the owner" or FurryLilManChild; 0003 dropped), plus the base's own 0042, then
SA-nx's later work as 0043 to 0048. CTDC-nx's 0001 to 0030
and ZombieRev-nx's 0001 to 0034 were the same files as CT2-nx's (checked by hash, 2026-12-19), apart from each
game's own 0025 and 0026, which 0042 replaces.

Sources: **SA** SA-nx (Sonic Adventure), **CT** CTDC-nx (Crazy Taxi), **ZR** ZombieRev-nx (Zombie
Revenge), **CT2** CT2-nx (Crazy Taxi 2). Evidence is in each port's `docs/progress-log.md` under
the build named.

## The set

### Translator and code generation

| # | What it fixes or adds | From | Evidence | Switch |
|---|---|---|---|---|
| 0001 | A 32-bit counter in the literal-store scan wrapped and walked 4 GiB (translation never finished); `--parts N` splits big programs into units | SA | SA1 53,149 functions | `DREAM_TRANSLATE_PARTS` |
| 0002 | Code files loaded from the disc: `[[relocations]]` with `file =` as overlays at their load address | SA | 37 PRS modules at 0x8C900000 | toml |
| ~~0003~~ | A delay slot that is also a block start got two labels (MSVC C2045). **Dropped at 51ca276**: upstream has the same fix, credited to SA-nx | SA | | upstream |
| 0004 | Calls into a function's middle are interpreted only until that call returns, not for the rest of the run | SA | everything after a module call ran in the interpreter | always |
| 0007 | `bra` into a shared epilogue took the wrong entry PR; tail jumps hand over the entry PR | SA | movie player, hundreds of thousands of non-local returns | always; test p13 |
| 0010 | A resumed body polled interrupts with the function's entry as `c.pc` | SA | random returns into stack data | always |
| 0012 | A computed jump to the entry PR is a return; other computed jumps go through `jump_indirect` | SA | a function's tail ran twice | always; test p13 |
| 0029 | FP-mode copies: a body whose entry FPSCR.PR/SZ is unknown is also emitted once per mode, picked once at entry | CT | stock 0.79x to 0.90x (switch-test9); C++ 45 to 126 MB | on; `--no-fp-mode-copies` |
| 0030 | FP mode carried through delay-slot entries; FR0..FR15 in host locals with a cost check | CT | no measurable gain (test10), slot-lowering bug caught by the differential test | on; `--no-fp-locals` |

### Runtime: CPU, memory, sound, input, disc

| # | What it fixes or adds | From | Evidence | Switch |
|---|---|---|---|---|
| 0005 | `--hide-file` (test a disc with a file missing) | SA | | option |
| 0006 | The launcher builds without the renderer (headless cloud runs) | SA | | `DREAM_RENDERER=OFF` |
| 0008 | `--boot-sr`: boot with SR.RB = 1 as the BIOS leaves it | SA | wrong, spiky models | `--boot-sr 0x600000F1` (every port passes it) |
| 0009, 0011 | `DREAM_TRACE_RETURNS_FROM` window and entry traces for translated-vs-interpreted diffs | SA | | env, `-Trace` build |
| 0016 | Sampling profiler hooks (the Switch layer's profiler thread reads them) | SA | | development builds |
| 0017 | Cached readback, the RAM fast path | SA | | always |
| 0019 | 32-bit stores to AICA channel registers reach the mixer as 16-bit writes | SA | no sound, 0 key-ons | always |
| 0021 | Video memory writes (stores, SQ bursts, DMA, YUV) mark 4 KB pages and invalidate textures | SA | movies stuck on two frames | always |
| 0023 | Main RAM access inline (`gld`/`gst`), clock, GBR and RAM base in locals | SA (CT recut) | no measurable gain on SA1; cheap | always |
| 0024 | Triggers full at once (no ramp); the ramp is a controls-menu row | CT | FurryLilManChild, 2026-11-03 | `trigger_ramp` off |
| 0027 | No-wait present (show the newest finished frame); CHD hunks decompressed on one worker thread (libchdr is not thread-safe); one queue mutex | CT | the game thread's render wait gone; 1785 MHz reached full speed (switch-test6) | Switch on |
| 0028 | A no-wait present waits for the render when a menu is open or the game is paused | CT | Mesa fault in end of render pass (switch-test6) | always |
| 0031 | Memory card saved once after 30 quiet frames, at the end and in the destructor, not per block write | ZR | 52.4% of slow samples were SD writes; 528 file rewrites (67 MB) in one run | always |
| 0032 | A clock line (CPU, GPU, memory MHz) under every perf line | ZR | a log read "1785 MHz all run" from a stale reading | always |
| 0033 | `--whole-game`: the menu's resolution and translucency on every screen | ZR | the scaler did nothing: SA1's module check read 0 | per game, `PORT_LAUNCH_ARGS` |
| 0034 | A release still ends the log with the cheap coverage counters | ZR | | release builds |
| 0041 | Non-local returns longjmp straight to `run_guest` when no frame needs unwinding (94% take the fast path); CHD read-ahead 64 hunks; the TA stream moved, not copied | CT2 | 176,105 fast, 10,467 thrown (switch-test3) | always |

### Renderer

| # | What it fixes or adds | From | Evidence | Switch |
|---|---|---|---|---|
| 0013 | TSP sampler bits (clamp, mirror, filter) in the texture key | SA | streaked rock walls | always |
| 0014 | 16-bit mipmap chains start 6 bytes into the padding, not 2. At 51ca276 upstream has the same offset and moves 8-bit palette chains to 3 bytes (from Ikaruga); the patch keeps only its test | SA | speckled skies, blocky shadows | always |
| 0015 | F11 captures never overwrite | SA | | always |
| 0018 | Per-pixel translucency (OIT gather and resolve, 32 layers kept), per triangle and per strip modes | SA | Sonic's eyes; per strip wrong on 1 to 21% of translucent pixels | menu or `PORT_TRANSLUCENCY_ROW` |
| 0020 | Stride textures: row pitch from TEXT_CONTROL | SA | movies | always |
| 0037 | `CT2_DEPTH_AB`, `CT2_CAPTURE_EVERY`: depth tie variants and timed captures (diagnostics) | CT2 | ruled out depth fighting | env |
| 0038 | Guard band cut: strips with a vertex over 1024 px off screen are clipped in double precision to 256 px around it | CT2 | road and building flicker gone (-ClipAB 10); 40,103 test assertions | on; `CT2_CLIP_AB` cycles it |
| 0040 | No-wait present on the Switch (the PC still waits); render-thread timing line (decode, GPU wait, guard band, draw) | CT2 | render wait 29 to 31% to 0 to 3% (switch-test2) | Switch on |

### The Switch layer and port menu

| # | What it fixes or adds | From | Evidence | Switch |
|---|---|---|---|---|
| 0022 | The rolling Switch patch: NVK window and present, the render thread, the port menu (Minus), clocks, letterbox, resolution 1x/1.5x/2x, pipeline cache, WSOLA audio stretch, idle skip (`--idle-skip`), smooth and low-latency pacing, the AICA thread with its atomic interrupt line, the disc block cache | SA (CT recut, without SA's later additions) | SA-nx switch-test1 to 28 | many |
| 0025, 0026 | (in the CT2 set) the SD folder, low-latency only, the banner: replaced by 0042 | CT, ZR, CT2 | | |
| 0035, 0036 | `CT2_PRESENT_AB`, `CT2_TRANSLUCENCY_AB`, `CT2_NO_WAIT`: in-run A/B of present and translucency modes | CT2 | the owner picked WAIT on the PC | env |
| 0039 | No translucency row; per triangle everywhere | CT2 | FurryLilManChild, 2026-11-06 | `PORT_TRANSLUCENCY_ROW` (0042) |
| **0042** | **DreamBase-NX**: the SD folder, file names, banner, pacing choice and translucency row come from `games/<id>/port.cmake` (`dream_port_config.h`, `port_identity.h`) instead of being edited per game. Defaults are CT2-nx's behaviour | base | **not yet compile-checked or run** | port.cmake |

The `CT2_*` environment names are kept as CT2-nx wrote them, so its notes still read right; the
PC script `tools/win/boot_test.ps1` sets them (`-PresentAB`, `-TranslucencyAB`, `-DepthAB`,
`-CaptureEvery`, `-ClipAB`).

## SA-nx's later work (0043 to 0048, 2026-12-19)

SA-nx kept developing after CTDC-nx forked from it (2026-11-03, at SA-nx 288bb44, whose 0001 to
0023 equal the base's by hash). Its commits from then to ff34888 (release 0.6.0 and test2.3) were
replayed onto the base's 0001 to 0042 one by one and cut as one patch per feature. Where they met
the base's own changes, both were kept; the choices are listed under each patch. Checked: all 48
patches apply in order to a clean copy of the pin and give the merged tree. **Not yet
compile-checked or run as the base** (building dream-recomp's sources needs the owner's OK).

| # | What it adds | SA-nx build | How it is set |
|---|---|---|---|
| 0043 | The bindings file carries a version; a version 1 file's `trigger_ramp` is ignored, since old builds wrote the then-default "on" whenever any control changed. The base's default (ramp off, CTDC-nx 0024) is unchanged | 2a652ce | always |
| 0044 | `full_signature`, `dispatch_calls` and `parts` on relocations: many overlays sharing one load address, each checked over its whole extent and called through the dispatcher (207 cutscene files at 0x8CB80000). Test program `p4_dispatch` moved from 0x8C060000 (CTDC-nx's `p15_slotfp` is there) to 0x8C090000 | test2.1 (9c303b2) | per relocation in the toml |
| 0045 | Radial stick dead zone (one circle for both axes) and an optional square stick (CONTROLS > STICK SHAPE). **Changes every port's stick**: the dead zone was per axis, which bends small steering inputs | test2.2 (c8de72f) | always; shape in CONTROLS |
| 0046 | Several versions of a disc in one program (`--alt-config`, `variant` units, the version picked from IP.BIN; launcher exit 3 for an unknown version, which `switch_main.cpp` shows as a message); `--charsel-words` per version. `tools/map_variant.py` carries a config across versions (still Sonic Adventure's) | test2.2 (90e0971), 0.6.0 | launcher arguments |
| 0047 | The stick's defaults come from the port: `PORT_STICK_DEADZONE` (20 unless set) and `PORT_STICK_SQUARE` (off unless set). SA-nx 0.6.0 made 0 and square everyone's default; here that is SA's own choice in its port.cmake. A version 1 bindings file's dead zone is ignored like its ramp. The tests check against the port's values | 0.6.0 (2fc170a) | port.cmake |
| 0048 | `--ta-tags` (which game code sent each translucent polygon; the capture key, the right stick on the Switch, hides one source at a time and never captures there); `register_native_override` in `native_override.h` (a hand-written native for a hot guest function); `dream-translate` rewrites only units whose text changed (restat: a config change rebuilt 72 units, not 1,052) | test2.3 (0ee7249, ff34888) | launcher argument; game code |

Not taken, since they are Sonic Adventure's: its seeds and configs, `games/sonicadv/native/`
(the movie IDCT native and its checking harness: the first 20,000 calls compared with the
translation, then one in 64; copy that pattern for a new native), the US config. The Switch
layer took SA-nx's response-file link (`switch/link_rsp.sh`, now the linker launcher in
`switch/build.sh`: generated units link without debug information) and the staging of extra
`games/<id>/<id>_<version>.toml` files.

## The base's own after SA-nx (0049, 2026-12-19)

| # | What it adds | Evidence | How it is set |
|---|---|---|---|
| 0049 | A new look for the port menu and the controls screen, asked for by the owner: a blue field with soft rings over the paused game, a translucent navy panel with a light blue edge, the title large with an orange bar, a memory-card style LCD in the header with the app's name and version (`DREAM_PORT_APP`, `DREAM_PORT_VERSION`), rows grouped under GAME, DISPLAY, SOUND and SYSTEM, an orange rounded cursor, on and off switches, arrows round a choice, a level meter for volume and dead zone, and button badges in the controller's face colours (A red, B blue) on the Switch, key caps on the PC. The list scrolls when a frame is too short for it (the controls screen always is at 4:3: its rows used to run under the footer). The console's spiral is a registered trademark and is not drawn. Shapes are in `render/src/ui_theme.cpp`; tests check both screens never write outside a frame of any size, from 1x1 to 1920x1080 | the base's first PC build: dream-recomp's tests (90 render cases) pass, Crazy Taxi 2 builds and boots at 60 fps; `tools/menu_preview` renders it ([docs/images](images)) | always |

## The PC test loop (0050, 2026-12-20)

| # | What it adds | Evidence | How it is set |
|---|---|---|---|
| 0050 | `--screenshot-every N`: a screenshot (the game's own pixels, as F12) every Nth presented frame, for a PC run nobody watches. `tools/win/run_pc.ps1 -ShotEvery` passes it; `tools/read_run.py` makes PNGs and a contact sheet ([pc-test-loop.md](pc-test-loop.md)) | Crazy Taxi 2 run `looptest1` (2026-12-20): 90 game seconds, 8 screenshots of the memory card screen, logos, title and attract demo, 0 untranslated calls | off unless given |

## Moving to 51ca276 (2026-12-20)

The owner decided to take upstream's one later commit before the next port. It adds Rez and
Ikaruga as reference titles, CDI images, store-queue flushes through the UTLB when the MMU is on,
`--bios`, 32-bit stores keying AICA channels on, `--record-input` and `--replay-input`, fog, the
user clip, render-to-texture writeback, and mipmap padding fixes.

How: the 49 patches were applied as commits on 51a148c and rebased onto 51ca276. 0004 to 0049
kept their numbers; files were recut from the rebased commits. Where a patch met upstream's new
code, both were kept unless one replaced the other:

| Patch | Met upstream's | Resolution |
|---|---|---|
| 0003 | its own copy of the fix | dropped |
| 0005, 0020, 0021, 0007 | `--record-input`, render-to-texture counters, `p13_slotcase` | both kept |
| 0013 | fog code above the texture key | both kept |
| 0014 | the same 16-bit offset, 8-bit at 3 bytes | upstream's offsets |
| 0018 | fog (uniform block at set 1, mode bits 7-9), user clip (push constants, `v_pos`) | fog, colour clamp and clip move into `shade.glsl`, so the per-pixel gather pass gets them too; translucency's buffers move to set 2; its depth comparison and blend instructions move to mode bits 16-18 and 19-24 |
| 0022 | render-to-texture writeback (`write_texture`, the held frame) | a render to texture is drawn on the game thread with a readback, since its pixels go into video memory at once; other frames stay on the render thread, which now also reads the fog registers; while a frame is held the window takes it through the CPU path |
| 0023 | UTLB accessors in `DcMemory` | both kept (the UTLB arrays are outside main RAM, so they reach the slow path) |
| 0037 | fog bits | the opaque depth comparison moves to bits 16-18, the depth variant to 25-26 |
| 0022, test_gdrom / test_programs | upstream's CDI and `p13_slotcase` tests | both kept |

Checked (2026-12-20): the 48 patches applied to a clean 51ca276 give the rebased tree byte for
byte (file modes aside); dream-recomp's tests pass (render 97 cases, runtime 92, emit 18,
translator 15; dcdisc's pytest skipped); Crazy Taxi 2's PC build boots as it did on 51a148c
(120 guest s: 7,204 frames, 60 fps, 1.00x, 0 untranslated calls, 5 unmapped reads, 2 key-ons).
Not checked: any scene with fog, a user clip or a render to texture (Crazy Taxi 2's memory card
screen has none), and the Switch build on a console.

Because of the rebase, 0001 to 0041 are no longer byte-identical to CT2-nx's files; their code is
CT2-nx's where upstream did not change the same lines, and the table above lists where it did.
A port still on 51a148c compares against the base's commit before b50786c.

## Rules for the set

- Never edit a patch in place on a dirty tree. Recut with `tools/recut_patches.sh` (commit the
  applied set locally as `applied 0001-00NN`, never pushed; work on top; `git diff --cached
  --binary <that commit>`; reset to the pin and check the whole set applies to the clean pin).
- `--binary` always: test programs are .bin files, and without it the patch says "Binary files
  differ" and `git apply` refuses it.
- Every emitter change gets a differential test (dream-recomp's own rule); no Sega SDK text.
- The build applies the set to a fresh `git archive` of the pinned commit and copies only files
  whose bytes differ into the submodule (ZombieRev-nx: resetting in place re-stamped every file
  and rebuilt all 56 game units).
- A port's own patches go after the base's, numbered from 0100, so syncing with the base never
  renumbers them.

## Stable split (0051, SpidermanDC-nx, 2026-12-21)

| Patch | What | Evidence | Default |
|---|---|---|---|
| 0051 | `--stable-parts` (`EmitOptions::stable_parts`) and `--part-bytes N`: the game unit's bodies split by content-defined cuts in address order (a part ends after a body once it holds half the target and the body's entry hashes to a cut, one in 64, or at one and a half times the target), each part declaring only the functions its bodies name, part 0 only declarations and the table; parts past the last cut are empty. Same body text as the balanced split. Ports set it with `PORT_TRANSLATE_FLAGS` in port.cmake | Spider-Man: without the flag the new translator reproduced the old one's 44 units and headers byte for byte; with it at 1 MB, 122 parts of 0.3 to 2.3 MB (median 1.3), 149 MB of C++ instead of 189 MB; dropping one seed (0x0C090900) rewrote 40 of 44 balanced units against 2 of 196 stable ones. `translator/tests/test_parts.cpp`: same bodies and table both ways, changed parts one run from the edit, the balanced split rewrites every part | off unless given |

## Native Sofdec movies (0054, SpidermanDC-nx, 2026-12-21)

| Patch | What | Evidence | Default |
|---|---|---|---|
| 0054 | `--sofdec-vtable ADDR`: the game's calls into Sofdec's player function table (slots 5 destroy, 6 start by file name, 7 stop, 8 status, 10 pause, 11 volume) go to a native player (`runtime/src/movie/`): its own MPEG-1 video decoder written from ISO/IEC 11172-2, ADX, an SFD demuxer, decoding on a worker thread from the disc image. The picture goes over the frame at present time (`Presenter::overlay`, the CPU path and screenshots too), the sound is mixed into the AICA's output on its 44.1 kHz clock, which also times the pictures. A file the disc's root does not hold, or a slot without a translation, leaves Sofdec in charge. `override_function` changes a translated function after start. `dream_sfd_dump` decodes an SFD to pictures and a WAV; `test_movie.cpp` checks the code tables and ADX | Spider-Man PC runs movie0 (Sofdec), movie1, movie2, movie3: all five intro movies and L1M1 natively, every picture shown, none late, lengths equal to the files'; colours within one level of the game's own (movie2 against movie0); the same peak and loudness | off unless given |
| 0055 | The movie picture is converted to RGBA on the movie thread at the movie's own size and scaled onto the frame by the GPU (`Presenter::movie`: an image and three staging buffers of its own, uploaded only for a new picture, a linear blit). Before, the game thread converted and scaled to the full frame (switch-test3: 31% of it in movies) and shared `overlay()`'s staging buffer with the FPS counter, whose pixels then showed on the movie's top rows. `--sofdec-server F:C`: while a movie plays natively, Sofdec's server called from return address C (the middleware's idle-time server loop) ends with the clock jumping to the next event | PC run movie5: all six movies natively, every picture shown, none late, 1.00x; the server loop cut short about 218,000 times in the 5 s Sofdec logo (3.4 s of guest time not run); game thread median 8% over the route (15% in movie3); colours equal to movie3's (mean under 0.1 level) | `--sofdec-server` off unless given |

## Translucency speed and the letterbox line (0056, SpidermanDC-nx, 2026-12-21)

| Patch | What | Evidence | Default |
|---|---|---|---|
| 0056 | Per-pixel translucency: the gather takes list slots once per subgroup (ballot of the non-helper invocations, the lowest one adds the count, shuffle shares the base; `oit_gather_sg.frag`, used where the device offers fragment-stage ballot and shuffle, logged at start) and writes each node in one 16-byte store; the resolve blends pixels with one or two fragments straight from two reads, in the same order as the general walk. `--oit-ab SECONDS` cycles the four combinations (new, old gather, old resolve, both old) and logs each one's GPU time and fragments apart. `--letterbox-fill`: a full-width opaque bar whose bottom stops one line above the frame's bottom is drawn down to it | switch-test4: the 1.5x dips (0.91x, 0.92x) were GPU-bound, 12 to 15 ms per render with up to 1.1M per-pixel fragments (spider-sense). PC run oit1: every screenshot equal to movie5's apart from animation timing, the cutscene capture equal except row 479 (now black); oit2: all four variants drawn and timed (PC GPU 0.2 ms either way, no measure). The fast versions follow SA-nx's documented technique; written here | subgroup gather where offered, direct resolve; a/b and letterbox fill off unless given |

## Two renders in flight (0057, SpidermanDC-nx, 2026-12-21)

| Patch | What |
|---|---|
| 0057 | `--render-overlap`: the render thread records the next frame while the GPU draws the last one. Command buffer, fence, timestamps, fragment count, vertices and fog are kept per frame (`Offscreen::Slot`, `Renderer::begin_frame`); the images and per-pixel lists stay one set, with a barrier at the start of each frame. Dropped textures are freed once the frames that may read them are done, instead of a device-wide wait. It also shows a RENDER AHEAD on/off row in the port menu (`RENDER_AHEAD=` in the options file, on by default). The log gains the slowest render, the count over 33 ms, one entry per second (renders, longest gap, translucent fragments) and totals apart for on and off, light and heavy frames. Off by default, except the texture freeing, which applies to every port. |

## Right-stick camera (0058, SpidermanDC-nx, 2026-12-22)

| Patch | What |
|---|---|
| 0058 | `--stick-camera FUNCTION:yaw=,pitch=,ticks=,target=[,min=,max=,flipx,flipy]`: replaces the game's follow-camera function with one that calls it, then calls it again with the player's heading and pitch when the right stick has turned the view. The arithmetic is in `runtime/input/stick_camera.h` (tested by `test_stick_camera.cpp`). The right stick reaches the pad's second stick only while the option is on, so recorded input holds it. A CAMERA section in the port menu: on/off, speed, two inversions (`CAMERA_STICK=`, `CAMERA_SPEED=`, `CAMERA_INVERT_X=`, `CAMERA_INVERT_Y=`). `DREAM_TRACE_CAMERA=1` logs the view. Without the argument nothing changes and the rows are hidden. |

## 16:9 (0059, SpidermanDC-nx, 2026-12-22)

| Patch | What |
|---|---|
| 0059 | `--widescreen none\|FUNCTION:PLANES`: offers 16:9 in the port menu's SCREEN row (`SCREEN=16:9`). The renderer draws past both sides of the game's 4:3 frame (`render/wide_frame.h`); 2D keeps its place in the middle. Plain full-width strips that touch the top or bottom (letterbox bars, fades) are drawn out to the sides, except in a frame with a full-screen picture. FUNCTION is the guest's function that drops objects outside the view, PLANES its left and right plane normals, turned out to 16:9 for that call only. New translator option `--call-by-table ADDR`: calls to that function go through the table, so the wrapper sees them all; tested by the `calltable` variant of the differential test. Without the arguments nothing changes. |

## Faster port menu (0060, SpidermanDC-nx, 2026-12-22)

| Patch | What |
|---|---|
| 0060 | `render/menu_canvas.h`: the port menu is composed in ordinary memory over a kept backdrop and panel, redrawn only when something changed, and copied to the staging buffer once. The controls screen is composed in ordinary memory too, but still redrawn every pass. Same picture, bit for bit. One log line per closing (`port menu: N passes, N drawn, ms each`). Applies to every port. |

## The HUD at the edges in 16:9 (0061, SpidermanDC-nx, 2026-12-22)

| Patch | What |
|---|---|
| 0061 | `--hud DRAW:RECT:QUAD[:MIDDLE]`, with `--widescreen`: while 16:9 is on and the guest's HUD function DRAW runs, every strip it submits through RECT (x, y, width, height in FR4 to FR7) or QUAD (four corners of x, y, u, v in FR4 to FR11 and on the stack) moves a sixth of the frame's width towards the side its centre is on (`hud_shift` in `render/wide_frame.h`). MIDDLE, a function inside DRAW, is left where it is (a timer). Give each address to the translator's `--call-by-table`. Without the argument the HUD stays in the middle. |

## Autosave, vibration, cheats (0062, 0063, SpidermanDC-nx, 2026-12-22, not yet built or run)

| Patch | What |
|---|---|
| 0062 | `--autosave K=V,...`: an AUTOSAVE row (off). Writes the guest's progress block into one slot of its save file on the card, at a new level or checkpoint and every 120 s if it changed. The memory card file is written on another thread, to `path.new` and then renamed. `maple/autosave.h`, tests in `test_memcard.cpp`. |
| 0063 | `--vibration`: `maple/vibration.h`, a vibration pack in port A's second slot, on the pad's motors (`Window::rumble`: SDL3, libnx), VIBRATION row (on). `--cheats K=V,...`: `runtime/cheats.h`, a page of switches that write the guest's cheat words; unlocks show only while its menus run. Hooked functions need `--call-by-table`. Tests in `test_vibration_cheats.cpp`. |
| 0064 | `--refresh-wait F:C[:PR,...]`: a guest function that spins on the refresh counter, done natively with clock jumps (`idle_skip.h`). With PRs, a 60 FPS (TRIAL) row (off) that drops those waits and turns off smooth pacing's skipped refresh. The row is not offered for Spider-Man (docs/framerate-study.md). Tests in `test_idle_skip.cpp`, `test_port_menu.cpp`. |
| 0065 | `scope_function` (`native_override.h`): native code before and after a guest function that may wait, whatever becomes of the host frames. The unlocks, the autosave and the 16:9 HUD use it. `--refresh-wait ...:unless=P+O` keeps the waits while a word is set. Tests in `test_idle_skip.cpp` |
| 0066 | `--watch FILE=W[,W...]`: guest words written once a refresh, to compare two runs |
| 0067 | `--half-step K=V,...` (`half_step.h`): 60 pictures a second from logic that runs at 30. The guest draws twice for each pass: positions, angles, camera and poses half way, then in place. Off, late or in a scene it does nothing. The log's "level loop" line gives the host time of logic and drawing. `--screenshot-every N@FROM-TO`. Tests in `test_half_step.cpp` |
| 0068 | The interpreter knows `scope_function`'s return address (a fault when a thread switch left a scoped function to it). Test in `test_idle_skip.cpp` |
| 0069 | `--quad-writer K=V,...` (`quad_writer.h`): native code for a guest function that sends indexed quads through the store queues, one copy a vertex (`Ta::append_vertices`). Registers, stack, queues, QACR and clock end as in the translation, which still does any call this does not cover; an interrupt due inside a call is taken where the guest takes it (`loop=`); `check=N` runs both on every Nth call and compares. NATIVE DRAWING row (on), a log line per reading; the 60 FPS row says to use boosted clocks. Tests in `test_quad_writer.cpp`, `test_port_menu.cpp` |
| 0070 | `--skip-repeats`: a refresh whose picture is on screen already presents nothing, so it takes no display image and waits for no fence. Screenshots and keys count refreshes as before. At least one present every 31 refreshes |
| 0071 | `--autoload K=V,...`: an AUTO-LOAD LAST SAVE row (off). At the start the save used last goes into the guest's progress, where the guest has just put its blank one and is about to read the settings from it, so no guest code runs that would not run anyway. The last one used is noted beside the card (`<card>.last`: slot and checksum) when a save changes a slot, the autosave included, and when the player loads one; without a note, the only save there is, and with several, none. It goes in again at the first entry to the menus and after the demo, since both lose the checkpoint. `maple/autoload.h`; `MemoryCard::on_saved`. Tests in `test_memcard.cpp`, `test_port_menu.cpp` |
| 0072 | `--button-icons K=H,...`: a SWITCH BUTTON ICONS row (off). A texture whose pixels hash to one of the game's button pictures is replaced by a drawn Switch button, labelled from the player's bindings (`button_icons.h`) |

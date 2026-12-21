# Best practices for a Dreamcast port

The rules the four ports learned, mostly the hard way. Each says what to do and what went wrong
without it. The Switch-wide rules (memory, threads, logging, releases) come from the shared
`switch-port-base` method; this page keeps the ones a Dreamcast port meets and adds the
Dreamcast-specific ones.

## The goal: native, not emulated

A port runs the game's own SH-4 code translated ahead of time to native code. Game functions
are host functions with real calls and returns, game memory is plain memory, and only hardware
registers (PVR, AICA, Maple, GD-ROM, timers) go through dream-recomp's hardware layer.

- dream-recomp is a resource, not the design. When its machinery (dispatch, interpreted code,
  per-instruction timing) costs more in a profile than the game's own code, replace that
  machinery; do not tune around it.
- With every test build, list what is still emulation-style and what is native, piece by piece,
  with its cost in the latest profile: code generation, threads, interrupts and timing, the GPU
  front end, audio, system services. Keep the same list in the port's `docs/design.md`.
- The interpreter is a development tool. A release should have 0 untranslated call targets
  (CT2-nx and ZombieRev-nx do). If one must stay (CTDC-nx's two once-per-session spots), say so
  in the README's known issues.

## Disc and config

- Use a Redump-style GDI or a CHD. Verify each track's hash; put the hash players need in the
  README. Read IP.BIN (product, version, date). A Windows CE title (dcdisc's WinCE: YES, Sega
  Rally 2 is one) needs a Windows CE layer the base does not have yet; it is planned, not ruled out.
- `1ST_READ.BIN` is plain on GD-ROM dumps (only CDI-style images are scrambled).
- Look for code outside `1ST_READ.BIN`: `dcdisc scan` scores every file, and compressed modules
  (SA1's 37 PRS modules) need decompressing first (`tools/prs_extract.py`). Expect several code
  families with their own load address (stages, movie player, cutscene events); a big
  untranslated-call count at one range is how each shows up.
- **VBR differs per game.** Interrupt and exception stubs the startup copies to VBR+0x100, +0x400
  and +0x600 patch their own literal pool, so they need `no_fold` relocations at the right VBR:
  Crazy Taxi 0x8C00F000, Crazy Taxi 2 and Zombie Revenge 0x8C000000. CT2-nx's first boot used
  Crazy Taxi's and ran 56,688 stub calls a run in the interpreter.
- A `suggested.toml` entry reached once is not proven safe. CTDC-nx's entries into an interrupt
  stub faulted at boot on the Switch. When a build breaks right after merging suggestions, back
  them out first.
- Keep evidence beside every seed and relocation in the toml (run, call count, how it was found).
- Generated C++ split into units of about 5 MB for cloud builds (`PORT_PARTS_SWITCH`).

## The patch set

- dream-recomp stays pinned; every change is a numbered patch. Port patches start at 0100.
- Every emitter change gets a differential test: one runner per option off, every relevant test
  program from all four FPSCR PR/SZ entry modes, compare final context and memory. Then put the
  old code back once and check the test fails (CTDC-nx's caught a real bug that way).
- No Sega SDK (Katana) text anywhere. KallistiOS (BSD) and Flycast (GPL-2.0) for hardware facts.
- No SH assembler is needed: hand-assemble test programs with `struct.pack('<H', ...)`, commit
  the `.s` with each word in a comment beside the `.bin`.

## Builds

- **Never ship a Switch build without the renderer.** dream-recomp silently drops it when glslc
  is missing; `switch/build.sh` refuses. Check the NRO before sending: its size against the last
  good one (CTDC-nx 34 MB with the renderer, 19 MB without), `vkCreateInstance` in it, no "no
  renderer" text.
- The version is a plain CMake variable (`PORT_VERSION`), never a cache entry (CTDC-nx 0.5.0 first
  went out reading 0.1.0). Check the NRO's version string before sending.
- Launcher arguments are appended, never inserted at an index (CTDC-nx switch-test1 split `--vmu`
  from its file and stopped on "unknown option").
- Keep the ELF of every build sent: crash offsets resolve against it with
  `aarch64-none-elf-addr2line -fCe`.
- A runtime-only change is 3 to 13 build steps; an emitter change regenerates every game unit.
  Apply the patch set to a copy and copy only changed files into the submodule, so one runtime
  patch does not rebuild every unit.

## On the Switch

- Launch through title takeover (hold R on a game). The Switch layer checks the applet type and
  says so instead of crashing.
- Threads: the game on core 1 (256 MB stack), the render thread on core 0, the sound processor and
  disc worker on core 2. Horizon never time-slices between priorities: a polling thread starves a
  lower-priority one on its core forever.
- Logs: all in the app folder's `logs\` (the owner, 2026-12-21); one file per stream (`<id>.log`, `<id>.err.log`), flushed by a thread every two seconds,
  the previous launch's kept as `.prev`. Never write the SD card per frame from the game thread
  (ZombieRev-nx's memory card did, 52% of slow samples).
- Every perf line carries the real clocks; read them before trusting a speed reading.
- The port menu is on **Minus alone** (Plus is the Dreamcast's Start). The README must say so.
- Triggers are digital on the Switch: full at once, no ramp.
- Stick: `lround(v * 127.5 + 127.5)`, centre 0x80. SA-nx's later radial dead zone (not yet in the
  base) keeps the direction exact; the base's per-axis one bends small steering.
- Not emulated: the Jump Pack (vibration), the VMU's own CPU and screen (VMU mini games), the
  Rally Wheel and other special controllers, the modem and online services. List the ones a game
  uses in its known issues.
- Before treating a control complaint as a port bug, compare on a real Dreamcast. SA1's "stick
  pulls left" was the game's camera on hardware too.

## Picture bugs

- A frame capture first, before any theory. F11 on the PC (and `CT2_CAPTURE_EVERY=N` for timed
  ones) writes `capture-NNN.{ppm,ta,vram,regs,txt}`.
- `tools/rcap` redraws a capture offline through the real renderer on lavapipe: same input, same
  code, only the GPU differs. If the offline redraw is right and the game's is wrong, check the
  input for extreme values before blaming timing (CT2-nx's flicker was polygons millions of pixels
  off screen, not a race).
- On the Switch only: the capture replayer NRO (`tools/replay/`) draws captures through the game's
  renderer with experiment switches; the probe NRO (`tools/probe/`) runs one shader under NVK and
  deko3d. They found the NVK scissor trap in two runs after six builds of guessing.
- In-run A/B, not one setting per restart: `-PresentAB`, `-TranslucencyAB`, `-DepthAB`, `-ClipAB`
  cycle every N game seconds with the mode on the FPS counter.

## Testing and release

- Compile every change before a test build goes out; the tester should only see runtime problems.
- Coverage test before a release, from the game's manual: every mode and option, save and load
  (quit, relaunch, load), records, an idle title screen (attract demo), the port menu opened and
  closed repeatedly in menus and in play. Copy the logs after every session (only two launches
  are kept). The logs show missing code and crashes; only the player can say what looked or
  sounded wrong. ZombieRev-nx's `coverage-checklist-0.5.0.md` is a worked example.
- A release build (`RELEASE=1`): no end-of-run report (quitting took a minute in SA-nx), no
  profiler, no test-only switches; the coverage counters stay in the log.
- Install must be forgiving: `1ST_READ.BIN` is taken from the disc on first start, any .gdi or
  .chd name works, and only the config and a disc are checked. Clean-install test on a console
  before every release (it caught "Missing game files" and the slow quit).
- SD folder: `sdmc:/switch/<PORT_SD_FOLDER>/`, the port's name for new ports (SpidermanDC-nx);
  left out of port.cmake it is the game id (CT2-nx and SA-nx shipped `crazytaxi2`, `sonicadv`).
- Zip: `switch/<PORT_SD_FOLDER>/` with the NRO, the toml with SD paths, README.txt, COPYING.txt,
  `disc/PUT_YOUR_DISC_HERE.txt`. Release notes with the sha256 of the zip and NRO and the disc
  hash players need.
- Everything is GPL-2.0 because dream-recomp is. Never copy code from a repo with no license
  (SARecomp: credit and link only).

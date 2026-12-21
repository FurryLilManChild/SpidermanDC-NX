# Changelog

One line per port taken into the base, newest first. Details in `docs/patches.md`.

- **2026-12-20, the PC test loop.** The agent builds and tests on the PC itself
  (`tools/win/run_pc.ps1`, `tools/read_run.py`, patch 0050 `--screenshot-every`), after Chansey's
  base; Switch tests stay by hand. `docs/pc-test-loop.md`.
- **2026-12-20, SD folder per port.** `PORT_SD_FOLDER` in port.cmake names the SD card folder;
  the template sets it to the port's name, and left out it is the game id (Crazy Taxi 2 keeps
  `crazytaxi2`). The build scripts stage into it.
- **2026-12-20, dream-recomp 51ca276.** The patch set rebased onto upstream's later commit (Rez,
  Ikaruga, CDI, fog, user clip, render to texture, UTLB store queues, input record and replay).
  48 patches; 0003 is upstream's now. The port menu moves down in the order it is drawn.
- **2026-12-19, Switch builds on Windows.** `tools/win/build_switch.ps1` with devkitPro for
  Windows and `switch/cmake/switch-windows.cmake`; NVK from `tools/fetch_nvk.py` (no Docker).
  Crazy Taxi 2's NRO and the frame probe build. 0049 recut for GCC's warnings.
- **2026-12-19, first PC build; the new menus.** All 49 patches compile and dream-recomp's tests
  pass; Crazy Taxi 2 builds and boots on the PC at 60 fps. Patch 0049: the port menu and the
  controls screen in a new style (`render/src/ui_theme.cpp`). `tools/win/extract_disc.ps1` and
  `tools/menu_preview`. Not yet built for the Switch.
- **2026-12-19, SA-nx's later work.** Patches 0043 to 0048 (SA-nx 2a652ce to ff34888: bindings
  file version, shared-address overlays, radial dead zone and square stick, disc versions in one
  program, stick defaults from port.cmake, `--ta-tags`, native overrides, restat). Not yet built.
- **2026-12-19, base 0.1 (first commit).** CT2-nx 0.5.0's patch set 0001 to 0041 (which contains
  CTDC-nx 0.5.0's 0001 to 0030 and ZombieRev-nx 0.5.0's 0001 to 0034, identical by hash before comments were reworded), its
  Switch layer and PC scripts made generic (`games/<id>/port.cmake`, patch 0042), SA-nx's probe
  and capture replayer sources and its PRS and variant tools. Crazy Taxi 2 is the worked example.
  Not yet built or run as the base: see README, "State".

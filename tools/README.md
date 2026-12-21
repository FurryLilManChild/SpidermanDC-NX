# Tools

| Tool | What it does | From |
|---|---|---|
| `new_port.py` | Starts `games/<id>/` from `games/_template` | base |
| `extract_resumable.py` | Extracts a disc in passes (for tools with a per-call time limit) | SA-nx |
| `prs_extract.py` | Decompresses PRS files (stage modules, `--events` for cutscene files) | SA-nx |
| `map_variant.py` | Carries a config from one disc version to another by byte matching (PAL to US). Its file names are still Sonic Adventure's; generalize before using it on another game | SA-nx |
| `recut_patches.sh` | Recuts one numbered patch from the edited dream-recomp tree and checks the whole set reproduces it | base (replaces SA-nx's 0022/0023-only script) |
| `rcap/` | Redraws an F11 capture offline through the real renderer on lavapipe; byte-for-byte renderer tests | SA-nx |
| `probe/` | Switch NRO: one shader under NVK and deko3d, GPU timestamps (the source of `docs/renderer.md`'s numbers) | SA-nx |
| `frameprobe/` | Switch NRO: whole captured frames through NVK (the game's renderer) and deko3d, render-thread CPU, GPU time and picture difference per API (`tools\win\build_switch.ps1 -Probe` or `PROBE=1 switch/docker_build.sh`; docs/renderer.md, "The frame probe") | base (from SA-nx's probe) |
| `replay/` | Switch NRO: draws captures through the game's own renderer with experiment switches | SA-nx |
| `win/` | PC scripts: `setup_pc`, `extract_disc`, `build_pc`, `build_switch` (the Switch NRO with devkitPro for Windows), `boot_test`, `play`, `trace_run`, `stage_switch`; all take `-Game <id>` and read `games/<id>/port.cmake`. `extract_disc` (base) copies the disc to `assets/`, builds libchdr once for a CHD, and extracts without touching the committed toml | CT2-nx, made generic |
| `fetch_nvk.py` | Downloads mesa-switch NVK (`libvulkan.a`, its expat and zstd, headers, licenses) from two pinned layers of ghcr.io/danfromtico/switch-dev-legacy-vulkan, each checked by SHA-256, into `.deps/nvk-sdk`. No Docker; `C:\devkitPro` untouched | base |
| `menu_preview/` | Renders the port menu and the controls screen (patch 0049) to PNGs in `out/menu_preview`, over a drawn stand-in picture: check a menu change without a game | base |

`probe/` and `replay/` are kept as SA-nx left them: they write to `sdmc:/switch/sonicadv/`, read
SA-nx's capture files, and are not wired into this repository's CMake. Point their paths at the
port's folder and add them as targets when a port needs them.

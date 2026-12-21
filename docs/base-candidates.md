# Base candidates

Every fix, tool and speed change from this port meant for DreamBase-NX, with its evidence, as the
base's `docs/syncing-a-port-prompt.md` describes. Each one must still boot Crazy Taxi 2 and pass
its PC boot test before it goes to the base.

| What | Why | Evidence | State |
|---|---|---|---|
| Stick defaults: `PORT_STICK_DEADZONE` 0 and `PORT_STICK_SQUARE` ON in the base's template and default (SA-nx 0.6.0's) | The owner, 2026-12-20: the base's default should be SA-nx's stick | the owner's decision; Crazy Taxi 2's port.cmake names its own 20 and OFF, so it is unchanged | to do |
| `tools/win/run_pc.ps1`: default `-Game` | It came over as `crazytaxi2`, so a port that forgets `-Game` runs the wrong game; the other scripts take the port's id | found 2026-12-20 when copying 235de60 | port fixed; base keeps its own default |
| Kickoff copy: `git archive` with `--exclude=README.md` drops every README.md | `docs/README.md` and `tools/README.md` went missing; the porting prompt's copy step should say how to keep them | tree check, 2026-12-20 | to write into the prompt |
| Vibration: a Maple vibration device (Puru Puru pack) in the controller's second slot, driving the Switch's HD rumble, with a controls-menu row | The owner, 2026-12-20: try it here; the base gets it if it works | Spider-Man's IP.BIN lists the vibration pack | planned |
| Build and run safety in `tools/win/common.ps1`: 3 jobs by default and `-Jobs N`, below-normal priority, a memory guard that pauses the newest compiler under 1 GB available and resumes it over 1.5 GB (stops only its own tree under 512 MB for 15 s), peak memory per compiler logged, one heavy job at a time (`out/heavy.lock`), `tools/win/stop_pc_work.ps1` | The base's `Get-BuildJobs` took total RAM (9 GB gave 3 jobs) and ran at normal priority with no guard: on 2026-12-20 it froze the owner's PC (2.8 GB actually free) | self-test 2026-12-20: pause of the newest of two workers, the last one left running, resume; not yet seen under a real build | port done; to the base after a full build runs with it |
| Stable split (patch 0051, `PORT_TRANSLATE_FLAGS`) and `switch/build.sh` passing the flags | Every port goes through seed rounds; one seed rewrote 40 of 44 units (all compiled again), now 2 of 196. Smaller parts also keep each compile near 1 to 2 GB | differential and stability tests in `test_parts.cpp`; Spider-Man numbers in docs/patches.md | port done; to the base with a Crazy Taxi 2 build |
| PC builds with clang-cl (`build_pc.ps1`, `-Msvc` to go back), configured again when the compiler, parts or translator flags change | On the same units clang-cl was 3 to 4 times faster and used up to 60% less memory than MSVC, which failed one part outright; the owner's Xbox 360 ports build with clang | two units measured 2026-12-21 (docs/progress-log.md) | port done; to the base after Spider-Man boots with it and Crazy Taxi 2 builds |
| Idle skip through a dispatcher (patch 0053, `PR@OFFSET=SAVED_PR`) | runtime, launcher | SpidermanDC-nx idle2/idle3, runtime tests | the old `F:C` form unchanged |
| Native Sofdec movies (patch 0054, `--sofdec-vtable ADDR` in port.cmake) | Every Katana game with Sofdec movies: the translated middleware is the movie cost (Spider-Man 0.28 to 0.32x at stock), and SA-nx's movies stayed at 0.85x | PC runs movie0 to movie3; `test_movie.cpp`; Switch test pending | port done; each base game needs its own table address (SA1: `MOVIE.BIN`) |
| Switch logs in `<app>\logs\` with an app-folder fallback | switch_main.cpp | the owner's request, 2026-12-21 | every port's logs move: update each port's README |
| `run_pc.ps1` stops a hung run after 45 s without a perf line | tools/win | SpidermanDC-nx idle1 | |

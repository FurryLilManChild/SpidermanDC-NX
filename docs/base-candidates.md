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
| Stable partitioning (`--stable-parts`): parts by fixed address range, each declaring only what it calls | A seed round rebuilt most of 40 parts (boot1's 65 seeds); every port goes through seed rounds | drafted 2026-12-20, not applied yet | to do, as base patch 0051 |

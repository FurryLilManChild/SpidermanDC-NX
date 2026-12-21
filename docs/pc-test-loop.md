# The PC test loop: the agent builds and tests, the owner tests the Switch

On the PC the agent runs the whole loop itself: build, run, read, fix, build again, without
asking the owner for each step. On the Switch nothing is automated: the agent builds and checks
the NRO, and the owner copies it to the SD card, plays it and sends the logs.

This is how ChanseyIsTheBest's Xbox 360 base works on the PC (renut_nx_ultimate_base:
`tools/run_pc.ps1`, `run_pc_verify.ps1`, `screenshot.ps1`, `contact_sheet.ps1`, and its
porting prompt's "work uninterrupted" rule), and the owner found it saves a lot of round trips.
That base also drives the console over the network (sys-botbase, sys-ftpd). DreamBase-NX does
not take that part: Switch tests stay by hand, by the owner's choice (2026-12-20).

## Who does what

| | PC | Switch |
|---|---|---|
| Build | the agent: `tools\win\build_pc.ps1` | the agent: `tools\win\build_switch.ps1`, then the NRO checks in best-practices.md |
| Run | the agent: `tools\win\run_pc.ps1` | the owner, by hand, on the console |
| Logs | the agent reads `out\pc_runs\<name>\` | the owner copies `switchlogs` (or the app folder's `logs`) to the PC |
| Next step | the agent decides and goes on | the agent reads the logs, reports, and asks before the next test |

The owner's OK covers the PC loop once per session: the first time a session builds or runs
third-party code (dream-recomp and its tools), it says what will run and asks; after that it
builds and runs on the PC without asking again. It still stops to ask for decisions (anything
that changes what a player sees or hears, a release, a push) and before every Switch test.

## A run

```
powershell -ExecutionPolicy Bypass -File tools\win\run_pc.ps1 -Game <id> -Name boot1 -Seconds 120
```

`run_pc.ps1` gives each run its own folder, `out\pc_runs\<name>\`, and stops only the process it
started:

- `--max-seconds` ends it after the game seconds asked for; a real-time limit (three times that
  plus two minutes) stops a hung run and says so.
- No sound by default (`--no-audio`), so it does not play through the owner's speakers and the
  guest is paced by the clock. `-Sound` keeps it.
- A screenshot every 15 game seconds (patch 0050, `--screenshot-every`; `-ShotEvery N`), the
  game's own pixels, turned into PNGs and one `sheet.png`.
- A fixed console clock (`--rtc-seed`, `-Seed`) and a copy of the memory card in the run folder
  (`-FreshCard` for a blank one), so the shared card in `out\saves` never changes and two runs
  start the same.
- `summary.txt` from `tools\read_run.py`: how it ended, guest time and frames, speed and frame
  rate over the perf lines, untranslated call targets, unmapped accesses, every error-like line,
  and blank screenshots. Read it first, then `sheet.png`, then the rest.

### Getting past menus

- `-Press "start@600,a@900"`: buttons at guest frames (60 a second), held 8 frames each (a b c x
  y z start up down left right). Write the presses that reach a scene down in the port's
  `docs/progress-log.md` the first time they work, and reuse them.
- `-Record out\inputs\<name>.txt` once (the owner plays it in a window, or a `-Press` run), then
  `-Replay out\inputs\<name>.txt` every time after. With the same `-Seed` and memory card the run
  repeats, which makes it the benchmark run of the optimization guide.
- An attract loop, if the game has one, needs no presses at all.

### What a loop iteration looks like

1. Change code or config; `build_pc.ps1` (incremental: a runtime change is a few steps).
2. `run_pc.ps1` with the same name pattern (`boot1`, `boot2`, ...) and the same presses.
3. Read `summary.txt` and `sheet.png`. Compare with the last run.
4. Write the result in `docs/progress-log.md` (the run name, what changed, the numbers).
5. Repeat until the PC goal of the step is met; then build the NRO and hand it to the owner.

## What the agent does not do

- Drive the console, its SD card or its screen. The owner moves files and plays.
- Stop or touch any program it did not start (`run_pc.ps1` stops only its own process).
- Treat a PC result as a Switch result. Speed on the PC says little about the console
  (SA-nx tuned from a PC profile and gained nothing on the Switch): profile on the Switch for
  speed. The PC loop is for booting, correctness, untranslated code and pictures.

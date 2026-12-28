# SpidermanDC-nx: notes for Claude

A port of the Dreamcast game Spider-Man (USA, Treyarch, T13008N) to PC and the Nintendo Switch by
static recompilation with [dream-recomp](https://github.com/phobos665/dream-recomp), started from
DreamBase-NX (`docs/upstream.md` has the commits). The Switch port is the goal; the PC build is the
development step before it. Owner: FurryLilManChild. Load `switch-port-base` and
`dreamcast-switch-port` before working here.

This port has a second job: it is where DreamBase-NX gets its performance work. The base must run
games at full speed at the Switch's stock clocks (1020 MHz CPU, 307 MHz GPU in handheld). Every
speed change made here is written so it can go back into the base (`docs/base-candidates.md`),
and Crazy Taxi 2 (built from `C:\DreamBase-NX`) stays the PC regression check for each.

## Who does what

- Claude writes all code, scripts, configs and docs, reads every log, and commits.
- The PC is Claude's (from 2026-12-20, the base's `docs/pc-test-loop.md`, DreamBase-NX 235de60):
  it builds (`tools\win\build_pc.ps1`), runs (`tools\win\run_pc.ps1`), reads
  `out\pc_runs\<name>\summary.txt` and `sheet.png`, fixes and runs again without asking each
  time. It also builds and checks the Switch NRO (`tools\win\build_switch.ps1`). Run names go in
  `docs/progress-log.md`.
- The Switch is the owner's, by hand: they copy the NRO to the SD card, play, and send logs.
  Nothing drives the console; never try to control its folders. The owner writes no code.
  Instructions for them are numbered steps with copy-paste commands of the form
  `powershell -ExecutionPolicy Bypass -File tools\win\<script>.ps1`.
- **The PC stays usable while Claude works on it** (the owner, 2026-12-20, after a build at 3
  jobs with 2.8 GB free froze the mouse; 6.4 GB of the 16 GB goes to the GPU, so Windows sees 9.7
  GB). The owner's middle ground, built into `tools\win\common.ps1` for every build and run:
  - 3 jobs by default (at most half the cores); the owner may ask for more (`-Jobs N`);
  - builds and game runs at below-normal priority (the compilers inherit it);
  - 1 GB available is the line: under it the guard pauses the newest compiler (always one left
    running) and resumes it over 1.5 GB; only under 512 MB for 15 s with one compiler left does
    it stop its own process tree (exit 99; ninja resumes next time); nothing starts under 1.5 GB;
  - peak memory per compiler is logged at the end of each build, to set the default from;
  - one heavy thing at a time (`out\heavy.lock`); `tools\win\stop_pc_work.ps1` stops it, for
    the owner any time the PC feels slow.
  Claude's own habits: never run a second heavy command beside a build or run; during a build,
  check progress only through the build's log files; say before starting a build how long it
  should take; ask the owner to close big apps (Bambu Studio, Discord, Steam) before a long build
  if memory is short.
- Claude stops and asks only for: decisions that change what a player sees or hears, a push, a
  release, and every Switch test.
- Logs: Switch in `out\sd\switch\switchlogs`, PC runs in `out\pc_runs\<name>\` (and `out\logs`).
  Read them before asking. Check the clocks in every Switch log: a sys-clk profile can set them
  behind the port's back ("CPU already at ... MHz: left alone").
- Building or running third-party code (dream-recomp and its tools included) needs the owner's
  OK once per session: ask once, say what will run, then go. The owner gave it for the session
  of 2026-12-20 (PC loop).

## Hard rules

- No em dashes anywhere. No decorative emoji.
- Never commit game data or generated code (`.gitignore`). `git status` before every commit.
- Commit as `FurryLilManChild <346934328+FurryLilManChild@users.noreply.github.com>`. Never push
  without asking. No history rewrite or force push without the owner's word for it.
- Never write the owner's real name: "the owner" or FurryLilManChild.
- dream-recomp stays pinned at 51ca276. Changes are patches in `patches/dream-recomp/`: the base's
  0001 to 0050 unchanged (0050, `--screenshot-every`, is a base patch and keeps its number), this
  port's own from 0100. Recut with `tools/recut_patches.sh`, always
  with `--binary`. Every emitter change gets a differential test. No Sega SDK text anywhere.
- Nothing game-specific in a patch meant for the base: names, addresses and defaults go in
  `games/spiderman/port.cmake` or a launcher argument, with the old behaviour as default.
- Native, not emulated: with every build request, list what is still emulation-style and what is
  native, piece by piece, with its cost in the latest profile (`docs/design.md` keeps the list).
- Never send a Switch build without the renderer. Check the NRO's size, `vkCreateInstance`, the
  version string; keep the ELF of every build sent.
- A visual bug starts with a frame capture (F11 or `-CaptureEvery N`), redrawn with `tools/rcap`.
- Profile on the Switch, split by speed, before choosing an optimization; break a hot function down
  by its inlined helpers first. Each change measured on its own, three or more A/B rounds on the
  benchmark at stock clocks. Say when a gain is a guess.
- `docs/progress-log.md`: newest first, one entry per session with evidence. Never claim a fix
  worked without the log line that shows it.
- ChanseyIsTheBest's base is GPL-3.0: ideas only, nothing copied into this GPL-2.0 port.

## The disc (read 2026-12-20 with dcdisc and libchdr)

- `assets/Spider-Man (USA).chd`, 553,582,028 bytes, SHA-1 313bdf4ea1d315dec33233749651bc21a87f4685.
- IP.BIN: SPIDER-MAN, **T13008N V1.000, 2001-03-16**, USA, GD-ROM1/1, CRC ok, not Windows CE.
  Peripherals: VGA box, Puru Puru (vibration) pack, VMU, analog stick and triggers.
- Tracks (SHA-1 of each track's raw 2,352-byte sectors as read from the CHD):

| Track | Type | First LBA | Sectors | Bytes | SHA-1 |
|---|---|---|---|---|---|
| 1 | data | 0 | 570 | 1,340,640 | 872a6f7d3a15e2c95922b6c9a7581a59c3544725 |
| 2 | audio | 570 | 646 | 1,519,392 | af642277839e450f26a7b9f93ae2510578e2bb58 |
| 3 | data | 45000 | 113,830 | 267,728,160 | 62b1bfc603f836ff90ef44119d67eb43798c3ecf |
| 4 | audio | 158830 | 496 | 1,166,592 | 260d369112685d249aa43b67ca7dbc6cd12e6673 |
| 5 | data | 159326 | 389,824 | 916,866,048 | bea7d5938de24ff47882e186878219b2a3e2facf |

- `1ST_READ.BIN`: **3,851,620 bytes, SHA-1 19e3f3909cfeaeb3299fa11d1f53d3c794df83e7**, stored
  plain (pointer ratio 0.93). 842 files on the disc, 760.6 MB.
- Code: `1ST_READ.BIN` only, loaded at 0x8C010000. VBR 0x8C000000 (stubs as in Crazy Taxi 2).
- Movies: 27 Sofdec `.SFD` files, all MPEG-1 video with ADX audio, 567 MB; 23 at 320x192, 4
  at 320x240, one at 160x128; about 1,257 s (21 minutes) in all (`docs/design.md`). `SPEECH.STR` 72 MB.

## Layout

```
dream-recomp/            submodule at 51ca276, ignore = dirty (the build applies the patches in it)
patches/dream-recomp/    the base's 0001-0050; this port's from 0100
cmake/                   DreamBasePort.cmake (a game from its port.cmake), SwitchNro.cmake
games/spiderman/         spiderman.toml (code config, evidence beside every entry), port.cmake,
                         extracted/ (ignored: the disc's files)
games/_template/         the base's template, kept for syncing
switch/                  build.sh, docker_build.sh, src/switch_main.cpp, egl_stubs.c
tools/                   win/ PC and Switch scripts (-Game spiderman is the default), disc tools,
                         rcap, probe, replay, frameprobe
docs/                    design.md, upstream.md, progress-log.md (this port's), the base's guides
```

## State (2026-12-27)

- The game plays on the Switch. switch-test16 (compiled with the owner's recorded session, docs/pgo.md)
  is the current build; the owner is playing it through. Results in `docs/progress-log.md`.
- **1.0 waits for the owner's word.** Then: set `PORT_VERSION` to `1.0.0` in port.cmake, run
  `tools\win\build_switch.ps1 -Release -ProfileDir out\pgo\test15`, check the NRO, run
  `tools\win\package_release.ps1`, and the owner does a clean-install test on the Switch before
  publishing. Texts: `games/spiderman/release/`. `out\pgo\test15` is not in git: do not delete it.
- Patches 0051 to 0072 go to DreamBase-NX next (`docs/base-candidates.md`), in a session of its own
  there; the base is at 235de60.

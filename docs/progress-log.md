# Progress log

Newest first. One entry per session, with evidence: what broke, the cause, the fix, the numbers,
and the PC run names (`out\pc_runs\<name>\`). The base's own history is in DreamBase-NX's
`docs/progress-log.md`.

## 2026-12-28 (00:55): 1.0.0 built and packed, not yet run on a Switch

The owner's word for 1.0 came with a second session on switch-test16. Logs in `out\logs_kept\test16b` (`spiderman.log`).

- About 35 minutes, L5A5 to the start of L7A1. No error, crash file, overflowed render or late movie picture; 18 autosaves, each under 0.3 ms.
- 60 FPS on, 1280x720 in game, seconds of play at 59 or 60: CPU 1020 / GPU 614 MHz 242 of 245; 1224/614 97 of 102; 1224/768 258 of 264;
  1581/768 586 of 622. **GPU at 307 is not enough for it**: 1785/307 44 of 74, 1020/307 0 of 9 (speed 0.73x). So the texts now ask for GPU 614.
- Odd: two gaps of 355 and 379 ms, one after the other, in an L6A3 scripted scene (lines 4156, 4171; game thread 10 to 17% busy, present 11 and 6%). Cause not known.
  Level starts have single gaps of 174 to 283 ms.
- Not in any log: play past the start of L7A1.
- **1.0.0**: `build_switch.ps1 -Release -ProfileDir out\pgo\test15`, 16 steps, 1 min; the same 6 functions without counts as test16. `spiderman.nro` 106,963,033 bytes,
  sha256 7a4ee440...; toml unchanged (68bca1dd...). Checked: `vkCreateInstance`, no "no renderer", no profiler or recording text, NACP version 1.0.0,
  the owner's box art as the icon (their choice, 2026-12-28). NRO, toml and ELF in `out\builds\v1.0.0`.
- `out\release\SpidermanDC-nx-1.0.0-switch.zip`, 39,073,364 bytes, sha256 0136d3d1..., five files, with `release_notes_1.0.0.md`.
- Fixed in the texts: vibration starts on; they said every option starts off.
- **Clean-install test on the Switch: passed, by the owner's report (2026-12-28).** No logs of it were copied, so there is no log line behind this.
- History checked before going public: no game data, largest blob 315 KB, no personal details, only the noreply author.

## 2026-12-27 (23:15 logs): test16 takes about half the CPU time, 60 FPS holds at the stock CPU clock

Logs in `out\logs_kept\test16`. test16 (`spiderman.log`) against test14 (`out\logs_kept\test15\spiderman.prev.log`), both in
L3A3 with the CPU at 1020 MHz, 60 FPS off, full readings only. Game thread work per pass of the game (33.4 ms is the limit), grouped by the
meshes drawn per picture:

| Meshes a picture | test14 | test16 | Readings |
|---|---|---|---|
| 50 to 130 | 15.1 ms | 7.3 ms | 9, 3 |
| 130 to 200 | 18.1 | 8.5 | 5, 2 |
| 200 to 240 | 21.6 | 9.8 | 7, 8 |
| 240 to 300 | 23.6 | 11.7 | 5, 2 |
| over 300 | 29.3 | 12.7 | 1, 1 |

- So the profile-guided build about halves the game thread's work. Not the same route, one session each, and the GPU was at 614 MHz here (307 in test14);
  the table is CPU work only. Every one of the 16 readings ran at 1.00x.
- **60 FPS at CPU 1020**: 427 seconds of play in L3A3 and L5A3 to L5A5, 369 of them at 59 or 60; 24 at 20 (scripted scenes). GPU 614 MHz and
  1280x720 in game. **Not measured: 60 FPS with the GPU at 307**, where a picture that takes 7 ms at 614 could take about twice that (a guess).
- Levels played: L3A3, L5A1 to L5A5. No errors in the log, no crash file. No end-of-run report was written (the report in the folder is
  test15's), as when the game is closed from HOME.
- Button icons: `button icons: B A Y X`, so the option ran; the owner reported no problem with them.
- **Ready for 1.0, not built**: `tools/win/package_release.ps1` and `games/spiderman/release/`. Tried: it refuses test16 (development build, version
  0.1.0), and `-Trial` packs exactly five files. The README is brought up to date.

## 2026-12-27 (22:51): switch-test16 built with the recording, and the Switch button icons

`build_switch.ps1 -ProfileDir out\pgo\test15`: test14's code compiled with the counts of the owner's session, plus patch 0072. **Not run on a
Switch yet; the gain is unknown.** To be compared with test14 at 1020/307 in the same level.

- `spiderman.nro`, 106,983,513 bytes (test14: 96,026,713), sha256 b7addb4a...; toml unchanged (68bca1dd...). NRO, toml and ELF in `out\builds\switch-test16`.
- Checked: `vkCreateInstance` in the ELF, no "no renderer" text, version 0.1.0, no recording code, the new row and its argument. Code 95.2 to 106.1 MB.
- Counts: 6 functions of 24,950 lost theirs, all in `boot_main.cpp` and changed by 0072 (setup, options, the menu); no game function.
- Build: 361 steps in 33 min, 3 jobs, no compiler paused (2.9 GB available after a restart). Largest compiler 1,205 MB.
- The PC build with 0072 finished too; no PC run, by the owner's choice, so **the icons have not been seen in the game**.

## 2026-12-27 (21:43 logs): the recording is in, test14 holds 30 in the chase at stock, button icons written

Logs in `out\logs_kept\test15` (`spiderman.log` test15, `spiderman.prev.log` test14).

- **The recording** (test15, 2,007 s, CPU 1020 then 1581 and 1785): levels L3A3, L1A2, L1A3, L3A5, L4A1 and L5A1, then L1A2 and L1A3 with 60 FPS on.
  `[record] counts: 6478752 bytes from 164 source files, collected in 45 ms, written in 148 ms`. Merged with `tools/pgo_merge.py` into
  `out\pgo\test15`: 164 files, 24,950 functions, 6,891 of them ran, highest counter 2,947,386,935.
- **test14 at stock (1020/307), level L3A3** (AUTOSAVE names it), 60 FPS off: 30 readings of play, heaviest 29.3 ms of game thread work a pass
  (33.4 is the limit), 140 of 149 seconds at 29 or 30. The 9 others: six follow a load (gaps of 350 ms), 20, 24 and 27 alone. Two readings under 0.97x (0.84, 0.96).
- **AUTO-LOAD works**: `autoload: slot 1 (m), level l4a1_t`, then at the next launch `slot 8 (AUTOSAVE), level l3a3_t, checkpoint Re_Start_Death`; the owner confirms.
- **The build that uses the counts**: `build_switch.ps1 -ProfileDir out\pgo\test15` (docs/pgo.md). Tried on one game unit: counts read, 119,615 to
  145,996 bytes. Not built whole; the gain is unknown.
- **SWITCH BUTTON ICONS** (0072, off by default; the owner's request). The Dreamcast's A is on the Switch's B by place, so the game's pictures name the
  wrong button. The game keeps four: A and B in `BITS.PSX`, X and Y in `SHELL.PSX`, 32x32, put in video memory as ARGB1555. The renderer knows them by a hash of
  the pixels and draws a Switch button with the label of what the player has bound. Unit tests: 33 cases, 533 checks; the hashes come out the same from
  the C++ code; both changed units pass the Switch compiler. **Not seen in the game yet**, on the PC or the Switch. Words in the game's text ("Press Trigger R") are not changed.

## 2026-12-27 (14:03): switch-test15 built, the recording build for a profile-guided one

`build_switch.ps1 -Record` (new, `docs/pgo.md`): test14's code, counting its branches and writing the counts to
`logs/pgo/counts_NN.gcfn` once a minute and at the end (`switch/src/pgo_record.cpp`). It is played once; the counts then go into a
faster build. Its own speed means nothing. **Not run on a Switch yet**; the gain of the later build is unknown.

- `spiderman_record.nro`, 144,289,881 bytes (test14: 96,026,713), sha256 5b7f5b19...; toml unchanged (68bca1dd...). NRO, toml and ELF in
  `out\builds\switch-test15`. Its build folder `out\build-switch-record` has to stay as it is until the counts are merged.
- Checked: `vkCreateInstance` in the ELF, no "no renderer" text, version 0.1.0, the recording text, the menu rows of test13 and test14;
  `gcov_info` is 0x520 bytes in writable data, 164 entries, as many as the `.gcda` names in the NRO.
- Checked on a small program only: the counts are right after the merge and GCC reads them (`docs/pgo.md`).
- One game unit (the smallest over 100 KB) with and without counting: code 119,615 to 196,611 bytes, 6.0 s to 7.5 s to compile.
- Build: 361 steps in 81 min, 3 jobs, compilers paused often. The start and stop memory limits were lifted for this build on the owner's word
  (1.3 GB available at the start). Largest compiler 1,458 MB.

## 2026-12-27 (12:13 logs): switch-test13 on the Switch; NATIVE DRAWING saves about 4 ms a frame at stock

`spiderman.log` is test13; `spiderman.prev.log` and `spiderman_report.txt` are still test12's (no quad writer line in the first, the
same 104,772 calls in the second), so test13 has no count of untranslated calls. Clocks 1020/307/1331 for all play (the GPU was raised in a
menu for one reading and put back). 60 FPS off, 480p to line 1361, then 720p. AUTOSAVE was off, so **the log does not name
the levels**; the scenes are as heavy as test12's chase (render thread up to 16.7 ms a picture, 18.2 there).

Five-second readings of play with 125 or more passes: 40 with NATIVE DRAWING on, 26 off (off at line 603, on at 875, off at 1048, on at 1343).

| | On | Off |
|---|---|---|
| Speed under 0.97x | 0 of 40 | 0 of 26 |
| Heaviest reading, game thread work a pass (33.4 ms is the limit) | 26.0 ms | 33.1 ms (28.9 a second, 0.97x) |

- **The gain**: 24 off readings each against the nearest on reading (same calls a picture, same render thread time): drawing 4.1 ms less,
  all game thread work 4.3 ms less. A fit over all 66: drawing -4.2 (+-0.5), work -4.5 (+-0.4). The estimate was 37 to 40 ms down to 27 to 32.
- **0070** (no repeated presents): present 1.4 (+-0.2) ms a pass less than test12's L3A readings at the same render thread time. The game's
  own work is the same with the writer off (-0.1 +-0.4), so the 71 seeds show no gain there,
  though the interpreter went from 6.0% of the game thread's awake samples to under 1%. test12 to test13 on, both: about 6 ms.
- **Profile** (pc_fast, awake samples, writer on and off mixed): the mesh transform 0x0C1713E0 21.4%, store queue and TA intake 10.8%, system
  calls 8.9%, 0x0C177DC0 7.8%, 0x0C18CB20 translated 7.2% (the off stretches) and native 1.0%, 0x0C16CDC2 and 0x0C1931F0 3.0% each,
  unwinding 1.2%. Translated game code is 65.9% in all.
- **What is left**: with it on, 7 of 198 seconds under 29 pictures: two have a 443 ms gap, three follow a load, two are
  at 720p (28 and 27 pictures, the game thread waiting for the render 4 and 11%).

Method: `t13.py`, `sec13.py`, `pf13.py` (scratch). Levels differ between readings, so this is matched by load, not the same scene twice.

## 2026-12-27: AUTO-LOAD LAST SAVE (0071), switch-test14

The owner asked for it: the save used last in place when the game starts, stopping at the main menu, off by default. switch-test14
is switch-test13 plus this row, so the helicopter chase A/B (NATIVE DRAWING) is still to do, on this build. The recording
build for PGO moves to switch-test15: recording slows the game and would spoil that A/B.

- **Where**: at the start 0x0C06AB20 copies a blank progress and calls 0x0C0C5360, which takes the settings from it. The load
  screen copies a slot, the scores, and calls the same function. The save goes in just before the first call; no guest code
  runs that would not run anyway. The scores in memory are blank then, so the load screen's merge has nothing to add.
- **Which save**: `<card>.last` beside the card holds the slot and its checksum, written when a save changes a slot (the autosave
  too, on the card's writer thread) and when the player loads one. No note: the only save there is; with several, none.
- **Fault found by the comparison**: the checkpoint was lost, so CONTINUE would have begun the level again (al_a8 against al_h8:
  "Re_Start_Death" without its first letter). The game clears it before each entry to its menus, and the demo writes its
  own. The progress goes in again at the first entry and after a demo.
- **By hand against auto-load**, 219 words (progress, settings, scores, controls) at the main menu: one differs in each pair, a
  running counter. b_hand and b_auto (slot 2: other level, checkpoint, difficulty, costume, volumes, scores), al_h8 and b_a8 (slot 8).
- al_cont: the menu opens on CONTINUE with the saved costume and it starts the level. b_demo: checkpoint back after the
  demo. b_both: an autosave in play moves the note to slot 8, b_next loads it. al_two: two saves, no note, "left to the player".
- 0 unmapped accesses and 0 error lines in every run. Unit tests: card 12 cases, 109,420 checks; menu 21 cases, 236.
- Seen on the way, not from this change: the attract demo shows its characters on black, with no level behind them (b_demo).
  boot4, the first run with a picture (2026-12-21), shows the same. Not looked into: a frame capture and a look at the original first.
- **switch-test14**: NRO 96,026,713 bytes, SHA-256 45847bec2a156350cfd08f3716fc9844f38d5885ebdf3542c3211855a66d9441,
  vkCreateInstance in it, no "no renderer" text, version 0.1.0, the row and its argument in it. Copy with the ELF in
  `out\builds\switch-test14`. Not run on a Switch yet.
- Memory: 1.0 GB available after the owner closed Firefox and Discord; they lifted the limits for this build.

## 2026-12-22 (17:20): switch-test13 on the PC: the writer had left out most of its work

- **Unit tests**: runtime 16 cases, 18,481 checks; menu 20 cases, 231. All pass.
- **t13_check** (`check=1`): about 48,000 calls compared with the translation, 0 wrong. But a third of all calls went to the
  translation, so the reasons are now logged. **t13_why**: "19544 left: interrupt" of 60,536. They were the big meshes.
- **Fix, in 0069 (`loop=0x0C18CC82`)**: an interrupt due inside a call is taken where the guest takes it, between two quads
  with the guest's registers, and the native code goes on after it. Vertices sent natively in the last reading of the same
  replay: 1.2 million before, 6.6 million after (t13_nd1); about 1% of calls are left ("machine state": due at the entry).
- **t13_nd1 against t13_nd0** (NATIVE DRAWING on and off, one replay, 200 s): the same last cycle (40002254255) and pc, the same
  watched words at all 11,990 refreshes, 12 of 13 screenshots byte for byte. The other is in the opening movie, where the
  writer has no calls; three more runs with it off (t13_mv1 to 3) gave the picture of the runs with it on.
- **Drawing on this PC**: 2.26 to 1.94 ms a pass in the level, one run each: a hint, not a measurement. The Switch decides.
- **0070, t13_real** (real speed): 1.00x, 29.9 renders/s, 150 refreshes in 5 s with nothing new to show: half of them.
- **t13_w60** (60 FPS, 16:9): no errors. **Seeds**: 0 untranslated targets in every run; the PC only reaches the first level.
- **The memory guard stood still for good**: with one compiler paused and the running one finished, nothing resumed the paused
  one under 1.5 GB. Now one is resumed when none runs. `DREAM_START_MIN_MB` and `DREAM_STOP_BELOW_MB` lift the limits for one
  session: the owner lifted them for this build (1.3 GB available; Windows' own pools held 3.7 GB).

- **switch-test13 built** (17:44, 23 min with one compiler): NRO 96,010,329 bytes, sha256 e16c3234...f264, `vkCreateInstance`
  and the new rows' text in it, version 0.1.0, no build errors; ELF and toml kept in `out/builds/switch-test13`. Waiting for
  the owner's test: the helicopter chase at stock with NATIVE DRAWING on and off.

## 2026-12-22 (evening): switch-test13 written, nothing compiled or run yet

The owner approved the plan; the PC is not free, so this is code only.

- **Seeds**: 71 of switch-test12's 93 untranslated targets, in `spiderman.toml`. The other 22 follow a `jsr`, so they are
  return addresses inside functions, not functions.
- **0069, `--quad-writer`**: 0x0C18CB20 native. Correction to the entry below: it sends four vertices a quad (indices 0, 1, 2
  and 5 of six), each the 32-byte table entry with its first word replaced. It costs 64 + 94 cycles a quad and looks for
  interrupts between quads; a call with one due inside goes to the translation. NATIVE DRAWING row, on. The 60 FPS row reads
  "60 FPS: USE WITH BOOSTED CLOCKS": text only, it sets no clocks.
- **0070, `--skip-repeats`**: no present when the picture is on screen already.

A second reader checked both against the translation and the launcher: no wrong behaviour found, by reading only.

To do when the PC is free: build, unit tests, a run with `check=1` on the writer (every call against the translation), a run
of the first level for new untranslated calls, then the Switch build. The savings are estimates until the owner's A/B.

## 2026-12-22 (15:09 logs): switch-test12 on the Switch; 60 needs boosted clocks, and the helicopter chase is slow at 30

The owner: 60 "looks GREAT" but needed CPU and GPU clocks; the helicopter chase (L3A1 to L3A5) is slow at 30 at stock. The
decision: 60 may carry a "use with boosted clocks" note, but busy levels must hold 30 at stock. No build until they approve the plan.

**30 at stock** (`spiderman.log`, 1020/307/1331, five-second readings with 100 or more passes): L3A3 4 of 13 under 0.97x, lowest
0.84x (25.2 a second); L3A4 3 of 14, lowest 0.90x; L3A5 3 of 16, lowest 0.92x. In the CPU-bound ones the game thread is 81 to 95% busy, drawing
20 to 29 ms a pass and logic about 8. The GPU at 1.5x (11 to 15 ms) and the render thread (12 to 18 ms) have room. Two of the L3A5 dips
(log lines 2809 and 2948) are different: the game thread is half idle and "present" is 14 and 23%.

**60**: L3A2 at 1581/768 held 59 or more in 41 of 50 readings. L3A3 did in 0 of 14 at 1581 and 3 of 21 at 1785. A drawing takes 11 to 13 ms
there (median), up to 21.

**Where the drawing goes** (stacks_slow under the drawing, 3,869 samples; all clocks and some loading are in it, and the profile keeps
only the 2,500 most common stacks):

| Share | What |
|---|---|
| 29% | 0x0C1713E0, the mesh transform: stack reloads 35% of its samples, RAM loads 26%, integer work 27%, float under 1% |
| 26% | 0x0C18CB20, which copies finished vertices into the store queues |
| 14% | the store queue behind it: sq_flush, resolve, Ta::feed (part of the last comes from channel 2 DMA) |
| 8% | the interpreter: 104,772 untranslated calls. 0x0C0BB0A0 29,354 times; 0x0C089D40, 0x0C089AE0, 0x0C0E6A9C, 0x0C089E80 next |
| 5% | 0x0C16CD8C |
| 5% | 0x0C1931F0 |
| 2% | HalfStep::read freeing memory |

Outside the drawing, presenting is about 6% of the game thread at stock: each refresh queues a picture, also when it is the one
already on screen. Its fence wait is on the game thread too (svcWaitSynchronization under Window::begin_frame).

In the generated code the RAM base and mask are reloaded from the stack at most accesses, the RAM path sits out of line, and T is
stored to the context at each compare. PGO, a constant mask and T liveness each aim at that.

**Autosave** wrote on the Switch at every new part and checkpoint, 0.12 to 0.23 ms on the game thread, and on the two-minute timer (560 s
to 680 s, same checkpoint). Loading one back is not in the log. The log ends with a report: the window was closed.

**Chansey's base (ideas only)**: PGO plus LTO took Beautiful Katamari's main thread from 9.81 to 5.18 ms (bolt-switch.md) and gave 9.2% fps
in Sonic Transformed; hand natives only past a gate the two vertex functions pass; a swap interval that holds a picture for two
refreshes; a fourth core through a forwarder (not our limit: core 1 is).

**Proposed, waiting for the owner**: seeds, no repeated presents, a native vertex writer; then PGO; then the mesh transform.

## 2026-12-22 (12:05 logs): switch-test11 on the Switch; the 60 fps pilot goes on with drawing twice (0067)

**switch-test11** (`spiderman.log`; the owner: "the new options I tried all seemed to work"). Clocks stock in every
reading (1020, 307, 1331 MHz). 33 readings of play: 30 renders a second at 1.00x, two readings between 0.94x and 0.96x. Game thread, median
16.3 ms a pass, 18.9 at the 90th percentile; GPU at 1.5x 11.9 and 15.6 ms a render. ALL COSTUMES and ALL
GALLERIES were switched on. AUTOSAVE was off, so it is not tested on the Switch. The log ends in play with no
report: whether the game was closed there or stopped by itself cannot be told from it.

switch-test10 (`spiderman.prev.log`, 33 minutes): 172 readings of play, game thread median 21.5 ms, 25.4 at the 90th
percentile. The two sessions were in different places, so the difference is not a measured gain of the clock jump.

**A better way to 60.** The level loop calls the logic (0x0C062060) and the drawing (0x0C062220) one after the
other, and the camera moves at the start of the drawing. So the logic can stay at 30 and the drawing run twice: once
half way between the last two places, once in place (`half_step.h`, patch 0067, `--half-step`). Positions, angles, the
camera and the poses of jointed models are halved; the logic never sees a half way value. Nothing in the
game can run fast, because its logic does not run more often. Input is still read 30 times a second.
Unit tests: 7 cases, 296 checks. The first version gave up the first pass's wait for nothing; the test found it.

**What the PC runs show** (dream-recomp at 51ca276, patches to 0068):

- Same speed: with the same input, player position and frame count agree at 30 and 60 at nearly every sample, running,
  jumping and in the scene after (h_base3 and h_six3; wall30 and wall60 in 16:9 with the stick camera). In one earlier
  pair (w_base, h_sixty) a jump sampled half way through a pass differed by one refresh's movement.
- New pictures: over 24 refreshes of running, each one differs from the last (mean 4.0 to 4.5 of 255). The in-place
  pictures equal the 30 run's (0.002 to 0.004); at 30 every other refresh repeats.
- First version: "0 poses half way". Objects with flag 4 hold a ready-made pose at +384, which the drawing reads
  without calling 0x0C064360. Now both ways are halved (h_six3: 1 pose each).
- 0x8C002000 to 0x8C007FFF, used for the poses, was never written in a run of 170 s (h_free).
- Cost here, play in newgame_walk: logic 0.5 ms a pass, drawing 2.0 ms a picture, 2.25 with 60 on (t_base, t_six).
  So drawing is about 80% of a pass. **If** the Switch splits the same way, test11's median pass of 16.3 ms becomes about
  31 of the 33.3 ms there are at stock, and the 90th percentile 36: at the edge. About 26 and 30 at 1224 MHz. An
  estimate: the log's new "level loop" line will measure it.
- When the host is behind (wall60, saving 250 pictures) it went back to 30, as meant.

**A crash found on the way, at 30 too** (pause60, pause30: "unimplemented instruction 0xffff at 0x8c001010"). When a
thread switch leaves a `scope_function` function to the interpreter, that ran our return address as guest code. The drawing
is scoped now, which showed it; switch-test11 has the same hole in the autosave's and cheats' functions, though no log shows
it happening. Fixed in 0068, with a test that fails with the same message without the fix. Both inputs now run to the end.

**switch-test12** built in 2 minutes (24 steps): 92,069,977 bytes, SHA-256
426bab7d2469d977928e4518229706d2cdc4aefe251028c2543f7307e7d33755, `vkCreateInstance` present, version 0.1.0, renderer ON, the
toml the same as test11's. ELF in `out/builds/switch-test12`. For the test: AUTOSAVE on, then 60 FPS (TRIAL) off
and on in the same places, at stock and at 1224 MHz.

**Not done**: webs, particles, effects and the HUD move at 30; fog fades that count drawings may run twice as fast; scripted
scenes stay as they were. No combat, web swinging or later level has been seen at 60.

## 2026-12-22 (night): autosave, cheats and vibration run on the PC; 60 fps measured; switch-test11

The owner freed the PC. The first run stuck at the first loading screen, and looking at the pictures found that the
unlocks did nothing. Patches 0064 (corrected), 0065 and 0066.

**The cause behind three faults.** When an interrupt switches threads inside a guest function, the host frames are
dropped and the guest function finishes from its resume entry. Native code wrapped round such a function
loses everything after the call.

| Fault | Seen in | Fix |
|---|---|---|
| Stuck at the loading screen: the native refresh wait began again at each interrupt | auto11a | the target stays in R1/R2, the guest function's own scratch registers (0064); auto11b plays |
| Unlocks hidden as soon as the menus waited: Storyboards locked, "????" in the character viewer | gal12 | `scope_function` (0065): the guest function gets a return address of ours. gal13 shows all |
| The first autosave dropped its log line and one call of the tick function | auto11b | the guest's check and save run as steps, then the tick function starts again: auto14 "made the save file on the card (save 0)" |

The 16:9 HUD hooks (0061) had the same weakness, never seen to go wrong, and use `scope_function` now (c3wide: "17
strips moved to the edges").

**Checked on the PC** (screens or card file, not only log lines):

- Autosave: made at 122 s, in the level's loading (auto14); loaded from VMU OPTIONS, "LOAD SUCCESSFUL", CONTINUE starts the
  level (load13); off, no file (off11); a player's save in slot 8, "left alone" and the card the same byte for byte (man12).
- Unlocks on: the card differs from one made without them in one byte of the file's time (auto13), and the progress in the
  level holds the real values.
- Cheats: INVULNERABLE, UNLIMITED WEBBING, PULSATING HEAD words set in play (cheat11), STICK and TOON SPIDEY seen (c2, c3wide).
- Vibration: the game sends effects ("vibration pack: 3 effects"). Not felt on a controller.
- **Not seen**: a second autosave after two minutes. time14 stood still for two minutes with nothing new to save, and
  rightly wrote nothing. J JAMES JEWETT, WHAT IF and LEVEL SELECT were on without errors, their effect not looked for.

**60 fps** (`docs/framerate-study.md`): the loop does run at 60, but the player moves by the pass, not by time: 20.0
units a refresh against 10.0 (w_sixty, w_base). Scripted scenes run at 20 and break at 60 (p_sixty: off the first roof,
GAME OVER). The row is left out of the game's arguments; the clock jump over the spin stays, for everyone.

`--watch FILE=W,...` (0066) writes guest words once a refresh, which is what showed it.

switch-test11: patches 0062 to 0066 on top of switch-test10. NRO 92,053,593 bytes, SHA-256
b8ba8f5b6c0abaa4234e66510bd000a4d471aa325acf21a2a03dcb488127c459, renderer in (`vkCreateInstance`), `--refresh-wait` without the
60 fps address, ELF kept in `out/builds/switch-test11`. Built in 3 min. Not run on the Switch yet.

The owner: keep piloting true 60 for the build after this one; if it is too much work, LSFG.

## 2026-12-22 (evening): autosave, cheats and vibration written (0062, 0063); 60 fps and LSFG studied

The owner: cheats and vibration in the next build, 60 fps before other GPU spending, no gyro, no movie
skip; the PC is busy with other projects, so no builds or runs for now. **Nothing here has been built into the game or
run**, on the PC or the Switch.

- **Autosave (0062)**: AUTOSAVE row, off by default. Slot 8, at each new level and checkpoint and otherwise every two
  minutes if the progress changed. A save of the player's own in slot 8 is left alone. The card file is
  written on another thread. Unit tests compiled alone and run: card 17 cases, 211 checks; menu 11 cases.
- **Cheats (0063)**: CHEATS AND UNLOCKS row, a page of the game's own cheats as switches, all off. The unlocks show
  only in the menus and are hidden from saves, loads, movies and level results, so a save never holds them. The
  switches are remembered in the options file.
- **Vibration (0063)**: a vibration pack in the controller's second slot (behaviour from Flycast, GPL-2.0), played on the
  pad's motors. VIBRATION row, on by default.
- 0063's unit tests, compiled alone and run: vibration and cheats 4 cases, 42 checks; menu and wide frame 18 cases, 224
  checks. The launcher and both window layers (PC with the PC build's flags, Switch with devkitA64) pass a syntax
  check. No game code was compiled and nothing was linked.
- **60 fps and LSFG**: `docs/framerate-study.md`. The level loop waits for two refreshes a pass; about 215 functions
  use elapsed time, 33 count frames. A spin in the first wait is 12.0% of switch-test7's full-speed samples.

- **60 fps trial (0064)**, added at the owner's yes: a 60 FPS (TRIAL) row, off by default, drops the level loop's own
  wait; the wait's spin itself is now a clock jump, always. **Not compiled at all**, tests included: the owner asked to
  hold off the PC. Frame-counted code is not corrected yet; the trial is to show how much of it matters.

Next, when the PC is free: 0064's tests, the PC build, the same recorded input at 30 and 60, then runs for autosave (save, quit, load; a manual save in slot
8 kept), each cheat, unlocks against the card file, and vibration; then switch-test11.

## 2026-12-22 (later still): the HUD at the edges in 16:9 (patch 0061), switch-test10

The owner, asked where the HUD belongs in 16:9: "move out to the screen edges".

**What it does.** In 16:9 the gauges and the cartridge counter sit at the left edge, the compass and the boss
bars at the right, 106 of the game's 640 units further out than in 4:3, at the same size. The timer and
messages ("FOLLOW THE SPIDEY COMPASS") stay in the middle.

**How.** 0x0C0BD400 draws the whole HUD: gauges, counter, compass (0x0C0BA500), timer (0x0C0B8140), boss bars
(0x0C0BB0A0). Every strip goes through 0x0C18ADC0 (rectangle) or 0x0C18AF60 (four corners); while the HUD
function runs in 16:9, wrappers on those two move the x arguments to the side the strip is on.

**First try, wrong (hud1: 0 strips moved).** It moved what the HUD call had added to the game's lists, afterwards.
huddbg's trace: the opaque list goes straight to the Tile Accelerator (0x10000000), and the HUD is drawn
first in a frame, so the lists start over inside the call.

**Evidence.**
- hud2 (16:9, 1x): 17 strips moved; against wide5 in play (screenshots 100 to 168), 51 the same, 18 differ, and
  only inside the HUD's old and new places.
- Off (4:3): hudoff2 equals narrow2, an older build, in every screenshot in play up to narrow2's last (161). The
  51 that differ are all in the movies and menus before play, where one build's own runs differ too.
- Tests: menu and wide frame 16 of 16 (206 checks).

**Not tested:** the timer and the boss bars on screen (their positions are read from the code: the timer's box is x
277 to 375, the boss bars start at 360). The pause menu darkens only the middle 4:3 area, so its edge now
crosses the gauges and the compass.

switch-test10: patch 0061 on top of switch-test9's changes. NRO 91,992,153 bytes, SHA-256
3bb1f72cbe1bc4c3f6435d2afd2f9f5e6a6e19733bbf66110f88a6c37da5d95e, renderer in (`vkCreateInstance`), `--hud` in,
version 0.1.0, ELF kept in `out/builds/switch-test10`. The toml is unchanged since switch-test8. Built in 11 min
(the memory guard paused compilers several times). Not run on the Switch yet.

## 2026-12-22 (later): 16:9 option (patch 0059) and a faster port menu (patch 0060), switch-test9

The owner on switch-test8's right-stick camera: "Initial test felt great, start on widescreen". Then:
"When you get to the next switch build, can you make the port menu faster, too?"

### 16:9 (0059)

**What it does.** The port menu's SCREEN row goes 4:3, 16:9, STRETCH; 4:3 stays the default. In 16:9 the
3D fills the sides (854x480 at 1x, 1280x720 at 1.5x, 1708x960 at 2x). The HUD, menus and movies
keep their size and place in the middle. The cutscenes' black bars reach the sides.

**How.** The renderer draws a wider region round the game's 640x480; the game's projection is untouched. The
game drops objects outside its 4:3 view in 0x0C1756C0, against side planes at 0x8C25B45A (3553:2060, the
4:3 edge exactly). While 16:9 is on a wrapper turns the two planes out to 16:9 for that call. Direct
calls went past the override table, so the translator has a new option, `--call-by-table ADDR`.

**Evidence.**
- Objects vanishing at the sides, not explained by motion, over the same scripted route: 226 before the
  plane change, 24 after (cullC). Those left are mostly camera cuts, or slivers 8 to 9 pixels wide.
- Option off: narrow1 equals stickcam_off in 183 of 183 screenshots. narrow2 differs from it in 51, but in the
  same places as the older build's own second run (stickcam_off2, 46), and from that one in 5: runs fall into
  a few timings, and the new build falls into the same ones. narrow3, on the final code with both patches:
  182 of 183 (010, in the boot movies, differs).
- widepause: the bars stopped at the 4:3 edges. Logged: each bar is drawn with all of a small white texture,
  which the one-texel test missed. A texture of 32x32 or less over the whole width now counts as plain.
  wide3: the bars reach the sides, but so did the pause menu's band; strips must now touch the top or
  bottom. wide4 (2x): both right.
- wsdbg4: 4:3 to 16:9 and back twice from the menu, in one run, at 1.5x.
- Tests: menu and wide frame 15 of 15 (200 checks); translator 17 (136 checks); emit 71,510 checks;
  differential 60 of 60 the same, with the new `calltable` variant.

**Not tested:** the Switch's GPU cost of a picture a third larger, game over in 16:9, later levels, bosses.
The pause menu darkens only the middle, as the game draws it.

### Port menu (0060)

**Cause, two parts.** Every pass of the paused loop drew the whole menu again, changed or not, by blending in the
presenter's staging buffer, which is made for the CPU to write and is slow to read on the Switch (the
last part is from the code, not measured there). And buttons are read once per pass, so a
quick tap inside one slow pass was never seen (wideswitch2: 5 of 7 presses, with a screenshot saved per pass).

**Fix.** `MenuCanvas`: composed in ordinary memory and copied once; the backdrop and panel are kept, so a
press redraws only the rows; a pass with no change draws nothing. The look is the same bit for bit (test:
120 random steps at four sizes against the old drawing).

| PC, ordinary memory | 1x | 1.5x | 2x (4:3) |
|---|---|---|---|
| Every pass, before | 3.1 ms | 6.8 ms | 12.0 ms |
| Opening, now | 1.7 ms | 3.9 ms | 6.8 ms |
| A press, now | 0.3 ms | 0.8 ms | 1.3 ms |
| No change, now | 0.003 ms | 0.003 ms | 0.003 ms |

wsdbg4: 30 of 30 quick taps (45 ms) seen. The log has a line per closing: `port menu: 108 passes, 9 drawn,
2.6 ms each, worst 12.0 ms (960x720)`. The gain on the Switch is not measured yet; that line will show it.

**The PC's vsync stall again.** Runs without `--present-mode immediate` stalled in the driver's
vkAcquireNextImageKHR or the fence before it (wideswitch4, wsdbg3; stack read from the running game). fifo59, without
the menu change, stalled too (1.8 fps shown), as dbg1 to dbg4 did on 2026-12-21. PC runs need
`--present-mode immediate`.

switch-test9: patches 0059 and 0060. NRO 91,979,865 bytes, SHA-256
c37ee1c60a40bd0dd2bf1f37b56a158d02ad45874e598747947559a41b564750, renderer in (`vkCreateInstance`), both
changes in, all five calls to the culling function through the table, version 0.1.0, ELF kept in
`out/builds/switch-test9`. The toml is unchanged since switch-test8. Built in 2 min. Not run on the Switch yet.
## 2026-12-22: right-stick camera (patch 0058), PC only so far

The owner: camera control options first, then widescreen, 2x at stock later. switch-test8: the owner,
"Initial test felt great" (no logs read yet).

**What it does.** The port menu has a CAMERA section: RIGHT STICK CAMERA (off by default), and once it
is on CAMERA SPEED (1 to 10; 5 is 180 degrees a second), INVERT LEFT/RIGHT and INVERT UP/DOWN. The
view stays where the player puts it while Spider-Man stands. Once he moves on with the stick let go,
the game's camera takes over after half a second from the direction the view had.

**How.** The game's follow camera, 0x0C0CA760, runs once with its own values, then again with the
player's heading and pitch, so the game's easing and wall checks (0x0C0C8800, after it) act on the
player's view. Found in the disassembly: heading at camera + 0x236, pitch at 0x8C20F948, focus at
+ 0x104, ticks at + 0x80, mode at + 0x2A0 (3 in play). Movement reads + 0x23A, the heading of the view
on screen, so up on the d-pad follows the turned view.

**Runs** (scripted right stick, inputs `camera_*.txt` in `out\inputs`; `DREAM_TRACE_CAMERA=1` logs the view):

- stickcam1, 2: turns, holds, stops at the pitch limits. Stick right turns right, up looks up.
  Pitch below about -250 put the ground between camera and player (an empty dark view), so the lowest is -100.
- stickcam3: a bug. The view eased back to the game's camera, which was still swinging round, and that
  bent the run off the roof. Now the game's heading is set to the player's view instead.
  stickcam4: heading 2116 held through the run and two jumps.
- stickcam5: a wall behind the view, the camera moves in over the shoulder. stickcam6: jumps to a wall,
  climbs over the top. stickcam7: all four stick directions while clinging to the wall.
- stickcam8: the view survives the game's pause.
- Off or untouched changes nothing: stickcam_off2 (off) and stickcam7 (on, stick at rest until 161 s)
  have the same screenshots from 025 to 160. Before that, 006 to 024 (boot movies) differ. An earlier
  off run (stickcam_off) differed from both in 31 movie and scene shots, so runs vary a little there.
- Tests: `test_stick_camera.cpp` 7 of 7, the menu's 8 of 8 (one new).

**Not tested:** a real pad's right stick (PC or Switch), boss and lock-on cameras (modes 15 to 17, which end in the
same function), ceilings, web aiming, cutscene changes with the view turned. Fixed cameras (other modes)
keep the game's view.

switch-test8: patch 0058 (10 steps, 1 min). NRO 91,951,193 bytes, SHA-256
b54e46c76a0eee1d98bf6d11eb2019a70de04e95c0cd7b80c72de1b6a46b6681, renderer in (`vkCreateInstance`),
the camera's argument and menu rows in, version 0.1.0, ELF kept in `out/builds/switch-test8`. The toml
is unchanged since switch-test7. Not run on the Switch yet.

## 2026-12-22: switch-test7 read, RENDER AHEAD stays on

Owner's log, one launch with the row changed by hand: clocks CPU 1020, GPU 307, memory 1331 MHz in all
72 lines. 1.5x, then a short stretch at 2x. The owner: "it feels to me like RENDER AHEAD being on
performs better". `spiderman.prev.log` has no `--render-overlap` (an older build), so it was not used.

Seconds at 1.5x that hold a spider-sense peak (700,000 fragments or more in one frame), by the
renders per second in `each second`:

| | Peaks | Renders/s | Heavy renders over 33 ms |
|---|---|---|---|
| ON | 724k to 1,350k | 29 to 30 | 0 in play (1 of 1,617, at boot) |
| OFF | 756k to 1,136k | 26 to 30 | 101 of 232 |

- In the four OFF stretches with the most trouble, heavy renders took 30 to 43 ms on the render thread,
  18 to 28 ms of it waiting for the GPU, and the game thread waited 5 to 14 ms. ON: 5 to 12 ms, with
  0.3 to 0.4 ms of waiting. One OFF spot (943k to 986k) also held 30.
- Render thread time is not the whole frame with ON (the GPU runs beside it), so renders per second is
  the fair comparison. The spots are not the same frames in both settings, and there are few of them.
- The ON heavy average in `render ahead totals` includes the title screens and 2x, so the
  table uses the stretches, not that line.
- Left out: two OFF seconds of 14 and 15 renders with gaps of 425 and 449 ms, just before the
  menu and a level restart; not a steady rate.
- Speed: 0.98x and 0.99x in two OFF stretches with an effect, 0.99x to 1.00x ON.
- 2x at stock, ON: 30 renders/s except in one effect of 1.87 to 2.03 million fragments: 28, 23 and 21.
  The render thread was 24% busy there and the game thread 54%, with 33% in present, so the GPU is
  the limit. GPU 13 to 18 ms a render on average (1.5x: 7 to 13).

Decision: RENDER AHEAD stays on by default. No code changed.

## 2026-12-21 (late night): RENDER AHEAD menu row (patch 0057 recut), switch-test7

The owner: the spider-sense effect lasts a few seconds, so switch-test6's automatic 10 s turns could
not measure it ("give me a port menu setting to toggle the mode on or off"). switch-test6 was not
tested. `--overlap-ab` is gone; the port menu has RENDER AHEAD, on by default and saved. The log
now has one entry per second, since 5 s averages hide the effect, and `render ahead totals` for on
and off, light and heavy frames (heavy: half a translucent fragment or more per pixel).

- Menu tests: 7 of 7 cases pass, one new for the row. Runs ra_off and ra_on (the setting taken from
  the options file): exit 0, 403 untranslated, 0 error lines, 26 of 27 screenshots identical. The
  other, 010 (the menu's idle pose), has two versions that do not follow the setting: ov1 and
  ra_off share one, ov2_off and ra_on the other.
- Not checked: the row changed by hand in a running game. Run ra_menu sent key presses to the window,
  but the open menu presented at about 2 fps, presses were missed and the menu stayed open until the
  time limit. Probable cause, not measured: the menu blends in the staging buffer, which is not
  cached memory on this PC (`Presenter::upload`, untouched by this patch). Switching between one and
  two renders in flight while the game runs was covered by runs ov1 and ov3.

switch-test7: NRO 91,943,001 bytes, SHA-256
faad8c426f8d746b731832f25124c6d25b8ee405c88ab6de2ce1f290c21e4f42, renderer in, ELF kept in
`out/builds/switch-test7`. Not run on the Switch yet.

## 2026-12-21 (late night): two renders in flight (patch 0057), switch-test6

The owner: "yes, build the overlapping version". Until now the render thread waited for the GPU to
finish a frame before preparing the next one. With `--render-overlap` it waits only for the frame
before that. What it gains on the Switch is a guess until switch-test6's log.

PC checks:
- `rcap` with `RCAP_OVERLAP` (new): two pictures drawn in turn, 1 to 9 frames without waiting, with
  1 and 2 in flight, plus the frame before the last while the next is being recorded. 56 of 56 equal
  at 1920x1440 on each of three captures; 36 of 36 with textures dropped before every frame.
- The test catches breaks: with one shared vertex buffer 20 of 56 runs are wrong. With the barrier
  removed the pictures still match on this GPU, but synchronization validation reports hazards.
  The first version of the test missed the shared buffer; it only looked at the last frame.
- Runs ov1 (`--render-overlap --overlap-ab 5`) and ov2_off (none), 1.5x, validation with
  synchronization checks: the same messages in both, all from the window or from shutdown (window
  depth image across presents, present semaphores, objects destroyed while in use), so older than
  this patch and not fixed here. 22 of 27 screenshots identical; the others are four movie frames
  and the menu's idle pose. 403 untranslated targets as before, 0 unmapped accesses.
- Run ov3 (the shipped arguments, built from the patch set): exit 0, 0 error lines, 403 untranslated.
- No speed measure on the PC: its GPU wait is 0.1 to 1.6 ms a render, so there is little to gain, and
  the a/b stretches held different scenes.

switch-test6: patch 0057 with `--overlap-ab 10` for this test only. Built in 13 steps:
NRO 91,938,905 bytes, SHA-256 c9280fc70c05a229a74bb8644701c181699a896770e8d8fbb573c2c8fd0a0d4b,
renderer in; ELF kept in `out/builds/switch-test6`. Not run on the Switch yet.

## 2026-12-21 (night): switch-test5 read, the new translucency passes kept

switch-test5 (owner's log), clocks CPU 1020, GPU 307, memory 1331 MHz in all 27 lines, 1.5x in
play; `translucency lists: slots taken once per subgroup of 32`, `letterbox: the bottom bar drawn
down to the last line` (no new screenshot of it: the JPGs in the folder are switch-test3's).
The owner: about four spider-sense spots, down to 27 or 28 fps where they were about 22 before.
- Lowest 5 s reading in play 0.97x (switch-test4: 0.91x and 0.92x). The three readings under
  1.00x in play (0.99, 0.97, 0.99) all fell while an old gather was cycling through.
- Heavy windows (350,000 or more fragments a render), gather plus resolve: both old 6.86 ms at
  416,000; old gather 5.72 at 355,000; old resolve 6.05 at 357,000; both new 5.01 at 467,000. Per
  million fragments about 16 to 17 ms for the first three and 10.7 for both new, about 35% less.
  Only one heavy window ran with both new (peak 788,360, held 1.00x), so this is an indication,
  short of the three rounds the rules ask for. Light windows show no clear difference. The
  run-long totals mix different scenes and are not a fair comparison.
- What is left: the render thread waits for the GPU to finish the last frame before preparing the
  next (`off_->finish()` in `render_loop`), so CPU and GPU take turns. At 0.97x: GPU wait 8.8 ms,
  drawing 10.2, decode 1.0, guard band 1.1 (averages; the worst frames are longer), GPU 12.4 ms.
  Two renders in flight would let them overlap. Not built.

`--oit-ab 10` taken out of `port.cmake`; both new passes stay on. No build made since.

## 2026-12-21 (evening): switch-test4 read, translucency speedups and letterbox fill (patch 0056)

switch-test4 (owner's logs), clocks CPU 1020, GPU 307, memory 1331 MHz in every line:
- Movies: every one at 1.00x, game thread 11 to 12%, 0 skipped late (the first 5 s line 0.90x);
  `movie: server loop 8606 passes ... (4.89 s of guest time not run)` in the Sofdec logo. Decode
  3.8 to 7.2 ms a picture on core 0. The owner: "movies ran at full speed".
- Play at 1x: 1.00x, game thread 42 to 75%, GPU 3.7 to 5.5 ms per render.
- At 1.5x (960x720, the owner's test): mostly 1.00x at GPU 8 to 12.5 ms per render. The two dips
  (0.91x, 0.92x) are GPU-bound: GPU 12 to 15 ms per render (translucency gather 4 to 6 ms),
  per-pixel fragments peaking at 0.87M to 1.1M (0.2M to 0.3M usually), the render thread's GPU
  wait 10 to 12 ms and the game thread waiting on it 16 to 17%. The owner saw them when the
  spider-sense effect triggered.
- A 0.00x stretch before `resolution: 640x480` was the port menu open (game paused), not a hang.

Patch 0056 (render, launcher):
- The gather takes its list slots once per subgroup (`oit_gather_sg.frag`, chosen at start when
  the device offers fragment-stage ballot and shuffle; the log says which) and writes each node as
  one 16-byte store. The resolve blends one or two fragments straight away (most pixels), in the
  general walk's order. Technique as SA-nx documents it (11.5 to 6.4 ms in its heaviest scene);
  written here, a guess for Spider-Man until switch-test5.
- `--oit-ab SECONDS` cycles new and old gather and resolve and logs `translucency a/b totals`
  per variant (renders, fragments, ms per render and per million fragments).
- `--letterbox-fill` (the owner: "cover it in the next build"): a full-width opaque bar ending
  one line above the bottom is drawn to the bottom.

PC runs: oit1 (whole route, `--capture-at 7600`): `translucency lists: slots taken once per
subgroup of 64`, `letterbox: the bottom bar drawn down to the last line`; screenshots equal to
movie5's except movie frames and animation poses caught at another moment (checked by crop) and
row 479; the cutscene capture's display list identical, pixels equal except row 479 (mean 159 to
0). oit2 (`--oit-ab 5`): all four variants drawn and timed; the PC GPU spends about 0.2 ms per
pass either way, so no measure there.

switch-test5: patch 0056 with `--oit-ab 10` for this test only.

## 2026-12-21 (afternoon): switch-test3 read, movie fixes (patch 0055), switch-test4

switch-test3 (owner's logs and screenshots, `out/sd/switch/switchlogs`), clocks CPU 1020, GPU 307,
memory 1331 MHz in every line:
- Every movie played natively (SOFDEC, ATVILOGO, NEVERSOFT, TREYARCH, LEGAL, L1M1), 0 skipped late,
  but at 0.56 to 0.64x: `perf: 33.6 fps shown ... speed 0.56x | game 62% ... present 38% ... sleep 0%`.
  Play after the movies held 1.00x.
- Profile, movie samples (27,273): `Player::convert` 31% (called from the present inside
  `Spg::on_line`, converting and scaling to the whole frame, then about 5 MB uploaded each refresh);
  about half in the middleware's server loop 0x0C03CFC0 -> 0x0C03CF90 -> Sofdec's server 0x8C02ABEC
  (it times itself with 0x8C047206 and divides through 0x0C19D9F8). The loop runs whenever the
  game's threads wait.
- White garbage on the movie's top rows: `Presenter::overlay` wrote the movie and then the FPS
  counter into one staging buffer before either copy ran; the counter's pixels landed on row 0.
- Letterbox line: the frame capture (PC run movie5, capture-000 at presented frame 7600) has the
  game's own bars at y 0 to 60 and 419 to 479, so row 479 shows the scene by the game's own
  numbers (PC screenshots of movie3 show the same). Not a renderer bug; a fix is the owner's call.

Patch 0055: the movie thread converts each picture at its own size; `Presenter::movie` uploads it
only when new (own image, three staging buffers) and blits it onto the frame; `--sofdec-server
0x8C02ABEC:0x0C03CFB0` ends each pass of that loop with a clock jump while a movie plays natively.

PC runs: movie6 (`--sofdec-server none`): every intro movie natively at 1.00x. movie5 (whole
route, `--present-mode immediate`): `movie: SOFDEC.SFD stopped after 5.0 s: 150 pictures decoded
(1.54 ms each), 150 shown, 0 skipped late`, `server loop 218263 passes, 218253 ended with a clock
jump (3.39 s of guest time not run)`; all six movies 0 late; game thread median 8% (movie3: 15%);
403 untranslated calls as before; colours equal to movie3's (mean difference under 0.1 level).
Runs dbg1 to dbg4 and the first movie5 hung at boot: the window's vsync present stalled from about
14:38 (first perf line 22 fps, present 77%), with or without the new code; `--present-mode
immediate` ran normally. A Cap360-nx Switch build was also running then (one compiler 2.2 GB).

switch-test4: NRO 91,906,137 bytes, SHA-256 7947aa07a1230ca4a69092bb5e611419c3388db58ce71c18fc3386cd52347f99;
`vkCreateInstance` (T) in the ELF, no "no renderer", version 0.1.0, `--sofdec-server` and
`Presenter::movie` present. ELF SHA-256 35030bed...; both in `out/builds/switch-test4`.

## 2026-12-21 (late night): native movie player (patch 0054), PC runs movie0 to movie3

- The owner chose a fully native player, the port drawing the picture and mixing the sound.
  Written from scratch (no outside decoder downloaded, nothing from Chansey's base or the FFmpeg
  copies): `runtime/src/movie/mpeg1.cpp` (MPEG-1 video from ISO/IEC 11172-2: code tables as the
  standard prints them, checked prefix-free at test time, float IDCT, half-pel prediction, display
  reordering), `player.cpp` (ADX, the SFD system-stream demuxer, the player thread). Hooked with
  `--sofdec-vtable 0x8C059338` (port.cmake, evidence there): six slots of Sofdec's player table go
  to the native player, the rest stay Sofdec's.
- Decoder alone (`dream_sfd_dump`, scratch build): L2M1 479 pictures, 0 errors, 1.0 ms each on the
  PC, 16.0 s of sound for 479 / 29.97 = 16.0 s of picture; ATVILOGO 420 pictures, 0 errors.
- movie1 (native, 60 s): "movies: native player, Sofdec's table at 0x8C059338 (start
  0x8C02A13C)"; SOFDEC 150 pictures, ATVILOGO 420, NEVERSOFT 441, TREYARCH 173, LEGAL 151, each
  "0 skipped late" and each equal to the file's own count (sfd_dump), so the game ended every movie
  on our status. Speed 1.00x, game thread 18% (movie0, Sofdec: 20%).
- Colour: movie1 against movie0 (`--sofdec-vtable 0`, the game's own decoder) on the legal screen
  was 12 levels brighter with a video-range conversion; a fit gave game = 0.92 x full range. Now
  the PowerVR's own YUV formula (the renderer's `yuv_to_rgba`) shaded by 235/255: movie2 against
  movie0, mean difference 0.08 (Sofdec logo) and 0.6 (legal screen) levels, max 5 and 27.
- Sound: movie2 against movie0, the same loudness second by second (shifted by Sofdec's later
  start) and the same peak (11,469 against 11,448).
- movie3 (new game, `newgame_walk.txt`, 165 s): "movie: L1M1.SFD, played natively", stopped at
  34.0 s when the recorded input skipped it (the file is 185 s): skipping works. 403 untranslated
  calls, as before.
- The decoder thread is named "movie" for the platform (`dream::movie::on_worker_thread`); the
  Switch puts it on core 0 one priority step below the render thread (switch_main.cpp). movie4
  (PC, 30 s) after that change: the same counts, 1.00x.
- **switch-test3** built (`build_switch.ps1`, 7 steps, under a minute): NRO 91,902,041 bytes
  (switch-test2 91,824,217), SHA-256 4056177b...96b6ca, `vkCreateInstance` in the ELF, no "no
  renderer" text, version 0.1.0, `--sofdec-vtable 0x8C059338` in the built-in arguments. ELF and
  NRO kept in `out\builds\switch-test3\`. Waiting for the owner's test.
- Not checked: pause (slot 10) in a movie; any of it on the Switch.

## 2026-12-21 (night): where movie time goes (switch-test2 profile)

- The movie stacks (`stacks_movie`, 10,585 samples, symbolized against switch-test2's ELF; scratch
  scripts prof3/prof4/stk.py): the CRI Sofdec server 0x0C02ABEC (called from 0x0C03CF90, from
  0x0C03CFC0) is in 64% of all movie stacks even though stacks are cut at 10 frames; most of the
  rest are deeper Sofdec frames. Real non-Sofdec time: about 6% pacing sleep in `Spg::on_line`,
  about 2% present, about 1% the YUV converter DMA.
- Inside the server, a dispatcher (0x0C03369A, through function tables at 0x8C0566BC and
  0x8C0567A8) runs three modules: 0x0C02F622 (25%, the demuxer: copies through 0x0C0303B4 and
  memcpy 0x0C19D944), 0x0C02E884 (19%, MPEG-1 video: 0x0C036C34, 0x0C036D98, 0x0C037404), and
  0x0C02C0E8 (19%, reaches the ADX code at 0x0C041xxx).
- Why it is slow: CRI's code is many tiny functions and table calls. Function entry (prologue
  plus `__aarch64_read_tp`) is 9.4% of guest samples in movies against 2.9% in play; the movie
  workload costs about 18 Switch cycles per guest cycle against about 6 in play.
- Consequence: a native picture decode alone would gain about 1.2x (the video module is 19%).
  Movies need the whole Sofdec player native (demux, MPEG-1, ADX), hooked at the game's mwPly
  calls (banners: mwSfd 2.27, MPV 1.31, SFD 1.31, CRI DCT 1.18). Sofdec plus its calls is the
  bulk of the 99% busy game thread; with it native the rest is under 15%.
- The game's mwPly calls, from the functions that use each error string (first map, to be
  checked): mwPlyCreateSofdec in 0x0C029C24, mwPlyStartFname 0x0C02A13C (0x0C02A240 and
  0x0C02A27A are other Start forms), stop and status near 0x0C02A36E and 0x0C02A3DC, the decode
  server 0x0C02AB5C and 0x0C02ABEC, the texture server near 0x0C02ADBA, GetTime and pause near
  0x0C02B278, compose mode 0x0C02B5A2, InitSofdec 0x0C02B66E.

## 2026-12-21 (evening): switch-test2 read

- **Build**: the profile's module range 0xdf2248000..0xdf7a88000 (92.5 MB) matches switch-test2;
  the launcher line carries the idle-skip argument and `logs/` report path, and the logs arrived in
  the new `logs` folder. Clocks stock for every reading ("clock: CPU 1020 MHz, GPU 307 MHz,
  memory 1331 MHz"); 241 profile samples read "CPU 0 MHz" before the first clock line.
- **Play holds 30 at stock.** 13 readings in a row (5 s each, 65 s of play): 29.5 to 30.2
  renders/s, speed 1.00x, the game thread 47 to 73% busy, idle skip taking 49 to 50% of guest
  time ("idle: 4475 waits skipped, 2495 ms of guest time (50%)"). switch-test1 in play: 0.84 to
  0.95x at 95% busy. The GPU 3.7 to 6.5 ms a render (accurate translucency), not a limit.
- Below full speed outside movies, 5 readings, all transitions: 0.85x and 0.58x at start, 0.87x
  and 0.41x (the latter with 5 movie frames), 0.90x with the game thread only 55% busy (a wait,
  not CPU). The profile's slow-and-not-movie samples are 6,892 of 65,129.
- Three readings at 1.00x with 15.7 to 26.6 renders/s and the game thread 33 to 52% busy: the
  game drew fewer pictures by its own choice (not a slowdown); the scene is not known from the log.
- **What the log cannot show**: the readings are 5 s averages. A single late frame inside one
  would barely move "30.0 renders/s". No per-frame timing is logged yet.
- **Movies unchanged**: 0.28 to 0.32x, game thread 98 to 99% busy, idle skip 0% (the decoder
  never waits). pc_movie: 78.7% guest code, top pages 0x0C02C000 to 0x0C037000 (the MPEG-1
  decoder).

## 2026-12-21 (later): switch-test1 read, idle skip, logs folder (switch-test2)

- **switch-test1, the owner's run** (`switchlogs`, stock clocks the whole run: "clock: CPU 1020
  MHz, GPU 307 MHz, memory 1331 MHz"): play 0.84 to 0.95x with the game thread 95% busy, the GPU
  5.4 to 8.4 ms a render with accurate translucency (not the limit); movies 0.28 to 0.37x with
  the game thread 98% busy and about 2 s of sound stretched every 5 s.
- Profile (`spiderman_profile.txt`, symbolized with the switch-test1 ELF): slow play 16.1%
  `fn_0c01bd20`, 14.9% `fn_0c016c60`, 9.6% `call_indirect`, 2.8% `fn_0c019ee0`: the game's
  wait loop (0x0C016C9A..0x0C016CB4 spins while a word is unchanged, calling the dispatcher
  0x0C01BD20 with index 7). Movies: about 60% in game code 0x0C02A000..0x0C038000, the game's
  own MPEG-1 decoder; the wait loop about 5% there.
- **idle1**: the PC run froze and the owner killed it (exit -805306369, one perf line). Cause
  not found; the same run with screenshots on (idle2) ran through. `run_pc.ps1` now stops a run
  itself when no perf line comes for 45 s (90 s before the first) and says so in run.log.
- **idle2** (`--dump 0x8c33c824:0x80` at the end): the dispatcher's table entry 7 is 0x8C019EE0,
  `rts; nop`. 13 other places call the dispatcher, and other indices reach the same empty
  function, so the base's idle skip (one PR check) would have skipped time outside the loop.
- Patch 0053: `--idle-skip F:PR@OFFSET=SAVED_PR` also asks for the word at R15 + OFFSET (the
  dispatcher's saved PR) to be the wait loop's return address; the old form unchanged. Runtime
  tests 92 of 92 (two new). Spider-Man: `0x0C019EE0:0x0C01BD3A@8=0x0C016C9E` in port.cmake.
- **idle3** (ingame2's inputs replayed): "idle skip: the empty function at 0x0C019EE0, 1 wait
  loops"; in the level 30 to 49% of guest time skipped; game thread on the PC 13-17% to 8-10%
  over the last 30 s; untranslated 403 as before; the last screenshot byte-identical to ingame3's.
- **switch-test2** built (27 s, game code unchanged), then again with the owner's icon
  (`assets\spiderman.png` made into `games\spiderman\icon.jpg` by `build_switch.ps1`, both out of
  git; the icon pulled back out of the NRO matched): `spiderman.nro` 91,824,217 bytes, SHA-256
  6b80e07a05c6a8483d3ab95e457671c5891168c3113c9a5482dae0278391fe74; `vkCreateInstance` linked, no
  "no renderer" text, the idle-skip argument and the `logs` path in the binary. ELF and NRO in
  `out\builds\switch-test2`. Waiting for the owner's run at stock clocks.
- Logs folder (the owner's request, for the base): every Switch log (`<id>.log`, `.err.log`,
  their `.prev`, the profile, the report, crash reports) now goes in `<app folder>\logs\`, with
  the app folder as a fallback if `logs` cannot be opened.

## 2026-12-21: picture, in game, accurate translucency, first Switch build

- **boot2** (the 65 seeds, 120 s, no presses): untranslated calls 120,315 to 5,930, game thread
  median 46% to 16%, still all black. Its log: 3,940 renders, 6.2 M TA chunks, 0 textures decoded,
  frames with the background plane only.
- **cap1** (`CT2_CAPTURE_EVERY=30`): each capture's TA stream was 128 bytes, the background quad.
  Registers: TA_ISP_BASE alternating 0x000000 and 0x400000, which looked like a double-buffered
  TA; a fix for that (render the list written at PARAM_BASE) drew nothing new: **boot3**, "0
  renders from a held TA buffer". Taken out again.
- **tatrace1** (`DREAM_TA_TRACE=400`, a development trace added for this): every frame is list
  init, list init, 456 words, **TA_LIST_CONT**, 16 words, TA_LIST_CONT, 32 words, render. The
  game draws in three passes, and the runtime cleared the stream on TA_LIST_CONT, so only the last
  pass (the background quad) reached the renderer. Patch 0052: TA_LIST_CONT keeps the earlier
  passes and only lets the lists open again (`Ta::continue_lists`); a test in `test_pvr.cpp`
  (runtime tests 90 of 90).
- **boot4**: "textures 1727 decoded", "7880 list continues"; screenshots show the Neversoft and
  Treyarch logos, the loading screen, the title ("PRESS START BUTTON") and the attract demo.
  **menu1/menu2**: CRI Sofdec and ADX logos, the Activision, Neversoft and Treyarch movies, the
  legal screen, the title from about 57 s; Start at frame 3800, then A: main menu, New Game,
  difficulty (Normal), the comic intro and the opening cutscene (Science Expo).
- **ingame1/ingame2**: Start at frame 7200 skips the cutscene into the first level (the rooftops);
  forward, left and A at frames 7700 to 9500: Spider-Man runs (screenshot-078, frame 9360), the
  HUD (health, 07 web cartridges), the compass and "FOLLOW THE SPIDEY COMPASS"; idle once the
  input stops (screenshot-080). **In game, under control.** Inputs recorded as
  `out\inputs\newgame_walk.txt` (replayed by ingame3).
- Translucency ran per triangle (the menu default 3); the owner chose accurate. Patch 0052 also adds
  `PORT_TRANSLUCENCY_DEFAULT` (3 unless a port sets it; Spider-Man 0). **ingame3** log:
  "translucency: accurate (32 layers)".
- Seed round 2: ingame2's 22 seeds (62,491 untranslated calls; its two low-RAM relocations left
  out). **ingame3** (replay, 165 s): untranslated calls 403, speed median 1.00x, game thread
  median 19%, 0 unmapped, 0 error lines.
- The stable split, second and third tries (patch 0051 recut): at 1 MB parts most cuts were size
  cuts and the seed round rewrote 88 units; with a cut chance that grows with each body's size,
  142 of 192, because chunks went into files in order. Now each chunk's file is picked by a hash
  of its first function: the same seed round rewrites 29 of 256 units (the seeds changed 3.3 MB
  of 154 MB of bodies, 286 added, 156 removed, 35 changed, all in 0x0C080000 to 0x0C0B0000).
  1.5 MB target, 256 parts: 134 chunks, median 1.0 MB, largest 2.4 MB. Full PC build 10 min, peak
  974 MB per compiler.
- **switch-test1** built (`build_switch.ps1`, 25 min, 355 steps, peak cc1plus 1,514 MB, no
  guard pauses): `spiderman.nro` 91,799,088 bytes (Crazy Taxi 2's base NRO: 87,510,576), SHA-256
  ba2cf611537c847d18f95b8d08abe3fcb650e5e3925a2f4820fb4b349382c18e; `vkCreateInstance` and
  `vk_icdNegotiateLoaderICDInterfaceVersion` linked, no "no renderer" text; NACP "Spider-Man
  (SpidermanDC-nx)", version 0.1.0. ELF and NRO kept in `out\builds\switch-test1`. NVK copied
  from DreamBase-NX's `.deps` (same SHA-256 layers) instead of downloading it again. Staged with
  `stage_switch.ps1`. Waiting for the owner's Switch run.
- Visuals checked on stills of the title, menus, movies, cutscene and the first level (shadows,
  fog, translucent spotlights, HUD, letterbox): no major problem seen; no reference footage from
  the original to compare against yet.

## 2026-12-20 to 21: first PC boot, build memory, stable split, clang-cl

- Run **boot1** (`run_pc.ps1 -Name boot1 -Seconds 120`, no presses): exit 0 at the time limit,
  7,193 frames, 0.9x real time, speed median 1.00x, 0 unmapped accesses, 0 error lines, all 7
  screenshots black. 120,315 untranslated calls (66 suggestions, 65 merged into the toml with
  their counts; the top one 0x0C05B6F0 at 103,552 calls). 3,940 renders, 0 textures decoded,
  30,862,080 YUV converter words (Sofdec decoding pictures), 106 AICA key-ons.
- The rebuild with those seeds froze the owner's PC: 3 MSVC jobs (picked from total RAM) with about
  2.8 GB available (16 GB installed, 6.4 GB reserved for the GPU). The owner stopped every process.
  `tools/win/common.ps1` now: 3 jobs by default (`-Jobs N`), below-normal priority, a memory guard
  that pauses the newest compiler under 1 GB available and resumes it over 1.5 GB and stops only
  its own tree under 512 MB for 15 s, one heavy job at a time (`out\heavy.lock`),
  `tools/win/stop_pc_work.ps1`. Seen working: the resumed build paused and resumed compilers six
  times, then stopped itself at 332 MB available, the mouse fine; its log: "peak memory per
  compiler (MB): cl.exe 4331, cl.exe 1557, cl.exe 1186".
- Why: the old split made 40 units of about 4.8 MB, and MSVC needs up to 4.3 GB for one. The
  owner's Xbox 360 ports (TFU-nx, from Chansey's base) build 227 units of about 1 MB with clang.
  Measured one unit at a time: `spiderman.cpp` MSVC 18 s, 452 MB; part 17 MSVC 112 s, 2.0 GB
  against clang-cl 40 s, 0.8 GB; part 30 MSVC 439 s, 2.0 GB and a failure against clang-cl 99 s,
  1.6 GB.
- Patch 0051, the stable split (docs/patches.md): content-defined cuts, each part declaring only
  what it uses. Without the flag the new translator reproduces the old output byte for byte (44
  units); with `--stable-parts --part-bytes 1048576`, 122 parts of median 1.3 MB, 149 MB of C++
  instead of 189 MB; dropping one seed rewrites 2 of 196 units instead of 40 of 44.
  `dream_translator_tests`: 17 of 17 pass. The PC build now uses clang-cl (`-Msvc` to go back).

## 2026-12-20: kickoff

- Repo: `git init` in `C:\SpidermanDC-nx` (which held `assets\` with the disc), origin
  `FurryLilManChild/SpidermanDC-nx`, its first commit (README) checked out, `.gitignore` written
  first (the base's, plus generated code, analysis output and streamed media).
- Base: DreamBase-NX's tree at 6706e12 copied (`git archive`, not its history); dream-recomp
  submodule at 51ca276 (the base's pin). `games/crazytaxi2` removed; the scripts' default game is
  now `spiderman`. `python tools/new_port.py spiderman "Spider-Man" --app SpidermanDC-nx`:
  `PORT_SD_FOLDER "SpidermanDC-nx"` checked in `games/spiderman/port.cmake`.
- Found by the tree check: the copy left out every `README.md` (the archive's exclude of the top
  README matched `docs/README.md` and `tools/README.md` too). Restored from the base. After that,
  the port's file list is the base's at 235de60 minus `games/crazytaxi2`, plus `docs/design.md`,
  `docs/upstream.md` and `games/spiderman/` (three files).
- The owner's process change (base 235de60, `docs/pc-test-loop.md`): the PC loop is Claude's.
  Taken from the base as it has them: `tools/win/run_pc.ps1`, `tools/read_run.py`,
  `patches/dream-recomp/0050-screenshot-every.patch` (number kept), `docs/pc-test-loop.md`, and
  its edits to `docs/README.md`, `docs/patches.md`, `docs/changelog.md`, the porting prompt and
  `tools/README.md`. CLAUDE.md's "Who does what" rewritten to match.
- Disc (dcdisc with the base's `chdr.dll`, `DCDISC_LIBCHDR`): T13008N V1.000, 2001-03-16, USA,
  not Windows CE, 5 tracks (SHA-1s in CLAUDE.md, `out/logs/track_sha1.log`). CHD SHA-1
  313bdf4e... Extracted with `tools/extract_resumable.py`: 842 files in one pass.
  `1ST_READ.BIN` 3,851,620 bytes, SHA-1 19e3f390..., stored plain.
- The base's fast disc check, confirmed with the full one (`dcdisc shortlist`, no --fast,
  2 min 24 s): boot 3.67 MB, 1 file scoring as code, 609.4 MB of streamed media, 760.6 MB in all,
  Kamui and Shinobi banners. `dcdisc scan 1ST_READ.BIN`: ADX, AICA, Kamui, Katana and Shinobi
  banners. All 842 files scored, and each tried through PRS and zlib: no code outside
  `1ST_READ.BIN` (`out/logs/scan_all.log`, `scan_compressed.log`).
- VBR 0x8C000000. The three stubs are Crazy Taxi 2's code byte for byte (0x0C0488DC, 0x0C048848,
  0x0C048880 here) and the copy routine matches Crazy Taxi 2's in 66 of 80 words, pointers aside.
  Four `no_fold` relocations in `spiderman.toml`, sizes from the routine's end pointers.
- Movies: 27 Sofdec `.SFD`, all MPEG-1 plus ADX, 567 MB, about 1,257 s; 320x192 (23), 320x240
  (4 logos and legal), 160x128 (1). `out/logs/sfd_list.log`.
- Prior art (`docs/upstream.md`): no Dreamcast decomp, recomp or Switch port. A PC-port decomp
  (krystalgamer/spidey-decomp) and a PS1 recomp (OpenSpideyPS1), both without a license:
  reference only. Chansey's base is GPL-3.0: ideas only.
- Frame rate: one 2001 review says 30 fps; not measured yet.
- `docs/design.md` written, with the open decisions for the owner. No build run in this entry.

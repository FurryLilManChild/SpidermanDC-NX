# A profile-guided build (PGO)

The compiler lays code out better when it knows which branches a game takes. That takes two builds of the
same source with one play session between them.

1. **Record.** `build_switch.ps1 -Record` builds in `out\build-switch-record` (about 65% more code, slower to
   play) and stages `<id>_record.nro` beside the normal NRO. The game's code and the runtime count their
   branches; the sound processor and mixer do not, since their thread has no time to spare.
2. **Play** it once, with the CPU raised: the clock does not change the counts. `switch/src/pgo_record.cpp` writes them
   to `logs/pgo/counts_NN.gcfn` once a minute and at the end, one file per launch. The log says
   `[record] counts: N bytes from N source files`.
3. **Merge**: `tools/pgo_merge.py` turns the streams into `.gcda` files and fills in the run count and the highest counter,
   which the stream form leaves at 0.
4. **Build with it**: `build_switch.ps1 -ProfileDir out\pgo\<name>`, staged as the normal NRO. Code the session never
   reached is still optimised as before (`-fprofile-partial-training`). The script says how many functions lost their counts.

A function whose branches changed since the recording loses its counts ("does not match its profile data"). A source file at
another path or a function on another line does not, though GCC warns about every function ("source locations have changed"): one
game unit compiled both ways gave the same instructions. So this build has its own folder, `out\build-switch-pgo`, and the
recording's stays for more recordings.

Checked without a console (2026-12-27): a small program built with these flags and libgcov's own writer, run in an
ARM64 interpreter written for it, gave a stream whose merged counts were right (143 and 857 of 1,000 for a branch
taken when `i % 7 == 3`), and GCC read them back. On the Switch (test15): 6.5 MB written once a minute, 45 ms to collect and 148 ms to write.

## Result

SpidermanDC-nx, 2026-12-27: one 33-minute recording over six levels. The build that uses it (switch-test16) takes about half the game thread
time of the same code without it (switch-test14) in the same level at 1020 MHz, for example 21.6 to 9.8 ms a pass at 200 to 240 meshes a
picture. The NRO grew from 96 to 107 MB. Numbers in docs/progress-log.md.

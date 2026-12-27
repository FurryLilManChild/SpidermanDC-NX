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
4. **Build with it** (not written yet): `-fprofile-use -fprofile-correction -fno-profile-values
   -fprofile-partial-training`, so code the session never reached is still optimised as before.

The source must not change between 1 and 4: a function whose branches changed loses its counts. Keep
`out\build-switch-record`.

Checked without a console (2026-12-27): a small program built with these flags and libgcov's own writer, run in an
ARM64 interpreter written for it, gave a stream whose merged counts were right (143 and 857 of 1,000 for a branch
taken when `i % 7 == 3`), and GCC read them back. Not checked yet: the recorder's thread and its SD card writes.

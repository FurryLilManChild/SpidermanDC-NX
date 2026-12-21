# Progress log

Newest first. One entry per session, with evidence: what broke, the cause, the fix, the numbers,
and the PC run names (`out\pc_runs\<name>\`). The base's own history is in DreamBase-NX's
`docs/progress-log.md`.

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

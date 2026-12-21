# Progress log

Newest first. One entry per session, with evidence: what broke, the cause, the fix, the numbers,
and the PC run names (`out\pc_runs\<name>\`). The base's own history is in DreamBase-NX's
`docs/progress-log.md`.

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

# Upstream and prior art

What this port is built on, what it only learns from, and the license of each. Checked
2026-12-20.

## Built on

| Project | Pinned at | License | What we take |
|---|---|---|---|
| [DreamBase-NX](https://github.com/FurryLilManChild/DreamBase-NX) (local copy `C:\DreamBase-NX`) | **6706e128daa4d41f9585565cf88293bab443df33** (2026-12-20, "SD card folder per port (PORT_SD_FOLDER), the port's name for new ports") | GPL-2.0 | Every file of its tree at that commit (copied, not its history), then the PC test loop from **235de603d5a539663575f42d8b67fcdb29305938** (2026-12-20, "The PC test loop: the agent builds and tests on the PC, Switch tests stay by hand": `tools/win/run_pc.ps1`, `tools/read_run.py`, patch 0050, `docs/pc-test-loop.md` and its doc edits): the patch set 0001 to 0050, the Switch layer, the PC and Switch scripts, the tools and the guides. `games/crazytaxi2` was left out; Crazy Taxi 2 stays the base's regression check, built from the base itself |
| [phobos665/dream-recomp](https://github.com/phobos665/dream-recomp) | **51ca276** (2026-10-29, the base's pin), submodule `dream-recomp/` | GPL-2.0 | The translator, runtime, renderer and `dcdisc`. Changed only through `patches/dream-recomp/` (the base's 0001 to 0050, this port's own from 0100) |

The whole port is GPL-2.0 because dream-recomp is.

Through the base (see its `docs/README.md`): Flycast (GPL-2.0) and KallistiOS (BSD) for hardware
facts, NVK from ghcr.io/danfromtico/switch-dev-legacy-vulkan (MIT), devkitPro and libnx.

## Read for strategy, never copied

| Project | License | What it is | Use here |
|---|---|---|---|
| ChanseyIsTheBest's Xbox 360 ultimate base (`C:\renut-ultimate\base`, `renut-nx`) | **GPL-3.0** (base/LICENSE and renut-nx/LICENSE; sdk/ BSD-3-Clause, shaders MIT, some AGPL-3.0 files by permission, base/THIRD_PARTY_NOTICES.md) | ReXGlue Xbox 360 ports on the Switch: PGO and LTO, the memory predictor, codegen passes, machine and hand copies with a guard, four-core mode, BOLT, movies through the hardware decoder | Ideas and order of work only. GPL-3.0 code cannot go into this GPL-2.0 port; everything here is written fresh. Its nxvideo shim comes from culdcept-nx (GPL-3.0): same rule |

## Prior art for this game (none of it Dreamcast)

| Project | License | What it is | Use here |
|---|---|---|---|
| [krystalgamer/spidey-decomp](https://github.com/krystalgamer/spidey-decomp) | **none** (no license file, GitHub reports none) | A function-parity decompilation of the **PC port** of Neversoft's Spider-Man, in progress since 2019; the author used the Mac version's symbols. The project notes that Treyarch's Dreamcast version came before that PC port | Reference only (function names and engine structure, to read when a hot function needs understanding). No code copied. Credit and link |
| [GTTeancum/SpideyPS1recomp](https://github.com/GTTeancum/SpideyPS1recomp) (OpenSpideyPS1) | **none** | Native Windows recompilations of the PlayStation Spider-Man and Spider-Man 2: Enter Electro, built with RecompOne (MIPS to C#). Marked as no longer updated | Reference only: proof the PlayStation engine runs recompiled; nothing to take for SH-4 |
| [SirSymo/SM2-Recomp](https://github.com/SirSymo/SM2-Recomp) | NOASSERTION (no license file found) | Spider-Man 2 (a different game) for the original Xbox | Not relevant beyond the name |
| [irnutsmurt/Street-Alpha-3-Dreamcast-Recomp](https://github.com/irnutsmurt/Street-Alpha-3-Dreamcast-Recomp) | GPL-3.0 | Another SH-4 to C static recompilation of a Dreamcast game | Another Dreamcast recomp to compare notes with; no code copied (GPL-3.0) |
| sonicfreak1337/KatanaRecomp | not public (404) | Another Dreamcast recompiler | Nothing to read |
| [Hidden Palace: Spider-Man (Feb 14, 2001 prototype)](https://hiddenpalace.org/Spider-Man_(Feb_14,_2001_prototype)) | n/a | A Dreamcast prototype GD-R with the same product number | Not used. Its existence explains why the IP.BIN product number alone does not prove a retail disc: the track hashes do |

Searches that found nothing: no Dreamcast decompilation, recompilation or Switch port of this
game; no other dream-recomp port of a Treyarch or Neversoft-engine game. dream-recomp's own
`docs/` cover Crazy Taxi, Sonic Adventure, Rez and Ikaruga, not this engine.

## What is known about the engine

- Neversoft's 2000 PlayStation game, ported to the Dreamcast by Treyarch (who had also done the
  N64 version). Contemporary previews and reviews describe a direct port with sharper textures.
- The disc's file names match the PlayStation engine's formats (`.PSX` models and levels, `.PSH`,
  `.VAB` sound banks, `.SEQ`, `.TRG` level triggers), next to Dreamcast-side files (`.KAT`,
  `.SFX`, `AUDIO64.DRV`, Sofdec `.SFD` movies, `SPEECH.STR`). So the game code is the PlayStation
  engine recompiled for the SH-4 on Sega's Katana libraries (Kamui, Shinobi, ADX and Sofdec
  banners in `1ST_READ.BIN`).
- Frame rate: one review from 2001 ([Media Assault](https://media-assault.com/2001/06/spider-man-dreamcast))
  describes a steady 30 fps on the Dreamcast. That is one source; the PC boot test measures it.
- Build date in the retail code: TCRF ([Spider-Man (Dreamcast)](https://tcrf.net/Spider-Man_(Dreamcast)))
  records March 13, 2001; IP.BIN says 2001-03-16.

## The disc

| | |
|---|---|
| Dump | `assets/Spider-Man (USA).chd`, 553,582,028 bytes, SHA-1 313bdf4ea1d315dec33233749651bc21a87f4685 (the owner's own) |
| Redump | No Redump page found by search; the track hashes below are the reference until one is checked by hand on redump.org |

Track SHA-1s are in `CLAUDE.md`.

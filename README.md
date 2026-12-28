<h1 align=center>SpidermanDC-nx</h1>

<p align=center>A native port of the Dreamcast version of Spider-Man (USA, 2001) to the Nintendo Switch and PC, by static recompilation of your own disc.</p>

> [!NOTE]
> **1.0.0.** Downloads are on the Releases page. The game plays on the Switch from start screen to late
> levels; a full playthrough is still under way. The repository holds no game files and no code generated from the
> game. You need your own disc to build anything.

## What it is

The Dreamcast game's own SH-4 code, translated ahead of time to C++ by
[dream-recomp](https://github.com/phobos665/dream-recomp) and built as a native program, on
[DreamBase-NX](https://github.com/FurryLilManChild/DreamBase-NX)'s patch set and Switch layer.
Game functions are native functions; only the console's hardware (graphics, sound, controllers,
disc) is reproduced, and it is drawn through Vulkan.

This port is also where DreamBase-NX gets its speed work: the goal is full speed at the Switch's
stock clocks, and every change that gets there is written so it can go back into the base.

## Status

- Runs at the game's own 30 frames a second at the Switch's stock clocks, helicopter chase included
  (switch-test14 at 1020/307 MHz; switch-test16 needs about half the CPU time for the same scenes).
- Port menu options, all off to start with: 60 FPS (raise the GPU clock to 614 MHz), 16:9 with the HUD at the
  edges, right stick camera, autosave, auto-load, Switch button icons, cheats and unlocks. Also
  resolution, translucency, vibration and clocks.
- Movies play through a native decoder at full speed.
- The evidence for each step is in [docs/progress-log.md](docs/progress-log.md).

## Known issues

- With 60 FPS on, scripted scenes stay at the game's own 20, and webs, particles and the HUD
  move at the original rate.
- Written prompts ("Press Trigger R") keep the Dreamcast's names.
- Only the USA disc is supported.

## Disc

Spider-Man, USA, product T13008N V1.000 (2001-03-16). A CHD or a Redump-style GDI with every
track. Track hashes are in [CLAUDE.md](CLAUDE.md).

## Controls

The port menu is on **Minus** on the Switch (Plus is the Dreamcast's Start), F1 on the PC. Buttons
sit where they were on the Dreamcast pad (Switch B is its A); ZL and ZR are the triggers. CONTROLS in
the port menu changes any of them.

## Build

```
git submodule update --init --recursive
```

- PC (Windows, Visual Studio's tools): `tools\win\setup_pc.ps1`, then
  `tools\win\extract_disc.ps1 -Disc <your .chd or .gdi>`, `tools\win\build_pc.ps1`, and
  `tools\win\run_pc.ps1 -Name boot1`.
- Switch (devkitPro for Windows, the Vulkan SDK's glslc): `tools\win\build_switch.ps1`. A release
  is that with `-Release`, then `tools\win\package_release.ps1`.

## Credits and license

- **phobos665**: dream-recomp (GPL-2.0).
- **FurryLilManChild**: DreamBase-NX and this port.
- **Flycast**, **KallistiOS**, **dreamcast.wiki**: hardware documentation, by way of dream-recomp.
- **NVK (Mesa)**, **devkitPro**, **libnx**.
- **krystalgamer/spidey-decomp** and **OpenSpideyPS1**: other projects on this game's engine
  (PC and PlayStation versions), read for reference only; no code taken.
- **ChanseyIsTheBest**: the Xbox 360 base whose performance strategy this port follows (ideas
  only, no code taken).

GPL-2.0, see `COPYING`. Spider-Man is its owners'; this project is not affiliated with or
endorsed by Marvel, Activision, Treyarch, Neversoft or Sega.

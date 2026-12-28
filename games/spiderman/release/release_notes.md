# SpidermanDC-nx @VERSION@

Spider-Man (Dreamcast, 2001) as a native Nintendo Switch program, made by static recompilation.

> [!IMPORTANT]
> **No game files are included.** You need your own dump of the USA disc (T13008N V1.000), as a .chd or a .gdi with its tracks. Start the homebrew menu by holding R while opening a game, not from the Album.

## What it does

- Runs at the game's own 30 frames a second at the Switch's stock clocks.
- Optional 60 FPS (raise the GPU clock to 614 MHz in the port menu for it), 16:9 with the HUD at the edges, and higher resolutions.
- Right stick camera, vibration, Switch button icons, cheats and unlocks.
- Autosave to its own slot, and auto-load of the last save.
- Everything is a row in the port menu (Minus). Vibration starts on, the enhancements start off.

## Install

1. Copy the zip's `switch` folder to the root of your SD card.
2. Put your disc dump in `/switch/SpidermanDC-nx/disc/`.
3. Hold R while opening a game, then start Spider-Man from the homebrew menu.

## Known issues

- With 60 FPS on, scripted scenes stay at the game's own 20, and webs, particles and the HUD move at the original rate.
- Written prompts such as "Press Trigger R" keep the Dreamcast's names (ZR on the Switch).
- Only the USA disc is supported.

## Checksums

@HASHES@

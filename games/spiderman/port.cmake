# Spider-Man (<region>, <product number> <version>): copy this folder to games/<id>/ (tools/new_port.py
# does it), then fill in the values. <id> is lower case letters, digits and _: it names every
# file in the SD card folder (<id>.nro, <id>.toml, <id>.log).

# The port's name (the repo's; in logs, the NACP author and crash reports) and the game's name
# as players see it (messages, the homebrew menu).
set(PORT_APP "SpidermanDC-nx")
set(PORT_TITLE "Spider-Man")
# The SD card folder: sdmc:/switch/<this>/. New ports use the port's name, the same as the repo.
# Left out, it is <id> (what CT2-nx and SA-nx shipped with: crazytaxi2, sonicadv).
set(PORT_SD_FOLDER "SpidermanDC-nx")
# The port menu's header. Empty: PORT_TITLE in capitals.
set(PORT_BANNER "")
# Shown in the homebrew menu. Development builds stay 0.1.0 until a release number is picked.
set(PORT_VERSION "0.1.0")

# The CPU clock a fresh install starts at, in MHz (0: the system's own 1020). Written to the
# options file only when none exists. 1224 is the smallest step above stock and what every
# released Dreamcast port so far defaulted to; settle it from this game's own Switch logs.
# Spider-Man: stock for a fresh install, the goal (the owner, 2026-12-20); the menu raises it.
set(PORT_FIRST_RUN_CPU_MHZ 0)

# Frame pacing, a per-game decision:
#   OFF  low latency only: every frame drawn is shown. The rule for 60 fps games (CTDC-nx,
#        ZombieRev-nx, CT2-nx).
#   ON   the port menu also offers "smooth" (keep the last frame up while the render thread is
#        still drawing). Only for a 30 fps game (SA-nx).
set(PORT_PACING_CHOICE OFF)

# Translucency:
#   OFF  per triangle everywhere, no menu row (CT2-nx).
#   ON   a TRANSLUCENCY row (accurate per pixel, per triangle, per strip); the menu's mode applies
#        in play. Offer it when per-pixel sorting visibly matters (SA-nx: Sonic's eyes).
# Spider-Man: the row always, accurate per pixel the starting mode (the owner, 2026-12-20).
set(PORT_TRANSLUCENCY_ROW ON)
set(PORT_TRANSLUCENCY_DEFAULT 0)

# The stick for a player with no bindings file yet (both change in CONTROLS and are saved there).
# The dead zone is radial, one circle for both axes (patch 0045, SA-nx test2.2), in percent.
# 20 is what CT2-nx and CTDC-nx shipped (then per axis); SA-nx 0.6.0 chose 0, the Dreamcast's
# own feel. Square stretches the round stick to a square gate so full diagonals reach the
# corners (SA-nx 0.6.0: ON); OFF is a plain round stick.
# Spider-Man: SA-nx 0.6.0's stick, no dead zone and a square gate (the owner, 2026-12-20, who
# wants this as the base's default too: docs/base-candidates.md).
set(PORT_STICK_DEADZONE 0)
set(PORT_STICK_SQUARE ON)

# The game's own launcher arguments, appended after the common ones. Typical:
#   --idle-skip <empty fn>:<return>,<return>   the game's wait loop (docs/optimization-guide.md)
#   --whole-game          the port menu's resolution on every screen (any game but SA1)
# The wait loop (SpidermanDC-nx, 2026-12-21): switch-test1's profile at stock had 31% of slow
# play in 0x0C016C60 and the dispatcher 0x0C01BD20. The loop 0x0C016C9A..0x0C016CB4 spins while a
# word is unchanged (at most 0x100000 times), calling the dispatcher with index 7; table entry 7
# (0x8C33C824 + 7 * 8, read at the end of PC run idle2) is the empty 0x8C019EE0 (rts; nop). Other
# indices from 13 other callers reach the same empty function through the same jsr, so the skip
# also asks for the dispatcher's saved PR (R15 + 8) to be the loop's own return, 0x0C016C9E.
# Native movies (SpidermanDC-nx, 2026-12-21): the game's movie module (0x0C1926E0 setup,
# 0x0C192F20 per frame, 0x0C192900 close) calls Sofdec's player through the function table at
# 0x8C059338, which the create call stores at @(handle): +20 destroy 0x8C029FC6, +24 start by file
# name 0x8C02A13C, +28 stop 0x8C02A32C, +32 status 0x8C02A36E, +40 pause 0x8C02B1EC, +44 volume
# 0x8C02B452 (read from mov_game.txt, the disassembly from 0x0C190200). switch-test2's profile:
# Sofdec's server was 64% or more of movie samples, movies at 0.28 to 0.32x at stock.
# The middleware's server loop (switch-test3, 2026-12-21): with native movies, half of the game
# thread in movies at stock was the loop 0x0C03CFC0..0x0C03CFE2, which while the word at
# 0x8C059C3C is not 1 calls 0x0C03CF90, and that calls each (function, argument) pair of the table
# at 0x8C37FA9C with jsr @r2 at 0x0C03CFAC (return 0x0C03CFB0). Sofdec's server 0x8C02ABEC is one
# of them (it times itself with 0x8C047206 and divides through 0x0C19D9F8, the other hot spot).
# The cutscene letterbox (PC run movie5, capture-000): the game's own bars are y 0 to 60 and 419 to
# 479 of 480, so the last line shows the scene (hidden by a TV's edge on the Dreamcast). The owner
# chose to cover it (2026-12-21).
# --render-overlap: two renders in flight (patch 0057), with the RENDER AHEAD row in the port menu.
# --stick-camera: the right stick turns the camera (port menu, off by default). 0x0C0CA760 is the
# game's follow camera (mode 3, and the end of modes 15 to 17), called with the camera object: it
# aims from the 16-bit heading at +0x236 and the pitch at 0x8C20F948 round the focus at +0x104;
# +0x80 is the update's length in 1/60 s. The easing and the wall checks (0x0C0C8800) come after
# it. min and max: 9 degrees up from below (lower, the ground pushes the camera into Spider-Man,
# PC run stickcam2) and 70 down from above; the game's own pitch is 180. Fixed cameras and cutscenes use other modes and keep their own view (docs/design.md).
# --widescreen: 16:9 in the port menu (off by default). 0x0C1756C0 marks what lies outside the view
# in each list of world objects (0x8000 in the first word; 0x0C16AEE0 then skips them) against six
# planes: three rows of 9 words at 0x8C25B434 and three at 0x8C25B454, built by the view setup
# 0x0C169F40. The last two rows, from 0x8C25B45A, are left and right: 3553:2060, exactly the 4:3
# screen's edge (256 of 276 * 1.6). Without this, walls vanish in the new sides (PC runs outA,
# outB2: the flags flip on the frames the pieces go).
# --hud: in 16:9 the HUD goes to the edges (the owner, 2026-12-22). 0x0C0BD400 draws all of it: the
# health and web gauges, the cartridge counter, the compass (0x0C0BA500), the timer (0x0C0B8140)
# and the boss bars (0x0C0BB0A0). Every strip goes through 0x0C18ADC0 (a rectangle) or 0x0C18AF60
# (four corners), which write the vertices straight to the Tile Accelerator or the frame's lists.
# The timer's box is x 277 to 375 of 640 and stays in the middle; the gauges end at 154 and the
# boss bars start at 360. Messages such as "FOLLOW THE SPIDEY COMPASS" are drawn elsewhere and
# stay in the middle too.
set(PORT_LAUNCH_ARGS --whole-game --idle-skip 0x0C019EE0:0x0C01BD3A@8=0x0C016C9E
    --sofdec-vtable 0x8C059338 --sofdec-server 0x8C02ABEC:0x0C03CFB0 --letterbox-fill
    --render-overlap
    --stick-camera 0x0C0CA760:yaw=0x236,pitch=0x8C20F948,ticks=0x80,target=0x104,min=-100,max=800
    --widescreen 0x0C1756C0:0x8C25B45A
    --hud 0x0C0BD400:0x0C18ADC0:0x0C18AF60:0x0C0B8140)

# Translated units at -O2 -fno-strict-aliasing (ON). Measure it: CTDC-nx gained about 15%,
# SA-nx nothing.
set(PORT_O2_UNITS ON)

# How the generated C++ is split. SpidermanDC-nx, 2026-12-21: the stable split (patch 0051) at a
# 1.5 MB target: 134 chunks of median 1.0 MB (largest 2.4 MB) in 255 files, each file picked by
# a hash of its chunk's first function, so free files are left for seeds. The old 40 balanced parts
# of 4.8 MB needed up to 4.3 GB each under MSVC and stopped a build. The ingame2 seed round (22
# seeds) rewrites 29 of 256 units, against 40 of 44 balanced ones. Same on both builds.
# --call-by-table: --widescreen's and --hud's functions have direct callers, which would not see the
# replacement.
set(PORT_TRANSLATE_FLAGS --stable-parts --part-bytes 1572864 --call-by-table 0x0C1756C0
    --call-by-table 0x0C0BD400 --call-by-table 0x0C18ADC0 --call-by-table 0x0C18AF60
    --call-by-table 0x0C0B8140)
set(PORT_PARTS_SWITCH 256)
set(PORT_PARTS_PC 256)

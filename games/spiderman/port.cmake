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
# Leave --idle-skip out until the first Switch profile names the loop.
set(PORT_LAUNCH_ARGS --whole-game)

# Translated units at -O2 -fno-strict-aliasing (ON). Measure it: CTDC-nx gained about 15%,
# SA-nx nothing.
set(PORT_O2_UNITS ON)

# How the generated C++ is split. SpidermanDC-nx, 2026-12-21: the stable split (patch 0051), parts
# of about 1 MB (0.3 to 2.3 MB, median 1.3; 122 used of 191) as in the owner's Xbox 360 ports
# (TFU-nx: 227 units of about 1 MB). The old 40 balanced parts of 4.8 MB needed up to 4.3 GB each
# under MSVC and stopped a build; dropping one seed rewrote 40 of 44 units, now 2 of 196. Parts
# past the last cut stay empty, so the count leaves room for seeds. Same on both builds.
set(PORT_TRANSLATE_FLAGS --stable-parts --part-bytes 1048576)
set(PORT_PARTS_SWITCH 192)
set(PORT_PARTS_PC 192)

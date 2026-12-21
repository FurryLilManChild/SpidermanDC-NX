# Notes on the games ported so far

What each port found about its game, for the next port on the same engine or by the same team.
Hashes and full configs are in each port's repo (`CLAUDE.md`, `games/<id>/<id>.toml`).

| | Sonic Adventure | Crazy Taxi | Crazy Taxi 2 | Zombie Revenge |
|---|---|---|---|---|
| Port | [SA-nx](https://github.com/FurryLilManChild/SA-nx) 0.6.0 | [CTDC-nx](https://github.com/FurryLilManChild/CTDC-nx) 0.5.0 | [CT2-nx](https://github.com/FurryLilManChild/CT2-nx) 0.5.0 | [ZombieRev-nx](https://github.com/FurryLilManChild/ZombieRev-nx) 0.5.0 |
| Developer | Sonic Team | Hitmaker | Hitmaker | Sega AM1 |
| Disc | PAL v1.003 MK-5100050; US v1.005 MK-51000 | USA MK-51035 V1.004 | USA MK-51136 V1.004 | USA MK-51038 V1.001 |
| 1ST_READ.BIN | 6,735,296 bytes | 1,468,208 bytes | 1,452,148 bytes | 10,298,463 bytes (mostly data) |
| Other code | 37 PRS modules at 0x8C900000, MOVIE.BIN (Sofdec) at 0x8CEB0000, 207 cutscene files at 0x8CB80000 | none | 2_DP.BIN (Dream Passport browser), two small loaders: not configured | none (AFS archives scanned, no SH-4) |
| Functions | 53,149 main + 10,692 modules + 13,596 events | 1,192 with FP-mode copies | 5,186, 1,596 copied | 7,713, 2,595 copied |
| Generated C++ | about 180 MB + 179 MB events | 126 MB | 176 MB | about 290 MB |
| VBR | | 0x8C00F000 | 0x8C000000 | 0x8C000000 |
| Idle skip | 0x8C64162C | `0x0C156C30:0x0C158400,0x0C158440` | `0x0C154190:0x0C155960,0x0C1559A0` | `0x0C217F2C:0x0C212680,0x0C2126C0` |
| Frame rate | 30 in stages, 60 in menus | 60 | 60 | 60 |
| Pacing | smooth offered | low latency only | low latency only | low latency only |
| Translucency | menu choice, per triangle default | menu choice | per triangle, no row | menu choice |
| Release clock | stock (per triangle) | 1224 MHz | 1224 MHz | 1224 MHz |
| Interpreter in release | no | two once-per-session spots | none | none |

## Per game

**Sonic Adventure (SA-nx).** The most code and the most loaders: stage modules (find them by
decompressing every file and counting self-pointers and `rts`; a RAM dump at the load address
names the one in memory), the Sofdec movie player, and cutscene events that share one load
address and helpers at fixed offsets (needs SA-nx's `full_signature` and `dispatch_calls`). The
game assumes SR.RB = 1 at boot (`--boot-sr 0x600000F1`, from SARecomp's captured state). Its
longjmp at 0x0C110820. Gameplay detection by the module's first word at 0x0C900000 (only SA1;
every other game needs `--whole-game`). PAL and US differ by small shifts (`tools/map_variant.py`).

**Crazy Taxi (CTDC-nx).** One program, no movies. Its context restore at 0x0C0884EC throws on
every task switch (about 2% of the game thread unwinding before patch 0041). The vertex loop
fn_0c081200 is the hot spot: `bf` into a `bra`'s delay slot hid its FP mode until patch 0030.
Two untranslated once-per-session spots stayed in 0.5.0: 0xAC005990 (a copied routine through
its uncached alias) and 0x8C00FA20 (inside the interrupt stub; giving it an entry faulted).
dream-recomp's `docs/crazytaxi-divergence.md` covers it.

**Crazy Taxi 2 (CT2-nx).** Mostly Crazy Taxi's engine: stubs and wait loop byte for byte at
shifted addresses, found by matching Crazy Taxi's bytes. Its city flickered on the PC: strips
with corners millions of pixels off screen made the GPU's depth interpolation pick the wrong
surface; the guard band cut (patch 0038) fixed it. Five unmapped reads at boot (0xA0600000 and
0xA1000400/800/1400) are the game looking for its modem: harmless.

**Zombie Revenge (ZombieRev-nx).** AM1's NAOMI-era code. Seven times Crazy Taxi's program size,
mostly data. Its memory card writes were an eighth of a block at a time, which exposed the
per-write file rewrite (patch 0031). The VMU mini games run on the VMU's own CPU: not ported.
Gameplay at stock was already 0.96x to 1.00x.

## Finding an engine's earlier port

Before configuring a new game, check whether a ported game shares its engine or developer:
match the earlier game's interrupt stubs, wait loop and hot functions' bytes in the new
`1ST_READ.BIN`. CT2-nx did this on day one and had its idle skip and stub relocations before the
first boot. The same Katana SDK libraries (Shinobi, Kamui, ADX banners) appear in most games, so
library functions often match across developers too.

# Optimization guide: getting a Dreamcast port to full speed on the Switch

What moved four Dreamcast ports from 0.3x to full speed, in the order that pays, with the
measurements behind each step. Every number is from a Switch in play, from the port's
`docs/progress-log.md`. Gains in one game are a rough guide to another: say so when quoting one.

## Where the time goes on a Dreamcast port

The Dreamcast's GPU has no transform stage: the SH-4 transforms every vertex. So "slow when
ground fills the view" is **game-thread** work (vertex loops, FTRV, store-queue writes into the
Tile Accelerator), not GPU work. Every port so far was game-thread bound in its slow stretches:

| Port | At stock (1020 MHz) | At 1224 MHz | What the slow game thread was doing |
|---|---|---|---|
| SA-nx 0.5.0 | full speed (per triangle), 1224 for per pixel | full speed | vertex transforms, the TA path, the AICA lock (fixed) |
| CTDC-nx 0.5.0 | about 0.90x in heavy play | full speed (release default) | vertex loop fn_0c081200 17%: 70% of it guest memory access |
| ZombieRev-nx 0.5.0 | 0.96x to 1.00x (game thread 80 to 93%) | full speed | fn_0c0e6a60 17%, half of it memory access |
| CT2-nx 0.5.0 | 0.89x to 0.99x | full speed (release default) | vertex loop 19% + 6%, TA path 13%, unwinding 4%, present IPC 3.4% |

## Step 0: is anything still interpreted?

Before any tuning, read the end-of-run report (development builds) or the coverage counters
(release, patch 0034): **untranslated call targets**. ZombieRev-nx's first PC boot had menus at
0.19x to 0.39x and gameplay at full speed: 164,032 calls ran in the interpreter. Adding the 17
suggested seeds and the four VBR stubs put the menus at 0.98x to 1.00x with nothing else
changed. Merge `suggested.toml` with evidence, rebuild, repeat until the count is 0 (or each
remaining target is explained, as CTDC-nx's two once-per-session spots were).

## Step 1: profile on the console, split by speed

PC profiles do not carry over (SA-nx tuned one change from a PC movie profile: no gain on the
Switch). The base's Switch layer has the profiler (development builds only): a core-2 thread
pauses the game thread 500 times a second, records pc and frame-record callers, and writes
`<id>_profile.txt`, split into **slow** (below 0.95x), full speed and movie, and per CPU clock.
The load address comes from `svcQueryMemory`, never libnx's `__start__` (reads 0).

Read it two ways before choosing a change (CTDC-nx `prof7.py` and `prof8.py`, run against the
build's ELF):

1. **Self samples by outermost function**: `aarch64-none-elf-addr2line -afiCe <elf>`, take the
   last name of each inline chain. That gives each guest function's real share.
2. **One hot function broken down by innermost inlined helper**: `gld`, `gst`, `fast_area`,
   `gld_pair`, `ftrv_to`, its own code.

Stack-walk inclusive numbers are unreliable for translated code. CTDC-nx switch-test10 skipped
step 2, removed FP-mode tests and FP register traffic from the vertex loop, and gained nothing:
the loop was about 70% guest memory access.

Only compare readings where the game thread is saturated (90% or more busy); lower ones are
loading or mode changes. Three or more A/B rounds at the same heavy spot.

## Step 2: the changes, cheapest and broadest first

Each row: what it is, whether the base has it, the measured gain.

| # | Change | In the base | Measured |
|---|---|---|---|
| 1 | **Idle skip** on the game's own wait loop (`--idle-skip fn:ret,ret`) | the mechanism yes; the addresses per game | about half of guest time skipped in a 30 fps stage (SA1); CT, ZR, CT2 all use it. Usually the single biggest step |
| 2 | **Guest registers in host locals** (`local_regs`) | yes, on | about 1.2x on the game thread (SA-nx switch-test19: 0.6x to 0.82x) |
| 3 | **No-wait present** (show the newest finished frame) | yes, Switch | CTDC-nx: render wait gone, 1785 MHz reached full speed; CT2-nx: 0.75x to 0.95x at 1224 MHz |
| 4 | **-O2 -fno-strict-aliasing** on translated units | yes (`PORT_O2_UNITS`) | CTDC-nx 0.68x to 0.79x; SA1 nothing |
| 5 | **FP-mode copies** | yes, on | CTDC-nx 0.79x to 0.90x; C++ size about 2.8x |
| 6 | **AICA interrupt line in an atomic** (the game thread never takes the sound thread's lock) | yes | lock wait 18.8% to 0.4% (SA-nx) |
| 7 | **Line events only where something happens**, scanline from the clock | yes | idle skips 25x fewer, about 2% |
| 8 | **TA and store-queue path**: SQ writes inline, TA FIFO without scheduler sync, display list decoded on the render thread | yes | TA path 33% to 12% of the game thread, about 5% (SA-nx) |
| 9 | **Memory card saved when quiet** | yes | removed 52% of ZombieRev-nx's slow samples (SD writes on the game thread) |
| 10 | **Fast non-local returns** (longjmp to `run_guest` when nothing needs unwinding) | yes | 94% of non-local returns skip the C++ unwinder (CT2-nx) |
| 11 | **Disc**: 256-sector block LRU with read-ahead; CHD on one worker; worker one priority step above the sound thread | yes | disc reads were up to 11% of the game thread (SA-nx) |
| 12 | **FDE cache** for C++ unwinding (`--wrap=_Unwind_Find_FDE`) | yes | the last few percent (SA-nx) |
| 13 | FR0..FR15 in host locals (`fp_locals`) | yes, on | none measurable (CTDC-nx) |
| 14 | Clock, GBR, RAM base in locals | yes | none measurable (SA-nx) |
| 15 | Hand-written native for one hot guest function (`register_native_override`, checked against the translation) | **no** (SA-nx only, see `docs/patches.md`) | movie IDCT 2.1 to 2.6x on x86 |

### Finding the idle-skip loop

Katana games share the pattern: a loop calls an empty function (`rts; nop`) through a pointer
until an interrupt moves a counter. In the Switch profile it shows as a hot `__resume` function
at full speed. Disassemble it:

```
dream-translate disasm --image 1ST_READ.BIN --base 0x0C010000 --start 0x<addr> --count 64
```

Find the `jsr @rN` sites in the loop; the argument is `<empty fn>:<jsr+4>,<jsr+4>`:

| Game | Empty function | Return addresses |
|---|---|---|
| Sonic Adventure (PAL) | 0x8C64162C | 0x8C641F98 / 0x8C641FD8 loop |
| Crazy Taxi | 0x0C156C30 | 0x0C158400, 0x0C158440 |
| Crazy Taxi 2 | 0x0C154190 | 0x0C155960, 0x0C1559A0 (Crazy Taxi's loop shifted by 0x2AA0) |
| Zombie Revenge | 0x0C217F2C | 0x0C212680, 0x0C2126C0 |

A game on an engine a port already covered often has the loop byte for byte at a shifted address:
CT2-nx found its stubs and wait loop by matching Crazy Taxi's bytes.

## Step 3: what is left at stock, if a game needs it

From CTDC-nx and CT2-nx's last profiles, not yet tried:

- Pair loads and stores (SZ = 1) checked once instead of per word.
- Single-precision FTRV (not bit-exact: a player option, never a default).
- The TA and store-queue path (about 9% to 13%).
- The present IPC off the game thread (3.4% to 4%).
- A native for the vertex loop through `register_native_override` once it is in the base.
- Profile-guided build (PGO with LTO) and the fourth core: not tried on any Dreamcast port.

## GPU side

The renderer is rarely the limit at 1x. At 1.5x and 2x, check:

- `gpu: ... ms per render` lines (per pass: opaque, translucency gather, resolve) at stock GPU and
  at 768 MHz (sys-clk). If the GPU number tracks the clock, it is GPU bound.
- Per-pixel translucency on the GM20B (from SonicAdventureRe-nx, not yet tried in dream-recomp's
  gather): one atomicAdd per subgroup from the lowest non-helper invocation (ballot, find LSB,
  shuffle the base), one uvec4 store per fragment, single-fragment pixels blended without a sort.
  The tornado went from 11.5 to 6.4 ms with the same picture. NVK on GM20B reports subgroups of
  32 with ballot and shuffle in the fragment stage; build the shader twice and check
  `VkPhysicalDeviceSubgroupProperties` at start.
- Never scissor a full-screen resolve to a small box on NVK (450 to 1,700 ms per frame).

## Frame pacing (where release bugs were)

- Pace against real time at VBlank-out: `target = start + paused + guest_time`.
- Write off lateness beyond one refresh, or the game sprints after a slow stretch and the sound
  speeds up.
- Cap how far ahead the guest may get (two refreshes) and sleep the rest. SA-nx 0.5.1 ran
  uncapped once a second ahead (60 to 90 fps reported).
- 60 fps games: low latency only, every frame shown (`PORT_PACING_CHOICE OFF`). Smooth showed
  35 of Crazy Taxi's 58 frames a second on the PC. The FPS counter counts frames the game drew,
  with speed beside it (`30 FPS 1.00X`).

## Clocks

- The port menu has CPU (stock, 1224, 1581, 1785), GPU and memory rows, through clkrst, applied
  only with focus, released on exit. Skipped entirely when Horizon OC's `hoc:clk` runs.
- sys-clk profiles override the menu: a player's "overclock does nothing" usually means one.
  Every perf line carries the real clocks (patch 0032), so the log says which.
- Release default: the smallest step that holds full speed (1224 MHz for CT, ZR and CT2).

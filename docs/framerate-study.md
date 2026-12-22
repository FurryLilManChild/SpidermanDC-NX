# 60 fps: what the game allows, and LSFG

**Later on 2026-12-22: 60 pictures a second without touching the logic (patch 0067).** The logic stays at 30 and the
drawing runs twice, half way and in place, so none of the per-pass movement below has to be corrected. On the PC the game's
speed is the same as at 30 and every refresh shows a new picture. What is left is the cost on the Switch, at the
edge at stock by estimate, and what still moves at 30 (webs, particles, effects, HUD). LSFG stays the second choice.
Runs and numbers: `docs/progress-log.md`. The rest of this page is the way there.

**Measured on 2026-12-22 (PC, same recorded input): a true 60 is not a small change.** The part below this
section was written before any run, and its "most of the game moves by time" is wrong for the player.

| | 30 (as shipped) | 60 trial | Runs |
|---|---|---|---|
| Passes of the loop | one in two refreshes | one a refresh | w_base, w_sixty |
| Running | 10.0 units a refresh | 20.0 | refreshes 9164 to 9212 |
| Moving in a jump | 18.8 units a refresh | 37.5 | refresh 9980 |
| Scripted scenes | 20 fps | GAME OVER: he runs off the first roof | p_base, p_sixty |

- The player's speed is added once a pass, whatever the step at +0x80 says. Enemies, webs and the
  timer were not measured.
- The word at the player object +424 is set in scripted scenes. With the wait kept while it is set, the scene matched
  the original exactly (q_sixty_152: same position, same frame count); play was still twice as fast.
- **What it would take**: correct every per-pass movement, for the player and each kind of enemy and object. Large, and
  each one can go wrong on its own. No estimate.
- **So LSFG is the nearer way to a smoother picture**: it leaves the game at 30 and its logic untouched.
- Kept from the trial: the clock jump over the loop's spin (always on). Its gain on the Switch is not measured yet.

Read on 2026-12-22 from `1ST_READ.BIN` (disassembly), switch-test7's log and profile (stock clocks) and the
owner's other ports' notes. Nothing here has been run yet: every "should" is a reading of the code.

## In short

- **A true 60 looks possible.** The level loop holds 30 by waiting, not because the game needs the time,
  and most of the game moves things by elapsed time.
- **Stock clocks are the hard part**: the game thread's real work is about 15 to 18 ms a frame (an estimate, below) and
  60 leaves 16.7.
- **Try true 60 on the PC first; LSFG second.** The trial is small, and its result decides whether LSFG is wanted.

## How the game holds 30

One pass of the level loop 0x0C062780 waits twice:

1. In the loop: 0x0C0B12A0 spins until the refresh counter 0x8C202D98 has moved.
2. In the picture flip 0x0C18D000: Sega's library (0x0C016C60) waits for the next refresh.

So a pass is two refreshes. The console agrees: in play "30.0 renders/s", with the second wait alone taking "50%" of
guest time ("idle: 4394 waits skipped, 2470 ms of guest time (49%)"), which is one refresh in two.
The loop can also add a refresh for some levels while the player object's word at +424 is set. What that
word means was not worked out.

Without the first wait, a pass whose work fits one refresh should flip at 60, and one that does not
should fall back to 30, as the library already does.

## Does the game move by time or by frame?

- **By time, mostly.** Each object keeps its last time (+0x7C) and the refreshes since then (+0x80), from the
  clock 0x8C202DA0. About 215 functions read that step (a pattern search, so approximate), 124 of them in the enemy and
  level object code. The game's own hidden fps counter prints 60 divided by it.
- **By frame, some.** 47 functions read the two frame counters (0x8C1CB8C0, 0x8C1CB7FC); 33 of them were not seen
  reading the step. At 60 those would run twice as fast: blinking, staggered enemy thinking, some effects. Counting
  60 as half frames for them is one way to correct it.
- **Unknown.** Code that adds a fixed amount per call and reads neither. Only a run shows it.
- The shipped level loop never gives a step of 1, so rounding at that step was never tested by the
  developers either.

## What it costs at stock

| | 30 now | 60 needs | Stock, from switch-test7 |
|---|---|---|---|
| Game thread | 57 to 72% busy in play | under 16.7 ms a frame | 19 to 24 ms a frame, of which about a fifth is the spin of wait 1: about 15 to 18 ms of work |
| GPU at 1.5x | 7 to 13 ms | under 16.7 ms | fits outside heavy effects |
| GPU at 2x | 13 to 18 ms, more in heavy effects | under 16.7 ms | does not fit reliably |

- The spin: 9,047 of 75,209 samples at full speed (12.0%), 22% of those not asleep. The menus are in those samples, so
  the split for play alone is an estimate.
- So 60 at stock would hold in light scenes and drop in busy ones without more CPU work; 1224 MHz should
  hold more. A guess until measured.
- **A gain for everyone**: jumping the clock over that spin, as the idle skip does for the other wait, should
  free about 12% of a core at 30 with nothing changed on screen. It saves power; it does not speed up slow scenes, which do
  not spin.

## The trial (small, PC first)

Steps 1 and 2 are written (patch 0064, `--refresh-wait`), not compiled or run.

1. Skip the clock over wait 1 (always; no change in what is shown).
2. A 60 FPS row, off by default, with the loop's addresses in port.cmake: drop wait 1 in levels only.
3. Same recorded input at 30 and 60: the distance walked, a jump's height, the timer, enemy timing, web swinging,
   the camera. Correct the frame counters by what differs.
4. Then the Switch, at 1.5x.

## LSFG

- **What it does**: makes a picture between two real ones. The game still runs at 30, so it looks smoother but does not
  respond faster. It has to hold each real picture back, at least about 17 ms at 30, and fast motion
  and the HUD can smear.
- **Cost, measured on the Switch by another port on the ultimate base** (Beautiful Katamari, handheld): 7.39 ms of GPU a
  real frame, 5.13 ms after its later work. On top of 13 to 18 ms at 2x that is about 18 to 23 of the 33 ms:
  room for LSFG with 2x, outside heavy effects.
- **It does not mend drops**: it needs a steady 30.
- **Those ports' code cannot come here**: lsfg-deko3d is GPL-3.0 and draws through deko3d; this port is GPL-2.0 and draws
  through Vulkan. Their shader cache is deko3d's too.
- **What can**: lsfg-vk's version 1 is MIT and Vulkan (the framegen library in the lsfg-vk-android fork).
  Version 2 is CC BY-NC-ND, so not usable. Version 1 needs VK_EXT_robustness2; our NVK library names it, but
  whether the Switch's GPU offers it is not checked.
- **Shaders**: from each player's own Lossless Scaling, converted on their PC, never shipped.
- **Work**: much more than the 60 trial. A new shader converter step, the compute passes, a present that shows two
  pictures a frame evenly, a menu row. No estimate until the trial is done.

## Recommendation

| Result of the trial | Then |
|---|---|
| 60 plays right and stock nearly holds it | Finish true 60; LSFG not needed |
| 60 plays right but needs an overclock | 60 as an option for overclocked players, LSFG for stock at 2x |
| Too much of the game counts frames | LSFG |

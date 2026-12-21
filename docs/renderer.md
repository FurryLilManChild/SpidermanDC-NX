# The renderer: Vulkan (NVK) on the Switch, and why not deko3d (yet)

Every Dreamcast port so far (SA-nx, CTDC-nx, ZombieRev-nx, CT2-nx) draws through dream-recomp's
Vulkan renderer, on Mesa's NVK driver on the Switch and the system driver on the PC. This page
re-checks that choice against deko3d, the other API the Switch ports use, with the evidence the
four ports collected. Short answer: **Vulkan stays the default**, deko3d is a planned experiment
with a clear trigger (below), and nothing in the ports' numbers says it would make any of them
faster today.

## What the renderer has to do

The Dreamcast's PowerVR2 (CLX2) is a fixed-function tile renderer with no transform stage: the
SH-4 transforms every vertex (that is game-thread work, not renderer work), and the GPU receives
screen-space polygons through the Tile Accelerator (TA). So the Switch renderer:

- decodes the TA display list and PVR registers the game thread hands over (0x200 bytes of
  registers and the stream, per render),
- decodes textures from video memory (twiddled, VQ, palettes, stride textures, mipmap chains) into
  a texture cache keyed by address, format and TSP sampler bits,
- draws opaque, punch-through and translucent lists, the last one sorted per pixel (as the
  hardware does), per triangle or per strip,
- presents the 640x480 picture (or 1.5x / 2x) letterboxed or stretched.

Its shaders are a **small fixed set** compiled to SPIR-V at build time by glslc: geometry
(vertex and fragment), the per-pixel translucency gather and resolve, present, and the menu
triangle. Nothing is generated from game state at run time. Pipeline variants (blend, depth,
cull) are keyed and listed in `<id>_pipelines.bin` on the SD card and built at launch.

## The two candidates on the Switch

| | Vulkan through NVK | deko3d |
|---|---|---|
| What it is | Mesa's open Vulkan driver for NVIDIA, built for Horizon (ghcr.io/danfromtico/switch-dev-legacy-vulkan, MIT) | fincs's thin, Switch-only API close to the hardware (devkitPro) |
| Shaders | SPIR-V compiled by NVK's NAK compiler when a pipeline is built | DKSH compiled offline by uam, loaded as-is |
| State | Pipeline objects per state combination (built at launch from the key list) | Dynamic state, no pipeline objects |
| CPU cost per draw | Higher (driver validation, descriptor and pipeline machinery) | The lowest of any Switch API |
| PC build | The same code runs on Windows | Switch only: the PC would keep Vulkan, so two back ends |
| Status in the ports | Shipped in four releases, with every fix below | Only in SA-nx's probe NRO (`tools/probe/probe_dk.cpp`) |

`switch-port-base` says to pick deko3d first when a game's shaders are known ahead of time, since
its CPU cost is lowest, and Vulkan when a proven Vulkan renderer for that console saves a lot of
work. A Dreamcast port is the one case that meets both conditions: its shaders are fixed and
known (deko3d's best case), and there is a proven Vulkan renderer with four ports of fixes in it.
So the choice comes down to measurements, below.

## What the ports measured

**GPU time, the same shader on both APIs (SA-nx Stage 1 probe, 2026-10-31).** SA-nx built a probe
NRO (`tools/probe/`) that ran the per-pixel translucency resolve, the renderer's most expensive
shader, through NVK and, from the same GLSL compiled by uam, through deko3d, on lists dumped from
real captures, with CPU 1785, GPU 768 and memory 1600 MHz:

| Scenario | NVK | deko3d |
|---|---|---|
| Character select lists, test12's resolve | 1.19 ms GPU (2.03 ms wall) | 1.57 ms wall |
| Character select, test10's resolve (arrays) | 1.02 ms | 6.79 ms wall (uam handles the arrays worse) |
| Emerald Coast lists | 0.51 ms | 0.70 ms |

Pictures matched between the APIs. NVK was as fast or faster on the GPU side. SA-nx's plan
("Stage 2, a deko3d renderer, only if the probe backs it") was dropped on this evidence.

**The one NVK trap was ours, not the driver's.** Character select at 1.5 fps on the Switch only:
the resolve's full-screen triangle scissored to a small box cost 450 to 1,700 ms per frame on
NVK. Resolving the whole target instead costs about 1.3 ms (SA-nx switch-test14). Found with the
capture replayer (`tools/replay/`) in two runs after six builds of guessing. It is fixed in the
base (patch 0018 and later).

**Where the time goes in play.** Every port's slow stretches are game-thread bound, not renderer
bound:

| Port | Game thread in slow stretches | Render thread (core 0) | GPU per render |
|---|---|---|---|
| SA-nx 0.5.0 | saturated at stock in heavy stages; vertex transforms and the TA path | 11 to 16% busy (switch-test13) | about 1.9 ms in Emerald Coast |
| CTDC-nx test10 | 86% or more busy at stock, 0.90x | not the limit | not the limit |
| ZombieRev-nx 0.5.0 | 80 to 93% at stock, 0.96x to 1.00x | 35 to 49% at 1.5x | 0.4 to 1.8 ms at 1x, 3.1 to 3.9 ms at 1.5x |
| CT2-nx test2 | 85 to 93% | 45 to 60% (decode 1.0 to 1.7 ms, guard band 0.4 to 0.7, draw 5 to 8.6 ms a render) | 1.2 to 2.8 ms at 1x, 4 to 5.5 ms at 1.5x |

The render thread runs beside the game thread on its own core, so making it cheaper does not
make a game-thread-bound port faster (`switch-port-base`: "a faster renderer does nothing for a
game-thread-bound port"). The two renderer costs that do land on the game thread are small and
API-independent in kind:

- the swapchain present IPC: about 3.4% (CT2-nx) to 4% (CTDC-nx) of the game thread. deko3d's
  present also goes through vi IPC; moving the present off the game thread fixes it on either API.
- the game thread waiting for the render: removed by the no-wait present (patch 0027, 0040).

## Decision

1. **Vulkan (NVK) is the base's renderer**, on the Switch and the PC alike. One renderer, one set
   of fixes, picture bugs reproduce on the PC and offline (rcap on lavapipe), and every capture
   tool works.
2. **deko3d is the planned second back end for the Switch**, behind the same renderer front end,
   to be built when a port shows either:
   - the render thread above about 70% of its core at the resolution players use (CT2-nx is at
     45 to 60% at 1x; 1.5x and 2x push it up), or
   - render-thread CPU time limiting 1.5x or 2x where the GPU still has room (the per-pass GPU
     timestamps tell which).
   The Vulkan-specific code that would need a deko3d twin is `render/src/vk/` (about 4,000 lines:
   offscreen, renderer, present, texture cache, window and Switch window, context, resources);
   the display list, texture decode, guard band and menus are API-free already.
3. **Before building it, measure it**: the frame probe (`tools/frameprobe`, written 2026-12-19,
   not yet built or run) replays whole captured frames through both APIs and logs render-thread
   CPU time per frame, the number the SA-nx probe never took. That decides it in one console run.

## The frame probe (tools/frameprobe)

What it compares, on one Switch core (core 0, the render thread's in the port) at the port's
first-run CPU clock (1224 MHz for Crazy Taxi 2), GPU and memory clocks as found and logged:

- **NVK**: the port's own renderer, `vk::Offscreen` and `vk::Renderer`, set up as the game sets
  them up for a per-triangle port (`sort_triangles`, no per-pixel pass).
- **deko3d**: `frameprobe_dk.cpp`, the same frame written for deko3d: the same guard band cut,
  texture decoder, sampler choice, vertex layout, draw order, per-triangle sort and shaders
  (`geometry.vert` and `geometry.frag` compiled by uam from the same GLSL). Where Vulkan binds a
  pipeline when the state key changes, it binds deko3d's state objects; where Vulkan binds a
  descriptor set per polygon, it binds a texture per polygon; push constants become
  `dkCmdBufPushConstants` into one uniform block.

Per capture it logs, for each API, the median and 90th percentile over 60 frames in four
interleaved rounds: **cpu** (`render()`: guard band, textures, recording, submission), **wait**,
**gpu** (timestamps) and wall time; the first frame apart as cold (texture decode and upload,
NVK's pipeline builds); the display list decode, which both share; and how many pixels of the
two pictures differ. The last line is deko3d's render-thread CPU as a share of NVK's.

How to read it against the trigger above: the render thread's share of its core in play is the
CT2-nx log's render line (decode plus draw), of which the probe's **cpu** is the API part. If
deko3d's cpu is a small fraction of NVK's and NVK's cpu is a large part of the render thread, the
second back end is worth its 4,000 lines; if the two are close, or the render thread has room
at the resolution players use, it is not.

Running it: captures from the PC build (F11, or `tools/win/boot_test.ps1 -CaptureEvery N`) at
busy moments; `tools\win\build_switch.ps1 -Probe` (or `PROBE=1 switch/docker_build.sh`; builds only the probe, no game code); copy
`out/sd/switch/<id>/frameprobe.nro` and the captures (into `frameprobe/` beside it) to the SD
card; run it from the homebrew menu; send back `frameprobe.txt`.
4. If deko3d ships, it follows `switch-port-base`'s rules: every DKSH compiled offline and
   shipped in the NRO (the fixed shader set makes this complete, with no uam on the console), a
   menu choice between the two back ends with an automatic fallback, and same-NRO captures to
   compare them pass by pass.

## NVK rules every port follows

- glslc must be on the build machine. Without it dream-recomp silently builds no renderer and the
  Switch launcher stops at "this build has no renderer" (CTDC-nx switch-test1 and 2).
  `switch/build.sh` refuses such a build.
- One mutex around every vkQueueSubmit, vkQueuePresentKHR, vkQueueWaitIdle and vkDeviceWaitIdle
  once more than one thread touches the queue (CTDC-nx patch 0027).
- A menu or anything else drawn through the CPU path waits for the render in flight first
  (CTDC-nx switch-test6 faulted in Mesa's end of render pass; patch 0028).
- Never scissor a full-screen resolve to a small box (above).
- Build every pipeline variant at launch from the key list on the SD card.
- Huge off-screen polygons (screen coordinates in the millions) make the GPU's single-precision
  depth interpolation pick the wrong one of two near-equal surfaces: cut them at a guard band
  in double precision first (CT2-nx patch 0038, the road and building flicker).
- Libraries: `libvulkan.a` plus its libexpat and libzstd from the danfromtico image; devkitPro's
  `libSDL2.a` pulls in EGL, so link `switch/src/egl_stubs.c` instead of Mesa's libEGL.

## Per-pixel translucency on the GM20B

From `switch-port-base` (SonicAdventureRe-nx's measurements; not yet tried in dream-recomp's
gather shader, see `docs/optimization-guide.md`): take list slots one atomicAdd per subgroup
(ballot on non-helper invocations, find the lowest, shuffle the base), write each fragment as
one uvec4 store, and blend single-fragment pixels without a sort. The Windy Valley tornado went
from 11.5 to 6.4 ms of GPU time with the picture identical.

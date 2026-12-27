# The base's documentation

## Where to start

| You want to | Read |
|---|---|
| Start a port of a new Dreamcast game | [porting-a-dreamcast-game-prompt.md](porting-a-dreamcast-game-prompt.md), then [best-practices.md](best-practices.md) |
| Bring an existing port up to the base, or a port's fixes into it | [syncing-a-port-prompt.md](syncing-a-port-prompt.md) |
| Run the PC build-and-test loop (the agent's) and hand Switch tests to the owner | [pc-test-loop.md](pc-test-loop.md) |
| Make a port faster | [optimization-guide.md](optimization-guide.md) |
| Understand the renderer choice (Vulkan vs deko3d) | [renderer.md](renderer.md) |
| Know what a patch does, where it came from, and how to switch it | [patches.md](patches.md) |
| Check whether an earlier port covered your game's engine | [game-notes.md](game-notes.md) |

## Every page

| Page | What it is |
|---|---|
| [porting-a-dreamcast-game-prompt.md](porting-a-dreamcast-game-prompt.md) | A fill-in prompt for a coding-agent session: the whole order of work from kickoff to release |
| [syncing-a-port-prompt.md](syncing-a-port-prompt.md) | Prompts for moving work between a port and the base in both directions |
| [best-practices.md](best-practices.md) | The rules the four ports learned: disc and config, the patch set, builds, the Switch, picture bugs, testing and release |
| [pc-test-loop.md](pc-test-loop.md) | Who does what: the agent's PC loop (`build_pc.ps1`, `run_pc.ps1`, `read_run.py`), Switch tests by hand; from Chansey's base |
| [optimization-guide.md](optimization-guide.md) | Profiling on the console and the changes that took the ports from 0.3x to full speed, with numbers |
| [renderer.md](renderer.md) | Why Vulkan on NVK, the measurements against deko3d, the trigger for a deko3d back end, NVK rules |
| [pgo.md](pgo.md) | A profile-guided Switch build: record a play session, merge the counts, build with them |
| [patches.md](patches.md) | Every dream-recomp patch: what, from which port, evidence, switch; SA-nx's work not yet in the base |
| [game-notes.md](game-notes.md) | Sonic Adventure, Crazy Taxi, Crazy Taxi 2, Zombie Revenge: discs, code, VBR, idle skips, quirks |
| [changelog.md](changelog.md) | One line per port folded into the base |

## Elsewhere

- Each port's own `docs/progress-log.md` holds the evidence for every claim here: SA-nx, CTDC-nx,
  ZombieRev-nx, CT2-nx (links in [game-notes.md](game-notes.md)).
- dream-recomp's own `docs/` and its `.claude/skills/dream-recomp` (rules that bind every port).
- [renut_nx_ultimate_base](https://github.com/ChanseyIsTheBest/renut_nx_ultimate_base): the Xbox
  360 base this one is modelled on.

## Keeping these pages

- A claim carries its source: the port and build, or the measurement.
- When a fix moves into the base, its row goes in patches.md and its line in changelog.md in the
  same commit.
- No em dashes.

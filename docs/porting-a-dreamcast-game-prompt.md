# Prompt: port a Dreamcast game to the Switch

A fill-in prompt for starting a new port in a coding-agent session (Claude Code or similar).
Replace each placeholder, then paste the whole block into a new session. You make the GitHub
repo and the folder; the agent sets up the local repo. It starts from this
repository, DreamBase-NX: dream-recomp with the four ports' patch set, a generic Switch layer, the
PC scripts and the tools, with Crazy Taxi 2 as the worked example.

The prompt assumes this split: **the agent writes all code, scripts and configs, and runs the
PC build-and-test loop itself (docs/pc-test-loop.md); it also builds the Switch NRO. You test the
NRO on your Switch by hand and send the logs back.** Change the "Who does what" lines if yours
differs.

| Placeholder | What it is | Example (the Zombie Revenge port) |
|---|---|---|
| `<GAME>` | The game's name | Zombie Revenge |
| `<ID>` | Game id: lower case, digits, `_`. Names the SD folder and every file | `zombierev` |
| `<APP>` | The port's name (repo, logs, NACP author) | `ZombieRev-nx` |
| `<REPO_DIR>` | Your folder for the new port's repo (it may already hold `assets\`) | `C:\ZombieRev-nx` |
| `<REPO_URL>` | The port's GitHub repo, made by you on GitHub (the agent sets up the local copy) | `https://github.com/you/ZombieRev-nx` |
| `<DISC>` | Your own dump: a .chd, or a .gdi with its tracks | `C:\ZombieRev-nx\assets\Zombie Revenge (USA).chd` |
| `<BASE_DIR>` | Your copy of DreamBase-NX | `C:\DreamBase-NX` |
| `<GIT_IDENTITY>` | Name and email for commits (a noreply address) | `you <id+you@users.noreply.github.com>` |
| `<FRAME_RATE>` | The game's frame rate in play, if known | 60 |

```text
Port the Dreamcast game <GAME> to PC and the Nintendo Switch with dream-recomp static
recompilation, starting from DreamBase-NX at <BASE_DIR>. The Switch port is the goal; the PC build
is the development step before it.

Who does what
- You write all code, scripts and configs, read every log, and commit. I write no code.
- The PC is yours: build with tools\win\build_pc.ps1 and test with tools\win\run_pc.ps1 yourself,
  read each run's summary.txt and sheet.png, fix, and run again, without asking me each time
  (<BASE_DIR>\docs\pc-test-loop.md). Building or running third-party code (dream-recomp and its
  tools) needs my OK once per session: say what will run, then go. Stop only for decisions that
  change what a player sees or hears, a push, a release, or a Switch test.
- The Switch is mine, by hand: you build the NRO with tools\win\build_switch.ps1 and check it; I
  copy it to the SD card, play, and drop the logs in <REPO_DIR>\out\sd\switch\switchlogs. Never
  try to control the console or its folders. Give me numbered steps, with any command in the form
    powershell -ExecutionPolicy Bypass -File tools\win\<script>.ps1
- Read logs before asking me anything.
- Commit as <GIT_IDENTITY>. Never push without asking. Never commit game data.
- No em dashes anywhere (chat, docs, commits). No decorative emoji.

Inputs
- Disc: <DISC>. Game id <ID>, port name <APP>, repo folder <REPO_DIR>, GitHub repo <REPO_URL>.
- Base, read-only: <BASE_DIR>. Copy its files (not its history) into <REPO_DIR>, keep the
  dream-recomp submodule on the base's pinned commit, and record the base commit you started from
  in docs/upstream.md.

Read first, in this order
1. <BASE_DIR>\README.md, CLAUDE.md, docs\README.md.
2. docs\best-practices.md and docs\patches.md (every patch, its source and switch).
3. docs\optimization-guide.md, docs\renderer.md, docs\game-notes.md.
4. dream-recomp's own skill and rules: dream-recomp\.claude\skills\dream-recomp, and its docs\
   (notes on specific titles: read any that cover this game's engine).

Rules that bind the whole port
- Native, not emulated: game functions are host functions with real calls and returns, game
  memory is plain memory, only hardware registers go through the hardware layer. With every build
  you ask me to run, list what is still emulation-style and what is native, piece by piece, with
  its cost in the latest profile. When the machinery costs more than the game's own code, the plan
  replaces machinery instead of tuning it.
- dream-recomp stays pinned. Its changes are patches: the base's set first (0001 to 0042), then
  this port's own from 0100. Recut with tools\recut_patches.sh, always with --binary. Every
  emitter change gets a differential test. No Sega SDK text anywhere.
- Never send me a Switch build without the renderer (switch/build.sh refuses one). Check the NRO's
  size, its Vulkan symbols and its version string, and keep the ELF of every build you send.
- A visual bug starts with a frame capture (F11, or -CaptureEvery N), redrawn offline with
  tools\rcap, before any theory.
- Profile on the Switch, split by speed, before choosing an optimization. Measure each change on
  its own, three or more A/B rounds at the same heavy spot, and say when a gain is a guess.
- Frame pacing is this game's decision: a 60 fps game shows every frame (PORT_PACING_CHOICE OFF).
- Logs: keep docs\progress-log.md, newest first, one entry per session with evidence (what
  broke, the cause, the fix, the numbers). Never claim a fix worked without the log line that
  shows it.

Step 1: kickoff (one session, no builds)
- Set up the local repo yourself; I do not clone it. <REPO_DIR> may already exist and hold
  assets\ with the disc, so do not clone over it: git init there, add <REPO_URL> as origin,
  fetch, check out main (keep what GitHub's first commit holds), and write .gitignore before
  the first commit so assets\, extracted files and generated code stay out. git status before
  every commit.
- Look for prior art for this game: a decomp, a PC recomp, another Switch port, other dream-recomp
  ports. Check every license; never copy code from a repo with none. Write docs\upstream.md.
- Copy the base into <REPO_DIR>. Make the game folder:
    python tools\new_port.py <ID> "<GAME>" --app <APP>
  Remove games\crazytaxi2 from the copy (it is the base's example). Update README.md and
  CLAUDE.md for this port (CLAUDE.md: who does what, hard rules, layout, disc facts).
- Read the disc with dcdisc (it needs libchdr for a CHD: ask me before building it). Record the
  product number, version, date and each track's SHA-1 in CLAUDE.md. If it is a Windows CE title,
  stop and tell me: those need a Windows CE layer the base does not have yet.
- Extract with tools\extract_resumable.py if one pass does not fit your time limits. Record
  1ST_READ.BIN's size and SHA-1.
- Run dcdisc scan. Look for code outside 1ST_READ.BIN, compressed modules included
  (tools\prs_extract.py), and for an earlier port on the same engine (docs\game-notes.md: match
  its interrupt stubs and wait loop bytes in this 1ST_READ.BIN).
- Write games\<ID>\<ID>.toml from dcdisc new-game's output, with the VBR stubs as no_fold
  relocations at THIS game's VBR (do not assume Crazy Taxi's), and overlays for any code files.
- Write docs\design.md: the goal (native execution), what is known about the game (code size,
  frame rate <FRAME_RATE>, code families and load addresses), a table of each piece (code
  generation, threads, interrupts and timing, GPU front end, Switch renderer, audio, input,
  saves, port menu) with the plan and what it borrows from the base, the phases, and the open
  decisions for me (frame pacing, translucency row, release clock). Give me a short summary in
  chat and wait for my go-ahead.

Step 2: PC boot loop (yours, docs\pc-test-loop.md)
- You run build_pc.ps1 -Game <ID>, then run_pc.ps1 -Game <ID> -Name bootN, and read
  out\pc_runs\bootN\ (summary.txt, sheet.png, report.txt, suggested.toml). Merge suggested seeds
  and relocations into the toml with their evidence, build, and run again. Get past menus with
  -Press, and record a run (-Record) once a scene is reached, to replay it after.
- Keep going until the report shows 0 untranslated call targets in normal play (or each
  remaining one explained) and the screenshots show the game playing. Then tell me where it
  stands, with the run names.
- When a build breaks right after merging suggestions, back them out first.
- Crashes and wrong behaviour: --replay, DREAM_INTERP_RANGE / DREAM_INTERP_FUNCS bisection,
  build_pc.ps1 -Trace and trace_run.ps1 (always with an end cycle). Expect shared epilogues,
  task yields through jmp @r0 and longjmp: most crashes are the translator misreading one.

Step 3: first Switch build
- Fill in games\<ID>\port.cmake: the names, PORT_FIRST_RUN_CPU_MHZ 1224, pacing and
  translucency per the design review, PORT_LAUNCH_ARGS (--whole-game; the idle skip once found).
- You build it with tools\win\build_switch.ps1 -Game <ID> (devkitPro for Windows; the first run
  fetches NVK into .deps\nvk-sdk), or in a cloud machine with switch/docker_build.sh (pulling
  the image needs my OK). Before handing it to me: the renderer on and glslc found, the NRO's size and strings, the
  launcher arguments against the launcher's option parser, the SD paths all under
  sdmc:/switch/<ID>/ with none from another game.
- Hand it over with what you checked, numbered SD card steps, and what to look at.

Step 4: speed
- From the first Switch profile: find the wait loop (hot __resume function at full speed,
  dream-translate disasm) and add the idle skip. Then follow docs\optimization-guide.md top to
  bottom, measuring each change on its own.
- Settle the release clock from saturated readings at stock and 1224 MHz.

Step 5: coverage and release
- A coverage checklist from the game's manual (look up the modes and options; do not list them
  from memory), as few launches as possible, logs copied after each session.
- Release build: RELEASE=1, PORT_VERSION set (I pick the number), checked in the NRO. Zip as
  docs\best-practices.md says, release notes with sha256s and the disc hash. Clean-install test
  on my Switch. I publish the release and make the repo public myself.

Step 6: give back to the base
- Write docs\base-candidates.md: each fix or tool this port made that another port would want,
  with its evidence, as docs\syncing-a-port-prompt.md describes.
```

## Notes on using it

- **One session or several.** The four ports each took several sessions: kickoff and PC boot in
  one or two, the Switch phase over a few more. Start each later session with "read CLAUDE.md
  and docs\progress-log.md, then continue".
- **Cloud or local builds.** Both builds run on your PC: the PC build with Visual Studio's tools
  and SDL3 (`tools\win\setup_pc.ps1` installs what is missing), the Switch build with devkitPro
  for Windows (`tools\win\build_switch.ps1`; NVK, which devkitPro does not ship, comes from
  `tools/fetch_nvk.py`). An agent in the cloud can build the Switch NRO itself in Linux
  (`switch/docker_build.sh` in ghcr.io/danfromtico/switch-dev-legacy-vulkan plus glslc).
- **Bridge limits.** If the agent reaches your PC through a device bridge with a per-call time
  limit, extraction and large copies need resumable passes (`tools\extract_resumable.py`) and
  files over the bridge limit need splitting.

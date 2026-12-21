# Prompt: sync a port with the base, both ways

Two directions, one prompt each. **Down**: bring an existing port up to the base's newest patch
set and Switch layer. **Up**: fold a port's own fixes into the base so the next port starts with
them. Fill in the placeholders and paste the block into a session working in the port's repo (or
the base's, for "up").

| Placeholder | What it is | Example |
|---|---|---|
| `<PORT>` | The port | ZombieRev-nx |
| `<PORT_DIR>` | Its repo folder | `C:\ZombieRev-nx` |
| `<ID>` | Its game id | `zombierev` |
| `<BASE_DIR>` | Your copy of DreamBase-NX | `C:\DreamBase-NX` |

## Down: a port takes the base's newest work

```text
Bring <PORT> (<PORT_DIR>, game id <ID>) up to DreamBase-NX's newest commit (<BASE_DIR>).
Same working rules as the port's CLAUDE.md. Do not push without asking.

1. Read <BASE_DIR>\docs\patches.md and <BASE_DIR>\docs\changelog.md. Note the base commit the port
   last synced from (<PORT_DIR>\docs\upstream.md) and list every base change since.
2. Compare the port's patches\dream-recomp\ with the base's by file hash. Expect: identical
   0001..00NN, the port's own game-specific ones, and the base patches the port lacks.
3. Rebuild the port's set as: the base's whole set, then the port's own patches renumbered from
   0100. Replace the port's hand-edited SD folder, banner, pacing and translucency patches (its
   0025, 0026, 0039 or the like) with games\<ID>\port.cmake values (base patch 0042). Check the
   new set applies in order to a clean copy of the pinned dream-recomp.
4. Move the port to the base's layout where it differs: CMakeLists.txt with DREAMBASE_GAME,
   games\<ID>\port.cmake and CMakeLists.txt, the generic switch\src\switch_main.cpp (carry over
   any of the port's own changes to it as a diff, and say what each is), the tools\win scripts.
5. Compile-check everything you can before asking me to build. Then a PC build and boot test,
   and a Switch build, with what changed listed and what to look at in the test.
6. Record the base commit synced to in docs\upstream.md and a progress-log entry with the
   results.
```

## Up: the base takes a port's work

```text
Fold <PORT>'s fixes into DreamBase-NX (<BASE_DIR>), from <PORT_DIR>.

1. Read <PORT_DIR>\docs\progress-log.md since its last sync and its docs\base-candidates.md if
   there is one. List each fix or tool with: what it does, the evidence it worked (log lines,
   measurements), whether it is game-specific, and whether it can change another game's
   behaviour.
2. Game-specific values (addresses, names, defaults) never go into a base patch: they become a
   port.cmake value or a launcher argument with the old behaviour as default.
3. Behaviour that is right for one game and wrong for another goes in off by default, with a
   switch, and a line in docs\patches.md saying why.
4. Each fix becomes one numbered patch after the base's last, cut against the base's applied set
   (tools\recut_patches.sh). Emitter changes bring their differential test.
5. Update docs\patches.md (one row per patch: what, from, evidence, switch), docs\changelog.md
   (one line for this port), and any guide the fix changes (optimization-guide.md,
   best-practices.md, game-notes.md).
6. Compile-check, then ask me for a build of the base's example game to confirm nothing changed
   for it, before committing.
```

## The first "up" job: SA-nx

Done 2026-12-19 as patches 0043 to 0048 (`docs/patches.md`, "SA-nx's later work"). How, for the
next port that ran ahead of the base: find the port commit whose patch set equals the base's at
the fork (by hash), build three branches in a scratch repo from the pin (the fork's applied set,
the base's applied set, and the port's applied set at each later commit), cherry-pick the
port's commits onto the base one by one, settle each conflict keeping both sides' intent, move
game-specific defaults into port.cmake, and cut one patch per feature from the result.

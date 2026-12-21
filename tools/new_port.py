#!/usr/bin/env python3
"""DreamBase-NX: start a new game folder from games/_template.

    python tools/new_port.py <id> "<Title>" [--app <Name>-nx]

Writes games/<id>/port.cmake, games/<id>/CMakeLists.txt and a games/<id>/<id>.toml skeleton.
The toml's real content comes from `dcdisc new-game` on your own disc (docs/porting-a-dreamcast-
game-prompt.md, step 3); this skeleton only marks the sections. Refuses to overwrite a folder.
"""
import argparse
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

TOML = """# {title}: <region>, <product number> <version> (read from IP.BIN)
# Replace this skeleton with dcdisc new-game's output, then keep notes with evidence beside every
# seed and relocation (run, call count, how it was found). Nothing from the disc is ever committed.

[game]
id = "{id}"
title = "{title}"

[disc]
image = "../../assets/<your dump>.chd"

[binary]
path = "extracted/fs/1ST_READ.BIN"
load_address = 0x8C010000
link_address = 0x0C010000
entry = 0x8C010000

[functions]
# Seeds from boot reports (suggested.toml), each with its evidence.
extra = []

# Interrupt and exception stubs the startup copies to VBR+0x100/0x400/0x600 (no_fold
# relocations), and code files loaded from the disc as overlays ([[relocations]] with file =).
# See docs/porting-a-dreamcast-game-prompt.md, "Configuring code".
"""


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("id", help="game id: lower case letters, digits and _ (names the SD folder)")
    ap.add_argument("title", help="the game's name as players see it")
    ap.add_argument("--app", help="the port's name, default <Title without spaces>-nx")
    a = ap.parse_args()
    if not re.fullmatch(r"[a-z0-9_]+", a.id):
        print("error: the id must be lower case letters, digits and _", file=sys.stderr)
        return 1
    dest = ROOT / "games" / a.id
    if dest.exists():
        print(f"error: {dest} exists; not overwriting", file=sys.stderr)
        return 1
    app = a.app or re.sub(r"[^A-Za-z0-9]", "", a.title) + "-nx"
    tpl = ROOT / "games" / "_template"
    dest.mkdir(parents=True)
    port = (tpl / "port.cmake").read_text(encoding="utf-8")
    port = port.replace('set(PORT_APP "<Game>-nx")', f'set(PORT_APP "{app}")')
    port = port.replace('set(PORT_SD_FOLDER "<Game>-nx")', f'set(PORT_SD_FOLDER "{app}")')
    port = port.replace('set(PORT_TITLE "<Game>")', f'set(PORT_TITLE "{a.title}")')
    port = port.replace("# <Game> (", f"# {a.title} (", 1)
    (dest / "port.cmake").write_text(port, encoding="utf-8", newline="\n")
    cm = (tpl / "CMakeLists.txt").read_text(encoding="utf-8").replace("<Game>", a.title).replace("<id>", a.id)
    (dest / "CMakeLists.txt").write_text(cm, encoding="utf-8", newline="\n")
    (dest / f"{a.id}.toml").write_text(TOML.format(id=a.id, title=a.title), encoding="utf-8", newline="\n")
    print(f"made games/{a.id}/ ({app}). Next: extract the disc and run dcdisc new-game (the porting prompt, step 3).")
    return 0


if __name__ == "__main__":
    sys.exit(main())

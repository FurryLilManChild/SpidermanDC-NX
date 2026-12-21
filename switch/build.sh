#!/usr/bin/env bash
# DreamBase-NX: builds one game (GAME, a folder in games/) for the Switch as a homebrew NRO and
# stages the SD card's folder:
#
#   out/sd/switch/<id>/<id>.nro
#   out/sd/switch/<id>/<id>.toml   the game's config with the SD card's paths
#
# The disc (the CHD, into disc/) and 1ST_READ.BIN are game data and are never staged by this
# script: they are copied on the PC from your own dump (tools/win/stage_switch.ps1).
#
# Linux only. Environment:
#   DEVKITPRO   default /opt/devkitpro
#   NVK_SDK     default $DEVKITPRO/portlibs/switch (mesa-switch NVK: lib/libvulkan.a,
#               include/vulkan)
# Both are what ghcr.io/danfromtico/switch-dev-legacy-vulkan (MIT) holds; switch/docker_build.sh
# runs this script inside that image.
#   JOBS        parallel compile jobs (default: by free memory, at most nproc)
#   GAME        the game id (default spiderman)
#   RELEASE     1 builds a release (DREAMBASE_RELEASE: no end-of-run report, no profiler, quick exit);
#               anything else a development build. Only the launcher's own unit changes.
#   PARTS       translation units the game's C++ is split into (default: PORT_PARTS_SWITCH from
#               games/<id>/port.cmake; aim for about 5 MB of C++ a unit, CTDC-nx ran out of memory
#               in the cloud at 16 MB a unit)
#   PROBE       1 builds only the frame probe (tools/frameprobe: whole captured frames through NVK
#               and deko3d, docs/renderer.md), staged as out/sd/switch/<id>/frameprobe.nro. No
#               game code is translated or compiled for it.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export DEVKITPRO="${DEVKITPRO:-/opt/devkitpro}"
NVK_SDK="${NVK_SDK:-$DEVKITPRO/portlibs/switch}"
GAME="${GAME:-spiderman}"
[ -f "$REPO/games/$GAME/port.cmake" ] || { echo "error: games/$GAME/port.cmake not found" >&2; exit 1; }
port_parts=$(sed -n 's/^set(PORT_PARTS_SWITCH \([0-9]*\)).*/\1/p' "$REPO/games/$GAME/port.cmake")
PARTS="${PARTS:-${port_parts:-32}}"
# Extra translator flags from port.cmake (PORT_TRANSLATE_FLAGS, SpidermanDC-nx: the stable split).
translate_flags=$(sed -n 's/^set(PORT_TRANSLATE_FLAGS \(.*\))[[:space:]]*\(#.*\)\{0,1\}$/\1/p' "$REPO/games/$GAME/port.cmake" | tr -d '"')
if [ "${RELEASE:-0}" = 1 ]; then RELEASE_FLAG=ON; else RELEASE_FLAG=OFF; fi
if [ "${PROBE:-0}" = 1 ]; then PROBE_FLAG=ON; else PROBE_FLAG=OFF; fi
HOST="$REPO/out/build-host"
BUILD="$REPO/out/build-switch"
sd_folder=$(sed -n 's/^set(PORT_SD_FOLDER "\{0,1\}\([A-Za-z0-9_.-]*\)"\{0,1\}).*/\1/p' "$REPO/games/$GAME/port.cmake")
SD_FOLDER="${sd_folder:-$GAME}"
SD="$REPO/out/sd/switch/$SD_FOLDER"
export WINEDEBUG=-all

fail() { echo "error: $*" >&2; exit 1; }
[ -f "$DEVKITPRO/cmake/Switch.cmake" ] || fail "devkitPro not found at $DEVKITPRO"
[ -f "$NVK_SDK/lib/libvulkan.a" ] || fail "no NVK in $NVK_SDK"
[ -f "$DEVKITPRO/portlibs/switch/include/SDL2/SDL.h" ] || fail "switch-sdl2 missing"
[ -f "$REPO/games/$GAME/extracted/fs/1ST_READ.BIN" ] || fail "the disc is not extracted"

# The dream-recomp patches, as tools/win/common.ps1 applies them: a stamp of the whole set, and
# a clean submodule with every patch applied whenever the set changes.
STAMP="$REPO/out/dream-patches-switch.stamp"
mkdir -p "$REPO/out"
want=$(cat "$REPO"/patches/dream-recomp/*.patch | sha256sum | cut -d' ' -f1)
# A matching stamp is not enough: a submodule reset behind the script's back leaves the stamp
# right and the tree clean (CTDC-nx switch-test8's first build ran on unpatched sources).
if [ "$(cat "$STAMP" 2>/dev/null)" != "$want" ] || git -C "$REPO/dream-recomp" diff --quiet; then
    echo "applying dream-recomp patches ..."
    # ZombieRev-nx: the set is applied to a fresh copy of the pinned sources in out/, and only
    # files whose bytes differ are copied into the submodule. Resetting the submodule in place
    # gave every patched file a new time stamp, so one runtime patch rebuilt all 56 game units
    # (switch-test2: about 60 minutes instead of a few).
    SUB="$REPO/dream-recomp"
    PATCHED="$REPO/out/dream-patched"
    rm -rf "$PATCHED"; mkdir -p "$PATCHED"
    # The commit the superproject pins, not the submodule's HEAD (a local commit there must not
    # become the base).
    PIN=$(git -C "$REPO" rev-parse HEAD:dream-recomp)
    git -C "$SUB" archive "$PIN" | tar -x -C "$PATCHED"
    git -C "$PATCHED" init -q
    for p in "$REPO"/patches/dream-recomp/*.patch; do
        git -C "$PATCHED" apply --whitespace=nowarn "$p" || fail "patch $(basename "$p") does not apply"
    done
    changed=0
    # Files the patched copy has: copy the ones that differ.
    while IFS= read -r -d '' f; do
        rel="${f#$PATCHED/}"
        if ! cmp -s "$f" "$SUB/$rel"; then
            mkdir -p "$(dirname "$SUB/$rel")"; cp -p "$f" "$SUB/$rel"; touch "$SUB/$rel"
            changed=$((changed + 1))
        fi
    done < <(find "$PATCHED" -path "$PATCHED/.git" -prune -o -type f -print0)
    # Files a previous set added (untracked, not ignored) that this set no longer has: remove.
    while IFS= read -r rel; do
        [ -f "$SUB/$rel" ] && [ ! -e "$PATCHED/$rel" ] && { rm -f "$SUB/$rel"; changed=$((changed + 1)); }
    done < <(git -C "$SUB" ls-files --others --exclude-standard)
    # Tracked files the set no longer patches go back to the pin (copied above from the archive).
    echo "  $changed files changed in dream-recomp"
    rm -rf "$PATCHED"
    echo "$want" > "$STAMP"
fi

# The translator runs here, on the build machine, so it is built for it.
if [ ! -x "$HOST/translator/dream-translate" ]; then
    cmake -S "$REPO/dream-recomp" -B "$HOST" -G Ninja -DCMAKE_BUILD_TYPE=Release \
        -DDREAM_BUILD_TESTS=OFF -DDREAM_RENDERER=OFF -DDREAM_WERROR=OFF >/dev/null
fi
ninja -C "$HOST" dream-translate >/dev/null

if [ -z "${JOBS:-}" ]; then
    mem_mb=$(( $(awk '/^MemAvailable:/ {print $2}' /proc/meminfo) / 1024 ))
    JOBS=$(( mem_mb / 2000 )); [ "$JOBS" -lt 1 ] && JOBS=1
    [ "$JOBS" -gt "$(nproc)" ] && JOBS=$(nproc)
fi

cmake -S "$REPO" -B "$BUILD" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$DEVKITPRO/cmake/Switch.cmake" \
    -DCMAKE_BUILD_TYPE=Release \
    -DDREAM_DEV_INTERPRETER=ON -DDREAM_BUILD_TESTS=OFF -DDREAM_WERROR=OFF \
    -DDREAM_TRANSLATE_PARTS="$PARTS" -DDREAM_TRANSLATE_EXTRA_FLAGS="$translate_flags" \
    -DDREAMBASE_RELEASE="$RELEASE_FLAG" \
    -DDREAMBASE_GAME="$GAME" -DDREAMBASE_FRAMEPROBE="$PROBE_FLAG" \
    -DDREAM_HOST_TRANSLATE="$HOST/translator/dream-translate" \
    -DCMAKE_CXX_LINKER_LAUNCHER="$REPO/switch/link_rsp.sh" \
    -DNVK_SDK="$NVK_SDK" >/dev/null
# A launcher built without the renderer stops on the Switch at once (switch-test2): refuse here.
grep -q '^DREAM_GLSLC:FILEPATH=.*NOTFOUND' "$BUILD/CMakeCache.txt" && fail "no glslc: the renderer would be left out"
grep -q '^DREAM_RENDERER:BOOL=ON' "$BUILD/CMakeCache.txt" || fail "the renderer is off"
echo "release build: $RELEASE_FLAG"
if [ "$PROBE_FLAG" = ON ]; then
    ninja -C "$BUILD" -j"$JOBS" frameprobe_nro
    mkdir -p "$SD/frameprobe"
    cp "$BUILD/tools/frameprobe/frameprobe.nro" "$SD/frameprobe.nro"
    cp "$BUILD/tools/frameprobe/frameprobe.elf" "$REPO/out/frameprobe-switch.elf"  # crash offsets
    echo
    echo "staged $SD/frameprobe.nro ($(stat -c %s "$SD/frameprobe.nro") bytes)"
    sha256sum "$SD/frameprobe.nro"
    echo "captures go in $SD/frameprobe/ (capture-NNN.ta, .vram, .vram.regs)"
    exit 0
fi
ninja -C "$BUILD" -j"$JOBS" ${GAME}_boot_nro

mkdir -p "$SD"
cp "$BUILD/games/$GAME/${GAME}_boot.nro" "$SD/$GAME.nro"
cp "$BUILD/games/$GAME/${GAME}_boot.elf" "$REPO/out/$GAME-switch.elf"  # for crash offsets
# The config, pointed at the SD card's layout (relative to sdmc:/switch/$SD_FOLDER/).
sed -e 's#^image = ".*/\([^/"]*\.\(gdi\|chd\)\)"#image = "disc/\1"#' \
    -e 's#^path = "extracted/fs/1ST_READ.BIN"#path = "1ST_READ.BIN"#' \
    "$REPO/games/$GAME/$GAME.toml" > "$SD/$GAME.toml"
# Other versions of the disc (patch 0046, SA-nx test2.2): games/<id>/<id>_<version>.toml, named
# to the launcher with --alt-config in PORT_LAUNCH_ARGS. Each one's boot program is read from
# <id>/1ST_READ_<VERSION>.BIN on the SD card.
for alt in "$REPO/games/$GAME/${GAME}"_*.toml; do
    [ -e "$alt" ] || continue
    v=$(basename "$alt" .toml); v=${v#${GAME}_}; V=$(echo "$v" | tr a-z A-Z)
    sed -e 's#^image = ".*/\([^/"]*\.\(gdi\|chd\)\)"#image = "disc/\1"#' \
        -e "s#^path = \".*1ST_READ[^\"]*\"#path = \"1ST_READ_$V.BIN\"#" \
        "$alt" > "$SD/$(basename "$alt")"
    echo "staged $(basename "$alt") (boot program 1ST_READ_$V.BIN)"
done
echo
echo "staged $SD/$GAME.nro ($(stat -c %s "$SD/$GAME.nro") bytes)"
sha256sum "$SD/$GAME.nro"

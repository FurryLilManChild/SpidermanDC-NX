#!/usr/bin/env bash
# DreamBase-NX: recut one patch of patches/dream-recomp/ from the edited dream-recomp tree.
#
#   tools/recut_patches.sh NNNN-short-name [FILE ...]
#
# Applies every patch numbered below NNNN to a scratch worktree of the pinned commit, copies in
# the submodule's current version of each FILE (default: every file that differs from that
# applied state, minus the files later patches own), and writes the difference as
# patches/dream-recomp/NNNN-short-name.patch, always with --binary (test programs are .bin files;
# without it git apply refuses the patch: "Binary files differ"). Then checks that the whole set
# applies in order to a clean copy of the pin and reproduces the submodule's tree for every file
# the set touches.
#
# The submodule must hold the edited tree: the build's applied set plus your change. Patches
# after NNNN must not touch the same lines, or the check fails and says which.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
P="$REPO/patches/dream-recomp"
D="$REPO/dream-recomp"
[ $# -ge 1 ] || { sed -n '2,14p' "$0"; exit 1; }
NAME="${1%.patch}"; shift
NUM="${NAME%%-*}"
[[ "$NUM" =~ ^[0-9]{4}$ ]] || { echo "error: the name must start with a 4-digit number" >&2; exit 1; }
PIN=$(git -C "$REPO" rev-parse HEAD:dream-recomp)
TMP="$(mktemp -d)"
trap 'git -C "$D" worktree remove --force "$TMP/wt" 2>/dev/null; rm -rf "$TMP"' EXIT
git -C "$D" worktree add -q "$TMP/wt" "$PIN"
W="$TMP/wt"

# Applies patches to a tree in order: all in one git call (one a patch took minutes on Windows). git
# applies all or none, so when that fails, one at a time names the patch that does not fit.
apply_all() {
    local tree="$1" p; shift
    [ $# -gt 0 ] || return 0
    git -C "$tree" apply --whitespace=nowarn "$@" 2>/dev/null && return 0
    for p in "$@"; do
        git -C "$tree" apply --whitespace=nowarn "$p" || { echo "error: $(basename "$p") does not apply" >&2; return 1; }
    done
}

# Everything below NNNN, applied and committed as the base to diff against.
below=()
for p in "$P"/*.patch; do
    n="${p##*/}"; n="${n%%-*}"
    if [ "$n" \< "$NUM" ]; then below+=("$p"); fi
done
apply_all "$W" "${below[@]}"
git -C "$W" add -A && git -C "$W" -c user.name=x -c user.email=x@x commit -qm "applied below $NUM"

# Files later patches own stay out of this one unless named.
later=""
for p in "$P"/*.patch; do
    n=$(basename "$p"); n="${n%%-*}"
    [ "$n" \> "$NUM" ] || continue
    later="$later $(grep '^diff --git' "$p" | sed 's|diff --git a/||; s| b/.*||' | tr '\n' ' ')"
done
if [ $# -gt 0 ]; then
    files="$*"
else
    files=$(cd "$D" && { git diff --name-only "$PIN"; git ls-files -o --exclude-standard; } | sort -u)
fi
for f in $files; do
    if [ $# -eq 0 ]; then case " $later " in *" $f "*) continue;; esac; fi
    if [ -f "$D/$f" ]; then
        cmp -s "$D/$f" "$W/$f" 2>/dev/null || { mkdir -p "$W/$(dirname "$f")"; cp "$D/$f" "$W/$f"; }
    elif [ -e "$W/$f" ]; then
        rm -f "$W/$f"
    fi
done
git -C "$W" add -A
if git -C "$W" diff --cached --quiet; then echo "no difference: $NAME not written" >&2; exit 1; fi
rm -f "$P/$NUM"-*.patch
git -C "$W" diff --cached --binary > "$P/$NAME.patch"
echo "wrote patches/dream-recomp/$NAME.patch ($(git -C "$W" diff --cached --name-only | wc -l) files)"

# The whole set on a clean pin must reproduce the submodule for every file it touches.
rm -rf "$TMP/check"; mkdir -p "$TMP/check"
git -C "$D" archive "$PIN" | tar -x -C "$TMP/check"
git -C "$TMP/check" init -q
apply_all "$TMP/check" "$P"/*.patch || { echo "error: the set does not apply after the recut" >&2; exit 1; }
bad=0
for f in $(cat "$P"/*.patch | grep -a '^diff --git' | sed 's|diff --git a/||; s| b/.*||' | sort -u); do
    if [ -f "$D/$f" ] && ! cmp -s "$D/$f" "$TMP/check/$f"; then echo "differs from the tree: $f" >&2; bad=1; fi
done
[ $bad -eq 0 ] && echo "the whole set applies to the pin and reproduces the tree" || exit 1

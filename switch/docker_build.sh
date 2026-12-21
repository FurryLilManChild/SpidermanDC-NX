#!/usr/bin/env bash
# Runs switch/build.sh inside ghcr.io/danfromtico/switch-dev-legacy-vulkan (MIT): devkitPro's
# Linux toolchain (devkitA64, libnx, switch-sdl2) plus mesa-switch's NVK. Pulling it is a
# third-party image: get the owner's OK once (the owner OK'd it for CTDC-nx, 2026-11-03). The
# repository is mounted at the same path inside. GAME picks the game (default spiderman); PROBE=1
# builds only the frame probe (switch/build.sh).
#
# The image has no glslc (the build machine's shader compiler). Without it CMake quietly builds
# the launcher with no renderer, which on the Switch stops at once with "this build has no
# renderer" (switch-test2). So a local image adds Debian's glslc on top, once.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE="${BASE:-ghcr.io/danfromtico/switch-dev-legacy-vulkan:latest}"
IMAGE=dreambase-nx/switch-dev:glslc

# The cloud machine does not keep the docker daemon running between sessions.
if ! docker info >/dev/null 2>&1; then
    (dockerd >/tmp/dockerd.log 2>&1 &)
    for _ in $(seq 60); do docker info >/dev/null 2>&1 && break; sleep 1; done
fi
if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    docker rm -f dreambase-glslc >/dev/null 2>&1 || true
    docker run --name dreambase-glslc "$BASE" bash -c 'apt-get update >/dev/null 2>&1; apt-get install -y glslc >/dev/null && glslc --version | head -1'
    docker commit dreambase-glslc "$IMAGE" >/dev/null
    docker rm dreambase-glslc >/dev/null
fi
exec docker run --rm -v "$REPO:$REPO" -w "$REPO" -e JOBS -e PARTS -e RELEASE -e GAME -e PROBE "$IMAGE" \
    bash -c "git config --global --add safe.directory '*' && bash switch/build.sh"

# DreamBase-NX: a Dreamcast game through dream-recomp, PC first, then the Switch.
#
#   cmake -S . -B out/build -DDREAMBASE_GAME=<id>
#
# <id> is a folder in games/ (games/spiderman is this port; games/_template is the
# starting point for a new port). dream-recomp is a pinned submodule with the base's patch set
# applied by the build scripts (switch/build.sh, tools/win/common.ps1). It skips its own reference
# titles when it is not the top-level project, so the only game target here is ours.
cmake_minimum_required(VERSION 3.24)
project(DreamBase_NX LANGUAGES C CXX)

set(DREAMBASE_GAME "spiderman" CACHE STRING "The game to build: a folder in games/")
include(cmake/DreamBasePort.cmake)
# The NRO helpers when the Switch toolchain is switch/cmake/switch-windows.cmake (no-op otherwise).
if(NINTENDO_SWITCH)
  include(cmake/SwitchNro.cmake)
endif()
dreambase_read_port(${DREAMBASE_GAME})

add_subdirectory(dream-recomp)
add_subdirectory(games/${DREAMBASE_GAME})

# The deko3d against NVK frame probe (tools/frameprobe, docs/renderer.md): Switch only.
option(DREAMBASE_FRAMEPROBE "Also define the frame probe NRO (frameprobe_nro)" OFF)
if(NINTENDO_SWITCH AND DREAMBASE_FRAMEPROBE)
  add_subdirectory(tools/frameprobe)
endif()

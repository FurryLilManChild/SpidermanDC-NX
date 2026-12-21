# DreamBase-NX frame probe: whole captured frames through NVK (the game's renderer) and through
# deko3d, timing the render thread's CPU on each (docs/renderer.md). Its own NRO; it needs no game
# code, so `PROBE=1 switch/build.sh` builds only this (ninja frameprobe_nro).
find_program(DREAMBASE_UAM NAMES uam HINTS "$ENV{DEVKITPRO}/tools/bin" /opt/devkitpro/tools/bin)
if(NOT DREAMBASE_UAM)
  message(FATAL_ERROR "frame probe: needs devkitPro's uam (the deko3d shader compiler)")
endif()
find_package(Python3 REQUIRED COMPONENTS Interpreter)
set(_render_shaders ${CMAKE_SOURCE_DIR}/dream-recomp/render/shaders)
set(_header ${CMAKE_CURRENT_BINARY_DIR}/frameprobe_shaders.h)
add_custom_command(
  OUTPUT ${_header}
  COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/gen_shaders.py ${_render_shaders}
          ${DREAMBASE_UAM} ${_header}
  DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/gen_shaders.py ${_render_shaders}/geometry.vert
          ${_render_shaders}/geometry.frag ${_render_shaders}/shade.glsl
  COMMENT "frame probe shaders (uam)"
  VERBATIM)
add_executable(frameprobe frameprobe_main.cpp frameprobe_dk.cpp ${_header}
  ${CMAKE_SOURCE_DIR}/switch/src/egl_stubs.c)
target_include_directories(frameprobe PRIVATE ${CMAKE_CURRENT_BINARY_DIR} ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(frameprobe PRIVATE dream_render_vk deko3d nx)
nx_generate_nacp(OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/frameprobe.nacp
  NAME "${PORT_APP} frame probe"
  AUTHOR "DreamBase-NX"
  VERSION "1")
nx_create_nro(frameprobe NACP ${CMAKE_CURRENT_BINARY_DIR}/frameprobe.nacp
  ICON ${CMAKE_SOURCE_DIR}/switch/icon.jpg)

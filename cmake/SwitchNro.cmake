# DreamBase-NX: nx_generate_nacp and nx_create_nro for a Switch build configured with
# switch/cmake/switch-windows.cmake (tools/win/build_switch.ps1). devkitPro's toolchain defines
# both in its Platform/NintendoSwitch.cmake; this is the part of them the base uses, with the same
# arguments and outputs (<target>.nro next to <target>.elf, a <target>_nro target).
# CMake's generic platform resets the executable suffix after the toolchain file; the build
# scripts and elf2nro expect <target>.elf, as devkitPro's toolchain gives.
set(CMAKE_EXECUTABLE_SUFFIX ".elf")
if(COMMAND nx_create_nro)
  return()
endif()

function(nx_generate_nacp)
  cmake_parse_arguments(PARSE_ARGV 0 NACP "" "OUTPUT;NAME;AUTHOR;VERSION" "")
  if(NOT NX_NACPTOOL_EXE)
    message(FATAL_ERROR "nacptool not found: install devkitPro's switch-tools")
  endif()
  get_filename_component(_out "${NACP_OUTPUT}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_BINARY_DIR}")
  add_custom_command(OUTPUT "${_out}"
    COMMAND "${NX_NACPTOOL_EXE}" --create "${NACP_NAME}" "${NACP_AUTHOR}" "${NACP_VERSION}" "${_out}"
    VERBATIM)
endfunction()

function(nx_create_nro target)
  cmake_parse_arguments(PARSE_ARGV 1 NRO "" "ICON;NACP" "")
  if(NOT NX_ELF2NRO_EXE)
    message(FATAL_ERROR "elf2nro not found: install devkitPro's switch-tools")
  endif()
  set(_out "${CMAKE_CURRENT_BINARY_DIR}/${target}.nro")
  get_filename_component(_icon "${NRO_ICON}" ABSOLUTE)
  get_filename_component(_nacp "${NRO_NACP}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_BINARY_DIR}")
  add_custom_command(OUTPUT "${_out}"
    COMMAND "${NX_ELF2NRO_EXE}" "$<TARGET_FILE:${target}>" "${_out}" "--icon=${_icon}" "--nacp=${_nacp}"
    DEPENDS ${target} "${_icon}" "${_nacp}"
    COMMENT "Building NRO ${target}.nro"
    VERBATIM)
  add_custom_target(${target}_nro ALL DEPENDS "${_out}")
endfunction()

# DreamBase-NX: the Switch toolchain for CMake on Windows, with devkitPro for Windows (C:\devkitPro).
# tools/win/build_switch.ps1 uses it. devkitPro's own toolchain file (cmake/Switch.cmake) stops
# unless CMake is MSYS2's ("CMake must be installed and launched from msys2"), so this one picks
# the compilers by full path and sets the same flags its Platform/NintendoSwitch.cmake does. The
# two NRO helpers it would bring (nx_generate_nacp, nx_create_nro) come from cmake/SwitchNro.cmake.
# Linux builds (switch/build.sh) keep using devkitPro's file. Modelled on TFU-nx's
# switch-devkitA64.cmake (the owner's Xbox 360 ports build this way).

set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_VERSION 1)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
set(NINTENDO_SWITCH TRUE)

if(NOT DEFINED DEVKITPRO)
  # devkitPro's installer sets DEVKITPRO to its MSYS2 form (/opt/devkitpro), which CMake on
  # Windows cannot open; the Windows folder is used then.
  if(DEFINED ENV{DEVKITPRO} AND NOT "$ENV{DEVKITPRO}" MATCHES "^/")
    set(DEVKITPRO "$ENV{DEVKITPRO}" CACHE PATH "devkitPro root")
  else()
    set(DEVKITPRO "C:/devkitPro" CACHE PATH "devkitPro root")
  endif()
endif()
set(NX_ROOT "${DEVKITPRO}/libnx")
set(_bin "${DEVKITPRO}/devkitA64/bin/aarch64-none-elf-")
set(CMAKE_C_COMPILER "${_bin}gcc.exe" CACHE FILEPATH "" FORCE)
set(CMAKE_CXX_COMPILER "${_bin}g++.exe" CACHE FILEPATH "" FORCE)
set(CMAKE_ASM_COMPILER "${_bin}gcc.exe" CACHE FILEPATH "" FORCE)
set(CMAKE_AR "${_bin}gcc-ar.exe" CACHE FILEPATH "" FORCE)
set(CMAKE_RANLIB "${_bin}gcc-ranlib.exe" CACHE FILEPATH "" FORCE)
set(CMAKE_NM "${_bin}nm.exe" CACHE FILEPATH "" FORCE)
set(CMAKE_OBJCOPY "${_bin}objcopy.exe" CACHE FILEPATH "" FORCE)
set(CMAKE_STRIP "${_bin}strip.exe" CACHE FILEPATH "" FORCE)

# devkitPro's Platform/NintendoSwitch.cmake: the same architecture and common flags.
set(_arch "-march=armv8-a+crc+crypto -mtune=cortex-a57 -mtp=soft -ftls-model=local-exec")
set(CMAKE_C_FLAGS_INIT "${_arch} -ffunction-sections -fdata-sections -D__SWITCH__ -fPIE")
set(CMAKE_CXX_FLAGS_INIT "${_arch} -ffunction-sections -fdata-sections -D__SWITCH__ -fPIE")
set(CMAKE_ASM_FLAGS_INIT "${_arch} -D__SWITCH__")
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

# libnx's switch.specs finds switch.ld through %:getenv(DEVKITPRO ...), which fails when the
# variable holds the MSYS2 form. A copy in the build folder names the file outright (TFU-nx).
file(READ "${NX_ROOT}/switch.specs" _specs)
string(REPLACE "%:getenv(DEVKITPRO /libnx/switch.ld)" "${NX_ROOT}/switch.ld" _specs "${_specs}")
file(WRITE "${CMAKE_BINARY_DIR}/switch.specs" "${_specs}")
set(CMAKE_EXE_LINKER_FLAGS_INIT
    "\"-specs=${CMAKE_BINARY_DIR}/switch.specs\" -fPIE -L${NX_ROOT}/lib -L${DEVKITPRO}/portlibs/switch/lib")
set(CMAKE_C_STANDARD_LIBRARIES "-lnx -lm")
set(CMAKE_CXX_STANDARD_LIBRARIES "-lnx -lm")
include_directories(SYSTEM "${NX_ROOT}/include" "${DEVKITPRO}/portlibs/switch/include")

set(CMAKE_FIND_ROOT_PATH "${DEVKITPRO}/devkitA64" "${NX_ROOT}" "${DEVKITPRO}/portlibs/switch")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

find_program(NX_ELF2NRO_EXE NAMES elf2nro HINTS "${DEVKITPRO}/tools/bin")
find_program(NX_NACPTOOL_EXE NAMES nacptool HINTS "${DEVKITPRO}/tools/bin")

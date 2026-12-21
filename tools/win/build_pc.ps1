# Builds the PC version of a game (-Game <id>, default spiderman), development interpreter on.
#   powershell -ExecutionPolicy Bypass -File tools\win\build_pc.ps1           incremental build
#   powershell -ExecutionPolicy Bypass -File tools\win\build_pc.ps1 -Clean    reconfigure first
#   powershell -ExecutionPolicy Bypass -File tools\win\build_pc.ps1 -Trace    diagnostic build in
#       build-trace (every translated return can be logged; see trace_run.ps1); build-pc is untouched
#   powershell -ExecutionPolicy Bypass -File tools\win\build_pc.ps1 -Jobs 4  more parallel jobs (default 3)
#   powershell -ExecutionPolicy Bypass -File tools\win\build_pc.ps1 -Msvc    Microsoft's compiler instead of clang-cl
# Log: out\logs\build_pc.log
param([switch]$Clean, [switch]$Trace, [string]$Game = 'spiderman', [int]$Jobs = 0, [switch]$Msvc)
. "$PSScriptRoot\common.ps1"
if ($Trace) { Use-TraceBuild }
Start-Log 'build_pc.log' 'build_pc' | Out-Null
Enter-Heavy 'build_pc'
trap { Exit-Heavy; break }
Enter-DevShell

if (-not (Test-Path (Join-Path $Root "games\$GameId\extracted\fs\1ST_READ.BIN"))) {
    throw "The disc is not extracted yet (games\$GameId\extracted is missing). Tell Claude."
}
Apply-Patches
$Cmake = Find-WinTool 'cmake'
$Ninja = Find-WinTool 'ninja'
Write-Log 'build_pc.log' "cmake $Cmake"
Write-Log 'build_pc.log' "ninja $Ninja"
# SpidermanDC-nx, 2026-12-21: clang-cl by default. On the same generated units it was 3 to 4 times
# faster than MSVC and used up to 60% less memory (part 17: 40 s and 0.8 GB against 112 s and
# 2.0 GB; part 30: 99 s and 1.6 GB against 439 s, 2.0 GB and a failure). -Msvc goes back.
$ClangCl = 'C:\Program Files\LLVM\bin\clang-cl.exe'
$compiler = if (-not $Msvc -and (Test-Path $ClangCl)) { $ClangCl } else { 'cl' }
if ($compiler -eq 'cl' -and -not $Msvc) { Write-Host 'clang-cl not found (C:\Program Files\LLVM): building with MSVC.' }
Write-Log 'build_pc.log' "compiler $compiler"
$flags = (@($PortTranslateFlags) + $(if ($Trace) { '--trace' } else { @() })) -join ' '
# What the configure depends on. When any of it changes (compiler, parts, translator flags), the
# build directory is configured again from scratch: CMake cannot change the compiler of an
# existing cache.
$cfgKey = "compiler=$compiler parts=$PortPartsPc flags=$flags game=$GameId"
$cfgStamp = Join-Path $BuildDir 'dreambase_configure.txt'
$oldKey = if (Test-Path $cfgStamp) { (Get-Content $cfgStamp -Raw).Trim() } else { '' }
if ($Clean -or ($oldKey -ne $cfgKey -and (Test-Path (Join-Path $BuildDir 'CMakeCache.txt')))) {
    if ($oldKey -ne $cfgKey) { Write-Host "Configuration changed ($oldKey -> $cfgKey): configuring again." }
    Remove-Item (Join-Path $BuildDir 'CMakeCache.txt') -Force -ErrorAction SilentlyContinue
    Remove-Item (Join-Path $BuildDir 'CMakeFiles') -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item (Join-Path $BuildDir 'build.ninja') -Force -ErrorAction SilentlyContinue
}

if (-not (Test-Path (Join-Path $BuildDir 'build.ninja'))) {
    Write-Host 'Configuring ...'
    $cfg = @('-S', $Root, '-B', $BuildDir, '-G', 'Ninja', "-DCMAKE_MAKE_PROGRAM=$Ninja",
        "-DCMAKE_C_COMPILER=$compiler", "-DCMAKE_CXX_COMPILER=$compiler",
        '-DCMAKE_BUILD_TYPE=RelWithDebInfo',
        '-DDREAM_DEV_INTERPRETER=ON', '-DDREAM_BUILD_TESTS=OFF', '-DDREAM_WERROR=OFF',
        "-DDREAM_TRANSLATE_PARTS=$PortPartsPc",  # PORT_PARTS_PC in games\<id>\port.cmake
        "-DDREAMBASE_GAME=$GameId",
        "-DDREAM_TRANSLATE_EXTRA_FLAGS=$flags",
        "-DCMAKE_PREFIX_PATH=$Sdl3Dir",
        '-DCMAKE_CXX_FLAGS=/DWIN32 /D_WINDOWS /EHsc /bigobj')
    $rc = Invoke-Logged $Cmake $cfg 'build_pc' '^--'
    if ($rc -ne 0) { throw "Configure failed (exit $rc). Logs are in out\logs; tell Claude." }
}
Set-Content -Path $cfgStamp -Value $cfgKey -Encoding ascii

$jobs = if ($Jobs -gt 0) { $Jobs } else { Get-BuildJobs }
Write-Host "Building with $jobs parallel jobs (the first build translates and compiles the whole game) ..."
Write-Log 'build_pc.log' "jobs $jobs"
$sw = [Diagnostics.Stopwatch]::StartNew()
$rc = Invoke-Logged $Cmake @('--build', $BuildDir, '--target', "${GameId}_boot", '--parallel', "$jobs") 'build_pc'
$sw.Stop()
Write-Log 'build_pc.log' ("== build time {0:N0} s" -f $sw.Elapsed.TotalSeconds)
if ($rc -ne 0) { throw "Build failed (exit $rc) after $([int]$sw.Elapsed.TotalMinutes) min. Logs are in out\logs; tell Claude." }

Copy-Item (Join-Path $Sdl3Dir 'lib\x64\SDL3.dll') (Split-Path $GameExe) -Force
Write-Host ("Built in {0:N0} min: {1}" -f $sw.Elapsed.TotalMinutes, $GameExe)
Write-Host 'Next: tools\win\boot_test.ps1'
Exit-Heavy

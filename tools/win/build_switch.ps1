# Builds a game for the Switch on this PC with devkitPro for Windows (C:\devkitPro), as the owner's
# other ports build, and stages the SD card's folder:
#   out\sd\switch\<id>\<id>.nro    out\sd\switch\<id>\<id>.toml (the config with the SD card's paths)
#   out\<id>-switch.elf            kept for crash offsets
#   powershell -ExecutionPolicy Bypass -File tools\win\build_switch.ps1 [-Game <id>] [-Release] [-Record | -ProfileDir <folder>] [-Probe] [-Jobs N] [-Clean]
#   -Release  a release build (no end-of-run report, no profiler, quick exit); only the launcher's
#             own unit changes, so it is a few steps on top of a development build
#   -Record   the recording build of a profile-guided build (docs/pgo.md), in its own build folder
#             (out\build-switch-record) and staged beside the normal NRO as <id>_record.nro
#   -ProfileDir  build with the counts tools\pgo_merge.py wrote to <folder>, in
#             out\build-switch-pgo, staged as the normal NRO
#   -Probe    only the deko3d frame probe (tools/frameprobe), staged as frameprobe.nro
# The disc and 1ST_READ.BIN are game data and are copied by tools\win\stage_switch.ps1, not here.
#
# What it needs:
#   C:\devkitPro        devkitA64, libnx, switch-sdl2, switch-zlib (devkitPro's installer)
#   .deps\nvk-sdk       mesa-switch NVK, which devkitPro does not ship: tools\fetch_nvk.py, run
#                       here on first use (2026-12-19; before, the Dreamcast ports built in a cloud
#                       machine inside ghcr.io/danfromtico/switch-dev-legacy-vulkan)
#   the Vulkan SDK      glslc compiles the renderer's shaders on this PC (setup_pc.ps1 installs it)
#   Visual Studio       the translator runs on this PC, so it is built for it (out\build-host)
# Logs: out\logs\build_switch*.log
param([string]$Game = 'spiderman', [switch]$Release, [switch]$Record, [string]$ProfileDir, [switch]$Probe, [int]$Jobs = 0, [switch]$Clean)
. "$PSScriptRoot\common.ps1"
Start-Log 'build_switch.log' "build_switch $GameId" | Out-Null
Enter-Heavy 'build_switch'
trap { Exit-Heavy; break }
$DevkitPro = 'C:/devkitPro'
$Nvk = Join-Path $Root '.deps\nvk-sdk'
$HostDir = Join-Path $Root 'out\build-host'
$SwitchDir = Join-Path $Root $(if ($Record) { 'out\build-switch-record' } elseif ($ProfileDir) { 'out\build-switch-pgo' } else { 'out\build-switch' })
if ($Record -and ($Release -or $Probe -or $ProfileDir)) { throw '-Record goes with none of -Release, -Probe and -ProfileDir.' }
if ($ProfileDir) { $ProfileDir = (Resolve-Path $ProfileDir).Path }
$Suffix = if ($Record) { '_record' } else { '' }
$Sd = Join-Path $Root "out\sd\switch\$SdFolder"

# 1. Everything the build reads, checked first.
$need = @(
    @("$DevkitPro\devkitA64\bin\aarch64-none-elf-g++.exe", 'devkitA64 (devkitPro installer, Switch development)'),
    @("$DevkitPro\libnx\lib\libnx.a", 'libnx'),
    @("$DevkitPro\cmake\Switch.cmake", 'devkitPro''s CMake files'),
    @("$DevkitPro\portlibs\switch\include\SDL2\SDL.h", 'switch-sdl2'),
    @("$DevkitPro\portlibs\switch\lib\libz.a", 'switch-zlib'),
    @("$DevkitPro\tools\bin\elf2nro.exe", 'switch-tools (elf2nro, nacptool)')
)
if (-not $Probe) { $need += , @((Join-Path $Root "games\$GameId\extracted\fs\1ST_READ.BIN"), "the extracted disc (tools\win\extract_disc.ps1 -Game $GameId)") }
$missing = @($need | Where-Object { -not (Test-Path $_[0]) } | ForEach-Object { "  $($_[1]): no $($_[0])" })
if ($missing.Count) { $missing | Write-Host; throw 'Missing, so nothing was built. Tell Claude.' }
if (-not (Test-Path (Join-Path $Nvk 'lib\libvulkan.a'))) {
    Write-Host 'Fetching NVK (once, about 420 MB) ...'
    & python -I (Join-Path $Root 'tools\fetch_nvk.py') | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Fetching NVK failed. Tell Claude.' }
}

# The homebrew menu icon from the owner's art: assets\<id>.png (any size) becomes
# games\<id>\icon.jpg, 256x256 JPEG, which DreamBasePort.cmake uses over switch\icon.jpg. Box
# art is not ours to publish: both files stay out of git (.gitignore).
$iconPng = Join-Path $Root "assets\$GameId.png"
$iconJpg = Join-Path $Root "games\$GameId\icon.jpg"
if ((Test-Path $iconPng) -and (-not (Test-Path $iconJpg) -or
        (Get-Item $iconPng).LastWriteTime -gt (Get-Item $iconJpg).LastWriteTime)) {
    Add-Type -AssemblyName System.Drawing
    $src = [Drawing.Image]::FromFile($iconPng)
    try {
        $bmp = New-Object Drawing.Bitmap 256, 256
        $g = [Drawing.Graphics]::FromImage($bmp)
        $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.DrawImage($src, 0, 0, 256, 256)
        $g.Dispose()
        $codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
        $ep = New-Object Drawing.Imaging.EncoderParameters 1
        $ep.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 92L
        $bmp.Save($iconJpg, $codec, $ep)
        $bmp.Dispose()
    } finally { $src.Dispose() }
    Write-Host "Icon: $iconPng made into $iconJpg (256x256)"
}

Enter-DevShell
Apply-Patches
$Cmake = Find-WinTool 'cmake'
$Ninja = Find-WinTool 'ninja'
$ErrorActionPreference = 'Continue'

# 2. The translator, for this PC.
if (-not (Test-Path (Join-Path $HostDir 'build.ninja'))) {
    $rc = Invoke-Logged $Cmake @('-S', (Join-Path $Root 'dream-recomp'), '-B', $HostDir, '-G', 'Ninja',
        "-DCMAKE_MAKE_PROGRAM=$Ninja", '-DCMAKE_BUILD_TYPE=Release', '-DDREAM_BUILD_TESTS=OFF',
        '-DDREAM_RENDERER=OFF', '-DDREAM_WERROR=OFF', '-DCMAKE_CXX_FLAGS=/DWIN32 /D_WINDOWS /EHsc /bigobj') 'build_switch_host' '^--'
    if ($rc -ne 0) { throw "Configuring the translator failed (exit $rc). Logs are in out\logs; tell Claude." }
}
$rc = Invoke-Logged $Cmake @('--build', $HostDir, '--target', 'dream-translate') 'build_switch_host'
if ($rc -ne 0) { throw "Building the translator failed (exit $rc). Logs are in out\logs; tell Claude." }
$Translate = (Join-Path $HostDir 'translator\dream-translate.exe').Replace('\', '/')

# 3. Configure for the Switch with switch\cmake\switch-windows.cmake: devkitPro's own toolchain
# file runs only under MSYS2's CMake. Its installer sets DEVKITPRO to the MSYS2 form
# (/opt/devkitpro), which CMake on Windows cannot open (TFU-nx, 2026-11-12).
$env:DEVKITPRO = $DevkitPro
$env:DEVKITA64 = "$DevkitPro/devkitA64"
$parts = (Get-PortValue 'PORT_PARTS_SWITCH') | Select-Object -First 1
if (-not $parts) { $parts = 32 }
if ($Clean -and (Test-Path $SwitchDir)) { Remove-Item $SwitchDir -Recurse -Force }
if ($ProfileDir) {
    # GCC looks for each file's counts beside its object file. ninja does not know about them, so with
    # a different profile the object files they belong to go first.
    $counts = @(Get-ChildItem $ProfileDir -Recurse -Filter *.gcda | Sort-Object FullName)
    if (-not $counts.Count) { throw "No .gcda files in $ProfileDir (tools\pgo_merge.py writes them)." }
    $id = (($counts | Get-FileHash -Algorithm SHA256).Hash -join '')
    $stamp = Join-Path $SwitchDir 'profile.stamp'
    $same = (Test-Path $stamp) -and [IO.File]::ReadAllText($stamp) -eq $id
    foreach ($c in $counts) {
        $to = Join-Path $SwitchDir $c.FullName.Substring($ProfileDir.Length + 1)
        $obj = [IO.Path]::ChangeExtension($to, '.obj')
        if (-not $same -and (Test-Path $obj)) { Remove-Item $obj }
        New-Item -ItemType Directory -Force -Path (Split-Path $to) | Out-Null
        Copy-Item $c.FullName $to -Force
    }
    [IO.File]::WriteAllText($stamp, $id)
    Write-Host "Profile: $($counts.Count) files from $ProfileDir"
}
$Toolchain = (Join-Path $Root 'switch\cmake\switch-windows.cmake').Replace('\', '/')
$rc = Invoke-Logged $Cmake @('-S', $Root, '-B', $SwitchDir, '-G', 'Ninja', "-DCMAKE_MAKE_PROGRAM=$Ninja",
    "-DCMAKE_TOOLCHAIN_FILE=$Toolchain", '-DCMAKE_BUILD_TYPE=Release',
    '-DDREAM_DEV_INTERPRETER=ON', '-DDREAM_BUILD_TESTS=OFF', '-DDREAM_WERROR=OFF',
    "-DDREAM_TRANSLATE_PARTS=$parts", "-DDREAM_TRANSLATE_EXTRA_FLAGS=$PortTranslateFlags",  # PORT_TRANSLATE_FLAGS
    "-DDREAMBASE_RELEASE=$(if ($Release) { 'ON' } else { 'OFF' })",
    "-DDREAMBASE_PGO=$(if ($Record) { 'RECORD' } elseif ($ProfileDir) { 'USE' })",
    "-DDREAMBASE_GAME=$GameId", "-DDREAMBASE_FRAMEPROBE=$(if ($Probe) { 'ON' } else { 'OFF' })",
    "-DDREAM_HOST_TRANSLATE=$Translate", "-DNVK_SDK=$($Nvk.Replace('\', '/'))") 'build_switch_configure' '^--'
if ($rc -ne 0) { throw "Configuring the Switch build failed (exit $rc). Logs are in out\logs; tell Claude." }
# A launcher built without the renderer stops on the Switch at once (CTDC-nx switch-test1 and 2).
$cache = Get-Content (Join-Path $SwitchDir 'CMakeCache.txt')
if ($cache -match '^DREAM_GLSLC:FILEPATH=.*NOTFOUND') { throw 'No glslc: the renderer would be left out. Install the Vulkan SDK (setup_pc.ps1).' }
if (-not ($cache -match '^DREAM_RENDERER:BOOL=ON')) { throw 'The renderer is off. Tell Claude.' }
Write-Log 'build_switch.log' "release $Release, probe $Probe, parts $parts, translator flags '$PortTranslateFlags'"

# 4. Build. The first build compiles all the game code for the Switch (about as long as the PC's).
if ($Jobs -le 0) { $Jobs = Get-BuildJobs }
$target = if ($Probe) { 'frameprobe_nro' } else { "${GameId}_boot_nro" }
Write-Host "Building $target with $Jobs parallel jobs ..."
$sw = [Diagnostics.Stopwatch]::StartNew()
$rc = Invoke-Logged $Cmake @('--build', $SwitchDir, '--target', $target, '--parallel', "$Jobs") 'build_switch'
$sw.Stop()
Write-Log 'build_switch.log' ("== build time {0:N0} s" -f $sw.Elapsed.TotalSeconds)
if ($ProfileDir) {
    $lost = @(Select-String -Path (Join-Path $Root 'out\logs\build_switch*.log') -Pattern "function '(.+?)' does not match" | ForEach-Object { $_.Matches[0].Value } | Sort-Object -Unique).Count
    Write-Host "Functions whose counts did not fit the source: $lost"
}
if ($rc -ne 0) { throw "Build failed (exit $rc) after $([int]$sw.Elapsed.TotalMinutes) min. Logs are in out\logs; tell Claude." }

# 5. Stage.
New-Item -ItemType Directory -Force -Path $Sd | Out-Null
if ($Probe) {
    $nro = Join-Path $Sd 'frameprobe.nro'
    Copy-Item (Join-Path $SwitchDir 'tools\frameprobe\frameprobe.nro') $nro -Force
    Copy-Item (Join-Path $SwitchDir 'tools\frameprobe\frameprobe.elf') (Join-Path $Root 'out\frameprobe-switch.elf') -Force
    New-Item -ItemType Directory -Force -Path (Join-Path $Sd 'frameprobe') | Out-Null
    Write-Host "Captures go in $Sd\frameprobe (capture-NNN.ta, .vram, .vram.regs)."
} else {
    $nro = Join-Path $Sd "$GameId$Suffix.nro"
    Copy-Item (Join-Path $SwitchDir "games\$GameId\${GameId}_boot.nro") $nro -Force
    Copy-Item (Join-Path $SwitchDir "games\$GameId\${GameId}_boot.elf") (Join-Path $Root "out\$GameId$Suffix-switch.elf") -Force
    # The config pointed at the SD card's layout (relative to sdmc:/switch/<id>/), as build.sh does;
    # other disc versions (games\<id>\<id>_<version>.toml) read 1ST_READ_<VERSION>.BIN.
    $tomls = @(Get-Item (Join-Path $Root "games\$GameId\$GameId.toml")) + @(Get-ChildItem (Join-Path $Root "games\$GameId") -Filter "${GameId}_*.toml")
    foreach ($t in $tomls) {
        $boot = '1ST_READ.BIN'
        if ($t.BaseName -ne $GameId) { $boot = '1ST_READ_' + $t.BaseName.Substring($GameId.Length + 1).ToUpper() + '.BIN' }
        $text = (Get-Content $t.FullName -Raw) -replace '(?m)^image = ".*/([^/"]*\.(gdi|chd))"', 'image = "disc/$1"'
        $text = $text -replace '(?m)^path = ".*1ST_READ[^"]*"', "path = `"$boot`""
        [IO.File]::WriteAllText((Join-Path $Sd $t.Name), $text, (New-Object Text.UTF8Encoding $false))
    }
}
$size = (Get-Item $nro).Length
$hash = (Get-FileHash $nro -Algorithm SHA256).Hash.ToLower()
Write-Log 'build_switch.log' "staged $nro $size bytes sha256 $hash"
Write-Host ("Built in {0:N0} min: {1} ({2:N0} bytes)" -f $sw.Elapsed.TotalMinutes, $nro, $size)
Write-Host "SHA-256 $hash"
Exit-Heavy

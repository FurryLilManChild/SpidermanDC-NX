# Renders the port menu and the controls screen to PNGs in out\menu_preview (patch 0049's theme).
#   powershell -ExecutionPolicy Bypass -File tools\menu_preview\preview.ps1
# Needs the patches applied to dream-recomp (any build_pc.ps1 run does that) and Visual Studio.
. "$PSScriptRoot\..\win\common.ps1"
Enter-DevShell
Apply-Patches
$out = Join-Path $Root 'out\menu_preview'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$r = Join-Path $Root 'dream-recomp\render'
$srcs = @("$PSScriptRoot\preview.cpp") + (@('overlay', 'ui_theme', 'port_menu', 'input_menu', 'input') | ForEach-Object { "$r\src\$_.cpp" })
Push-Location $out
$ErrorActionPreference = 'Continue'
& cl.exe /nologo /std:c++20 /EHsc /O2 /W4 /D_CRT_SECURE_NO_WARNINGS /I "$r\include" /I (Join-Path $Root 'dream-recomp\runtime\include') @srcs /Fe:preview.exe | Out-Host
if ($LASTEXITCODE -ne 0) { Pop-Location; throw 'The preview did not compile. Tell Claude.' }
& .\preview.exe | Out-Host
& python (Join-Path $PSScriptRoot 'topng.py') $out
Remove-Item *.ppm, *.obj -ErrorAction SilentlyContinue
Pop-Location
Write-Host "PNGs in $out"

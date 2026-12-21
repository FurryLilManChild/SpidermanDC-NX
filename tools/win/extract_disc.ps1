# Extracts a game's disc into games\<id>\extracted (ignored by git; never committed).
#   powershell -ExecutionPolicy Bypass -File tools\win\extract_disc.ps1 -Disc "D:\...\Game (USA).chd" [-Game <id>]
# Reads a .gdi or .chd with dream-recomp's dcdisc. A CHD needs libchdr: the first run builds it
# as out\chdr\chdr.dll from the dream-recomp submodule (2026-12-19, the base's first PC build).
# The disc is also copied to assets\ under its own name, where games\<id>\<id>.toml looks for it.
# Extraction runs into a scratch folder, so the committed <id>.toml and CMakeLists.txt are never
# overwritten by dcdisc's generated ones. Log: out\logs\extract_disc.log
param([Parameter(Mandatory = $true)][string]$Disc, [string]$Game = 'spiderman')
. "$PSScriptRoot\common.ps1"
$LogFile = Start-Log 'extract_disc.log' "extract_disc $GameId"
if (-not (Test-Path $Disc)) { throw "Disc image not found: $Disc" }
Enter-DevShell
$ErrorActionPreference = 'Continue'

$assets = Join-Path $Root 'assets'
New-Item -ItemType Directory -Force -Path $assets | Out-Null
$local = Join-Path $assets (Split-Path $Disc -Leaf)
if (-not (Test-Path $local)) {
    Copy-Item $Disc $local
    # A .gdi's tracks sit next to it.
    if ($Disc -match '\.gdi$') { Get-ChildItem (Split-Path $Disc) -File | Where-Object { $_.Extension -in '.bin', '.raw' } | Copy-Item -Destination $assets }
}
Write-Log 'extract_disc.log' "disc $local"

if ($local -match '\.chd$') {
    $dll = Join-Path $Root 'out\chdr\chdr.dll'
    if (-not (Test-Path $dll)) {
        Write-Host 'Building libchdr (once) ...'
        $Cmake = Find-WinTool 'cmake'
        $Ninja = Find-WinTool 'ninja'
        $src = Join-Path $Root 'dream-recomp\third_party\libchdr'
        if (-not (Test-Path (Join-Path $src 'CMakeLists.txt'))) { throw 'libchdr is missing. Run tools\win\setup_pc.ps1 first.' }
        $b = Join-Path $Root 'out\chdr'
        & $Cmake -S $src -B $b -G Ninja "-DCMAKE_MAKE_PROGRAM=$Ninja" -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=ON *>&1 | Out-File -Append -Encoding utf8 $LogFile
        & $Cmake --build $b *>&1 | Out-File -Append -Encoding utf8 $LogFile
        if (-not (Test-Path $dll)) { throw 'Building libchdr failed. Logs are in out\logs; tell Claude.' }
    }
    $env:DCDISC_LIBCHDR = $dll
}

$env:PYTHONPATH = Join-Path $Root 'dream-recomp\tools\dcdisc'
$scratch = Join-Path $Root 'out\extract-tmp'
New-Item -ItemType Directory -Force -Path $scratch | Out-Null
& python -m dcdisc info $local *>&1 | Out-File -Append -Encoding utf8 $LogFile
do {
    & python (Join-Path $Root 'tools\extract_resumable.py') $local $scratch $GameId --budget 600 *>&1 | Out-File -Append -Encoding utf8 $LogFile
    $rc = $LASTEXITCODE
} while ($rc -eq 3)
if ($rc -ne 0) { throw "Extraction failed (exit $rc). Logs are in out\logs; tell Claude." }

$dest = Join-Path $Root "games\$GameId\extracted"
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
Move-Item (Join-Path $scratch "$GameId\extracted") $dest
$boot = Join-Path $dest 'fs\1ST_READ.BIN'
if (Test-Path $boot) {
    $h = (Get-FileHash $boot -Algorithm SHA1).Hash.ToLower()
    Write-Log 'extract_disc.log' ("1ST_READ.BIN {0} bytes, SHA-1 {1}" -f (Get-Item $boot).Length, $h)
}
# dcdisc's generated toml and CMakeLists.txt stay in out\extract-tmp for comparison.
Write-Host "Extracted to $dest. Next: tools\win\build_pc.ps1 -Game $GameId"

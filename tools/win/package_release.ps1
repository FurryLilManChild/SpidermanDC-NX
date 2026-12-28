# Packs a release: the zip players extract to their SD card, with the notes and hashes beside it.
#   powershell -ExecutionPolicy Bypass -File tools\win\package_release.ps1 [-Game <id>] [-Trial]
# Takes the staged NRO and toml (out\sd\switch\<folder>), so build first with
# build_switch.ps1 -Release. Stops when the NRO is a development or recording build, has no
# renderer, or does not carry port.cmake's PORT_VERSION, and when 0.1.0 (the development number) is
# still set. No disc, 1ST_READ.BIN, save or log can get in: only the files named below are packed.
# The texts are games\<id>\release\README.txt and release_notes.md (@VERSION@, @HASHES@).
#   -Trial  packs the current build whatever it is, named -TRIAL, to test this script.
# Writes out\release\<app>-<version>-switch.zip and release_notes_<version>.md.
param([string]$Game = 'spiderman', [switch]$Trial)
. "$PSScriptRoot\common.ps1"
$port = Get-Content (Join-Path $Root "games\$GameId\port.cmake") -Raw
function Get-PortValue($n) { if ($port -match "(?m)^set\($n `"([^`"]*)`"\)") { $Matches[1] } else { throw "port.cmake has no $n" } }
$app = Get-PortValue 'PORT_APP'
$version = Get-PortValue 'PORT_VERSION'
$stage = Join-Path $Root "out\sd\switch\$SdFolder"
$nro = Join-Path $stage "$GameId.nro"
$toml = Join-Path $stage "$GameId.toml"
$texts = Join-Path $Root "games\$GameId\release"
foreach ($f in $nro, $toml, (Join-Path $texts 'README.txt'), (Join-Path $texts 'release_notes.md')) {
    if (-not (Test-Path -LiteralPath $f)) { throw "Missing: $f" }
}

$bytes = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($nro))
$bad = @()
if ($version -eq '0.1.0') { $bad += 'PORT_VERSION is still 0.1.0, the development number' }
if (-not $bytes.Contains($version)) { $bad += "the NRO does not carry version $version" }
if (-not $bytes.Contains('vkCreateInstance')) { $bad += 'no renderer (vkCreateInstance missing)' }
if ($bytes.Contains('sampling the game thread')) { $bad += 'a development build (it has the profiler)' }
if ($bytes.Contains('RECORDING BUILD')) { $bad += 'a recording build' }
if ($bad.Count) {
    $bad | ForEach-Object { Write-Host "  not a release: $_" }
    if (-not $Trial) { throw 'Not packed. Set PORT_VERSION and build with build_switch.ps1 -Release.' }
}

$out = Join-Path $Root 'out\release'
$name = "$app-$version-switch$(if ($Trial) { '-TRIAL' })"
$work = Join-Path $out $name
$zip = "$work.zip"
if (-not $Trial -and (Test-Path -LiteralPath $zip)) { throw "$zip exists already: move it away first." }
$dest = Join-Path $work "switch\$SdFolder"
New-Item -ItemType Directory -Force -Path (Join-Path $dest 'disc') | Out-Null
Copy-Item -LiteralPath $nro, $toml -Destination $dest -Force
$utf8 = New-Object Text.UTF8Encoding $false
$readme = [IO.File]::ReadAllText((Join-Path $texts 'README.txt')).Replace('@VERSION@', $version)
[IO.File]::WriteAllText((Join-Path $dest 'README.txt'), $readme, $utf8)
Copy-Item -LiteralPath (Join-Path $Root 'COPYING') -Destination (Join-Path $dest 'COPYING.txt') -Force
[IO.File]::WriteAllText((Join-Path $dest 'disc\PUT_YOUR_DISC_HERE.txt'),
    "Put your own disc dump in this folder: a .chd, or a .gdi with all its track files.`r`n", $utf8)

$allowed = @("$GameId.nro", "$GameId.toml", 'README.txt', 'COPYING.txt', 'PUT_YOUR_DISC_HERE.txt')
$extra = @(Get-ChildItem $work -Recurse -File | Where-Object { $_.Name -notin $allowed })
if ($extra.Count) { throw "Files that do not belong in a release: $($extra.FullName -join ', ')" }

# Written by hand, not with Compress-Archive: Windows PowerShell's puts \ in the names, which some
# programs extract as one long file name.
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip }
$z = [IO.Compression.ZipFile]::Open($zip, 'Create')
try {
    foreach ($f in Get-ChildItem $work -Recurse -File) {
        $entry = $f.FullName.Substring($work.Length + 1).Replace('\', '/')
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $f.FullName, $entry, 'Optimal')
    }
} finally { $z.Dispose() }

$hash = { param($p) (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower() }
$lines = "SHA-256:`n`n- ``$name.zip``: ``$(& $hash $zip)```n- ``$GameId.nro``: ``$(& $hash $nro)``"
$notes = [IO.File]::ReadAllText((Join-Path $texts 'release_notes.md')).Replace('@VERSION@', $version).Replace('@HASHES@', $lines)
$notesFile = Join-Path $out "release_notes_$version$(if ($Trial) { '-TRIAL' }).md"
[IO.File]::WriteAllText($notesFile, $notes, $utf8)
Write-Host "Packed $zip ($('{0:N0}' -f (Get-Item -LiteralPath $zip).Length) bytes)"
Write-Host $lines
Write-Host "Notes: $notesFile"

# One PC test run of the game, for the agent's own build-and-test loop (docs/pc-test-loop.md).
# Taken from ChanseyIsTheBest's Xbox 360 base (tools/run_pc.ps1 there): a named run with its own
# folder, a time limit, no sound, screenshots every few seconds, scripted presses, and nothing
# stopped but the process it started.
#
#   powershell -ExecutionPolicy Bypass -File tools\win\run_pc.ps1 -Game <id> -Name boot1 [-Seconds 120]
#       [-Press "start@600,a@900"] [-Replay out\inputs\title.txt] [-Record out\inputs\new.txt]
#       [-ShotEvery 15] [-Seed 1] [-FreshCard] [-Sound] [-Profile] [-Extra "--interpret"]
#
#   -Seconds    game seconds, then the launcher stops itself (--max-seconds). A real-time limit of
#               three times that plus two minutes stops a hung run (only this run's process).
#   -Press      buttons at guest frames, held 8 frames each (--press): a b c x y z start up down
#               left right. 60 frames a second.
#   -Replay     play a recorded input file (--replay-input); -Record writes one (--record-input).
#               With the same -Seed and memory card, a replayed run repeats.
#   -ShotEvery  a screenshot every N game seconds (patch 0050, --screenshot-every), 0 for none.
#   -Seed       the console clock (--rtc-seed), fixed by default so runs compare.
#   -FreshCard  start from a blank memory card. Without it the run starts from a copy of
#               out\saves\<id>_vmu_A1.bin, so the shared card is never changed by a test run.
#   -Sound      play sound (off by default: the run is paced by the clock, not the sound device).
#   -Profile    sample the game thread (profile.txt in the run folder).
#
# Writes out\pc_runs\<Name>\: run.log (everything the launcher printed), report.txt,
# suggested.toml, screenshot-NNN.png, sheet.png (all screenshots on one page) and summary.txt
# (tools\read_run.py: how the run ended, speed, untranslated calls, errors).
param([string]$Name = 'run', [int]$Seconds = 120, [string]$Press = '', [string]$Replay = '',
      [string]$Record = '', [int]$ShotEvery = 15, [int]$Seed = 1, [switch]$FreshCard,
      [switch]$Sound, [switch]$Profile, [string]$Extra = '', [string]$Game = 'spiderman')
. "$PSScriptRoot\common.ps1"
if (-not (Test-Path $GameExe)) { throw 'Not built yet. Run tools\win\build_pc.ps1 first.' }
Enter-Heavy "run_pc $Name"
trap { Exit-Heavy; break }
if ($Name -notmatch '^[A-Za-z0-9_.-]+$') { throw "-Name '$Name': letters, digits, '.', '-' and '_' only" }

$RunDir = Join-Path $Root "out\pc_runs\$Name"
if (Test-Path $RunDir) { Remove-Item $RunDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $RunDir | Out-Null

$card = Join-Path $RunDir 'vmu_A1.bin'
if (-not $FreshCard -and (Test-Path $VmuFile)) { Copy-Item $VmuFile $card -Force }
$opts = Join-Path $RunDir 'options.txt'
Copy-Item $OptionsFile $opts -Force

$a = @('--config', $GameToml, '--window', '--max-seconds', $Seconds,
       '--report', (Join-Path $RunDir 'report.txt'),
       '--suggest-config', (Join-Path $RunDir 'suggested.toml'),
       '--boot-sr', '0x600000F1', '--vmu', $card, '--options', $opts, '--perf-log',
       '--rtc-seed', $Seed)
$a += $PortLaunchArgs
if (-not $Sound) { $a += '--no-audio' }
if ($ShotEvery -gt 0) { $a += @('--screenshot-every', ($ShotEvery * 60)) }
if ($Press) { $a += @('--press', $Press) }
if ($Replay) { $a += @('--replay-input', (Resolve-Path $Replay).Path) }
if ($Record) {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $Root $Record)) | Out-Null
    $a += @('--record-input', $(if ([IO.Path]::IsPathRooted($Record)) { $Record } else { Join-Path $Root $Record }))
}
if ($Profile) { $a += @('--profile', (Join-Path $RunDir 'profile.txt')) }
$a += @($Extra -split ' ' | Where-Object { $_ })

# Windows PowerShell 5.1 joins -ArgumentList with plain spaces, so quote anything that has one.
$quoted = $a | ForEach-Object { if ("$_" -match '\s') { '"' + $_ + '"' } else { "$_" } }
[IO.File]::WriteAllText((Join-Path $RunDir 'command.txt'), "$GameExe $($quoted -join ' ')`r`n")
$out = Join-Path $RunDir 'stdout.tmp'
$err = Join-Path $RunDir 'stderr.tmp'
# The working folder is the run's, so the screenshots (and F11 captures) land in it.
$p = Start-Process -FilePath $GameExe -ArgumentList $quoted -PassThru -WorkingDirectory $RunDir `
    -RedirectStandardOutput $out -RedirectStandardError $err
$null = $p.Handle  # without this, Windows PowerShell 5.1 loses the exit code
Set-Polite $p
Write-Host "run $Name started (pid $($p.Id)), up to $Seconds game seconds"
$limit = (Get-Date).AddSeconds($Seconds * 3 + 120)
$killed = $false
$guarded = $false
$hung = $false
# A hung game is stopped here, so the owner never has to (idle1, 2026-12-21: the window froze and
# the owner killed it). The launcher writes a perf line every 5 game seconds and flushes it:
# none for 45 s (90 s before the first) means it is stuck.
$lastPerf = 0
$lastChange = Get-Date
while (-not $p.HasExited) {
    if (Test-MemoryGuard) { Stop-OwnTree $p ''; $guarded = $true; $killed = $true; break }
    $perfNow = 0
    try { $perfNow = @(Select-String -Path $out -Pattern '^perf:' -ErrorAction Stop).Count } catch {}
    if ($perfNow -ne $lastPerf) { $lastPerf = $perfNow; $lastChange = Get-Date }
    $quiet = ((Get-Date) - $lastChange).TotalSeconds
    if (($lastPerf -gt 0 -and $quiet -gt 45) -or ($lastPerf -eq 0 -and $quiet -gt 90)) {
        & taskkill.exe /PID $p.Id /T /F 2>&1 | Out-Null
        $hung = $true; $killed = $true
        break
    }
    if ((Get-Date) -gt $limit) {
        Stop-Process -Id $p.Id -Force
        $killed = $true
        break
    }
    Start-Sleep -Seconds 2
}
$p.WaitForExit()
$code = if ($killed) { 'killed' } else { $p.ExitCode }
$log = Join-Path $RunDir 'run.log'
$text = "== run $Name  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  exit $code`r`n"
foreach ($f in @($out, $err)) {
    if (Test-Path $f) { $text += [IO.File]::ReadAllText($f); Remove-Item $f -Force }
}
if ($hung) { $text += "`r`n== stopped by run_pc.ps1: no perf line for $([int]$quiet) s after $lastPerf of them (hung)`r`n" }
elseif ($guarded) { $text += "`r`n== stopped by run_pc.ps1's memory guard: under $($script:StopBelowMb) MB available for 15 s`r`n" }
elseif ($killed) { $text += "`r`n== stopped by run_pc.ps1: still running $($Seconds * 3 + 120) real seconds after the start`r`n" }
[IO.File]::WriteAllText($log, $text, (New-Object Text.UTF8Encoding $false))

& python -I (Join-Path $Root 'tools\read_run.py') $RunDir
Exit-Heavy

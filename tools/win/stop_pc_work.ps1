# Stops the build or game run that Claude's scripts started, and nothing else: the process named in
# out\heavy.lock (build_pc, build_switch or run_pc) and every process under it (compilers, the game).
# For the owner, any time the PC feels slow:
#   powershell -ExecutionPolicy Bypass -File tools\win\stop_pc_work.ps1
# A stopped build resumes where it was on the next build_pc.ps1 (ninja keeps finished steps).
. "$PSScriptRoot\common.ps1"
if (-not (Test-Path $HeavyLock)) { Write-Host 'Nothing is running (no out\heavy.lock).'; exit 0 }
$l = (Get-Content $HeavyLock | Select-Object -First 1) -split ' ', 2
if ($l[0] -match '^\d+$' -and (Get-Process -Id ([int]$l[0]) -ErrorAction SilentlyContinue)) {
    & taskkill.exe /PID $l[0] /T /F | Out-Host
    Write-Host "Stopped $($l[1]) (process $($l[0]) and everything under it)."
} else {
    Write-Host "The lock named $($l[1]) (process $($l[0])), which has already ended."
}
Remove-Item $HeavyLock -Force -ErrorAction SilentlyContinue

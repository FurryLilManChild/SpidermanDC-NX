# Shared helpers for the DreamBase-NX Windows scripts. Dot-source it: . "$PSScriptRoot\common.ps1"
# Scripts that take -Game set $Game before dot-sourcing; spiderman (this port) is the
# default. Per-game values (launcher arguments, translation parts) come from games\<id>\port.cmake.
# Logs are written as UTF-8 to out\logs so Claude can read them through the bridge.

$ErrorActionPreference = 'Stop'
$Root    = (Resolve-Path "$PSScriptRoot\..\..").Path
$LogDir  = Join-Path $Root 'out\logs'
$BuildDir = Join-Path $Root 'build-pc'
$DepsDir = Join-Path $Root '.deps'
$Sdl3Dir = Join-Path $DepsDir 'SDL3-3.4.16'
if (-not $Game) { $Game = 'spiderman' }
$GameId  = $Game
$GameToml = Join-Path $Root "games\$GameId\$GameId.toml"
$GameExe = Join-Path $BuildDir "games\$GameId\${GameId}_boot.exe"
$PortCmake = Join-Path $Root "games\$GameId\port.cmake"
if (-not (Test-Path $PortCmake)) { throw "games\$GameId\port.cmake not found (copy games\_template)." }

# One set(NAME ...) from port.cmake, as a list of words (comments and quotes dropped).
function Get-PortValue([string]$Name) {
    $text = (Get-Content $PortCmake -Raw) -replace '(?m)#.*$', ''
    $m = [regex]::Match($text, "set\(\s*$Name\s+([^)]*)\)")
    if (-not $m.Success) { return @() }
    return @([regex]::Matches($m.Groups[1].Value, '"[^"]*"|\S+') | ForEach-Object { $_.Value.Trim('"') })
}
# The game's own launcher arguments (idle skip, --whole-game), as the Switch layer passes them.
$PortLaunchArgs = Get-PortValue 'PORT_LAUNCH_ARGS'
# The SD card folder (sdmc:/switch/<this>), staged as out\sd\switch\<this>. Left out: the game id.
$SdFolder = (Get-PortValue 'PORT_SD_FOLDER') | Select-Object -First 1
if (-not $SdFolder) { $SdFolder = $GameId }
$PortPartsPc = (Get-PortValue 'PORT_PARTS_PC') | Select-Object -First 1
if (-not $PortPartsPc) { $PortPartsPc = 16 }
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
# The game's memory card (VMU) lives here between runs (out\ is never committed).
$SaveDir = Join-Path $Root 'out\saves'
$VmuFile = Join-Path $SaveDir "${GameId}_vmu_A1.bin"
New-Item -ItemType Directory -Force -Path $SaveDir | Out-Null
# The port menu's options (F1 opens it), kept between runs. Created on first use with low-latency
# frame pacing and the FPS counter on. SA-nx's "smooth" pacing keeps the last frame up whenever the
# render thread is still drawing; that suits a 30 fps game, but a 60 fps game (Crazy Taxi) showed
# about 35 of its 58 frames a second with it (CTDC-nx, 2026-11-03).
$OptionsFile = Join-Path $SaveDir "${GameId}_options.txt"
if (-not (Test-Path $OptionsFile)) {
    [IO.File]::WriteAllText($OptionsFile, "SHOW_FPS=1`r`n", (New-Object Text.UTF8Encoding $false))
}

# The diagnostic build (build_pc.ps1 -Trace, trace_run.ps1) lives in its own folder.
function Use-TraceBuild {
    $script:BuildDir = Join-Path $Root 'build-trace'
    $script:GameExe = Join-Path $script:BuildDir "games\$GameId\${GameId}_boot.exe"
}

function Write-Log([string]$File, [string]$Text) {
    [IO.File]::AppendAllText((Join-Path $LogDir $File), $Text + "`r`n", (New-Object Text.UTF8Encoding $false))
}

function Start-Log([string]$File, [string]$Title) {
    $p = Join-Path $LogDir $File
    [IO.File]::WriteAllText($p, "== $Title  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`r`n", (New-Object Text.UTF8Encoding $false))
    return $p
}

# Puts the x64 MSVC compiler, linker and Windows SDK on PATH for this PowerShell window.
function Enter-DevShell {
    if (Get-Command cl.exe -ErrorAction SilentlyContinue) { return }
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (-not (Test-Path $vswhere)) { throw 'Visual Studio 2022 (or its Build Tools) is not installed. Run tools\win\setup_pc.ps1 first.' }
    $vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if (-not $vs) { throw 'No Visual Studio install with the C++ x64 tools. Run tools\win\setup_pc.ps1 first.' }
    Import-Module (Join-Path $vs 'Common7\Tools\Microsoft.VisualStudio.DevShell.dll')
    Enter-VsDevShell -VsInstallPath $vs -SkipAutomaticLocation -DevCmdArguments '-arch=x64 -host_arch=x64' | Out-Null
}

# Windows CMake and Ninja, never MSYS2 or Git-for-Windows copies (devkitPro installs MSYS2, and
# its cmake turns C:\CT2-nx into /c/CT2-nx/C:/CT2-nx). Visual Studio's bundled copies come first.
function Find-WinTool([string]$Name) {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    $cands = @()
    if (Test-Path $vswhere) {
        $vs = & $vswhere -latest -products * -property installationPath
        if ($vs) {
            $ext = Join-Path $vs 'Common7\IDE\CommonExtensions\Microsoft\CMake'
            if ($Name -eq 'cmake') { $cands += Join-Path $ext 'CMake\bin\cmake.exe' }
            if ($Name -eq 'ninja') { $cands += Join-Path $ext 'Ninja\ninja.exe' }
        }
    }
    if ($Name -eq 'cmake') { $cands += "$env:ProgramFiles\CMake\bin\cmake.exe" }
    $cands += (Get-Command "$Name.exe" -All -ErrorAction SilentlyContinue | ForEach-Object { $_.Source })
    foreach ($c in $cands) {
        if ($c -and (Test-Path $c) -and ($c -notmatch '(?i)msys|devkitpro|\\usr\\bin|\\mingw')) { return $c }
    }
    throw "No Windows $Name.exe found. Run tools\win\setup_pc.ps1 (it installs one), then try again."
}

# Applies patches\dream-recomp\*.patch to the submodule as one set, in name order. Later patches
# may edit lines earlier ones added, so a patch cannot be checked on its own. A stamp records which
# set is applied; when the set changes, the submodule is reset to its pinned files and the whole
# set is applied again. Unchanged set: nothing is touched, so nothing is rebuilt.
function Apply-Patches {
    $sub = Join-Path $Root 'dream-recomp'
    $stamp = Join-Path $Root 'out\dream-patches.stamp'
    $patches = @(Get-ChildItem (Join-Path $Root 'patches\dream-recomp\*.patch') | Sort-Object Name)
    $sha = [Security.Cryptography.SHA256]::Create()
    $all = New-Object IO.MemoryStream
    foreach ($p in $patches) { $b = [IO.File]::ReadAllBytes($p.FullName); $all.Write($b, 0, $b.Length) }
    $want = -join ($sha.ComputeHash($all.ToArray()) | ForEach-Object { $_.ToString('x2') })
    $have = ''
    if (Test-Path $stamp) { $have = (Get-Content $stamp -Raw).Trim() }
    if ($have -eq $want) { return }

    $ErrorActionPreference = 'Continue'  # git writes progress and notes to stderr
    Write-Host 'Applying dream-recomp patches ...'
    # ZombieRev-nx: the set is applied to a fresh copy of the pinned sources in out\, and only
    # files whose bytes differ are copied into the submodule. Resetting the submodule in place gave
    # every patched file a new time stamp, so one small runtime patch rebuilt the whole game.
    $patched = Join-Path $Root 'out\dream-patched'
    $tarFile = Join-Path $Root 'out\dream-pin.tar'
    if (Test-Path $patched) { Remove-Item $patched -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $patched | Out-Null
    # The commit the superproject pins, not the submodule's HEAD.
    $pin = (& git -C $Root rev-parse HEAD:dream-recomp).Trim()
    $msg = & git -C $sub archive -o $tarFile $pin 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Log 'build_pc.log' "git archive failed: $msg"
        throw 'git archive of dream-recomp failed. Tell Claude.'
    }
    # CT2-nx: Windows' own tar (bsdtar) by full path. A plain `tar` can be Git's GNU tar, which
    # reads "C:\..." as a remote host and fails (CT2-nx's first PC build, 2026-11-06).
    $tarExe = Join-Path $env:SystemRoot 'System32\tar.exe'
    if (-not (Test-Path $tarExe)) { $tarExe = 'tar' }
    Write-Log 'build_pc.log' "unpacking the pinned sources with $tarExe"
    $msg = & $tarExe -xf $tarFile -C $patched 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Log 'build_pc.log' "unpacking failed: $msg"
        throw 'Unpacking dream-recomp failed. Tell Claude.'
    }
    Remove-Item $tarFile -Force
    & git -C $patched init -q 2>&1 | Out-Null
    foreach ($p in $patches) {
        $msg = & git -C $patched apply --whitespace=nowarn $p.FullName 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Log 'build_pc.log' "patch $($p.Name) failed: $msg"
            throw "Patch $($p.Name) does not apply. Tell Claude."
        }
        Write-Log 'build_pc.log' "applied $($p.Name)"
    }
    $changed = 0
    $gitDir = Join-Path $patched '.git'
    foreach ($f in Get-ChildItem $patched -Recurse -File -Force) {
        if ($f.FullName.StartsWith($gitDir)) { continue }
        $rel = $f.FullName.Substring($patched.Length + 1)
        $dst = Join-Path $sub $rel
        $same = $false
        if (Test-Path $dst) {
            $same = (Get-FileHash $f.FullName -Algorithm SHA256).Hash -eq (Get-FileHash $dst -Algorithm SHA256).Hash
        }
        if (-not $same) {
            New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
            Copy-Item $f.FullName $dst -Force
            (Get-Item $dst).LastWriteTime = Get-Date
            $changed++
        }
    }
    # Files an earlier set added (untracked, not ignored) that this set no longer has: removed.
    foreach ($rel in (& git -C $sub ls-files --others --exclude-standard)) {
        $dst = Join-Path $sub $rel
        if ((Test-Path $dst -PathType Leaf) -and -not (Test-Path (Join-Path $patched $rel))) {
            Remove-Item $dst -Force; $changed++
        }
    }
    Remove-Item $patched -Recurse -Force
    Write-Host "  $($patches.Count) patches, $changed files changed in dream-recomp"
    Write-Log 'build_pc.log' "$changed files changed in dream-recomp"
    [IO.File]::WriteAllText($stamp, $want)
}

# Memory the owner's PC keeps for itself while a build or run goes on (SpidermanDC-nx,
# 2026-12-20: three compiles of 5 MB game units on a PC with 9.7 GB visible filled its memory,
# Windows paged, and the mouse barely moved). Every number here is in MB.
$script:ReserveMb   = 3072   # never planned for the build: Windows, the owner's apps, this shell
$script:PerJobMb    = 3072   # one MSVC or GCC compile of a ~5 MB translated unit, at its peak
$script:StartMinMb  = 2048   # a build or run does not start with less available than this
$script:GuardMinMb  = 1024   # below this for 10 s, the memory guard stops our own process tree

function Get-AvailableMb {
    return [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1KB)
}

# Parallel compile jobs: what the memory free right now allows once the reserve is kept, one job
# per 3 GB, and never more than a quarter of the logical cores (the owner keeps using the PC).
# Total RAM is not the measure: on 2026-12-20 it gave 3 jobs with 2.8 GB actually free.
function Get-BuildJobs {
    $cores = [Environment]::ProcessorCount
    $avail = Get-AvailableMb
    $byRam = [math]::Floor(($avail - $script:ReserveMb) / $script:PerJobMb)
    $jobs = [math]::Max(1, [math]::Min([math]::Max(1, [math]::Floor($cores / 4)), $byRam))
    Write-Host ("Memory available {0:N0} MB, reserve {1:N0} MB: {2} job(s)" -f $avail, $script:ReserveMb, $jobs)
    return $jobs
}

# One heavy thing at a time (a build or a game run): a lock file with the owner process id. A lock
# whose process is gone is stale and taken over.
$script:HeavyLock = Join-Path $Root 'out\heavy.lock'
function Enter-Heavy([string]$What) {
    New-Item -ItemType Directory -Force -Path (Split-Path $script:HeavyLock) | Out-Null
    if (Test-Path $script:HeavyLock) {
        $l = (Get-Content $script:HeavyLock -ErrorAction SilentlyContinue | Select-Object -First 1) -split ' ', 2
        if ($l[0] -match '^\d+$' -and (Get-Process -Id ([int]$l[0]) -ErrorAction SilentlyContinue)) {
            throw "Another build or run is going on ($($l[1]), process $($l[0])). One at a time: wait for it, or stop it with tools\win\stop_pc_work.ps1."
        }
    }
    $avail = Get-AvailableMb
    if ($avail -lt $script:StartMinMb) {
        throw ("Only {0:N0} MB of memory available (at least {1:N0} MB needed to start without slowing the PC). Close something, or try again later." -f $avail, $script:StartMinMb)
    }
    Set-Content -Path $script:HeavyLock -Value "$PID $What" -Encoding ascii
}
function Exit-Heavy {
    if (Test-Path $script:HeavyLock) {
        $l = (Get-Content $script:HeavyLock -ErrorAction SilentlyContinue | Select-Object -First 1) -split ' ', 2
        if ($l[0] -eq "$PID") { Remove-Item $script:HeavyLock -Force -ErrorAction SilentlyContinue }
    }
}

# Below-normal priority for a process we start: the owner's mouse, windows and apps come first.
# Windows gives child processes a below-normal parent's class, so ninja's compilers get it too.
function Set-Polite($Proc) {
    try { $Proc.PriorityClass = [Diagnostics.ProcessPriorityClass]::BelowNormal } catch {}
}

# The memory guard, called every few seconds while one of our processes runs: true once available
# memory has stayed under the floor for two checks in a row (10 s). The caller then stops only its
# own process tree (taskkill /T on its own process id) and says why; ninja resumes next time.
$script:GuardLow = 0
function Test-MemoryGuard {
    if ((Get-AvailableMb) -lt $script:GuardMinMb) { $script:GuardLow += 1 } else { $script:GuardLow = 0 }
    return ($script:GuardLow -ge 2)
}
function Stop-OwnTree($Proc, [string]$LogName) {
    $avail = Get-AvailableMb
    & taskkill.exe /PID $Proc.Id /T /F 2>&1 | Out-Null
    $msg = "stopped by the memory guard: {0:N0} MB available (floor {1:N0} MB)" -f $avail, $script:GuardMinMb
    Write-Host $msg
    if ($LogName) { Write-Log "$LogName.log" "== $msg" }
}

# Runs a program with its output going straight to a UTF-8 log, and every few seconds shows the
# newest progress line (Ninja's [n/N]) so a long build is not a silent window.
function Invoke-Logged([string]$Exe, [string[]]$ArgList, [string]$LogName, [string]$Pattern = '^\[\d+/\d+\]') {
    $out = Join-Path $LogDir "$LogName.out.tmp"
    $err = Join-Path $LogDir "$LogName.err.tmp"
    # Windows PowerShell 5.1 joins -ArgumentList with plain spaces, so quote anything that has one.
    $quoted = $ArgList | ForEach-Object { if ("$_" -match '\s') { '"' + $_ + '"' } else { "$_" } }
    $p = Start-Process -FilePath $Exe -ArgumentList $quoted -NoNewWindow -PassThru `
        -RedirectStandardOutput $out -RedirectStandardError $err -WorkingDirectory $Root
    $null = $p.Handle  # without this, Windows PowerShell 5.1 loses the exit code
    Set-Polite $p
    $last = ''
    $guarded = $false
    while (-not $p.HasExited) {
        Start-Sleep -Seconds 5
        if (Test-MemoryGuard) { Stop-OwnTree $p $LogName; $guarded = $true; break }
        if (Test-Path $out) {
            # Visual Studio prints thousands of C4702 warnings for each big game unit, so look well back
            # (40 lines showed "1 of 26" for half an hour while 11 units had finished).
            $line = Get-Content $out -Tail 20000 -ErrorAction SilentlyContinue | Where-Object { $_ -match $Pattern } | Select-Object -Last 1
            if ($line -and $line -ne $last) {
                $m = [regex]::Match($line, '^\[(\d+)/(\d+)\]')
                if ($m.Success) { Write-Host ("  {0} of {1} steps" -f $m.Groups[1].Value, $m.Groups[2].Value) }
                else { Write-Host "  $line" }
                $last = $line
            }
        }
    }
    $p.WaitForExit()
    $code = if ($guarded) { 99 } else { $p.ExitCode }
    $log = Join-Path $LogDir "$LogName.log"
    foreach ($f in @($out, $err)) {
        if (Test-Path $f) {
            [IO.File]::AppendAllText($log, [IO.File]::ReadAllText($f), (New-Object Text.UTF8Encoding $false))
            Remove-Item $f -Force
        }
    }
    Write-Log "$LogName.log" "== exit code $code"
    return $code
}

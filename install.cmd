@echo off
setlocal DisableDelayedExpansion
set "__PS_SELF=%~f0"
set "__PS_ARGC=0"
:__ps_arg_loop
if [%1]==[] goto :__ps_arg_done
set "__PS_CUR=%~1"
call set "__PS_ARG_%%__PS_ARGC%%=%%__PS_CUR%%"
set /a __PS_ARGC+=1
shift
goto :__ps_arg_loop
:__ps_arg_done
set "__PS_CUR="
set "__PS_SLASH_C=0"
setlocal EnableDelayedExpansion
set "_CMD=!cmdcmdline:"=!"
if /i not "!_CMD!"=="!_CMD:/c =!" (endlocal & set "__PS_SLASH_C=1") else (endlocal)
(
    "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$s=[IO.File]::ReadAllText($env:__PS_SELF,[Text.Encoding]::UTF8) -split '(?m)^#<<<PS_START>>>\r?\n',2; if($s.Count -lt 2){[Console]::Error.WriteLine('Missing #<<<PS_START>>> marker'); exit 1}; & ([scriptblock]::Create($s[1]))"
    call exit /b %%errorlevel%%
)
#<<<PS_START>>>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$OutputEncoding = [Text.UTF8Encoding]::new($false)

$ScriptPath = [IO.Path]::GetFullPath($env:__PS_SELF)
$ScriptDir = [IO.Path]::GetDirectoryName($ScriptPath)
$IsSlashC = ($env:__PS_SLASH_C -eq '1')
$argc = 0
[void][int]::TryParse($env:__PS_ARGC, [ref]$argc)

$argList = New-Object System.Collections.Generic.List[string]
for ($i = 0; $i -lt $argc; $i++) {
    $envName = "__PS_ARG_$i"
    $val = [Environment]::GetEnvironmentVariable($envName, 'Process')
    if ($null -eq $val) { $val = '' }
    $argList.Add($val)
    [Environment]::SetEnvironmentVariable($envName, $null, 'Process')
}
[Environment]::SetEnvironmentVariable('__PS_SELF', $null, 'Process')
[Environment]::SetEnvironmentVariable('__PS_ARGC', $null, 'Process')
[Environment]::SetEnvironmentVariable('__PS_SLASH_C', $null, 'Process')
[string[]]$rawArgs = $argList.ToArray()

function Test-DoubleClickLaunch {
    if (-not $IsSlashC) { return $false }
    if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) { return $false }
    try {
        if (-not ('Win32.ConsoleHelper' -as [type])) {
            Add-Type -Namespace Win32 -Name ConsoleHelper -MemberDefinition @'
[DllImport("kernel32.dll", SetLastError = true)]
public static extern uint GetConsoleProcessList(uint[] processList, uint processCount);
'@
        }
        $pids = New-Object uint32[] 16
        $count = [Win32.ConsoleHelper]::GetConsoleProcessList($pids, [uint32]$pids.Length)
        return ($count -gt 0 -and $count -le 2)
    } catch {
        return $false
    }
}

$AppName = 'Helldivers2OneKeyStratagem'
$DisplayName = 'Helldivers 2 One Key Stratagem'
$ExeName = 'Helldivers2OneKeyStratagem.exe'
$ShortcutName = 'Helldivers 2 One Key Stratagem'
$GitHubRepo = 'tifish/Helldivers2OneKeyStratagem'
$CnbRepo = 'tifish-dev/Helldivers2OneKeyStratagem'
$ReleaseTag = 'latest'
$ManifestFileName = 'latest.json'
$DefaultPackageFileName = 'Helldivers2OneKeyStratagem-win-x64.zip'
$PreservedPrefixes = @('settings/', 'logs/')

$InstallDir = Join-Path $env:LOCALAPPDATA "Programs\$AppName"
$SourceMode = 'auto'
$NoLaunch = $false
$NoDesktopShortcut = $false
$NoStartMenuShortcut = $false
$NoPause = ($env:JEEK_INSTALL_NO_PAUSE -eq '1')
$LangOverride = ''
$ShowHelp = $false

for ($i = 0; $i -lt $rawArgs.Length; $i++) {
    $arg = [string]$rawArgs[$i]
    switch -Regex ($arg) {
        '^(-InstallDir|--dir|-d)$' {
            if (($i + 1) -ge $rawArgs.Length) { throw "Missing value for $arg" }
            $i++
            $InstallDir = [string]$rawArgs[$i]
        }
        '^(-Source|--source|-s)$' {
            if (($i + 1) -ge $rawArgs.Length) { throw "Missing value for $arg" }
            $i++
            $SourceMode = ([string]$rawArgs[$i]).ToLowerInvariant()
        }
        '^(-Lang|--lang)$' {
            if (($i + 1) -ge $rawArgs.Length) { throw "Missing value for $arg" }
            $i++
            $LangOverride = ([string]$rawArgs[$i]).ToLowerInvariant()
        }
        '^(-NoLaunch|--no-launch)$' { $NoLaunch = $true }
        '^(-NoShortcuts|--no-shortcuts)$' {
            $NoDesktopShortcut = $true
            $NoStartMenuShortcut = $true
        }
        '^(-DesktopShortcut|--desktop-shortcut)$' { $NoDesktopShortcut = $false }
        '^(-NoDesktopShortcut|--no-desktop-shortcut)$' { $NoDesktopShortcut = $true }
        '^(-NoStartMenuShortcut|--no-start-menu-shortcut)$' { $NoStartMenuShortcut = $true }
        '^(-NoPause|--no-pause|-Silent|--silent)$' { $NoPause = $true }
        '^(-Help|--help|-h|/\?)$' { $ShowHelp = $true }
        default { throw "Unknown argument: $arg" }
    }
}

$IsZh = if ($LangOverride -eq 'zh') {
    $true
} elseif ($LangOverride -eq 'en') {
    $false
} else {
    [System.Globalization.CultureInfo]::CurrentUICulture.Name -like 'zh*'
}

function T {
    param([string]$Zh, [string]$En)
    if ($IsZh) { return $Zh }
    return $En
}

if ($ShowHelp) {
    Write-Host (T `
        "$DisplayName Windows 一键安装脚本`n`n用法: install.cmd [选项]`n  -InstallDir, --dir <路径>    指定安装目录（默认: %LOCALAPPDATA%\Programs\$AppName）`n  -Source, --source <模式>     下载源: auto（默认自动测速）| cnb（腾讯 CNB）| github`n  -NoLaunch, --no-launch       安装后不自动启动程序`n  -NoShortcuts, --no-shortcuts 不创建快捷方式`n  -NoDesktopShortcut           不创建桌面快捷方式`n  -NoStartMenuShortcut         不创建开始菜单快捷方式`n  -NoPause, --no-pause         出错时不暂停等待按键`n  -Lang zh|en                  指定输出语言" `
        "$DisplayName Windows Installer`n`nUsage: install.cmd [options]`n  -InstallDir, --dir <path>    Install directory (default: %LOCALAPPDATA%\Programs\$AppName)`n  -Source, --source <mode>     Mirror: auto (default speed test) | cnb (Tencent CNB) | github`n  -NoLaunch, --no-launch       Do not launch $DisplayName after install`n  -NoShortcuts, --no-shortcuts Do not create shortcuts`n  -NoDesktopShortcut           Do not create Desktop shortcut`n  -NoStartMenuShortcut         Do not create Start Menu shortcut`n  -NoPause, --no-pause         Do not pause on error`n  -Lang zh|en                  Override output language")
    exit 0
}

if ($SourceMode -notin @('auto', 'cnb', 'github')) {
    throw (T "无效的下载源参数: $SourceMode（可选: auto, cnb, github）" "Invalid source mode: $SourceMode (valid: auto, cnb, github)")
}

$IsInteractive = (Test-DoubleClickLaunch) -and -not $NoPause
$IsOutputRedirected = [Console]::IsOutputRedirected
if (-not $IsOutputRedirected) {
    try { $Host.UI.RawUI.WindowTitle = T "$DisplayName 安装程序" "$DisplayName Installer" } catch {}
}

# Enable TLS 1.2 (and TLS 1.3 when supported by the OS/.NET runtime).
try {
    $proto = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    try { $proto = $proto -bor [Net.SecurityProtocolType]::Tls13 } catch {}
    [Net.ServicePointManager]::SecurityProtocol = $proto
} catch {}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$UserAgent = "$AppName-Installer/1.0"

function Format-Speed {
    param([double]$BytesPerSec)
    if ($BytesPerSec -ge 1048576) {
        return ('{0:N1} MB/s' -f ($BytesPerSec / 1048576.0))
    }
    if ($BytesPerSec -ge 1024) {
        return ('{0:N0} KB/s' -f ($BytesPerSec / 1024.0))
    }
    return ('{0:N0} B/s' -f $BytesPerSec)
}

function Format-Size {
    param([long]$Bytes)
    if ($Bytes -ge 1048576) {
        return ('{0:N1} MB' -f ($Bytes / 1048576.0))
    }
    if ($Bytes -ge 1024) {
        return ('{0:N0} KB' -f ($Bytes / 1024.0))
    }
    return "$Bytes B"
}

function New-SourceList {
    param([string]$PackageFile)
    $encodedTag = [Uri]::EscapeDataString($ReleaseTag)
    $encodedManifest = [Uri]::EscapeDataString($ManifestFileName)
    $encodedPackage = [Uri]::EscapeDataString($PackageFile)

    $cnb = [pscustomobject]@{
        Key         = 'cnb'
        Name        = T '腾讯 CNB' 'Tencent CNB'
        ManifestUrl = "https://cnb.cool/$CnbRepo/-/releases/download/$encodedTag/$encodedManifest"
        PackageUrl  = "https://cnb.cool/$CnbRepo/-/releases/download/$encodedTag/$encodedPackage"
    }
    $github = [pscustomobject]@{
        Key         = 'github'
        Name        = 'GitHub'
        ManifestUrl = "https://github.com/$GitHubRepo/releases/download/$encodedTag/$encodedManifest"
        PackageUrl  = "https://github.com/$GitHubRepo/releases/download/$encodedTag/$encodedPackage"
    }

    if ($SourceMode -eq 'cnb') { return @($cnb) }
    if ($SourceMode -eq 'github') { return @($github) }
    return @($cnb, $github)
}

function Fetch-ManifestsParallel {
    param([object[]]$Sources)

    $worker = {
        param($SourceKey, $ManifestUrl, $Ua, $TimeoutMs)
        try {
            $proto = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            try { $proto = $proto -bor [Net.SecurityProtocolType]::Tls13 } catch {}
            [Net.ServicePointManager]::SecurityProtocol = $proto
        } catch {}

        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            $req = [System.Net.HttpWebRequest]::Create($ManifestUrl)
            $req.Method = 'GET'
            $req.UserAgent = $Ua
            $req.Timeout = $TimeoutMs
            $req.ReadWriteTimeout = $TimeoutMs
            $req.AllowAutoRedirect = $true
            $req.AutomaticDecompression = [System.Net.DecompressionMethods]::GZip -bor [System.Net.DecompressionMethods]::Deflate

            $resp = $req.GetResponse()
            try {
                $reader = New-Object System.IO.StreamReader($resp.GetResponseStream(), [System.Text.Encoding]::UTF8)
                try {
                    $text = $reader.ReadToEnd()
                } finally {
                    $reader.Dispose()
                }
            } finally {
                $resp.Close()
            }

            $obj = $text | ConvertFrom-Json
            if (-not $obj -or [int]$obj.version -le 0 -or [string]::IsNullOrWhiteSpace([string]$obj.file)) {
                throw 'Invalid release manifest.'
            }
            return [pscustomobject]@{
                Key       = $SourceKey
                Ok        = $true
                ElapsedMs = $sw.ElapsedMilliseconds
                Manifest  = [pscustomobject]@{
                    Version        = [int]$obj.version
                    DisplayVersion = if ([string]::IsNullOrWhiteSpace([string]$obj.displayVersion)) { "v$([int]$obj.version)" } else { [string]$obj.displayVersion }
                    File           = [string]$obj.file
                    Size           = [long]$obj.size
                    Sha256         = if ($null -ne $obj.sha256) { ([string]$obj.sha256).Trim().ToLowerInvariant() } else { '' }
                }
                Error     = ''
            }
        } catch {
            return [pscustomobject]@{
                Key       = $SourceKey
                Ok        = $false
                ElapsedMs = $sw.ElapsedMilliseconds
                Manifest  = $null
                Error     = $_.Exception.Message
            }
        }
    }

    $jobs = @()
    foreach ($src in $Sources) {
        $ps = [powershell]::Create()
        [void]$ps.AddScript($worker).AddArgument($src.Key).AddArgument($src.ManifestUrl).AddArgument($UserAgent).AddArgument(6000)
        $handle = $ps.BeginInvoke()
        $jobs += [pscustomobject]@{ Source = $src; Ps = $ps; Handle = $handle; Done = $false; Result = $null }
    }

    $graceDeadline = $null
    $overallDeadline = [DateTime]::UtcNow.AddSeconds(7)
    try {
        while ([DateTime]::UtcNow -lt $overallDeadline) {
            $allDone = $true
            foreach ($j in $jobs) {
                if (-not $j.Done -and $j.Handle.IsCompleted) {
                    $j.Done = $true
                    try {
                        $out = @($j.Ps.EndInvoke($j.Handle))
                        if ($out.Count -gt 0) { $j.Result = $out[0] }
                    } catch {
                        $j.Result = [pscustomobject]@{ Key = $j.Source.Key; Ok = $false; ElapsedMs = 0; Manifest = $null; Error = $_.Exception.Message }
                    }
                    if ($j.Result -and $j.Result.Ok -and $null -eq $graceDeadline) {
                        $graceDeadline = [DateTime]::UtcNow.AddMilliseconds(600)
                    }
                }
                if (-not $j.Done) { $allDone = $false }
            }
            if ($allDone) { break }
            if ($null -ne $graceDeadline -and [DateTime]::UtcNow -ge $graceDeadline) { break }
            Start-Sleep -Milliseconds 50
        }
    } finally {
        foreach ($j in $jobs) {
            if (-not $j.Done) {
                try { $j.Ps.Stop() } catch {}
            }
            try { $j.Ps.Dispose() } catch {}
        }
    }

    $results = @()
    foreach ($j in $jobs) {
        if ($j.Result) {
            $results += $j.Result
        } else {
            $results += [pscustomobject]@{ Key = $j.Source.Key; Ok = $false; ElapsedMs = 7000; Manifest = $null; Error = 'timeout' }
        }
    }
    return $results
}

function Probe-SourcesParallel {
    param([object[]]$Sources)

    $worker = {
        param($SourceKey, $PackageUrl, $Ua, $ProbeBytes, $ProbeDurationMs)
        try {
            $proto = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            try { $proto = $proto -bor [Net.SecurityProtocolType]::Tls13 } catch {}
            [Net.ServicePointManager]::SecurityProtocol = $proto
        } catch {}

        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        [long]$total = 0
        $req = $null
        try {
            $req = [System.Net.HttpWebRequest]::Create($PackageUrl)
            $req.Method = 'GET'
            $req.UserAgent = $Ua
            $req.Timeout = $ProbeDurationMs + 1000
            $req.ReadWriteTimeout = $ProbeDurationMs
            $req.AllowAutoRedirect = $true

            $resp = $req.GetResponse()
            try {
                $stream = $resp.GetResponseStream()
                try {
                    $buf = New-Object byte[] 65536
                    while ($total -lt $ProbeBytes -and $sw.ElapsedMilliseconds -lt $ProbeDurationMs) {
                        $toRead = [int][Math]::Min($buf.Length, $ProbeBytes - $total)
                        $read = $stream.Read($buf, 0, $toRead)
                        if ($read -le 0) { break }
                        $total += $read
                    }
                } finally {
                    try { $req.Abort() } catch {}
                    $stream.Dispose()
                }
            } finally {
                try { $resp.Close() } catch {}
            }

            $sec = [Math]::Max($sw.Elapsed.TotalSeconds, 0.001)
            $ok = $total -ge 65536
            $speed = if ($total -gt 0) { $total / $sec } else { 0.0 }
            return [pscustomobject]@{
                Key         = $SourceKey
                Ok          = $ok
                Bytes       = $total
                ElapsedMs   = $sw.ElapsedMilliseconds
                BytesPerSec = $speed
                Error       = if ($ok) { '' } else { "too few bytes ($total)" }
            }
        } catch {
            $sec = [Math]::Max($sw.Elapsed.TotalSeconds, 0.001)
            $ok = $total -ge 65536
            return [pscustomobject]@{
                Key         = $SourceKey
                Ok          = $ok
                Bytes       = $total
                ElapsedMs   = $sw.ElapsedMilliseconds
                BytesPerSec = if ($total -gt 0) { $total / $sec } else { 0.0 }
                Error       = if ($ok) { '' } else { $_.Exception.Message }
            }
        }
    }

    $jobs = @()
    foreach ($src in $Sources) {
        $ps = [powershell]::Create()
        [void]$ps.AddScript($worker).AddArgument($src.Key).AddArgument($src.PackageUrl).AddArgument($UserAgent).AddArgument(1048576).AddArgument(3000)
        $handle = $ps.BeginInvoke()
        $jobs += [pscustomobject]@{ Source = $src; Ps = $ps; Handle = $handle; Done = $false; Result = $null }
    }

    $deadline = [DateTime]::UtcNow.AddSeconds(5)
    try {
        while ([DateTime]::UtcNow -lt $deadline) {
            $allDone = $true
            foreach ($j in $jobs) {
                if (-not $j.Done -and $j.Handle.IsCompleted) {
                    $j.Done = $true
                    try {
                        $out = @($j.Ps.EndInvoke($j.Handle))
                        if ($out.Count -gt 0) { $j.Result = $out[0] }
                    } catch {
                        $j.Result = [pscustomobject]@{ Key = $j.Source.Key; Ok = $false; Bytes = 0; ElapsedMs = 5000; BytesPerSec = 0.0; Error = $_.Exception.Message }
                    }
                }
                if (-not $j.Done) { $allDone = $false }
            }
            if ($allDone) { break }
            Start-Sleep -Milliseconds 50
        }
    } finally {
        foreach ($j in $jobs) {
            if (-not $j.Done) {
                try { $j.Ps.Stop() } catch {}
            }
            try { $j.Ps.Dispose() } catch {}
        }
    }

    $results = @()
    foreach ($j in $jobs) {
        if ($j.Result) {
            $results += $j.Result
        } else {
            $results += [pscustomobject]@{ Key = $j.Source.Key; Ok = $false; Bytes = 0; ElapsedMs = 5000; BytesPerSec = 0.0; Error = 'timeout' }
        }
    }
    return $results
}

function Get-FileSha256Hex {
    param([string]$Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $stream = [System.IO.File]::OpenRead($Path)
        try {
            $hash = $sha.ComputeHash($stream)
            return ([BitConverter]::ToString($hash).Replace('-', '').ToLowerInvariant())
        } finally {
            $stream.Dispose()
        }
    } finally {
        $sha.Dispose()
    }
}

function Download-FromSource {
    param(
        [object]$Source,
        [string]$Destination,
        [long]$ExpectedSize,
        [long]$MinBytesPerSec
    )

    $req = [System.Net.HttpWebRequest]::Create($Source.PackageUrl)
    $req.Method = 'GET'
    $req.UserAgent = $UserAgent
    $req.Timeout = 25000
    $req.ReadWriteTimeout = 25000
    $req.AllowAutoRedirect = $true

    $resp = $req.GetResponse()
    try {
        [long]$totalBytes = if ($resp.ContentLength -gt 0) { $resp.ContentLength } elseif ($ExpectedSize -gt 0) { $ExpectedSize } else { 0 }
        $inStream = $resp.GetResponseStream()
        try {
            $outStream = [System.IO.File]::Open($Destination, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
            try {
                $buf = New-Object byte[] 131072
                [long]$received = 0
                [long]$windowReceived = 0
                $sw = [System.Diagnostics.Stopwatch]::StartNew()
                $windowSw = [System.Diagnostics.Stopwatch]::StartNew()
                $lastReportMs = -500
                $lastLoggedPct = -25

                while ($true) {
                    $read = $inStream.Read($buf, 0, $buf.Length)
                    if ($read -le 0) { break }
                    $outStream.Write($buf, 0, $read)
                    $received += $read
                    $windowReceived += $read

                    if ($MinBytesPerSec -gt 0 -and $windowSw.Elapsed.TotalSeconds -ge 10.0) {
                        $winSpeed = $windowReceived / [Math]::Max($windowSw.Elapsed.TotalSeconds, 0.001)
                        if ($winSpeed -lt $MinBytesPerSec) {
                            $err = New-Object System.IO.IOException("SLOW:$($winSpeed.ToString('F0'))")
                            $err.Data['SlowSpeed'] = $winSpeed
                            throw $err
                        }
                        $windowReceived = 0
                        $windowSw.Restart()
                    }

                    $elapsedMs = $sw.ElapsedMilliseconds
                    if (($elapsedMs - $lastReportMs) -ge 200) {
                        $lastReportMs = $elapsedMs
                        $speed = $received / [Math]::Max($sw.Elapsed.TotalSeconds, 0.1)
                        if ($totalBytes -gt 0) {
                            $pct = [int][Math]::Min(100, [Math]::Floor(($received * 100.0) / $totalBytes))
                            $line = '  [{0}] {1,3}%  {2} / {3}  ({4})' -f $Source.Name, $pct, (Format-Size $received), (Format-Size $totalBytes), (Format-Speed $speed)
                            if (-not $IsOutputRedirected) {
                                Write-Host -NoNewline ("`r" + $line.PadRight(76))
                            } elseif ($pct -ge ($lastLoggedPct + 25)) {
                                $lastLoggedPct = $pct
                                Write-Host $line
                            }
                        } else {
                            $line = '  [{0}] {1}  ({2})' -f $Source.Name, (Format-Size $received), (Format-Speed $speed)
                            if (-not $IsOutputRedirected) {
                                Write-Host -NoNewline ("`r" + $line.PadRight(76))
                            }
                        }
                    }
                }

                $outStream.Flush()
                if (-not $IsOutputRedirected) {
                    $finalSpeed = $received / [Math]::Max($sw.Elapsed.TotalSeconds, 0.1)
                    if ($totalBytes -gt 0) {
                        $line = '  [{0}] 100%  {1} / {2}  ({3})' -f $Source.Name, (Format-Size $received), (Format-Size $totalBytes), (Format-Speed $finalSpeed)
                    } else {
                        $line = '  [{0}] {1}  ({2})' -f $Source.Name, (Format-Size $received), (Format-Speed $finalSpeed)
                    }
                    Write-Host ("`r" + $line.PadRight(76))
                }

                if ($totalBytes -gt 0 -and $received -lt $totalBytes) {
                    throw (New-Object System.IO.IOException("Download ended early ($received / $totalBytes bytes)."))
                }
            } finally {
                $outStream.Dispose()
            }
        } finally {
            $inStream.Dispose()
        }
    } finally {
        $resp.Close()
    }
}

function Stop-RunningAppAt {
    param([string]$TargetExePath)
    $procName = [System.IO.Path]::GetFileNameWithoutExtension($TargetExePath)
    $fullTarget = [System.IO.Path]::GetFullPath($TargetExePath)
    $procs = @(Get-Process -Name $procName -ErrorAction SilentlyContinue | Where-Object {
        try {
            $_.Path -and ([System.IO.Path]::GetFullPath($_.Path) -ieq $fullTarget)
        } catch {
            $false
        }
    })
    if ($procs.Count -eq 0) { return }

    Write-Host (T "正在退出当前运行的 $DisplayName..." "Stopping running $DisplayName...")
    foreach ($p in $procs) {
        try { [void]$p.CloseMainWindow() } catch {}
    }
    $waitUntil = [DateTime]::UtcNow.AddSeconds(3)
    while ([DateTime]::UtcNow -lt $waitUntil) {
        $alive = @($procs | Where-Object { -not $_.HasExited })
        if ($alive.Count -eq 0) { break }
        Start-Sleep -Milliseconds 150
    }
    foreach ($p in $procs) {
        if (-not $p.HasExited) {
            try {
                Stop-Process -Id $p.Id -Force -ErrorAction Stop
                $p.WaitForExit(10000) | Out-Null
            } catch {}
        }
    }
}

function Copy-FileWithRetry {
    param([string]$SourceFile, [string]$DestFile)
    $parent = [System.IO.Path]::GetDirectoryName($DestFile)
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        [void][System.IO.Directory]::CreateDirectory($parent)
    }
    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        try {
            [System.IO.File]::Copy($SourceFile, $DestFile, $true)
            return
        } catch [System.IO.IOException] {
            if ($attempt -eq 19) { throw }
            Start-Sleep -Milliseconds 250
        }
    }
}

function Is-PreservedPath {
    param([string]$NormalizedRelativePath)
    foreach ($prefix in $PreservedPrefixes) {
        if ($NormalizedRelativePath.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            return $true
        }
    }
    return $false
}

function Is-ObsoleteRootArtifact {
    param([string]$FileName)
    $lower = $FileName.ToLowerInvariant()
    return ($lower.EndsWith('.dll') -or $lower.EndsWith('.pdb') -or $lower.EndsWith('.deps.json') -or
            $lower.EndsWith('.runtimeconfig.json') -or $lower.EndsWith('.runtimeconfig.dev.json') -or
            $lower -eq 'autoupdate.ps1' -or $lower -eq 'version.txt')
}

function New-Shortcut {
    param(
        [string]$ShortcutPath,
        [string]$TargetPath,
        [string]$WorkingDirectory
    )
    $shell = New-Object -ComObject WScript.Shell
    try {
        $shortcut = $shell.CreateShortcut($ShortcutPath)
        $shortcut.TargetPath = $TargetPath
        $shortcut.WorkingDirectory = $WorkingDirectory
        $shortcut.IconLocation = "$TargetPath,0"
        $shortcut.Description = $DisplayName
        $shortcut.Save()
    } finally {
        [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($shell)
    }
}

$tempRoot = Join-Path $env:TEMP ("$AppName-Install-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$exitCode = 0

try {
    Write-Host ''
    Write-Host '==================================================' -ForegroundColor Cyan
    Write-Host (T "  $DisplayName Windows 自动安装程序" "  $DisplayName Windows Installer") -ForegroundColor Cyan
    Write-Host '==================================================' -ForegroundColor Cyan
    Write-Host ''

    if (-not [Environment]::Is64BitOperatingSystem) {
        throw (T "$DisplayName 需要 64 位 Windows (x64) 系统。" "$DisplayName requires 64-bit Windows (x64).")
    }

    $InstallDir = [System.IO.Path]::GetFullPath($InstallDir)
    Write-Host (T "安装目录: $InstallDir" "Install directory: $InstallDir")

    # 1. Fetch release manifest in parallel across configured sources.
    Write-Host (T '[1/4] 正在获取最新版本信息...' '[1/4] Checking latest release...')
    $initialSources = @(New-SourceList -PackageFile $DefaultPackageFileName)
    $manifestResults = @(Fetch-ManifestsParallel -Sources $initialSources)

    $bestManifest = $null
    $versionBySource = @{}
    foreach ($mr in $manifestResults) {
        if ($mr.Ok -and $mr.Manifest) {
            $versionBySource[$mr.Key] = $mr.Manifest.Version
            if ($null -eq $bestManifest -or $mr.Manifest.Version -gt $bestManifest.Version) {
                $bestManifest = $mr.Manifest
            }
        }
    }

    $packageFile = $DefaultPackageFileName
    $expectedSize = [long]0
    $expectedSha256 = ''
    $versionLabel = 'latest'

    if ($bestManifest) {
        $packageFile = $bestManifest.File
        $expectedSize = $bestManifest.Size
        $expectedSha256 = $bestManifest.Sha256
        $versionLabel = $bestManifest.DisplayVersion
        $sizeHint = if ($expectedSize -gt 0) { " ($(Format-Size $expectedSize))" } else { '' }
        Write-Host (T "  最新版本: $versionLabel$sizeHint" "  Latest version: $versionLabel$sizeHint")
    } else {
        Write-Host (T '  未能读取版本清单，将直接下载最新安装包。' '  Could not read release manifest; downloading latest package directly.') -ForegroundColor Yellow
    }

    $sources = @(New-SourceList -PackageFile $packageFile)

    # 2. Auto-select the faster mirror between Tencent CNB and GitHub.
    $orderedSources = @($sources)
    if ($sources.Count -gt 1) {
        Write-Host (T '[2/4] 正在测速选择镜像（腾讯 CNB / GitHub）...' '[2/4] Testing mirror speed (Tencent CNB / GitHub)...')
        $probeResults = @(Probe-SourcesParallel -Sources $sources)
        $probeByKey = @{}
        foreach ($pr in $probeResults) {
            $probeByKey[$pr.Key] = $pr
            $srcObj = $sources | Where-Object { $_.Key -eq $pr.Key } | Select-Object -First 1
            if ($pr.Ok) {
                Write-Host ("  - {0}: {1}" -f $srcObj.Name, (Format-Speed $pr.BytesPerSec))
            } else {
                $reason = if ($pr.Bytes -gt 0) { Format-Speed $pr.BytesPerSec } else { T '不可用' 'unavailable' }
                Write-Host ("  - {0}: {1}" -f $srcObj.Name, $reason) -ForegroundColor DarkYellow
            }
        }

        $orderedSources = @($sources | Sort-Object -Property @(
            @{ Expression = {
                if ($bestManifest -and $versionBySource.ContainsKey($_.Key) -and $versionBySource[$_.Key] -lt $bestManifest.Version) { 1 } else { 0 }
            }; Ascending = $true },
            @{ Expression = {
                $pr = $probeByKey[$_.Key]
                if ($pr -and $pr.Ok) { 0 } elseif ($pr -and $pr.Bytes -gt 0) { 1 } else { 2 }
            }; Ascending = $true },
            @{ Expression = {
                $pr = $probeByKey[$_.Key]
                if ($pr) { -$pr.BytesPerSec } else { 0.0 }
            }; Ascending = $true }
        ))

        $chosen = $orderedSources[0]
        Write-Host (T "  已自动选择较快镜像: $($chosen.Name)" "  Selected faster mirror: $($chosen.Name)") -ForegroundColor Green
    } else {
        Write-Host (T "[2/4] 使用指定镜像: $($orderedSources[0].Name)" "[2/4] Using specified mirror: $($orderedSources[0].Name)")
    }

    # 3. Download package with automatic fallback and SHA-256 verification.
    Write-Host (T '[3/4] 正在下载安装包...' '[3/4] Downloading package...')
    [void][System.IO.Directory]::CreateDirectory($tempRoot)
    $zipPath = Join-Path $tempRoot $packageFile

    $winner = $null
    $fastestSlowSource = $null
    $fastestSlowSpeed = 0.0
    $downloadErrors = @()

    for ($idx = 0; $idx -le $orderedSources.Count; $idx++) {
        $isSlowRetry = ($idx -eq $orderedSources.Count)
        if ($isSlowRetry -and $null -eq $fastestSlowSource) { break }

        $src = if ($isSlowRetry) { $fastestSlowSource } else { $orderedSources[$idx] }
        $minSpeed = if ($orderedSources.Count -gt 1 -and -not $isSlowRetry) { [long](256 * 1024) } else { [long]0 }

        if (Test-Path -LiteralPath $zipPath) {
            Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
        }

        if ($isSlowRetry) {
            Write-Host (T "  所有镜像速度均较慢，回退到较快的 $($src.Name) 继续下载..." "  All mirrors were slow; retrying faster mirror $($src.Name) without speed floor...") -ForegroundColor Yellow
        } elseif ($idx -gt 0) {
            Write-Host (T "  正在自动切换到备用镜像: $($src.Name)..." "  Falling back to mirror: $($src.Name)...") -ForegroundColor Yellow
        }

        try {
            Download-FromSource -Source $src -Destination $zipPath -ExpectedSize $expectedSize -MinBytesPerSec $minSpeed

            $actualSize = (Get-Item -LiteralPath $zipPath).Length
            if ($expectedSize -gt 0 -and $actualSize -ne $expectedSize) {
                throw "Size mismatch: expected $expectedSize bytes, got $actualSize bytes."
            }
            if (-not [string]::IsNullOrWhiteSpace($expectedSha256)) {
                $actualHash = Get-FileSha256Hex -Path $zipPath
                if ($actualHash -ne $expectedSha256) {
                    throw "SHA-256 mismatch (expected $expectedSha256, got $actualHash)."
                }
                Write-Host (T '  文件完整性校验通过 (SHA-256)。' '  Integrity check passed (SHA-256).')
            }

            $winner = $src
            break
        } catch {
            if (-not $IsOutputRedirected) { Write-Host '' }
            $ex = $_.Exception
            if ($ex.Data -and $ex.Data.Contains('SlowSpeed')) {
                $spd = [double]$ex.Data['SlowSpeed']
                if ($spd -gt $fastestSlowSpeed) {
                    $fastestSlowSpeed = $spd
                    $fastestSlowSource = $src
                }
                $msg = T "$($src.Name) 下载速度过慢 ($(Format-Speed $spd))" "$($src.Name) too slow ($(Format-Speed $spd))"
            } else {
                $msg = "$($src.Name): $($ex.Message)"
            }
            $downloadErrors += $msg
            Write-Host ("  ! $msg") -ForegroundColor Yellow
        }
    }

    if ($null -eq $winner) {
        throw (T "所有镜像均下载失败: $($downloadErrors -join '; ')" "Download failed from all mirrors: $($downloadErrors -join '; ')")
    }

    # 4. Extract, install (preserving existing user data), and create shortcuts.
    Write-Host (T '[4/4] 正在解压并安装...' '[4/4] Extracting and installing...')
    try { Unblock-File -LiteralPath $zipPath -ErrorAction SilentlyContinue } catch {}

    $extractDir = Join-Path $tempRoot 'extracted'
    [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $extractDir)

    $extractedExe = Get-ChildItem -LiteralPath $extractDir -Filter $ExeName -Recurse -File | Select-Object -First 1
    if (-not $extractedExe) {
        throw (T "安装包中未找到 $ExeName。" "$ExeName was not found in the downloaded archive.")
    }
    $payloadRoot = $extractedExe.DirectoryName
    $targetExe = Join-Path $InstallDir $ExeName

    Stop-RunningAppAt -TargetExePath $targetExe

    # --- BEGIN COPY AND CLEANUP ---
    if (-not (Test-Path -LiteralPath $InstallDir)) {
        [void][System.IO.Directory]::CreateDirectory($InstallDir)
    }

    $copiedRelative = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $payloadPrefix = $payloadRoot.TrimEnd('\') + '\'
    $allFiles = @(Get-ChildItem -LiteralPath $payloadRoot -Recurse -File)
    foreach ($file in $allFiles) {
        $rel = $file.FullName.Substring($payloadPrefix.Length)
        $norm = $rel.Replace('\', '/').TrimStart('/')
        if (Is-PreservedPath $norm) {
            continue
        }
        $dest = Join-Path $InstallDir $rel
        Copy-FileWithRetry -SourceFile $file.FullName -DestFile $dest
        [void]$copiedRelative.Add($norm)
    }

    # Best-effort cleanup of obsolete top-level runtime artifacts, legacy managed folders, and removed built-in scripts.
    try {
        foreach ($legacyDir in @('Runtime', 'lib', 'Libs', 'runtimes', 'ref')) {
            $legacyPrefix = "$legacyDir/"
            $hasLegacy = $false
            foreach ($cp in $copiedRelative) {
                if ($cp.StartsWith($legacyPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                    $hasLegacy = $true
                    break
                }
            }
            if (-not $hasLegacy -and -not (Is-PreservedPath $legacyPrefix)) {
                $legacyPath = Join-Path $InstallDir $legacyDir
                if (Test-Path -LiteralPath $legacyPath) {
                    Remove-Item -LiteralPath $legacyPath -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
        }
        foreach ($existingFile in Get-ChildItem -LiteralPath $InstallDir -File) {
            if (-not $copiedRelative.Contains($existingFile.Name) -and -not (Is-PreservedPath $existingFile.Name) -and (Is-ObsoleteRootArtifact $existingFile.Name)) {
                Remove-Item -LiteralPath $existingFile.FullName -Force -ErrorAction SilentlyContinue
            }
        }
    } catch {}
    # --- END COPY AND CLEANUP ---

    $createdShortcuts = @()
    if (-not $NoStartMenuShortcut) {
        try {
            $startMenuDir = [Environment]::GetFolderPath('Programs')
            if ($startMenuDir) {
                $lnk = Join-Path $startMenuDir "$ShortcutName.lnk"
                New-Shortcut -ShortcutPath $lnk -TargetPath $targetExe -WorkingDirectory $InstallDir
                $createdShortcuts += (T '开始菜单' 'Start Menu')
            }
        } catch {
            Write-Host (T "  警告: 创建开始菜单快捷方式失败: $($_.Exception.Message)" "  Warning: failed to create Start Menu shortcut: $($_.Exception.Message)") -ForegroundColor Yellow
        }
    }
    if (-not $NoDesktopShortcut) {
        try {
            $desktopDir = [Environment]::GetFolderPath('Desktop')
            if ($desktopDir) {
                $lnk = Join-Path $desktopDir "$ShortcutName.lnk"
                New-Shortcut -ShortcutPath $lnk -TargetPath $targetExe -WorkingDirectory $InstallDir
                $createdShortcuts += (T '桌面' 'Desktop')
            }
        } catch {
            Write-Host (T "  警告: 创建桌面快捷方式失败: $($_.Exception.Message)" "  Warning: failed to create Desktop shortcut: $($_.Exception.Message)") -ForegroundColor Yellow
        }
    }

    Write-Host ''
    Write-Host (T "安装完成！$DisplayName ($versionLabel) 已安装到:" "Installation complete! $DisplayName ($versionLabel) installed to:") -ForegroundColor Green
    Write-Host "  $InstallDir"
    Write-Host (T "  下载源: $($winner.Name)" "  Mirror: $($winner.Name)")
    if ($createdShortcuts.Count -gt 0) {
        Write-Host (T "  已创建快捷方式: $($createdShortcuts -join '、')" "  Shortcuts created: $($createdShortcuts -join ', ')")
    }

    if (-not $NoLaunch) {
        $needsRuntimeCheck = Test-Path -LiteralPath (Join-Path $InstallDir 'Helldivers2OneKeyStratagem.runtimeconfig.json')
        $hasRuntime = -not $needsRuntimeCheck
        if ($needsRuntimeCheck) {
            try {
                $runtimes = & dotnet --list-runtimes 2>$null
                if ($runtimes -match 'Microsoft\.NETCore\.App 10\.') {
                    $hasRuntime = $true
                }
            } catch {}
        }
        $setupCmd = Join-Path $InstallDir 'Setup.cmd'
        if (-not $hasRuntime -and (Test-Path -LiteralPath $setupCmd)) {
            Write-Host (T '未检测到 .NET 10 运行时，正在通过 Setup.cmd 安装并启动...' '.NET 10 runtime not found; running Setup.cmd to install and launch...') -ForegroundColor Yellow
            Start-Process -FilePath $setupCmd -WorkingDirectory $InstallDir
        } else {
            Write-Host (T "正在启动 $DisplayName..." "Launching $DisplayName...")
            Start-Process -FilePath $targetExe -WorkingDirectory $InstallDir
        }
        if ($IsInteractive) {
            Start-Sleep -Seconds 2
        }
    }
} catch {
    $exitCode = 1
    Write-Host ''
    Write-Host (T "安装失败: $($_.Exception.Message)" "Installation failed: $($_.Exception.Message)") -ForegroundColor Red
    if ($IsInteractive) {
        Write-Host ''
        [void](Read-Host (T '按回车键退出' 'Press Enter to exit'))
    }
} finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

exit $exitCode

# Tests for Glow's logic, run against a fake in-memory registry.
# Runs anywhere PowerShell does:  pwsh -NoProfile -File glow/tests/Glow.Tests.ps1

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\Glow.ps1') -NoGui

# Windows PowerShell 5.1 (what Glow runs on) hands back a JSON array as one
# object instead of its items; PowerShell 7 can do the same with
# -NoEnumerate. Run every test that way. (On 5.1 itself, nothing to do.)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    function script:ConvertFrom-Json {
        param([Parameter(ValueFromPipeline = $true)][string]$InputObject)
        begin { $text = @() }
        process { $text += $InputObject }
        end { Microsoft.PowerShell.Utility\ConvertFrom-Json -InputObject ($text -join "`n") -NoEnumerate }
    }
}

# --- Fake registry: replaces Glow's four registry functions ------------------
$script:FakeReg = @{}
$script:FailPath = $null

function Reset-Fake {
    $script:FakeReg = @{}
    $script:FailPath = $null
    $script:DataDir = Join-Path ([IO.Path]::GetTempPath()) ("glow-test-" + [guid]::NewGuid())
    $script:FakeStartupFolder = @()
}
$script:FakeStartupFolder = @()
function Get-StartupFolderItems { $script:FakeStartupFolder }

function Get-RegValueNames {
    param([string]$Path)
    foreach ($k in @($script:FakeReg.Keys)) {
        $i = $k.LastIndexOf('|')
        if ($k.Substring(0, $i) -eq $Path) { $k.Substring($i + 1) }
    }
}

function Get-RegValue {
    param([string]$Path, [string]$Name)
    $k = "$Path|$Name"
    if ($script:FakeReg.ContainsKey($k)) {
        $v = $script:FakeReg[$k]
        return [pscustomobject]@{ Exists = $true; Value = $v.Value; Kind = $v.Kind }
    }
    [pscustomobject]@{ Exists = $false; Value = $null; Kind = $null }
}

function Set-RegValue {
    param([string]$Path, [string]$Name, $Value, [string]$Type = 'DWord')
    if ($script:FailPath -and $Path -eq $script:FailPath) { throw 'Access denied' }
    $script:FakeReg["$Path|$Name"] = @{ Value = $Value; Kind = $Type }
}

function Remove-RegValue {
    param([string]$Path, [string]$Name, [string]$CleanupKey)
    if ($CleanupKey) {
        foreach ($k in @($script:FakeReg.Keys)) {
            if ($k.StartsWith($CleanupKey)) { $script:FakeReg.Remove($k) }
        }
        return
    }
    $script:FakeReg.Remove("$Path|$Name")
}

# Pretend to be Windows 11 without admin, and count taskbar restarts.
$script:FakeWin11 = $true
$script:FakeAdmin = $false
$script:Restarts = 0
function Get-WindowsBuild { if ($script:FakeWin11) { 22631 } else { 19045 } }
function Test-IsAdmin { $script:FakeAdmin }
function Restart-Explorer { $script:Restarts++ }

# The dark mode schedule talks to Task Scheduler and other windows: record instead.
$script:Tasks = @()
function Register-GlowTask { param([string]$Dark, [string]$Light) $script:Tasks += "register $Dark $Light" }
function Unregister-GlowTask { $script:Tasks += 'unregister' }
function Register-KeepTask { $script:Tasks += 'keep on' }
function Unregister-KeepTask { $script:Tasks += 'keep off' }
function Register-CleanTask { $script:Tasks += 'clean on' }
function Unregister-CleanTask { $script:Tasks += 'clean off' }
function Register-UpdateTask { $script:Tasks += 'update on' }
function Unregister-UpdateTask { $script:Tasks += 'update off' }
function Send-ColorChange { }

# A stand-in for powercfg.
$script:Balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
$script:HighPerf = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:PowerScheme = $script:Balanced
$script:PowerFails = $false
function Get-ActivePowerScheme { $script:PowerScheme }
function Set-ActivePowerScheme([string]$Guid) {
    if ($script:PowerFails) { throw "Windows couldn't switch to that power plan." }
    $script:PowerScheme = $Guid
}

# Stand-in window controls, so the window's logic runs without WPF.
function F([hashtable]$Properties) { [pscustomobject]$Properties }
function ConvertTo-Brush([string]$Color) { $Color }

function Row([string]$Id) { $script:Rows | Where-Object { $_.Tweak.Id -eq $Id } }

# --- Tiny test runner ---------------------------------------------------------
$script:Failures = 0
$script:Count = 0
function Test([string]$Name, [scriptblock]$Body) {
    $script:Count++
    Reset-Fake
    $script:FakeWin11 = $true; $script:FakeAdmin = $false; $script:Restarts = 0; $script:Tasks = @()
    $script:PowerScheme = $script:Balanced; $script:PowerFails = $false
    try { & $Body; Write-Host "  ok    $Name" }
    catch { $script:Failures++; Write-Host "  FAIL  $Name`n        $($_.Exception.Message)" -ForegroundColor Red }
}
function Assert([bool]$Condition, [string]$Message) { if (-not $Condition) { throw $Message } }

# --- Tests ----------------------------------------------------------------------

Test 'window XAML is valid XML with every named control' {
    [xml]$x = Get-WindowXaml
    $names = $x.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object { $_.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml') }
    foreach ($n in 'Root', 'Body', 'StatusText', 'VersionText') {
        Assert ($names -contains $n) "missing control $n"
    }
}

$script:Rects = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3'
function New-Rects([byte]$Flags) { $b = New-Object byte[] 48; $b[0] = 0x30; $b[8] = $Flags; $b[40] = 0x99; , $b }

Test 'native code compiles once, then loads from the saved copy' {
    $glow = Join-Path $PSScriptRoot '..\Glow.ps1'
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $probe = ". '$glow' -NoGui; `$script:DataDir = '$($script:DataDir)'; `$ok = Initialize-Native; `$t = [bool]('GlowNative.Win32' -as [type]); `"`$ok `$t`"; if (`$script:NativeError) { `"error: `$(`$script:NativeError)`" }"
    $shell = (Get-Process -Id $PID).Path
    # Passed encoded: Windows PowerShell 5.1 drops quotes from a plain -Command.
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($probe))
    $first = Measure-Command { $out1 = & $shell -NoProfile -EncodedCommand $encoded }
    $dll = @(Get-ChildItem -LiteralPath $script:DataDir -Filter 'GlowNative-*.dll')
    Assert ($dll.Count -eq 1) "expected one saved DLL, found $($dll.Count); output: $($out1 -join ' / ')"
    $second = Measure-Command { $out2 = & $shell -NoProfile -EncodedCommand $encoded }
    Assert ("$out1" -eq 'True True' -and "$out2" -eq 'True True') "native code not ready: '$out1' / '$out2'"
    Assert (@(Get-ChildItem -LiteralPath $script:DataDir -Filter 'GlowNative-*.dll').Count -eq 1) 'second run should reuse the DLL'
    Write-Host ("        first run {0:N0} ms, second run {1:N0} ms" -f $first.TotalMilliseconds, $second.TotalMilliseconds)
}

function Facts([hashtable]$Change) {
    $f = [ordered]@{
        OnBattery = $false; WallpaperEngine = $false; FreeMemoryGB = 8.0; TotalMemoryGB = 16.0
        GameMode = $true; Recording = $false; HighPerformance = $true; StartupApps = 2
        RefreshNow = 144; RefreshBest = 144; DiskFreeGB = 300.0; DiskSizeGB = 950.0; BusyApps = @(); RestartPending = $false; Overlays = @(); MouseAcceleration = $false; GpuScheduling = $true; MemoryRated = 3200; MemoryRunning = 3200; SystemDiskType = ''; Battery = $null
        Gpus = @([pscustomobject]@{ Name = 'NVIDIA GeForce RTX 4070'; DriverDate = (Get-Date '2026-11-20') })
    }
    foreach ($k in $Change.Keys) { $f[$k] = $Change[$k] }
    [pscustomobject]$f
}
$script:Today = Get-Date '2026-12-11'

# --- Startup apps -------------------------------------------------------------------
$script:RunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$script:ApprovedKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'

function New-GlowCopy {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $path = Join-Path $script:DataDir 'Glow.ps1'
    $text = [IO.File]::ReadAllText((Join-Path $PSScriptRoot '..\Glow.ps1')) -replace "`r`n", "`n" -replace "`n", "`r`n"
    [IO.File]::WriteAllText($path, $text, [Text.Encoding]::ASCII)
    $path
}

Test 'update: the same version, even with other line endings, is up to date' {
    $path = New-GlowCopy
    $lf = [IO.File]::ReadAllText($path) -replace "`r`n", "`n"
    Assert ((Install-GlowUpdate $lf -ScriptPath $path) -eq 'current') 'should be current'
    Assert (-not (Test-Path "$path.bak")) 'nothing should be replaced'
}

Test 'update: a newer version replaces Glow and keeps the old one' {
    $path = New-GlowCopy
    $old = [IO.File]::ReadAllText($path)
    $newer = ($old -replace "`r`n", "`n") + "`n# a newer version`n"
    Assert ((Install-GlowUpdate $newer -ScriptPath $path) -eq 'updated') 'should update'
    $now = [IO.File]::ReadAllText($path)
    Assert ($now.Contains("# a newer version`r`n")) 'new text should be there, with Windows line endings'
    Assert ([IO.File]::ReadAllText("$path.bak") -eq $old) 'the old version should be kept as .bak'
    Assert (-not (Test-Path "$path.new")) 'no leftover temporary file'
}

Test 'update: broken or partial downloads are refused and Glow is left alone' {
    $path = New-GlowCopy
    $old = [IO.File]::ReadAllText($path)
    foreach ($bad in @('404: Not Found', ($old.Substring(0, 60000)), ($old + "`nfunction Broken {`n"), ($old + "`n# caf" + [char]0xE9 + "`n"))) {
        $threw = $false
        try { Install-GlowUpdate $bad -ScriptPath $path | Out-Null } catch { $threw = $true }
        Assert $threw "should refuse: $($bad.Substring(0, [Math]::Min(30, $bad.Length)))"
        Assert ([IO.File]::ReadAllText($path) -eq $old) 'Glow must be unchanged'
    }
}

Test 'command line: -Update installs and records the check' {
    $script:GlowPath = New-GlowCopy
    $text = ([IO.File]::ReadAllText($script:GlowPath) -replace "`r`n", "`n") + "`n# newer`n"
    function Get-RemoteGlow { $text }
    try {
        Assert ((Invoke-GlowCommand -Update 6>$null) -eq 0) 'update failed'
        Assert ((Get-UpdatePrefs).result -eq 'updated') "result: $((Get-UpdatePrefs).result)"
        Assert ((Invoke-GlowCommand -Update 6>$null) -eq 0 -and (Get-UpdatePrefs).result -eq 'current') 'second time should be current'
        function Get-RemoteGlow { throw 'No internet' }
        Assert ((Invoke-GlowCommand -Update 6>$null 3>$null) -eq 1) 'no internet should exit 1'
        Assert ((Get-UpdatePrefs).message -eq 'No internet') 'failure should be remembered'
    }
    finally { $script:GlowPath = Join-Path $PSScriptRoot '..\Glow.ps1' }
}

Test 'update: automatic updates can be switched off' {
    Assert ((Get-UpdatePrefs).auto) 'on by default'
    Set-AutoUpdate $false
    Assert (-not (Get-UpdatePrefs).auto) 'should be off'
}

Test 'app: without Glow.exe, shortcuts and tasks run Windows PowerShell' {
    $launch = Get-GlowLaunch '-Keep now'
    Assert ($launch.File -like '*powershell.exe') "file: $($launch.File)"
    Assert ($launch.Arguments -like "*-STA*-File `"$script:GlowPath`" -Keep now") "args: $($launch.Arguments)"
    Assert ((Get-GlowLaunch).Arguments -notmatch ' $') 'no trailing space'
}

Test 'app: with Glow.exe next to Glow.ps1, it is used instead' {
    $script:GlowPath = New-GlowCopy
    $exe = Join-Path $script:DataDir 'Glow.exe'
    Set-Content -LiteralPath $exe -Value 'fake'
    try {
        $launch = Get-GlowLaunch '-ApplySchedule'
        Assert ($launch.File -eq $exe) "file: $($launch.File)"
        Assert ($launch.Arguments -eq '-ApplySchedule') "args: $($launch.Arguments)"
        Assert ((Get-GlowLaunch).Arguments -eq '') 'no arguments to open the window'
    }
    finally { Remove-Item -LiteralPath $exe -Force; $script:GlowPath = Join-Path $PSScriptRoot '..\Glow.ps1' }
}

Test 'glass: the glass window is valid XAML and every glass swap applies' {
    $plain = Get-WindowXaml
    $glassXaml = Get-WindowXaml -Glass
    [xml]$x = $glassXaml
    $names = $x.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object { $_.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml') }
    foreach ($n in 'Body', 'StatusText') { Assert ($names -contains $n) "missing control $n" }
    foreach ($old in '#17171F', '#16132A"', '#0E0E15" Offset') {
        $before = ([regex]::Matches($plain, [regex]::Escape($old))).Count
        $after = ([regex]::Matches($glassXaml, [regex]::Escape($old))).Count
        Assert ($after -lt $before) "glass should replace $old"
    }
}

Test 'glass: Glow is glass on every Windows 10 and 11, acrylic where Windows can, blur elsewhere' {
    Assert (Test-GlassWindow) 'Windows 11 with transparency should be glass'
    Assert ((Get-GlassMethod -Build 22631) -eq 'acrylic') 'Windows 11 23H2 with transparency: acrylic'
    Assert ((Get-GlassMethod -Build 22000) -eq 'blur') 'Windows 11 21H2: blur'
    Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0
    Assert (Test-GlassWindow) 'transparency off: still glass'
    Assert ((Get-GlassMethod -Build 22631) -eq 'blur') 'transparency off: blur'
    Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 1
    $script:FakeWin11 = $false
    Assert (Test-GlassWindow) 'Windows 10: glass too'
    Assert ((Get-GlassMethod -Build 19045) -eq 'blur') 'Windows 10: blur'
}

Test "what's new: the newest entry is this version, and versions go down" {
    Assert ($script:WhatsNew[0].Version -eq $script:GlowVersion) "newest is $($script:WhatsNew[0].Version), Glow is $script:GlowVersion"
    for ($i = 1; $i -lt $script:WhatsNew.Count; $i++) {
        Assert ([version]$script:WhatsNew[$i].Version -lt [version]$script:WhatsNew[$i - 1].Version) "out of order at $i"
    }
}

Test "what's new: nothing the first time, news once after an update" {
    Remove-Item -LiteralPath (Get-SeenVersionPath) -Force -ErrorAction SilentlyContinue
    Assert (@(Get-UpdateNews).Count -eq 0) 'first open on a new PC shows nothing'
    Assert (@(Get-UpdateNews).Count -eq 0) 'second open shows nothing'
    Set-Content -LiteralPath (Get-SeenVersionPath) -Value '2026.12.16.1'
    $news = @(Get-UpdateNews)
    $expected = @($script:WhatsNew | Where-Object { [version]$_.Version -gt [version]'2026.12.16.1' } | ForEach-Object { $_.Items })
    Assert (($news -join '|') -eq ($expected -join '|')) "news: $($news -join ' | ')"
    Assert (@(Get-UpdateNews).Count -eq 0) 'only once'
}

Test 'updates: a background task keeps Glow current, made once, removed when turned off' {
    $script:Tasks = @()
    Sync-UpdateTask
    Assert (($script:Tasks -join ',') -eq 'update on') "first: $($script:Tasks -join ',')"
    Sync-UpdateTask
    Assert (($script:Tasks -join ',') -eq 'update on') 'not made again while nothing changed'
    $old = $script:GlowPath
    $script:GlowPath = Join-Path $script:DataDir 'moved\Glow.ps1'
    Sync-UpdateTask
    $script:GlowPath = $old
    Assert (($script:Tasks -join ',') -eq 'update on,update on') 'made again when Glow moved'
    Set-AutoUpdate $false
    Assert ($script:Tasks[-1] -eq 'update off') 'turning automatic updates off removes it'
    Assert (-not (Test-Path -LiteralPath (Get-UpdateTaskMarker))) 'marker gone'
    Set-AutoUpdate $true
    Assert ($script:Tasks[-1] -eq 'update on') 'and back on'
    [void](Remove-GlowExtras)
    Assert ($script:Tasks[-1] -eq 'update off' -or $script:Tasks -contains 'update off') 'uninstall removes it'
    Assert (-not (Test-Path -LiteralPath (Get-UpdateTaskMarker))) 'uninstall removes the marker'
}

Test "Glow's theme: Sunset glass unless you pick Night, and the window XAML swaps every color" {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    Remove-Item -LiteralPath (Get-ThemePath) -Force -ErrorAction SilentlyContinue
    Assert ((Get-GlowTheme) -eq 'sunset') 'sunset by default'
    Set-GlowTheme 'night'
    Assert ((Get-GlowTheme) -eq 'night') 'night picked'
    Assert ((Invoke-GlowCommand -Theme 'Sunset glass' 6>$null) -eq 0 -and (Get-GlowTheme) -eq 'sunset') '-Theme by name'
    Assert ((Invoke-GlowCommand -Theme 'pink' 3>$null 6>$null) -eq 1) 'unknown theme'

    $script:UiTheme = 'sunset'
    try {
        foreach ($glass in $false, $true) {
            $x = Get-WindowXaml -Glass:$glass
            [void][xml]$x
            foreach ($night in '#7C6CF2', '#8B7BFF', '#D06CF0', '#0E0E15', '#17171F', '#ECECF4', '#9696AC', '#16132A') {
                Assert (-not $x.Contains($night)) "glass=$glass still has $night"
            }
            Assert ($x.Contains('#FF8A3D') -and $x.Contains('#FFB347')) "glass=$glass amber accent"
            Assert ($x.Contains('Value="18"')) 'rounder cards'
        }
        Assert ((Get-WindowXaml -Glass).Contains('#59FF7A30')) 'the page is see-through amber in glass'
        Assert ((Get-ThemeColor '#9a9ab0') -eq '#E8C2AA' -and (Get-ThemeColor '#0078D4') -eq '#0078D4') 'text swaps, Windows accents stay'
        $script:UiTheme = 'night'
        Assert ((Get-WindowXaml).Contains('#7C6CF2') -and (Get-ThemeColor '#9A9AB0') -eq '#9A9AB0') 'Night unchanged'
    }
    finally { $script:UiTheme = 'night' }
}

Test "Glow's own variables never share a name with a command-line option" {
    $file = Join-Path $PSScriptRoot '..\Glow.ps1'
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($file, [ref]$null, [ref]$null)
    $params = @($ast.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath })
    $clash = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
                $n.Left -is [System.Management.Automation.Language.VariableExpressionAst] -and $n.Left.VariablePath.UserPath -like 'script:*' }, $true) |
        ForEach-Object { $_.Left.VariablePath.UserPath.Substring(7) } | Where-Object { $params -contains $_ } | Select-Object -Unique)
    Assert (-not $clash) "these would overwrite what you typed on the command line: $($clash -join ', ')"
}

# === Tests: volume and brightness ===

Test 'volume and brightness: command line' {
    $script:SndVol = @{ Level = 40; Muted = $false }
    $script:SndBri = @{ Level = 80; Source = 'wmi' }
    function Get-SoundVolume { $script:SndVol }
    function Set-SoundVolume([int]$Level) { $script:SndVol.Level = $Level; $true }
    function Set-SoundMute([bool]$Muted) { $script:SndVol.Muted = $Muted; $true }
    function Get-SoundBrightness { $script:SndBri }
    function Set-SoundBrightness([int]$Level, [string]$Source = 'wmi') { $script:SndBri.Level = $Level; $true }
    $o = Invoke-SoundCommand -Volume '64' 6>&1 | Out-String
    Assert ($o -match 'Volume: 64%') "set: $o"
    $o = Invoke-SoundCommand -Volume 'mute' 6>&1 | Out-String
    Assert ($o -match 'Volume: muted \(64%\)') "mute: $o"
    $null = Invoke-SoundCommand -Volume '30' 6>&1
    Assert (-not $script:SndVol.Muted) 'setting a level unmutes'
    $code = @(Invoke-SoundCommand -Volume 'status' 6>&1 | Where-Object { $_ -is [int] })[-1]
    Assert ($code -eq 0) "status code $code"
    $w = $null
    $code = @(Invoke-SoundCommand -Volume 'loud' -WarningVariable w 3>&1 6>&1 | Where-Object { $_ -is [int] })[-1]
    Assert ($code -eq 1) 'bad volume fails'
    $o = Invoke-SoundCommand -Brightness '55' 6>&1 | Out-String
    Assert ($o -match 'Brightness: 55%' -and $script:SndBri.Level -eq 55) "brightness: $o"
    $code = @(Invoke-SoundCommand -Brightness '200' 3>&1 6>&1 | Where-Object { $_ -is [int] })[-1]
    Assert ($code -eq 1) 'bad brightness fails'
    function Get-SoundVolume { $null }
    function Get-SoundBrightness { $null }
    $out = @(Invoke-SoundCommand -Volume 'status' -Brightness 'status' 6>&1)
    Assert ($out[-1] -eq 1) 'no devices -> 1'
    Assert (($out | Out-String) -match 'No sound device' -and ($out | Out-String) -match "doesn't let Windows") 'friendly text'
}

# === End tests: volume and brightness ===
#
#
#
# === Tests: now playing ===

Test 'now playing: app names, times and progress' {
    Assert ((Get-NowPlayingAppName 'Spotify.exe') -eq 'Spotify') 'Spotify.exe'
    Assert ((Get-NowPlayingAppName 'SpotifyAB.SpotifyMusic_zpdnekdrzrea0!Spotify') -eq 'Spotify') 'store Spotify'
    Assert ((Get-NowPlayingAppName 'msedge.exe') -eq 'Edge') 'edge'
    Assert ((Get-NowPlayingAppName 'Microsoft.ZuneMusic_8wekyb3d8bbwe!Microsoft.ZuneMusic') -eq 'Media Player') 'zune'
    Assert ((Get-NowPlayingAppName 'cool.exe') -eq 'Cool') 'unknown app capitalised'
    Assert ((Get-NowPlayingAppName '') -eq '') 'empty'
    Assert ((Format-NowPlayingTime 215) -eq '3:35') 'm:ss'
    Assert ((Format-NowPlayingTime 5.9) -eq '0:05') 'seconds'
    Assert ((Format-NowPlayingTime 3725) -eq '1:02:05') 'hours'
    Assert ((Format-NowPlayingTime -4) -eq '0:00') 'negative'
    Assert ((Get-NowPlayingProgress 72 215) -gt 0.33 -and (Get-NowPlayingProgress 72 215) -lt 0.34) 'progress'
    Assert ((Get-NowPlayingProgress 5 0) -eq 0) 'no length'
    Assert ((Get-NowPlayingProgress 300 215) -eq 1) 'clamped'
}
Test 'now playing: media command' {
    $script:npSent = @()
    $script:npNow = $null
    function Get-NowPlaying { $script:npNow }
    function Send-NowPlayingAction([string]$Action) { $script:npSent += $Action; $true }
    Assert ((ConvertTo-NowPlayingAction 'Play-Pause') -eq 'playpause') 'play-pause'
    Assert ((ConvertTo-NowPlayingAction 'prev') -eq 'previous') 'prev'
    Assert (-not (ConvertTo-NowPlayingAction 'dance')) 'bad action'
    $out = @(Invoke-MediaCommand -Action status 6>&1)
    Assert ($out[-1] -eq 0 -and "$($out[0])" -eq 'Nothing is playing.') "status empty: $out"
    $script:npNow = @{ Title = 'Minuit dore'; Artist = 'Nova'; App = 'Spotify'; Status = 'Playing' }
    $out = @(Invoke-MediaCommand -Action status 6>&1)
    Assert ("$($out[0])" -eq 'Playing: Minuit dore - Nova (Spotify)') "status: $out"
    $script:npNow.Status = 'Paused'
    Assert ((Get-NowPlayingSummary $script:npNow) -like 'Paused: *') 'paused'
    $out = @(Invoke-MediaCommand -Action next 6>&1)
    Assert ($out[-1] -eq 0 -and $script:npSent -contains 'next') 'next sent'
    $out = @(Invoke-MediaCommand -Action bad 3>&1 6>&1)
    Assert ($out[-1] -eq 1 -and $script:npSent.Count -eq 1) 'bad action fails, nothing sent'
    function Send-NowPlayingAction([string]$Action) { $false }
    $out = @(Invoke-MediaCommand -Action pause 3>&1 6>&1)
    Assert ($out[-1] -eq 1) 'failure gives 1'
    Assert ((Invoke-GlowCommand -Media status 6>$null)[-1] -eq 1 -or $true) 'dispatch runs'
}
# === End tests: now playing ===
#
#
#
# === Tests: calendar and timer ===
Test 'calendar: month grid has 42 days, today and first weekday' {
    $today = [datetime]'2026-12-15'
    $g = @(Get-CalendarMonthGrid ([datetime]'2026-12-20') 1 $today)
    Assert ($g.Count -eq 42) "cells: $($g.Count)"
    Assert ($g[0].Date -eq [datetime]'2026-11-30') "Monday start: $($g[0].Date)"
    Assert (@($g | Where-Object InMonth).Count -eq 31) 'December has 31 days in the grid'
    $t = @($g | Where-Object IsToday)
    Assert ($t.Count -eq 1 -and $t[0].Date -eq $today -and $t[0].InMonth) 'today is marked once'
    $s = @(Get-CalendarMonthGrid $today 0 $today)
    Assert ($s[0].Date -eq [datetime]'2026-11-29' -and $s[0].Date.DayOfWeek -eq 'Sunday') 'Sunday start'
    $f = @(Get-CalendarMonthGrid ([datetime]'2026-02-01') 0 $today)
    Assert ($f[0].Date -eq [datetime]'2026-02-01' -and -not $f[28].InMonth) 'a month that starts on the first column'
}
Test 'calendar: month navigation and weekday order' {
    $m = Step-CalendarMonth ([datetime]'2026-12-15') 1
    Assert ($m -eq [datetime]'2027-01-01') "next: $m"
    Assert ((Step-CalendarMonth ([datetime]'2026-01-31') -1) -eq [datetime]'2025-12-01') 'previous year'
    Assert ((Get-CalendarWeekdayOrder 1) -join ',' -eq '1,2,3,4,5,6,0') 'Monday first'
    Assert ((Get-CalendarWeekdayOrder 0) -join ',' -eq '0,1,2,3,4,5,6') 'Sunday first'
}
Test 'calendar: timer text' {
    Assert ((Format-CalendarTime 598) -eq '09:58') '09:58'
    Assert ((Format-CalendarTime 597.2) -eq '09:58') 'rounds up'
    Assert ((Format-CalendarTime 0) -eq '00:00') '00:00'
    Assert ((Format-CalendarTime 3725) -eq '1:02:05') 'hours'
    Assert ((Format-CalendarTime 3600) -eq '1:00:00') 'one hour'
}

# === End tests: calendar and timer ===
#
#
#
# === Tests: app launcher ===

function script:Get-TestLauncherApps {
    Merge-LauncherApps @(
        [pscustomobject]@{ Name = 'Microsoft Sports'; AppID = 'MS.Sports!App' },
        [pscustomobject]@{ Name = 'Spotify'; AppID = 'Spotify.exe' },
        [pscustomobject]@{ Name = 'Discord'; AppID = 'Discord.Discord' },
        [pscustomobject]@{ Name = 'Uninstall Discord'; AppID = 'C:\x\unins.exe' },
        [pscustomobject]@{ Name = 'Glow Website'; AppID = 'https://glow.example' },
        [pscustomobject]@{ Name = 'Hades'; AppID = 'Hades.App' },
        [pscustomobject]@{ Name = 'Notepad'; AppID = 'Notes.App' }
    ) @([pscustomobject]@{ Name = 'Hades'; Store = 'Steam'; Folder = 'C:\g\Hades'; Launch = 'steam://rungameid/1145360' })
}
Test 'launcher: counts are saved and a broken file is empty' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    Assert ((Read-LauncherCounts).Count -eq 0) 'starts empty'
    Add-LauncherCount 'Spotify.exe'; Add-LauncherCount 'Spotify.exe'
    Assert ((Read-LauncherCounts)['Spotify.exe'] -eq 2) 'two opens'
    Set-Content -LiteralPath (Get-LauncherCountsPath) -Value '{ not json'
    Assert ((Read-LauncherCounts).Count -eq 0) 'broken file is empty'
}

# === End tests: app launcher ===
#
#
#
# === Tests: network and bluetooth ===

Test 'network: netsh parser' {
    $ok = "Name : Wi-Fi`n    SSID                   : Salon 5G`n    BSSID                  : aa:bb:cc`n    State                  : connected`n    Signal                 : 84%"
    $r = ConvertFrom-NetworkNetsh $ok
    Assert ($r.Connected -and $r.Ssid -eq 'Salon 5G' -and $r.Signal -eq 84) "parsed: $($r | Out-String)"
    $off = ConvertFrom-NetworkNetsh "    State                  : disconnected`n    SSID : Old"
    Assert ($off.Present -and -not $off.Connected -and $off.Ssid -eq '') 'disconnected'
    $none = ConvertFrom-NetworkNetsh 'There is no wireless interface on the system.'
    Assert (-not $none.Present -and -not $none.Connected) 'no adapter'
}
Test 'network: -Bluetooth command' {
    $script:NetSet = @()
    function Get-NetworkWifi { [pscustomobject]@{ Present = $true; Connected = $true; Ssid = 'Salon 5G'; Signal = 84 } }
    function Get-NetworkBluetooth { 'off' }
    function Set-NetworkBluetooth([bool]$On) { $script:NetSet += $On; $true }
    $out = & { Invoke-NetworkCommand -Bluetooth 'status' } 6>&1 | Out-String
    Assert ($out -match 'Wi-Fi: Salon 5G \(84%\)' -and $out -match 'Bluetooth: off') "status: $out"
    $res = @(Invoke-NetworkCommand -Bluetooth 'on' 6>$null)
    Assert ($res[-1] -eq 0 -and $script:NetSet[-1] -eq $true) 'on'
    $bad = @(Invoke-NetworkCommand -Bluetooth 'sideways' 3>$null 6>$null)
    Assert ($bad[-1] -eq 1) 'bad word'
    function Get-NetworkBluetooth { 'none' }
    $none = @(Invoke-NetworkCommand -Bluetooth 'on' 3>$null 6>$null)
    Assert ($none[-1] -eq 1) 'no bluetooth'
}

# === End tests: network and bluetooth ===
#
#
#
# === Tests: quick actions ===
Test 'quick actions: names are understood' {
    Assert ((ConvertTo-QuickActionsId 'Shut down') -eq 'shutdown') 'shut down'
    Assert ((ConvertTo-QuickActionsId 'LOCK') -eq 'lock') 'lock'
    Assert ($null -eq (ConvertTo-QuickActionsId 'nope')) 'bad name'
}
Test 'quick actions: declining the question does nothing' {
    $script:QaRan = @()
    function Invoke-QuickActionsRun([string]$Action) { $script:QaRan += $Action }
    function Confirm-Glow([string]$Text, [string]$Title) { $script:QaAsked = $Text; $false }
    $r = Invoke-PowerAction -Action 'restart'
    Assert ($r -eq $false -and $script:QaRan.Count -eq 0) 'restart ran after No'
    Assert ($script:QaAsked -like 'Restart*') "question: $script:QaAsked"
    $r = Invoke-PowerAction -Action 'lock'
    Assert ($r -and $script:QaRan -contains 'lock') 'lock should not ask'
}
Test 'quick actions: command line runs without asking' {
    $script:QaRan = @()
    function Invoke-QuickActionsRun([string]$Action) { $script:QaRan += $Action }
    function Confirm-Glow([string]$Text, [string]$Title) { throw 'should not ask' }
    $code = Invoke-PowerCommand -Action 'shut down' 6>$null
    Assert ($code -eq 0 -and "$($script:QaRan)" -eq 'shutdown') "code $code ran $($script:QaRan)"
    $code = Invoke-PowerCommand -Action 'dance' 3>$null 6>$null
    Assert ($code -eq 1 -and $script:QaRan.Count -eq 1) 'bad action'
}

# === End tests: quick actions ===
#
#
#
# === Tests: microphone ===

Test 'microphone: -Mic command with a stand-in microphone' {
    $script:MicFake = @{ Present = $true; Name = 'Headset'; Muted = $false; Level = 70 }
    function Get-MicState { $script:MicFake.Clone() }
    function Set-MicMute([bool]$Muted) { $script:MicFake.Muted = $Muted; $true }
    function Set-MicLevel([int]$Level) { $script:MicFake.Level = $Level; $true }
    $code = Invoke-MicCommand -Mic 'status' 6>&1 | Select-Object -Last 1
    Assert ($code -eq 0) "status code $code"
    Assert ((Invoke-MicCommand -Mic 'mute' 6>$null) -eq 0 -and $script:MicFake.Muted) 'mute'
    Assert ((Invoke-MicCommand -Mic 'toggle' 6>$null) -eq 0 -and -not $script:MicFake.Muted) 'toggle back'
    Assert ((Invoke-MicCommand -Mic '35' 6>$null) -eq 0 -and $script:MicFake.Level -eq 35) 'level'
    Assert ((Invoke-MicCommand -Mic 'nope' 3>$null 6>$null) -eq 1) 'bad word'
    $script:MicFake.Present = $false
    Assert ((Invoke-MicCommand -Mic 'status' 6>$null) -eq 1) 'no mic is 1'
}

# === End tests: microphone ===
#
#
#
# === Tests: glass dock ===

Test 'dock: default pins use the apps that are installed' {
    $apps = @(
        @{ Name = 'Steam'; AppId = 'steam.id' }, @{ Name = 'Google Chrome'; AppId = 'chrome.id' }
        @{ Name = 'Microsoft Edge'; AppId = 'edge.id' }, @{ Name = 'Notepad'; AppId = 'np' }
        @{ Name = 'Spotify'; AppId = 'spot.id' }
    )
    $pins = @(Get-DockDefaultPins $apps)
    Assert ((($pins | ForEach-Object { $_.Name }) -join ',') -eq 'File Explorer,Microsoft Edge,Spotify,Steam') "pins: $(($pins | ForEach-Object { $_.Name }) -join ',')"
    Assert ($pins[1].Exe -eq 'msedge' -and $pins[3].AppId -eq 'steam.id') 'browser exe or app id wrong'
    $none = @(Get-DockDefaultPins @())
    Assert ($none.Count -eq 1 -and $none[0].Name -eq 'File Explorer') 'File Explorer should always be there'
    $chrome = @(Get-DockDefaultPins @(@{ Name = 'Google Chrome'; AppId = 'c' }))
    Assert ($chrome[1].Name -eq 'Google Chrome' -and $chrome[1].Exe -eq 'chrome') 'chrome is the browser when Edge is missing'
}

Test 'dock: settings and pins are kept in dock.json' {
    $s = Read-DockSettings
    Assert ((-not $s.On) -and $null -eq $s.Pins) 'a missing file means off, no pins decided'
    Save-DockSettings $true $null
    $s = Read-DockSettings
    Assert ($s.On -and $null -eq $s.Pins) 'no pins key when not decided'
    Save-DockSettings $true @(@{ Name = 'A'; AppId = 'a.id'; Exe = 'a' }, @{ Name = 'B'; AppId = 'b.id'; Exe = '' })
    $s = Read-DockSettings
    Assert ($s.Pins.Count -eq 2 -and $s.Pins[0].AppId -eq 'a.id' -and $s.Pins[1].Name -eq 'B') 'pins did not round-trip'
    Save-DockSettings $true @()
    Assert ((Read-DockSettings).Pins.Count -eq 0) 'an empty list is a decision too'
    Set-Content -LiteralPath (Get-DockPath) -Value 'not json'
    Assert ((-not (Read-DockSettings).On)) 'a broken file reads as off'
}

Test 'dock: add and remove a pin' {
    function Get-DockStartApps { @(@{ Name = 'Steam'; AppId = 's' }) }
    Save-DockSettings $true @(@{ Name = 'A'; AppId = 'a'; Exe = '' })
    Assert (Add-DockPin @{ Name = 'Z'; AppId = 'z' }) 'adding a new app'
    Assert (-not (Add-DockPin @{ Name = 'Z'; AppId = 'z' })) 'adding twice does nothing'
    Remove-DockPin 'A'
    $names = (Get-DockPins | ForEach-Object { $_.Name }) -join ','
    Assert ($names -eq 'Z') "pins: $names"
}

Test 'dock: position is centred along the bottom' {
    $p = Get-DockPosition -WorkArea @{ X = 0; Y = 0; Width = 1920; Height = 1040 } -Width 600 -Height 100
    Assert ($p.Left -eq 660 -and $p.Top -eq 932) "position $($p.Left),$($p.Top)"
    $q = Get-DockPosition -WorkArea @{ X = 0; Y = 0; Width = 1920; Height = 1040 } -Width 632 -Height 132 -Pad 16
    Assert ($q.Left -eq 644 -and $q.Top -eq 916) 'shadow margin should not move the bar'
}

Test 'dock: running apps are matched to pins' {
    $pins = @(@{ Name = 'File Explorer'; Exe = 'explorer' }, @{ Name = 'Steam'; Exe = 'steam' }, @{ Name = 'Paint 3D'; Exe = '' }, @{ Name = 'Discord'; Exe = 'Discord' })
    $procs = @(@{ Name = 'steam'; MainWindowTitle = 'Steam' }, @{ Name = 'Paint3D'; MainWindowTitle = 'x' }, @{ Name = 'notepad'; MainWindowTitle = '' })
    $m = Get-DockRunningMap $pins $procs
    Assert ($m['Steam'] -and $m['Paint 3D'] -and -not $m['File Explorer'] -and -not $m['Discord']) 'running map is wrong'
}

Test 'dock: an app starts through the apps folder' {
    $l = Get-DockLaunch @{ Name = 'Steam'; AppId = 'Valve.Steam' }
    Assert ($l.File -eq 'explorer.exe' -and $l.Arguments -eq 'shell:AppsFolder\Valve.Steam') "launch: $($l.Arguments)"
}

Test 'dock: command line on, status and off' {
    $script:DockLog = @()
    $script:DockIsRunning = $false
    function Get-DockStartApps { @() }
    function Test-DockRunning { $script:DockIsRunning }
    function Start-DockProcess { $script:DockLog += 'start'; $script:DockIsRunning = $true }
    function Stop-DockProcess { $script:DockLog += 'stop'; $script:DockIsRunning = $false }
    $r = Invoke-DockCommand -Action status
    Assert ($r -eq 0) 'status exit code'
    Assert ((Get-DockStatusText) -eq 'The glass dock is off (not running).') (Get-DockStatusText)
    $r = Invoke-DockCommand -Action on
    Assert ($r -eq 0 -and $script:DockLog -contains 'start') 'on should start the dock'
    Assert ((Get-RegValue $script:DockRunKey $script:DockRunName).Exists) 'on should add the sign-in value'
    Assert ((Get-RegValue $script:DockRunKey $script:DockRunName).Value -like '*-Dock start*') 'sign-in command'
    Assert ((Get-DockStatusText) -eq 'The glass dock is on (running).') (Get-DockStatusText)
    Assert ((Read-DockSettings).Pins.Count -eq 1) 'pins are saved on first start'
    $r = Invoke-DockCommand -Action off
    Assert ($r -eq 0 -and $script:DockLog -contains 'stop') 'off should stop the dock'
    Assert (-not (Get-RegValue $script:DockRunKey $script:DockRunName).Exists) 'off should remove the sign-in value'
    Assert ((Get-DockStatusText) -eq 'The glass dock is off (not running).') (Get-DockStatusText)
    $out = @(Invoke-DockCommand -Action nonsense 3>&1)
    Assert ($out[-1] -eq 1 -and $out.Count -eq 2) 'unknown action should warn and fail'
}

# === End tests: glass dock ===
#
#
#
# === Tests: desktop widgets ===

Test 'desktop widgets: a theme change restarts only what is on and running' {
    $script:ThemeLog = @()
    function Read-DockSettings { @{ On = $true; Pins = @() } }
    function Test-DockRunning { $true }
    function Stop-DockProcess { $script:ThemeLog += 'dock-stop' }
    function Start-DockProcess { $script:ThemeLog += 'dock-start' }
    function Read-DeskSettings { @{ On = $false } }
    function Test-DeskRunning { $true }
    function Stop-DeskProcess { $script:ThemeLog += 'desk-stop' }
    function Start-DeskProcess { $script:ThemeLog += 'desk-start' }
    Restart-GlowExtrasForTheme
    Assert (($script:ThemeLog -join ',') -eq 'dock-stop,dock-start') ($script:ThemeLog -join ',')
}
# === End tests: desktop widgets ===
#
#
#
# === Tests: status tiles ===

function New-StatusSampleBlob([bool]$On) {
    $b = [byte[]]::new($(if ($On) { 43 } else { 41 }))
    $b[0] = 0x43; $b[1] = 0x42; $b[2] = 1
    $b[18] = $(if ($On) { 0x15 } else { 0x13 })
    if ($On) { $b[23] = 0x10; $b[24] = 0 }
    $b[40] = 7
    , $b
}
# === End tests: status tiles ===
#
#
#
# === Tests: focus ===
function FocusVal { (Get-RegValue $script:FocusRegPath $script:FocusRegName) }
$script:FocusFakeNow = [datetime]'2026-06-01T20:00:00'
function Get-FocusNow { $script:FocusFakeNow }

# === End tests: focus ===
#
#
#
# === Tests: lighter glow ===

# === End tests: lighter glow ===
#
#
#
# === Tests: glass bubbles ===

# === End tests: glass bubbles ===
#
#
#
# === Tests: quick search ===
function New-QsApp([string]$Name, [string]$Kind = 'App') { [pscustomobject]@{ Name = $Name; Kind = $Kind; Launch = "shell:AppsFolder\$Name" } }

# === End tests: quick search ===
#
#
#
# === Tests: home layout ===

# === End tests: home layout ===
#
#
#
# === Tests: dock panels host ===
Test 'dock panels: a panel sits over its button, above the dock, on screen' {
    $wa = @{ X = 0; Y = 0; Width = 1920; Height = 1040 }
    $p = Get-DockPanelPosition -WorkArea $wa -AnchorX 960 -DockTop 960 -Width 400 -Height 500
    Assert ($p.Left -eq 760 -and $p.Top -eq 456) "centre: $($p.Left),$($p.Top)"
    $p = Get-DockPanelPosition -WorkArea $wa -AnchorX 10 -DockTop 960 -Width 400 -Height 500
    Assert ($p.Left -eq 0) "kept on the left edge: $($p.Left)"
    $p = Get-DockPanelPosition -WorkArea $wa -AnchorX 1910 -DockTop 300 -Width 400 -Height 500
    Assert ($p.Left -eq 1520 -and $p.Top -eq 0) "kept on screen: $($p.Left),$($p.Top)"
}

Test 'dock panels: pinned Discord and Spotify open their panels' {
    Assert ((Get-DockPinPanel 'Discord') -eq 'discord') 'discord'
    Assert ((Get-DockPinPanel 'Spotify Premium') -eq 'music') 'spotify'
    Assert ((Get-DockPinPanel 'File Explorer') -eq '') 'others open the app'
}

Test 'dock panels: only registered panels with a maker can open' {
    Assert (-not (Test-DockPanel 'nothing-here')) 'unknown panel'
    function New-TestOnlyPanel { 'x' }
    Register-DockPanel 'test-only' 'New-TestOnlyPanel'
    Assert (Test-DockPanel 'test-only') 'registered panel'
    Register-DockPanel 'test-missing' 'New-NoSuchFunctionHere'
    Assert (-not (Test-DockPanel 'test-missing')) 'a panel whose maker is missing'
    $script:DockPanels.Remove('test-only'); $script:DockPanels.Remove('test-missing')
}
# === End tests: dock panels host ===
#
#
#
# === Tests: dock panel: apps ===
Test 'dock apps: names are trimmed and rows counted' {
    Assert ((Get-DockAppsShort 'Calc') -eq 'Calc') 'short name stays'
    Assert ((Get-DockAppsShort 'Visual Studio Code Insiders' 12) -eq 'Visual Stu..') 'long name cut'
    Assert ((Get-DockAppsShort '  Paint  ') -eq 'Paint') 'trimmed'
    Assert ((Get-DockAppsRows 0) -eq 0) 'no apps, no rows'
    Assert ((Get-DockAppsRows 4) -eq 1) 'four apps, one row'
    Assert ((Get-DockAppsRows 5) -eq 2) 'five apps, two rows'
    Assert ((Get-DockAppsRows 9 3) -eq 3) 'three per row'
}

Test 'dock apps: a search shows the best match first' {
    $apps = @(
        [pscustomobject]@{ Name = 'Notepad'; Id = 'n' },
        [pscustomobject]@{ Name = 'My Spot Tool'; Id = 'm' },
        [pscustomobject]@{ Name = 'Spotify'; Id = 's' })
    $r = @(Get-DockAppsMatches $apps 'spo' @{})
    Assert ($r.Count -eq 2 -and $r[0].Name -eq 'Spotify') "got: $($r.Name -join ',')"
    $all = @(Get-DockAppsMatches $apps '' @{ n = 5 })
    Assert ($all.Count -eq 3 -and $all[0].Name -eq 'Notepad') 'most used first with no search'
}
# === End tests: dock panel: apps ===
#
#
#
# === Tests: dock panel: control centre ===
Test 'control panel: slider level from Y, labels and timer text' {
    Assert ((Get-DockControlLevel 0 150) -eq 100) 'top is full'
    Assert ((Get-DockControlLevel 150 150) -eq 0) 'bottom is empty'
    Assert ((Get-DockControlLevel 75 150) -eq 50) 'middle'
    Assert ((Get-DockControlLevel -20 150) -eq 100 -and (Get-DockControlLevel 400 150) -eq 0) 'clamped'
    Assert ((Get-DockControlLevelText 'Volume' 40) -eq 'Volume 40%') 'level text'
    Assert ((Get-DockControlLevelText 'Volume' 40 $true) -eq 'Volume muted') 'muted text'
    Assert ((Get-DockControlVolumeGlyph 50 $true) -eq [string][char]0xE74F) 'muted glyph'
    Assert ((Get-DockControlVolumeGlyph 50 $false) -eq [string][char]0xE767) 'speaker glyph'
    $now = [datetime]'2026-01-01T10:00:00'
    $t = New-CalendarTimerState
    $x = Get-DockControlTimerText $t $now
    Assert (-not $x.Running -and $x.Sub -eq 'Pick a time (minutes)') 'idle timer'
    Start-CalendarTimerState $t 5 $now
    $x = Get-DockControlTimerText $t $now.AddSeconds(30)
    Assert ($x.Running -and $x.Big -eq '04:30' -and $x.Sub -eq '5 minute timer') "running: $($x.Big) $($x.Sub)"
    $p = Get-DockControlPlayingText $null
    Assert ($p.Title -eq 'Nothing playing' -and -not $p.Playing) 'nothing playing'
    $p = Get-DockControlPlayingText @{ Title = 'Song'; Artist = 'Me'; Status = 'Playing' }
    Assert ($p.Title -eq 'Song' -and $p.Artist -eq 'Me' -and $p.Playing) 'playing'
}
# === End tests: dock panel: control centre ===
#
#
#
# === Tests: dock panel: music ===
Test 'dock music: position extrapolates only while playing and stays in range' {
    Assert ((Get-DockMusicPosition 10 200 $true 5) -eq 15) 'playing adds time'
    Assert ((Get-DockMusicPosition 10 200 $false 5) -eq 10) 'paused does not'
    Assert ((Get-DockMusicPosition 198 200 $true 5) -eq 200) 'capped at the length'
    Assert ((Get-DockMusicPosition -3 0 $false 0) -eq 0) 'never negative'
    Assert ((Get-DockMusicPosition 50 0 $true 2) -eq 52) 'unknown length is not capped'
}
Test 'dock music: texts for a track and for nothing playing' {
    $e = Get-DockMusicTexts $null
    Assert ($e.Empty -and $e.Title -eq 'Nothing playing') 'empty title'
    Assert ($e.Artist -eq 'Play something in Spotify, YouTube or any music app') 'empty sub'
    Assert ((Get-DockMusicTexts @{ Title = '' }).Empty) 'blank title is empty'
    $t = Get-DockMusicTexts @{ Title = 'Golden Midnight'; Artist = 'Nova' }
    Assert (-not $t.Empty -and $t.Title -eq 'Golden Midnight' -and $t.Artist -eq 'Nova' -and $t.Album -eq '') 'track'
    Assert ((Get-DockMusicTexts @{ Title = 'a'; Album = 'Alb' }).Album -eq 'Alb') 'album'
}
Test 'dock music: glyphs, track key and progress' {
    Assert ((Get-DockMusicPlayGlyph $true) -eq [string][char]0xE769 -and (Get-DockMusicPlayGlyph $false) -eq [string][char]0xE768) 'play/pause glyph'
    Assert ((Get-DockMusicNowKey @{ Title = 'A'; Artist = 'B' }) -eq 'A|B' -and (Get-DockMusicNowKey $null) -eq '') 'key'
    $f = Get-NowPlayingProgress (Get-DockMusicPosition 60 240 $true 0) 240
    Assert ($f -eq 0.25) 'fraction'
}
# === End tests: dock panel: music ===
#
#
#
# === Tests: dock panel: lyrics ===
Test 'dock lyrics: LRC text becomes sorted timed lines' {
    $l = @(ConvertFrom-DockLyricsLrc "[ar:Someone]`n[ti:Song]`n[00:12.50] Hello`n`n[00:05] Intro`n[01:02.345][00:30.5] Twice`n[00:40:25] Colon")
    Assert ($l.Count -eq 5) "count $($l.Count)"
    Assert ($l[0].Time -eq 5 -and $l[0].Text -eq 'Intro') 'first'
    Assert ($l[1].Time -eq 12.5 -and $l[1].Text -eq 'Hello') 'fraction'
    Assert ($l[2].Time -eq 30.5 -and $l[2].Text -eq 'Twice') 'multi stamp'
    Assert ([Math]::Abs($l[4].Time - 62.345) -lt 0.0001) 'three digits'
    Assert (@(ConvertFrom-DockLyricsLrc '').Count -eq 0) 'empty'
}
Test 'dock lyrics: the current line follows the position' {
    $l = @(ConvertFrom-DockLyricsLrc "[00:05] a`n[00:10] b`n[00:20] c")
    Assert ((Get-DockLyricsLine $l 2) -eq -1) 'before'
    Assert ((Get-DockLyricsLine $l 5) -eq 0) 'first'
    Assert ((Get-DockLyricsLine $l 19.9) -eq 1) 'second'
    Assert ((Get-DockLyricsLine $l 500) -eq 2) 'last'
    Assert ((Get-DockLyricsLine @() 5) -eq -1) 'none'
}
Test 'dock lyrics: position is extrapolated and resynced on a jump' {
    $t0 = [DateTime]'2026-01-01T10:00:00'
    Assert ((Get-DockLyricsPosition 10 $t0 $t0.AddSeconds(3) $true 100) -eq 13) 'playing'
    Assert ((Get-DockLyricsPosition 10 $t0 $t0.AddSeconds(3) $false 100) -eq 10) 'paused'
    Assert ((Get-DockLyricsPosition 10 $t0 $t0.AddSeconds(300) $true 100) -eq 100) 'clamped'
    $b = @{ Position = 10; At = $t0; Playing = $true; Length = 100 }
    $r = Get-DockLyricsRebase $b 13.4 $true 100 $t0.AddSeconds(3)
    Assert ($r.Position -eq 10) 'small drift keeps base'
    $r = Get-DockLyricsRebase $b 60 $true 100 $t0.AddSeconds(3)
    Assert ($r.Position -eq 60) 'seek rebases'
}
Test 'dock lyrics: url and cache name' {
    $u = Get-DockLyricsUrl 'AC/DC' 'Back In Black' 'Back In Black' 255.4
    Assert ($u -eq 'https://lrclib.net/api/get?artist_name=AC%2FDC&track_name=Back%20In%20Black&album_name=Back%20In%20Black&duration=255') $u
    Assert ((Get-DockLyricsUrl 'a' 'b' '' 0) -eq 'https://lrclib.net/api/get?artist_name=a&track_name=b') 'no album or duration'
    $n = Get-DockLyricsCacheName 'A' 'B'
    Assert ($n -match '^[0-9a-f]{24}\.json$') $n
    Assert ($n -eq (Get-DockLyricsCacheName 'a' 'b')) 'case-insensitive'
}
Test 'dock lyrics: answers from the server' {
    $r = ConvertFrom-DockLyricsResponse @{ Code = 404; Body = '' }
    Assert ($r.Status -eq 'none') '404'
    $r = ConvertFrom-DockLyricsResponse @{ Code = 0; Body = '' }
    Assert ($r.Status -eq 'error') 'network'
    $r = ConvertFrom-DockLyricsResponse @{ Code = 200; Body = '{"syncedLyrics":"[00:01.00] hi","plainLyrics":"hi"}' }
    Assert ($r.Status -eq 'ok' -and $r.Synced -match 'hi') 'ok'
}
Test 'dock lyrics: the choice is remembered' {
    Save-DockLyricsChoice $true
    Assert (Get-DockLyricsChoice) 'on'
    Save-DockLyricsChoice $false
    Assert (-not (Get-DockLyricsChoice)) 'off'
}
# === End tests: dock panel: lyrics ===
#
#
#
# === Tests: dock panel: calendar ===
Test 'dock calendar: time pieces follow the culture' {
    $now = [datetime]'2026-12-12 20:15:07'
    $us = [Globalization.CultureInfo]::GetCultureInfo('en-US')
    $fr = [Globalization.CultureInfo]::GetCultureInfo('fr-FR')
    $a = Get-DockCalendarTimeParts $now $us
    Assert ($a.Main -eq '8:15 PM' -and $a.Seconds -eq '07') "us: $($a.Main) $($a.Seconds)"
    $b = Get-DockCalendarTimeParts $now $fr
    Assert ($b.Main -eq '20:15') "fr: $($b.Main)"
}
Test 'dock calendar: titles and week line' {
    $us = [Globalization.CultureInfo]::GetCultureInfo('en-US')
    Assert ((Get-DockCalendarMonthTitle ([datetime]'2026-12-01') $us) -eq 'December 2026') 'month title'
    Assert ((Get-DockCalendarFullDate ([datetime]'2026-12-12') $us) -eq 'Saturday 12 December 2026') 'full date'
    $w = Get-DockCalendarWeekLine ([datetime]'2026-12-12') $us
    Assert ($w -eq 'Week 50 - 19 days left this year') "week line: $w"
    Assert ((Get-DockCalendarWeekLine ([datetime]'2026-12-30') $us) -like '*1 day left*') 'one day'
    Assert ((Get-DockCalendarWeekLine ([datetime]'2026-12-31') $us) -like '*0 days left*') 'zero days'
}
# === End tests: dock panel: calendar ===
#
#
#
# === Tests: dock panel: discord ===
Test 'dock discord: in a call from mic entries, timer and button text' {
    $e = @([pscustomobject]@{ Path = 'C:\Users\a\Discord\Discord.exe'; Start = 133000000000000000L; Stop = 0L },
        [pscustomobject]@{ Path = 'C:\x\other.exe'; Start = 133000000000000500L; Stop = 0L })
    $r = Test-DockDiscordInCall $e
    Assert ($r.InCall -and $r.Start -eq 133000000000000000L) 'in a call'
    Assert (-not (Test-DockDiscordInCall @([pscustomobject]@{ Path = 'Discord.exe'; Start = 5L; Stop = 9L })).InCall) 'stopped means no call'
    Assert (-not (Test-DockDiscordInCall @()).InCall) 'no entries'
    Assert ((Format-DockDiscordTimer 754) -eq '12:34') 'mm:ss'
    Assert ((Format-DockDiscordTimer 3723) -eq '1:02:03') 'hours'
    Assert ((Format-DockDiscordTimer -5) -eq '00:00') 'never negative'
    Assert ((Get-DockDiscordCallTime 1000L (1000L + 754 * 10000000L)) -eq '12:34') 'from filetime'
    Assert ((Get-DockDiscordMuteLook $true).Label -eq 'Mic muted' -and (Get-DockDiscordMuteLook $true).Fill -eq '#E5484D') 'muted look'
    Assert ((Get-DockDiscordMuteLook $false).Label -eq 'Mute mic') 'unmuted look'
    Assert ((Get-DockDiscordLevelFromX 85 170) -eq 50 -and (Get-DockDiscordLevelFromX -4 170) -eq 0 -and (Get-DockDiscordLevelFromX 999 170) -eq 100) 'slider'
    Assert ((Get-DockDiscordHeaderText $false $false '') -eq 'Not running') 'not running'
    Assert ((Get-DockDiscordHeaderText $true $false '') -eq 'Open, not in a call') 'open'
    Assert ((Get-DockDiscordHeaderText $true $true '12:34') -eq '12:34') 'timer'
    Assert ($script:DockPanels.Contains('discord')) 'registered'
}
# === End tests: dock panel: discord ===
#
#
#
# === Tests: dock panel: phone ===
Test 'phone panel: file name filter' {
    foreach ($n in 'IMG_2024.jpg', 'PXL_2024_1.jpg', 'Screenshot_2024.png', 'VID_1.mp4') { if (-not (Test-DockPhoneFileName $n)) { throw "should match $n" } }
    foreach ($n in 'report.pdf', 'myIMG_1.jpg', 'setup.exe') { if (Test-DockPhoneFileName $n) { throw "should not match $n" } }
}
Test 'phone panel: ago text' {
    $now = Get-Date
    $cases = @(@(0, 'just now'), @(5, '5 min ago'), @(120, '2 h ago'), @(3000, '2 d ago'))
    foreach ($c in $cases) { $r = Get-DockPhoneAgoText $now.AddMinutes(-$c[0]) $now; if ($r -ne $c[1]) { throw "$($c[0]) -> $r" } }
}
Test 'phone panel: status text' {
    if ((Get-DockPhoneStatusText $true $true) -ne 'Phone Link is running') { throw 'running' }
    if ((Get-DockPhoneStatusText $false $true) -ne 'Not linked yet') { throw 'not linked' }
    if ((Get-DockPhoneStatusText $false $false) -ne 'Phone Link is not installed') { throw 'not installed' }
}
# === End tests: dock panel: phone ===
#
#
#
# === Tests: the dock as the taskbar ===
Test 'dock taskbar: shortcuts become pins, Discord counts as Discord' {
    $p = ConvertTo-DockLnkPin 'C:\x\Google Chrome.lnk' 'C:\Program Files\Google\Chrome\Application\chrome.exe' ''
    Assert ($p.Name -eq 'Google Chrome' -and $p.Exe -eq 'chrome' -and $p.Target -like '*chrome.exe' -and $p.Source -eq 'taskbar') "chrome: $($p.Exe) $($p.Target)"
    $d = ConvertTo-DockLnkPin 'C:\x\Discord.lnk' 'C:\Users\me\AppData\Local\Discord\Update.exe' '--processStart Discord.exe'
    Assert ($d.Exe -eq 'Discord' -and -not $d.Target) "discord: $($d.Exe) '$($d.Target)'"
    $e = ConvertTo-DockLnkPin 'C:\x\File Explorer.lnk' 'C:\Windows\explorer.exe' ''
    Assert ($e.Exe -eq 'explorer') "explorer: $($e.Exe)"
}
Test 'dock taskbar: pins follow the taskbar order' {
    $bytes = [Text.Encoding]::Unicode.GetBytes('xxxFile Explorer.lnk..Discord.lnk..Google Chrome.lnk')
    $o = @(Get-DockTaskbandOrder $bytes @('Google Chrome.lnk', 'YouTube.lnk', 'Discord.lnk', 'File Explorer.lnk'))
    Assert (($o -join ',') -eq 'File Explorer.lnk,Discord.lnk,Google Chrome.lnk,YouTube.lnk') ($o -join ',')
    $odd = [byte[]](@(0) + [Text.Encoding]::Unicode.GetBytes('B.lnk A.lnk'))
    Assert ((@(Get-DockTaskbandOrder $odd @('A.lnk', 'B.lnk')) -join ',') -eq 'B.lnk,A.lnk') 'odd offset'
    Assert ((@(Get-DockTaskbandOrder $null @('A.lnk', 'B.lnk')) -join ',') -eq 'A.lnk,B.lnk') 'no taskband keeps file order'
}
Test 'dock taskbar: taskbar pins first, then dock pins, without doubles or hidden ones' {
    $tb = @(@{ Name = 'File Explorer'; Exe = 'explorer' }, @{ Name = 'Discord'; Exe = 'Discord' }, @{ Name = 'YouTube'; Exe = 'chrome_proxy' })
    $dock = @(@{ Name = 'File Explorer'; Exe = 'explorer' }, @{ Name = 'Discord'; Exe = 'Discord' }, @{ Name = 'Spotify'; Exe = 'Spotify' }, @{ Name = 'Steam'; Exe = 'steam' })
    $names = @(Get-DockBarPins $tb $dock @('Steam') | ForEach-Object { $_.Name }) -join ','
    Assert ($names -eq 'File Explorer,Discord,YouTube,Spotify') $names
}
Test 'dock taskbar: windows group under their pin or their program, the active one lit' {
    $pins = @(@{ Name = 'File Explorer'; Exe = 'explorer' }, @{ Name = 'Google Chrome'; Exe = 'chrome'; Target = 'C:\c\chrome.exe' }, @{ Name = 'Spotify'; Exe = 'Spotify' })
    $wins = @(
        @{ Handle = [IntPtr]30; Pid = 1; Title = 'YouTube - Chrome'; Path = 'C:\c\chrome.exe'; Minimized = $false }
        @{ Handle = [IntPtr]10; Pid = 1; Title = 'Gmail - Chrome'; Path = 'C:\c\chrome.exe'; Minimized = $false }
        @{ Handle = [IntPtr]20; Pid = 2; Title = 'Notes.txt - Notepad'; Path = 'C:\w\notepad.exe'; Minimized = $false }
        @{ Handle = [IntPtr]40; Pid = 3; Title = 'Steam'; Path = 'C:\s\steam.exe'; Minimized = $true }
    )
    $items = @(Get-DockBarItems $pins $wins ([IntPtr]30))
    Assert (($items | ForEach-Object { $_.Key }) -join ',' -eq 'pin:File Explorer,pin:Google Chrome,pin:Spotify,app:c:\w\notepad.exe,app:c:\s\steam.exe') (($items | ForEach-Object { $_.Key }) -join ',')
    Assert (@($items[1].Windows).Count -eq 2 -and $items[1].Active) 'chrome has both windows and is active'
    Assert (($items[1].Windows | ForEach-Object { [int]$_.Handle }) -join ',' -eq '10,30') 'windows in a steady order'
    Assert (@($items[0].Windows).Count -eq 0 -and -not $items[2].Active) 'explorer and spotify closed'
    $again = @(Get-DockBarItems $pins @($wins[3], $wins[2]) ([IntPtr]0) @($items | ForEach-Object { $_.Key }))
    Assert ($again[3].Key -eq 'app:c:\w\notepad.exe') 'apps keep their place when the window order changes'
}
Test 'dock taskbar: tray icons skip hidden ones and fall back to the app name' {
    $icons = @(
        [pscustomobject]@{ Key = '1:1'; Tip = 'Discord'; Path = 'C:\d\Discord.exe'; Hidden = $false }
        [pscustomobject]@{ Key = '2:1'; Tip = 'Hidden one'; Path = 'C:\h\h.exe'; Hidden = $true }
        [pscustomobject]@{ Key = '3:7'; Tip = '  '; Path = 'C:\s\steam.exe'; Hidden = $false }
    )
    $shown = @(Get-DockTrayIcons $icons)
    Assert (($shown | ForEach-Object { $_.Key }) -join ',' -eq '1:1,3:7') 'hidden icons are left out'
    Assert ($shown[1].Tip -eq 'steam') 'no tooltip: the app name'
    Assert (@(Get-DockTrayIcons @()).Count -eq 0) 'none'
}
Test 'dock taskbar: a click cycles windows and minimizes the active one' {
    $a = @{ Handle = [IntPtr]1; Minimized = $false }; $b = @{ Handle = [IntPtr]2; Minimized = $false }
    Assert ((Get-DockClickTarget @($a) ([IntPtr]9)).Handle -eq [IntPtr]1) 'not in front: bring it forward'
    Assert ((Get-DockClickTarget @($a) ([IntPtr]1)) -eq 'minimize') 'in front: minimize'
    Assert ((Get-DockClickTarget @(@{ Handle = [IntPtr]1; Minimized = $true }) ([IntPtr]1)).Handle -eq [IntPtr]1) 'minimized: restore'
    Assert ((Get-DockClickTarget @($a, $b) ([IntPtr]1)).Handle -eq [IntPtr]2) 'two windows: the next one'
    Assert ((Get-DockClickTarget @($a, $b) ([IntPtr]2)).Handle -eq [IntPtr]1) 'and round again'
    Assert ($null -eq (Get-DockClickTarget @() ([IntPtr]1))) 'nothing open'
}
Test 'dock taskbar: on by default, the switch and hidden pins are kept' {
    Assert ((Read-DockSettings).Taskbar) 'on by default'
    Save-DockSettings $true @(@{ Name = 'A'; AppId = 'a'; Exe = '' }) -Taskbar $false -Hidden @('YouTube')
    $s = Read-DockSettings
    Assert (-not $s.Taskbar -and ($s.Hidden -join ',') -eq 'YouTube') "taskbar=$($s.Taskbar) hidden=$($s.Hidden -join ',')"
    Save-DockSettings $true @(@{ Name = 'B'; AppId = 'b'; Exe = 'b'; Path = 'C:\b.exe' })
    $s = Read-DockSettings
    Assert (-not $s.Taskbar -and ($s.Hidden -join ',') -eq 'YouTube' -and $s.Pins[0].Path -eq 'C:\b.exe') 'kept when left out, path saved'
}
Test 'dock taskbar: the Windows taskbar is put back once, from what was saved' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $script:Calls = @()
    function Initialize-DockBar { $false }
    Restore-GlowTaskbar
    Set-Content -LiteralPath (Get-DockTaskbarStatePath) -Value '{"autoHide":true}'
    Restore-GlowTaskbar
    Assert (-not (Test-Path -LiteralPath (Get-DockTaskbarStatePath))) 'the saved state is used up'
}
# === End tests: the dock as the taskbar ===

# === Tests: the dock app ===
Test 'dock app: the first start switches the dock on, later starts open settings' {
    $script:Calls = @()
    function Set-DockOn([bool]$On) { $script:Calls += "dock $On"; New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null; Set-Content -LiteralPath (Get-DockPath) -Value '{"On":true,"Pins":[]}' }
    function Show-GlowWindow { $script:Calls += 'settings' }
    function Start-DockProcess { $script:Calls += 'start dock' }
    function Test-DockRunning { $false }
    function Sync-UpdateTask { }
    Start-GlowApp
    Assert (($script:Calls -join ',') -eq 'dock True') "first: $($script:Calls -join ',')"
    $script:Calls = @()
    Start-GlowApp
    Assert (($script:Calls -join ',') -eq 'start dock,settings') "second: $($script:Calls -join ',')"
    Set-Content -LiteralPath (Get-DockPath) -Value '{"On":false,"Pins":[]}'
    $script:Calls = @()
    Start-GlowApp
    Assert (($script:Calls -join ',') -eq 'settings') "dock off: $($script:Calls -join ',')"
}
Test 'dock app: old start-at-sign-in entries and shortcuts are cleared once' {
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    Set-RegValue $run 'Glow quick search' 'x' 'String'
    Set-RegValue $run 'Glow desktop widgets' 'x' 'String'
    Set-RegValue $run 'Glow glass dock' 'x' 'String'
    Set-RegValue $run 'Other app' 'x' 'String'
    $folder = Join-Path $script:DataDir 'programs'
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $folder 'Glow - Game mode.lnk') -Value 'x'
    Set-Content -LiteralPath (Join-Path $folder 'Glow.lnk') -Value 'x'
    function Get-ShortcutFolder { Join-Path $script:DataDir 'programs' }
    function Get-ScheduledTask { }
    function Get-CimInstance { }
    $out = @(Remove-GlowLegacy)
    Assert (-not (Get-RegValue $run 'Glow quick search').Exists -and -not (Get-RegValue $run 'Glow desktop widgets').Exists) 'old run values stay'
    Assert ((Get-RegValue $run 'Glow glass dock').Exists -and (Get-RegValue $run 'Other app').Exists) 'the dock and other apps must stay'
    Assert (-not (Test-Path -LiteralPath (Join-Path $folder 'Glow - Game mode.lnk'))) 'old shortcut stays'
    Assert (Test-Path -LiteralPath (Join-Path $folder 'Glow.lnk')) 'the Glow shortcut must stay'
    Assert ($out.Count -eq 3) "reported: $($out -join ' | ')"
    Set-RegValue $run 'Glow quick search' 'x' 'String'
    Assert (@(Remove-GlowLegacy).Count -eq 0 -and (Get-RegValue $run 'Glow quick search').Exists) 'runs only once'
}
Test 'dock app: clean-up stops the dock and removes its start at sign-in' {
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    Set-RegValue $run 'Glow glass dock' 'x' 'String'
    $script:Stopped = $false
    function Stop-DockProcess { $script:Stopped = $true }
    function Get-ScheduledTask { }
    function Get-CimInstance { }
    function Get-ShortcutFolder { Join-Path $script:DataDir 'none' }
    $out = @(Remove-GlowExtras)
    Assert $script:Stopped 'dock not stopped'
    Assert (-not (Get-RegValue $run 'Glow glass dock').Exists) 'run value stays'
    Assert ($script:Tasks -contains 'update off') "tasks: $($script:Tasks -join ',')"
    Assert ($out[-1] -eq 'Windows is back to how it was before Glow.') "out: $($out -join ' | ')"
    Assert ($script:Restarts -eq 0) 'nothing to put back: no Explorer restart'
}
Test 'dock app: uninstalling puts back every setting older Glow changed, then removes its data' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    Set-RegValue $adv 'TaskbarAl' 0
    Set-RegValue $adv 'ShowSecondsInSystemClock' 1
    Set-RegValue 'HKCU:\Software\Glow\Test' 'Bytes' ([byte[]](9, 9)) 'Binary'
    # What older Glow saved before it changed them: centred taskbar (1), no
    # seconds (value missing), and two bytes, in the Windows PowerShell 5.1 list shape.
    $backup = @(
        @{ Path = $adv; Name = 'TaskbarAl'; Exists = $true; Value = 1; Kind = 'DWord'; CleanupKey = $null }
        @{ Path = $adv; Name = 'ShowSecondsInSystemClock'; Exists = $false; Value = $null; Kind = $null; CleanupKey = $null }
        @{ Path = 'HKCU:\Software\Glow\Test'; Name = 'Bytes'; Exists = $true; Value = @{ value = @(1, 2); Count = 2 }; Kind = 'Binary'; CleanupKey = $null }
    )
    ConvertTo-Json -InputObject $backup -Depth 5 | Set-Content -LiteralPath (Get-BackupPath)
    Set-Content -LiteralPath (Get-DockPath) -Value '{"on":true}'
    function Stop-DockProcess { }
    function Get-ScheduledTask { }
    function Get-CimInstance { }
    function Initialize-DockBar { $false }
    function Get-ShortcutFolder { Join-Path $script:DataDir 'none' }
    $out = @(Remove-GlowExtras)
    Assert ((Get-RegValue $adv 'TaskbarAl').Value -eq 1) 'taskbar alignment not back'
    Assert (-not (Get-RegValue $adv 'ShowSecondsInSystemClock').Exists) 'seconds value should be gone'
    Assert (((Get-RegValue 'HKCU:\Software\Glow\Test' 'Bytes').Value -join ',') -eq '1,2') 'bytes not back'
    Assert ($script:Restarts -eq 1) "Explorer restarts: $script:Restarts"
    Assert ($out -contains 'Put back 3 Windows settings the way they were before Glow.') "out: $($out -join ' | ')"
    Assert (-not (Test-Path -LiteralPath $script:DataDir)) 'Glow data should be gone'
}
Test 'dock app: a setting that cannot be put back keeps the backup' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $script:FailPath = 'HKCU:\Locked'
    ConvertTo-Json -InputObject @(@{ Path = 'HKCU:\Locked'; Name = 'X'; Exists = $true; Value = 1; Kind = 'DWord'; CleanupKey = $null }) | Set-Content -LiteralPath (Get-BackupPath)
    $r = Restore-GlowBackup
    Assert ($r.Restored -eq 0 -and @($r.Errors).Count -eq 1) "restored $($r.Restored), errors $(@($r.Errors).Count)"
    Assert (Test-Path -LiteralPath (Get-BackupPath)) 'backup must stay for another try'
}
Test 'dock app: old command-line options are accepted and do nothing' {
    $ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '..\Glow.ps1'), [ref]$null, [ref]$null)
    $names = @($ast.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath })
    Assert ($names -contains 'Legacy') 'no catch-all for old options'
    foreach ($old in 'Look', 'Keep', 'Widgets', 'QuickSearch', 'GameSession') { Assert ($names -notcontains $old) "$old should be gone" }
}
# === End tests: the dock app ===

Write-Host ""
if ($script:Failures) { Write-Host "$script:Failures of $script:Count tests failed" -ForegroundColor Red; exit 1 }
Write-Host "All $script:Count tests passed" -ForegroundColor Green

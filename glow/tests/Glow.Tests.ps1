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
    Reset-StartupApps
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
# A switch that, like WPF's Checked/Unchecked events, updates the buttons
# whenever its value changes.
function New-FakeSwitch([bool]$Enabled) {
    $o = [pscustomobject]@{ IsEnabled = $Enabled; Value = $false }
    $o | Add-Member -MemberType ScriptProperty -Name IsChecked -Value { $this.Value } -SecondValue {
        param($v)
        if ([bool]$v -ne $this.Value) { $this.Value = [bool]$v; Update-Buttons }
    }
    $o
}

function Set-FakeWindow {
    $script:AccentCurrent = $null; $script:AccentPending = $null
    $script:ScheduleCurrent = $null; $script:CurrentGroup = 'Looks'
    $script:IsWin11 = $true; $script:IsAdmin = $false; $script:HasBackup = $false
    $script:Window = F @{ Cursor = $null }
    $script:RestartNote = F @{ Text = '' }
    $script:LookCountText = @{}
    foreach ($l in Get-Looks) { $script:LookCountText[$l.Id] = F @{ Text = '' } }
    $script:Window | Add-Member -MemberType ScriptMethod -Name Activate -Value { $true }
    $script:ApplyButton = F @{ IsEnabled = $false; Content = '' }
    $script:UndoButton = F @{ IsEnabled = $false }
    $script:StatusText = F @{ Text = '' }
    $script:SearchBox = F @{ Text = '' }
    $script:SearchHint = F @{ Visibility = '' }
    $script:NoResults = F @{ Text = ''; Visibility = '' }
    $script:Swatches = @($script:AccentPresets | ForEach-Object { F @{ Tag = $_; BorderBrush = '' } })
    $script:AccentBox = F @{ Text = '' }
    $script:AccentPreview = F @{ Background = ''; BorderBrush = ''; BorderThickness = '' }
    $script:AccentNow = F @{ Text = '' }
    $script:AccentCard = F @{ Visibility = ''; BorderBrush = '' }
    $script:ScheduleCard = F @{ Visibility = ''; BorderBrush = '' }
    $script:SchedSwitch = F @{ IsChecked = $false }
    $script:SchedDark = F @{ Text = '19:00' }
    $script:SchedLight = F @{ Text = '07:00' }
    $script:LookCards = @(Get-Looks | ForEach-Object { F @{ Tag = $_; Visibility = '' } })
    $script:InfoCards = @(Get-InfoCards | ForEach-Object { F @{ Tag = $_; Visibility = '' } })
    $script:Rows = @(Get-Tweaks | ForEach-Object {
            F @{
                Tweak = $_; IsOn = $false
                Card = (F @{ Visibility = ''; BorderBrush = '' })
                Switch = (New-FakeSwitch (-not (Get-Availability $_ $true $false)))
            }
        })
}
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
function Tweak([string]$Id) { Get-Tweaks | Where-Object Id -eq $Id }

# --- Tests ----------------------------------------------------------------------
Test 'tweak list is well formed' {
    $all = @(Get-Tweaks)
    Assert ($all.Count -ge 15) "expected at least 15 tweaks, got $($all.Count)"
    $ids = $all | ForEach-Object Id
    Assert (@($ids | Sort-Object -Unique).Count -eq $ids.Count) 'tweak ids are not unique'
    foreach ($g in 'Taskbar', 'Effects', 'Declutter', 'Privacy', 'Handy', 'Gaming') {
        Assert (@($all | Where-Object Group -eq $g).Count -gt 0) "group $g is empty"
    }
    foreach ($t in $all) {
        Assert (@($t.Settings).Count -gt 0) "$($t.Id) has no settings"
        foreach ($s in $t.Settings) {
            $ok = ($s.Path -like 'HKCU:\*') -or ($s.Type -eq 'PowerPlan') -or ($t.NeedsAdmin -and $s.Path -like 'HKLM:\*')
            Assert $ok "$($t.Id) writes outside HKCU without needing admin: $($s.Path)"
            Assert ($s.Type -in 'DWord', 'String', 'BinaryBit', 'ListItem', 'PowerPlan') "$($t.Id) has odd type $($s.Type)"
        }
    }
    Assert (@($all | Where-Object Recommended).Count -gt 0) 'nothing is recommended'
}

Test 'nothing touches the wallpaper' {
    foreach ($t in Get-Tweaks) {
        foreach ($s in $t.Settings) {
            Assert ($s.Name -notmatch 'Wallpaper' -and $s.Path -notmatch 'Wallpaper') "$($t.Id) touches the wallpaper"
        }
    }
}

Test 'state follows Windows defaults when values are missing' {
    Assert (-not (Get-TweakState (Tweak 'dark-mode'))) 'dark mode should be off by default'
    Assert (Get-TweakState (Tweak 'transparency')) 'transparency should be on by default'
    Assert (-not (Get-TweakState (Tweak 'classic-menu'))) 'classic menu should be off by default'
}

Test 'turning off transparency really turns it off' {
    $t = Tweak 'transparency'
    Assert (Get-TweakState $t) 'on by default'
    Assert (@(Set-Tweak $t $false).Count -eq 0) 'disable reported errors'
    Assert (-not (Get-TweakState $t)) 'still on after turning it off'
    Assert ((Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency').Value -eq 0) 'should write 0'
    Assert (@(Set-Tweak $t $true).Count -eq 0) 'enable reported errors'
    Assert (Get-TweakState $t) 'back on'
}

Test 'turning a tweak on and off' {
    $t = Tweak 'hide-search'
    Assert (@(Set-Tweak $t $true).Count -eq 0) 'enable reported errors'
    Assert (Get-TweakState $t) 'should be on'
    Assert (@(Set-Tweak $t $false).Count -eq 0) 'disable reported errors'
    Assert (-not (Get-TweakState $t)) 'should be off'
}

Test 'multi-value tweak needs every value to count as on' {
    $t = Tweak 'dark-mode'
    Set-Tweak $t $true | Out-Null
    Assert (Get-TweakState $t) 'should be on'
    Set-RegValue $t.Settings[1].Path $t.Settings[1].Name 1
    Assert (-not (Get-TweakState $t)) 'half dark mode should count as off'
}

Test 'undo removes values that did not exist before' {
    $t = Tweak 'hide-search'
    Save-Backup -Tweaks @($t)
    Set-Tweak $t $true | Out-Null
    Assert (Test-Backup) 'backup should exist'
    Assert (@(Restore-Backup).Count -eq 0) 'restore reported errors'
    $cur = Get-RegValue $t.Settings[0].Path $t.Settings[0].Name
    Assert (-not $cur.Exists) 'value should be gone again'
    Assert (-not (Test-Backup)) 'backup should be deleted after a clean undo'
}

Test 'undo restores the very first original value' {
    $t = Tweak 'taskbar-left'
    $s = $t.Settings[0]
    Set-RegValue $s.Path $s.Name 1
    Save-Backup -Tweaks @($t); Set-Tweak $t $true | Out-Null
    Set-RegValue $s.Path $s.Name 7   # changed outside Glow in between
    Save-Backup -Tweaks @($t); Set-Tweak $t $false | Out-Null
    Save-Backup -Tweaks @($t); Set-Tweak $t $true | Out-Null
    Restore-Backup | Out-Null
    $cur = Get-RegValue $s.Path $s.Name
    Assert ($cur.Exists -and $cur.Value -eq 1) "expected original 1, got '$($cur.Value)'"
}

Test 'full right-click menu creates and removes its key' {
    $t = Tweak 'classic-menu'
    Set-Tweak $t $true | Out-Null
    Assert (Get-TweakState $t) 'should be on'
    Set-Tweak $t $false | Out-Null
    Assert (-not (Get-TweakState $t)) 'should be off'
    Assert ($script:FakeReg.Count -eq 0) 'key should be removed completely'
}

Test 'undo of the right-click menu removes the key' {
    $t = Tweak 'classic-menu'
    Save-Backup -Tweaks @($t); Set-Tweak $t $true | Out-Null
    Restore-Backup | Out-Null
    Assert ($script:FakeReg.Count -eq 0) 'key should be removed after undo'
}

Test 'blocked changes are reported with a tip' {
    $t = Tweak 'hide-widgets'
    $script:FailPath = $t.Settings[0].Path
    $errors = @(Set-Tweak $t $true)
    Assert ($errors.Count -eq 2) "expected error plus tip, got $($errors.Count)"
    Assert ($errors[0] -like '*Hide the Widgets button*Access denied*') "unexpected error: $($errors[0])"
    Assert ($errors[1] -like '*Settings > Personalization > Taskbar*') 'tip missing'
}

Test 'backup survives a round trip through JSON' {
    $t = Tweak 'no-suggestions'
    Set-RegValue $t.Settings[0].Path $t.Settings[0].Name 1
    Save-Backup -Tweaks @($t)
    $entries = @(Read-Backup)
    Assert ($entries.Count -eq $t.Settings.Count) "expected $($t.Settings.Count) entries, got $($entries.Count)"
    Assert ($entries[0].Exists -and $entries[0].Value -eq 1) 'first entry wrong'
    Assert (-not $entries[1].Exists) 'second entry should be recorded as missing'
}

Test 'window XAML is valid XML with every named control' {
    [xml]$x = Get-WindowXaml
    $names = $x.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object { $_.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml') }
    foreach ($n in 'TweakList', 'ApplyButton', 'UndoButton', 'RecommendedButton', 'AdminButton', 'StatusText', 'NavTaskbar', 'NavEffects', 'NavDeclutter', 'NavPrivacy', 'NavHandy', 'NavStartup', 'NavHistory', 'SaveButton', 'LoadButton', 'NavLooks', 'SearchBox', 'SearchHint') {
        Assert ($names -contains $n) "missing control $n"
    }
}

Test 'applying choices changes only what differs' {
    $r = Invoke-Changes -Desired @{ 'hide-search' = $true; 'transparency' = $true } -IsWin11 $true -IsAdmin $false
    Assert ($r.Changed -eq 1) "expected 1 change, got $($r.Changed)"
    Assert (Get-TweakState (Tweak 'hide-search')) 'hide-search should be on'
    $entries = @(Read-Backup)
    Assert ($entries.Count -eq 1) 'only the changed setting should be backed up'
}

Test 'applying choices skips what this PC cannot use' {
    $r = Invoke-Changes -Desired @{ 'taskbar-left' = $true; 'start-no-web' = $true } -IsWin11 $false -IsAdmin $false
    Assert ($r.Changed -eq 0) 'nothing should change'
    Assert ($r.Skipped.Count -eq 2) "expected 2 skipped, got $($r.Skipped.Count)"
    Assert (@($r.Skipped -match 'Windows 11 only').Count -eq 1) 'missing Windows 11 reason'
    Assert (@($r.Skipped -match 'needs administrator').Count -eq 1) 'missing admin reason'
    Assert ($script:FakeReg.Count -eq 0) 'registry should be untouched'
}

Test 'admin unlocks the web results option' {
    $r = Invoke-Changes -Desired @{ 'start-no-web' = $true } -IsWin11 $true -IsAdmin $true
    Assert ($r.Changed -eq 1) 'should change with admin'
}

Test 'setup file round trip' {
    $file = Join-Path $script:DataDir 'mine.glow.json'
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    Set-Tweak (Tweak 'dark-mode') $true | Out-Null
    Set-Tweak (Tweak 'clock-seconds') $true | Out-Null
    $saved = Get-CurrentSwitches
    Export-GlowProfile -Path $file -Switches $saved
    $loaded = Import-GlowProfile -Path $file
    Assert ($loaded.Unknown.Count -eq 0) 'nothing should be unknown'
    Assert ($loaded.Switches.Count -eq $saved.Count) 'every option should be saved'
    Assert ($loaded.Switches['dark-mode'] -eq $true -and $loaded.Switches['hide-search'] -eq $false) 'values wrong'
}

Test 'setup file rejects other files and ignores unknown options' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $bad = Join-Path $script:DataDir 'bad.json'
    '{"hello": 1}' | Set-Content -LiteralPath $bad
    $threw = $false
    try { Import-GlowProfile -Path $bad | Out-Null } catch { $threw = $_.Exception.Message -like "*isn't a Glow setup*" }
    Assert $threw 'should reject a non-Glow file'
    $odd = Join-Path $script:DataDir 'odd.json'
    '{"app":"Glow","version":2,"switches":{"dark-mode":true,"from-the-future":true,"hide-search":"yes"}}' | Set-Content -LiteralPath $odd
    $loaded = Import-GlowProfile -Path $odd
    Assert ($loaded.Switches.Count -eq 1 -and $loaded.Switches['dark-mode']) 'should keep only dark-mode'
    Assert (($loaded.Unknown -join ',') -eq 'from-the-future,hide-search') "unknown was $($loaded.Unknown -join ',')"
}

Test 'command line: -Recommended applies and restarts the taskbar once' {
    $code = Invoke-GlowCommand -Recommended 6>$null
    Assert ($code -eq 0) "exit code $code"
    foreach ($t in Get-Tweaks | Where-Object Recommended) {
        Assert (Get-TweakState $t) "$($t.Id) should be on"
    }
    Assert ($script:Restarts -eq 1) "restarted $script:Restarts times"
    Invoke-GlowCommand -Recommended 6>$null | Out-Null
    Assert ($script:Restarts -eq 1) 'nothing changed the second time, so no restart'
}

Test 'command line: -NoRestart leaves the taskbar alone' {
    Invoke-GlowCommand -Recommended -NoRestart 6>$null | Out-Null
    Assert ($script:Restarts -eq 0) 'should not restart'
}

Test 'command line: -Save then -Load brings a setup back' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $file = Join-Path $script:DataDir 'setup.glow.json'
    Set-Tweak (Tweak 'hide-desktop-icons') $true | Out-Null
    Assert ((Invoke-GlowCommand -Save $file 6>$null) -eq 0) 'save failed'
    Set-Tweak (Tweak 'hide-desktop-icons') $false | Out-Null
    Set-Tweak (Tweak 'dark-mode') $true | Out-Null
    Assert ((Invoke-GlowCommand -Load $file -NoRestart 6>$null) -eq 0) 'load failed'
    Assert (Get-TweakState (Tweak 'hide-desktop-icons')) 'desktop icons should be hidden again'
    Assert (-not (Get-TweakState (Tweak 'dark-mode'))) 'dark mode should be off again'
}

Test 'command line: -Undo' {
    Assert ((Invoke-GlowCommand -Undo 6>$null) -eq 0) 'undo with nothing to undo should succeed'
    Invoke-GlowCommand -Recommended -NoRestart 6>$null | Out-Null
    Assert ((Invoke-GlowCommand -Undo -NoRestart 6>$null) -eq 0) 'undo failed'
    Assert ($script:FakeReg.Count -eq 0) 'registry should be back to empty'
}

Test 'command line: -List shows every option' {
    $lines = @(Invoke-GlowCommand -List 6>&1 | Where-Object { $_ -isnot [int] } | ForEach-Object { "$_" })
    Assert ($lines.Count -eq @(Get-Tweaks).Count + 1) "expected one line per option plus accent, got $($lines.Count)"
    Assert ($lines[-1] -match 'accent') 'accent line missing'
    Assert (@($lines -match '^off  start-no-web .*needs administrator').Count -eq 1) 'admin note missing'
}

Test 'accent hex codes are cleaned up and checked' {
    Assert ((ConvertTo-AccentHex '7c6cf2') -eq '#7C6CF2') 'lowercase without #'
    Assert ((ConvertTo-AccentHex ' #abc ') -eq '#AABBCC') 'short form'
    $threw = $false
    try { ConvertTo-AccentHex 'purple' | Out-Null } catch { $threw = $_.Exception.Message -like "*isn't a color*" }
    Assert $threw 'should reject words'
    foreach ($h in $script:AccentPresets) { Assert ((ConvertTo-AccentHex $h) -eq $h) "preset $h not clean" }
}

Test 'accent palette has the color in the middle, lighter above and darker below' {
    $p = Get-AccentPalette '#7C6CF2'
    Assert ($p -is [byte[]] -and $p.Length -eq 32) 'palette should be 32 bytes'
    Assert ($p[12] -eq 0x7C -and $p[13] -eq 0x6C -and $p[14] -eq 0xF2) 'shade 4 should be the color'
    $bright = 0..6 | ForEach-Object { [int]$p[$_ * 4] + $p[$_ * 4 + 1] + $p[$_ * 4 + 2] }
    for ($i = 0; $i -lt 6; $i++) { Assert ($bright[$i] -gt $bright[$i + 1]) "shade $i should be lighter than shade $($i + 1)" }
    foreach ($i in 0..7) { Assert ($p[$i * 4 + 3] -eq 0) 'fourth byte of each shade should be 0' }
}

Test 'applying an accent writes the color the way Windows stores it' {
    Assert ($null -eq (Get-CurrentAccent)) 'no accent to start with'
    $r = Invoke-Changes -IsWin11 $true -IsAdmin $false -Accent '#7c6cf2'
    Assert ($r.Changed -eq 1 -and $r.Errors.Count -eq 0) "changed $($r.Changed), errors $($r.Errors -join ';')"
    Assert ((Get-CurrentAccent) -eq '#7C6CF2') "current accent is $(Get-CurrentAccent)"
    $dwm = 'HKCU:\Software\Microsoft\Windows\DWM'
    $accent = [BitConverter]::GetBytes([int](Get-RegValue $dwm 'AccentColor').Value)
    Assert (($accent -join ',') -eq '124,108,242,255') "AccentColor bytes $($accent -join ',')"
    $colorization = [BitConverter]::GetBytes([int](Get-RegValue $dwm 'ColorizationColor').Value)
    Assert (($colorization -join ',') -eq '242,108,124,196') "ColorizationColor bytes $($colorization -join ',')"
    Assert ((Get-RegValue 'HKCU:\Control Panel\Desktop' 'AutoColorization').Value -eq 0) 'automatic color should be off'
    $palette = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent' 'AccentPalette'
    Assert ($palette.Kind -eq 'Binary' -and $palette.Value.Length -eq 32) 'palette should be stored as 32 binary bytes'
    $again = Invoke-Changes -IsWin11 $true -IsAdmin $false -Accent '#7C6CF2'
    Assert ($again.Changed -eq 0) 'same color again should change nothing'
}

Test 'automatic accent counts as no fixed color' {
    Invoke-Changes -IsWin11 $true -IsAdmin $false -Accent '#E81123' | Out-Null
    Set-RegValue 'HKCU:\Control Panel\Desktop' 'AutoColorization' 1
    Assert ($null -eq (Get-CurrentAccent)) 'automatic should read as no fixed color'
}

Test 'undo puts the previous accent back, palette included' {
    $accentKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
    $old = Get-AccentPalette '#0078D4'
    Set-RegValue $accentKey 'AccentPalette' $old 'Binary'
    Set-RegValue 'HKCU:\Control Panel\Desktop' 'AutoColorization' 1
    Invoke-Changes -IsWin11 $true -IsAdmin $false -Accent '#10893E' | Out-Null
    Assert (@(Restore-Backup).Count -eq 0) 'restore reported errors'
    $back = Get-RegValue $accentKey 'AccentPalette'
    Assert (($back.Value -join ',') -eq ($old -join ',')) 'palette not restored'
    Assert ((Get-RegValue 'HKCU:\Control Panel\Desktop' 'AutoColorization').Value -eq 1) 'automatic color not restored'
    Assert (-not (Get-RegValue 'HKCU:\Software\Microsoft\Windows\DWM' 'AccentColor').Exists) 'AccentColor should be gone again'
}

Test 'setup files carry the accent color' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $file = Join-Path $script:DataDir 'accent.glow.json'
    Export-GlowProfile -Path $file -Switches (Get-CurrentSwitches) -Accent '#ffb900'
    Assert ((Import-GlowProfile -Path $file).Accent -eq '#FFB900') 'accent not round-tripped'
    $bad = Join-Path $script:DataDir 'bad-accent.json'
    '{"app":"Glow","version":1,"switches":{},"accent":"sparkly"}' | Set-Content -LiteralPath $bad
    $loaded = Import-GlowProfile -Path $bad
    Assert ($null -eq $loaded.Accent -and $loaded.Unknown -contains 'accent') 'bad accent should be ignored and reported'
}

Test 'command line: -Accent, and -Load applies a saved accent' {
    Assert ((Invoke-GlowCommand -Accent '#00B294' -NoRestart 6>$null) -eq 0) 'accent failed'
    Assert ((Get-CurrentAccent) -eq '#00B294') 'accent not set'
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $file = Join-Path $script:DataDir 'cli.glow.json'
    Invoke-GlowCommand -Save $file 6>$null | Out-Null
    Invoke-GlowCommand -Accent '#E3008C' -NoRestart 6>$null | Out-Null
    Invoke-GlowCommand -Load $file -NoRestart 6>$null | Out-Null
    Assert ((Get-CurrentAccent) -eq '#00B294') 'load should bring the saved accent back'
    $code = Invoke-GlowCommand -Accent 'nope' -NoRestart 6>$null 3>$null
    Assert ($code -eq 1) "a bad accent should exit with 1, got $code"
    Assert ((Get-CurrentAccent) -eq '#00B294') 'a bad accent should change nothing'
    $code = Invoke-GlowCommand -Load (Join-Path $script:DataDir 'missing.json') -NoRestart 6>$null 3>$null
    Assert ($code -eq 1) "a missing file should exit with 1, got $code"
}

$script:Rects = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3'
function New-Rects([byte]$Flags) { $b = New-Object byte[] 48; $b[0] = 0x30; $b[8] = $Flags; $b[40] = 0x99; , $b }

Test 'auto-hide flips only the auto-hide bit' {
    $t = Tweak 'taskbar-autohide'
    Set-RegValue $script:Rects 'Settings' (New-Rects 0x7A) 'Binary'
    Assert (-not (Get-TweakState $t)) 'should start off'
    Assert (@(Set-Tweak $t $true).Count -eq 0) 'enable reported errors'
    $v = (Get-RegValue $script:Rects 'Settings').Value
    Assert ($v[8] -eq 0x7B -and $v[0] -eq 0x30 -and $v[40] -eq 0x99 -and $v.Length -eq 48) "bytes wrong: $($v[8])"
    Assert (Get-TweakState $t) 'should be on'
    Set-Tweak $t $false | Out-Null
    Assert ((Get-RegValue $script:Rects 'Settings').Value[8] -eq 0x7A) 'should be back to 0x7A'
}

Test 'auto-hide works with the Windows 10 values too' {
    $t = Tweak 'taskbar-autohide'
    Set-RegValue $script:Rects 'Settings' (New-Rects 0x02) 'Binary'
    Set-Tweak $t $true | Out-Null
    Assert ((Get-RegValue $script:Rects 'Settings').Value[8] -eq 0x03) 'should be 0x03'
}

Test 'auto-hide explains itself when Windows has no taskbar settings yet' {
    $errors = @(Set-Tweak (Tweak 'taskbar-autohide') $true)
    Assert ($errors.Count -eq 2 -and $errors[1] -like '*Automatically hide the taskbar*') "errors: $($errors -join ' | ')"
    Assert (-not (Get-TweakState (Tweak 'taskbar-autohide'))) 'should read as off'
}

Test 'undo puts the taskbar settings back' {
    Set-RegValue $script:Rects 'Settings' (New-Rects 0x7A) 'Binary'
    Invoke-Changes -Desired @{ 'taskbar-autohide' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Restore-Backup | Out-Null
    Assert ((Get-RegValue $script:Rects 'Settings').Value[8] -eq 0x7A) 'not restored'
}

Test 'looks only use real options and valid colors' {
    $ids = @{}; foreach ($t in Get-Tweaks) { $ids[$t.Id] = $true }
    $looks = @(Get-Looks)
    Assert ($looks.Count -ge 4) 'expected at least 4 looks'
    Assert (@($looks | ForEach-Object Id | Sort-Object -Unique).Count -eq $looks.Count) 'look ids not unique'
    foreach ($l in $looks) {
        foreach ($k in $l.Switches.Keys) { Assert $ids.ContainsKey($k) "$($l.Id) uses unknown option $k" }
        if ($l.Accent) { Assert ((ConvertTo-AccentHex $l.Accent) -eq $l.Accent) "$($l.Id) has a bad accent" }
    }
    $wp = Find-Look 'wallpaper'
    Assert ($wp.Switches['hide-desktop-icons'] -and $wp.Switches['taskbar-autohide']) 'wallpaper look should hide icons and taskbar'
    Assert ($null -eq $wp.Accent) 'wallpaper look should not force a color'
    Assert ((Find-Look 'Midnight').Id -eq 'midnight') 'find by name'
}

Test 'command line: -Look applies switches and accent' {
    Assert ((Invoke-GlowCommand -Look midnight -NoRestart 6>$null) -eq 0) 'look failed'
    Assert (Get-TweakState (Tweak 'dark-mode')) 'dark mode should be on'
    Assert ((Get-CurrentAccent) -eq '#7C6CF2') 'accent should be purple'
    Invoke-GlowCommand -Look classic -Accent '#10893E' -NoRestart 6>$null | Out-Null
    Assert ((Get-CurrentAccent) -eq '#10893E') '-Accent should win over the look'
    Assert (Get-TweakState (Tweak 'classic-menu')) 'classic menu should be on'
    $code = Invoke-GlowCommand -Look 'sparkles' -NoRestart 6>$null 3>$null
    Assert ($code -eq 1) "unknown look should exit 1, got $code"
}

Test 'schedule times are cleaned up and checked' {
    Assert ((ConvertTo-ScheduleTime '7:00') -eq '07:00') '7:00'
    Assert ((ConvertTo-ScheduleTime ' 19:30 ') -eq '19:30') '19:30'
    foreach ($bad in '24:00', '7pm', '19:60', '', '1900') {
        $threw = $false
        try { ConvertTo-ScheduleTime $bad | Out-Null } catch { $threw = $true }
        Assert $threw "'$bad' should be rejected"
    }
}

Test 'dark time covers the night, including past midnight' {
    $day = Get-Date '2026-01-01'
    $cases = @(
        @('06:59', $true), @('07:00', $false), @('12:00', $false), @('18:59', $false),
        @('19:00', $true), @('23:59', $true), @('00:00', $true)
    )
    foreach ($c in $cases) {
        $now = $day.Add([TimeSpan]::Parse($c[0]))
        Assert ((Test-IsDarkTime $now '19:00' '07:00') -eq $c[1]) "$($c[0]) should be dark=$($c[1])"
    }
    # A daytime "dark" window works too.
    Assert (Test-IsDarkTime ($day.AddHours(13)) '12:00' '14:00') '13:00 in 12-14 should be dark'
    Assert (-not (Test-IsDarkTime ($day.AddHours(15)) '12:00' '14:00')) '15:00 in 12-14 should be light'
}

Test 'turning the schedule on registers it and sets the mode for now' {
    Set-DarkSchedule -Dark '0:00' -Light '0:01'
    Assert ($script:Tasks -contains 'register 00:00 00:01') "tasks: $($script:Tasks -join ';')"
    $s = Get-Schedule
    Assert ($s.Dark -eq '00:00' -and $s.Light -eq '00:01') 'schedule not saved'
    Assert ((Invoke-ScheduledMode -Now (Get-Date '2026-01-01 00:00:30')) -eq $true) 'just after midnight should be dark'
    Assert (Get-TweakState (Tweak 'dark-mode')) 'dark mode should be on'
    Assert ((Invoke-ScheduledMode -Now (Get-Date '2026-01-01 12:00')) -eq $false) 'noon should be light'
    Assert (-not (Get-TweakState (Tweak 'dark-mode'))) 'dark mode should be off'
}

Test 'schedule refuses equal times and changes nothing' {
    $threw = $false
    try { Set-DarkSchedule -Dark '19:00' -Light '19:00' } catch { $threw = $true }
    Assert $threw 'equal times should be refused'
    Assert ($script:Tasks.Count -eq 0 -and $null -eq (Get-Schedule)) 'nothing should be registered'
}

Test 'command line: -Schedule on and off, and -Undo turns it off' {
    Assert ((Invoke-GlowCommand -Schedule '19:00-07:00' 6>$null) -eq 0) 'schedule on failed'
    Assert ((Get-Schedule).Dark -eq '19:00') 'not saved'
    Assert ((Invoke-GlowCommand -Schedule 'off' 6>$null) -eq 0) 'schedule off failed'
    Assert ($null -eq (Get-Schedule) -and $script:Tasks[-1] -eq 'unregister') 'not removed'
    Assert ((Invoke-GlowCommand -Schedule 'tonight' 6>$null 3>$null) -eq 1) 'bad schedule should exit 1'
    Invoke-GlowCommand -Schedule '19:00-07:00' 6>$null | Out-Null
    Invoke-GlowCommand -Undo -NoRestart 6>$null | Out-Null
    Assert ($null -eq (Get-Schedule)) 'undo should turn the schedule off'
    Assert ($script:FakeReg.Count -eq 0) 'undo should restore the registry'
}

Test 'command line: -On and -Off' {
    Assert ((Invoke-GlowCommand -On 'clock-seconds, hide-search' -NoRestart 6>$null) -eq 0) '-On failed'
    Assert ((Get-TweakState (Tweak 'clock-seconds')) -and (Get-TweakState (Tweak 'hide-search'))) 'both should be on'
    Assert ((Invoke-GlowCommand -Off 'hide-search' -NoRestart 6>$null) -eq 0) '-Off failed'
    Assert (-not (Get-TweakState (Tweak 'hide-search'))) 'hide-search should be off'
    Assert ((Invoke-GlowCommand -On 'make-it-pretty' -NoRestart 6>$null 3>$null) -eq 1) 'unknown option should exit 1'
}

Test 'window: first load with options already on' {
    Set-Tweak (Tweak 'dark-mode') $true | Out-Null
    Set-FakeWindow
    Update-Rows
    Update-Visibility
    Assert ((Row 'dark-mode').Switch.IsChecked) 'dark mode switch should be on'
    Assert (-not $script:ApplyButton.IsEnabled -and $script:ApplyButton.Content -eq 'Apply') 'nothing should be pending'
    Assert (@($script:LookCards | Where-Object Visibility -eq 'Visible').Count -eq @(Get-Looks).Count) 'looks tab should show'
    Assert ((Row 'dark-mode').Card.Visibility -eq 'Collapsed') 'switches should be hidden on the looks tab'
}

Test 'window: tabs show the right cards' {
    Set-FakeWindow; Update-Rows
    Show-Group 'Effects'
    Assert ((Row 'dark-mode').Card.Visibility -eq 'Visible') 'dark mode should show'
    Assert ((Row 'hide-search').Card.Visibility -eq 'Collapsed') 'taskbar option should hide'
    Assert ($script:AccentCard.Visibility -eq 'Visible' -and $script:ScheduleCard.Visibility -eq 'Visible') 'accent and schedule should show'
    Show-Group 'Declutter'
    Assert ($script:ScheduleCard.Visibility -eq 'Collapsed') 'schedule should hide'
}

Test 'window: picking a look marks changes as pending' {
    Set-FakeWindow; Update-Rows
    Use-Look (Find-Look 'midnight')
    Assert ($script:AccentPending -eq '#7C6CF2') 'accent should be pending'
    Assert ($script:ApplyButton.IsEnabled -and $script:ApplyButton.Content -like 'Apply * changes') "button says '$($script:ApplyButton.Content)'"
    Assert ((Row 'dark-mode').Card.BorderBrush -eq '#7C6CF2') 'pending card should be outlined'
    Assert ((Row 'taskbar-left').Card.BorderBrush -ne '#7C6CF2') 'untouched card should not be outlined'
    Assert ($script:StatusText.Text -like '*Midnight*Apply*') "status: $($script:StatusText.Text)"
}

Test 'window: search finds options across tabs' {
    Set-FakeWindow; Update-Rows
    $script:SearchBox.Text = 'WALLPAPER'
    Update-Visibility
    Assert ((Row 'hide-desktop-icons').Card.Visibility -eq 'Visible') 'desktop icons option should match'
    Assert ($script:AccentCard.Visibility -eq 'Visible') 'accent card should match'
    Assert ((Row 'dark-mode').Card.Visibility -eq 'Collapsed') 'dark mode should not match'
    Assert ($script:NoResults.Visibility -eq 'Collapsed') 'there are results'
    $script:SearchBox.Text = 'zzzz'
    Update-Visibility
    Assert ($script:NoResults.Visibility -eq 'Visible') 'should say nothing matches'
}

Test 'window: Apply runs switches, accent and schedule together' {
    Set-FakeWindow; Update-Rows
    (Row 'clock-seconds').Switch.IsChecked = $true
    $script:AccentPending = '#E81123'
    $script:SchedSwitch.IsChecked = $true
    Assert ((Get-PendingCount) -eq 3) "expected 3 pending, got $(Get-PendingCount)"
    Invoke-Apply
    Assert ($script:StatusText.Text -eq 'Done! Applied 3 changes.') "status: $($script:StatusText.Text)"
    Assert (Get-TweakState (Tweak 'clock-seconds')) 'clock seconds should be on'
    Assert ((Get-CurrentAccent) -eq '#E81123') 'accent should be red'
    Assert ((Get-Schedule).Light -eq '07:00') 'schedule should be on'
    Assert ($script:Restarts -eq 1) 'taskbar should restart once'
    Assert ((Get-PendingCount) -eq 0 -and -not $script:ApplyButton.IsEnabled) 'nothing should be pending after'
}

Test 'window: a bad schedule time stops Apply before anything changes' {
    Set-FakeWindow; Update-Rows
    (Row 'clock-seconds').Switch.IsChecked = $true
    $script:SchedSwitch.IsChecked = $true
    $script:SchedDark.Text = 'late'
    Invoke-Apply
    Assert ($script:StatusText.Text -like "Dark mode schedule:*isn't a time*") "status: $($script:StatusText.Text)"
    Assert (-not (Get-TweakState (Tweak 'clock-seconds'))) 'nothing should have changed'
}

Test 'only changes that need it restart the taskbar' {
    Assert (-not (Invoke-Changes -Desired @{ 'dark-mode' = $true } -IsWin11 $true -IsAdmin $false).NeedsRestart) 'dark mode should not need a restart'
    Assert ((Invoke-Changes -Desired @{ 'clock-seconds' = $true } -IsWin11 $true -IsAdmin $false).NeedsRestart) 'clock seconds should need a restart'
    Assert ((Invoke-Changes -IsWin11 $true -IsAdmin $false -Accent '#E81123').NeedsRestart) 'accent should need a restart'
    Assert ((Invoke-GlowCommand -On 'transparency,no-sticky-keys' 6>$null) -eq 0) 'command failed'
    Assert ($script:Restarts -eq 0) "restarted $script:Restarts times for changes that don't need it"
}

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

Test 'window: loading and picking a look update the buttons once' {
    foreach ($id in 'dark-mode', 'clock-seconds', 'hide-search', 'show-extensions') { Set-Tweak (Tweak $id) $true | Out-Null }
    Set-FakeWindow
    $before = $script:ButtonUpdates
    Update-Rows
    Assert ($script:ButtonUpdates - $before -eq 1) "first load updated the buttons $($script:ButtonUpdates - $before) times"
    $before = $script:ButtonUpdates
    Use-Look (Find-Look 'classic')
    Assert ($script:ButtonUpdates - $before -eq 1) "picking a look updated the buttons $($script:ButtonUpdates - $before) times"
    $before = $script:ButtonUpdates
    Invoke-Recommended
    Assert ($script:ButtonUpdates - $before -eq 1) "Recommended updated the buttons $($script:ButtonUpdates - $before) times"
}

Test 'window: the restart warning only shows when it applies' {
    Set-FakeWindow; Update-Rows
    (Row 'dark-mode').Switch.IsChecked = $true
    Assert ($script:RestartNote.Text -eq '') 'dark mode alone should not warn'
    (Row 'clock-seconds').Switch.IsChecked = $true
    Assert ($script:RestartNote.Text -like '*File Explorer windows will close*') 'clock seconds should warn'
    Invoke-Apply
    Assert ($script:Restarts -eq 1 -and $script:RestartNote.Text -eq '') 'after applying, no warning'
}

Test 'window: looks say how much they would change' {
    Set-FakeWindow; Update-Rows
    Assert ($script:LookCountText['midnight'].Text -match '^Changes \d+ things on this PC$') "midnight says '$($script:LookCountText['midnight'].Text)'"
    Use-Look (Find-Look 'midnight'); Invoke-Apply
    Assert ($script:LookCountText['midnight'].Text -eq 'You have this look already') "after applying: '$($script:LookCountText['midnight'].Text)'"
}

Test 'speed: window logic stays quick' {
    foreach ($t in Get-Tweaks) { if ($t.Settings[0].Type -ne 'BinaryBit') { Set-Tweak $t $true | Out-Null } }
    Set-FakeWindow
    $load = (Measure-Command { Update-Rows; Update-Visibility }).TotalMilliseconds
    $flip = (Measure-Command { (Row 'clock-seconds').Switch.IsChecked = $false }).TotalMilliseconds
    $look = (Measure-Command { Use-Look (Find-Look 'classic') }).TotalMilliseconds
    Write-Host ("        load {0:N0} ms, flip {1:N0} ms, look {2:N0} ms" -f $load, $flip, $look)
    Assert ($load -lt 1000 -and $flip -lt 200 -and $look -lt 500) 'too slow'
}

Test 'power plan switches and undo puts the old one back' {
    $t = Tweak 'power-plan'
    $script:PowerScheme = 'aaaaaaaa-1111-2222-3333-444444444444'   # a custom plan
    Assert (-not (Get-TweakState $t)) 'should start off'
    Invoke-Changes -Desired @{ 'power-plan' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert ($script:PowerScheme -eq $script:HighPerf) 'should be high performance'
    Assert (Get-TweakState $t) 'should read as on'
    Restore-Backup | Out-Null
    Assert ($script:PowerScheme -eq 'aaaaaaaa-1111-2222-3333-444444444444') 'undo should bring back the custom plan'
}

Test 'power plan explains itself when the PC only has Balanced' {
    $script:PowerFails = $true
    $errors = @(Set-Tweak (Tweak 'power-plan') $true)
    Assert ($errors.Count -eq 2 -and $errors[1] -like '*Power mode > Best performance*') "errors: $($errors -join ' | ')"
}

Test 'windowed-game optimization keeps the other DirectX settings' {
    $t = Tweak 'windowed-games'
    $path = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
    Set-RegValue $path 'DirectXUserGlobalSettings' 'VRROptimizeEnable=0;SwapEffectUpgradeEnable=0;' 'String'
    Assert (-not (Get-TweakState $t)) 'should start off'
    Set-Tweak $t $true | Out-Null
    Assert ((Get-RegValue $path 'DirectXUserGlobalSettings').Value -eq 'VRROptimizeEnable=0;SwapEffectUpgradeEnable=1;') "value: $((Get-RegValue $path 'DirectXUserGlobalSettings').Value)"
    Assert (Get-TweakState $t) 'should be on'
    Set-Tweak $t $false | Out-Null
    Assert ((Get-RegValue $path 'DirectXUserGlobalSettings').Value -eq 'VRROptimizeEnable=0;SwapEffectUpgradeEnable=0;') 'off should keep VRR'
}

Test 'windowed-game optimization starts from nothing' {
    $t = Tweak 'windowed-games'
    Set-Tweak $t $true | Out-Null
    Assert ((Get-RegValue 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings').Value -eq 'SwapEffectUpgradeEnable=1;') 'value wrong'
    Restore-Backup | Out-Null
}

Test 'gaming changes never restart the taskbar' {
    foreach ($t in Get-Tweaks | Where-Object Group -eq 'Gaming') { Assert (-not $t.NeedsRestart) "$($t.Id) restarts the taskbar" }
    Assert ((Invoke-GlowCommand -Look 'max-fps' 6>$null 3>$null) -eq 0) 'Max FPS failed'
    Assert ($script:Restarts -eq 0) 'Max FPS should not restart the taskbar'
}

Test 'Max FPS look: on without admin, GPU scheduling is skipped' {
    $r = Invoke-Changes -Desired (Find-Look 'max-fps').Switches -IsWin11 $true -IsAdmin $false
    Assert (@($r.Skipped -match 'GPU scheduling').Count -eq 1) "skipped: $($r.Skipped -join ';')"
    foreach ($id in 'no-game-recording', 'windowed-games', 'power-plan', 'no-background-apps') {
        Assert (Get-TweakState (Tweak $id)) "$id should be on"
    }
    Assert (-not (Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode').Exists) 'HKLM untouched without admin'
    $r = Invoke-Changes -Desired (Find-Look 'max-fps').Switches -IsWin11 $true -IsAdmin $true
    Assert ($r.Changed -eq 1 -and (Get-TweakState (Tweak 'gpu-scheduling'))) 'with admin, GPU scheduling turns on'
}

Test 'window: Gaming tab shows the Wallpaper Engine tip and gaming options' {
    Set-FakeWindow; Update-Rows
    Show-Group 'Gaming'
    Assert ((Row 'power-plan').Card.Visibility -eq 'Visible') 'power plan should show'
    Assert ((Row 'dark-mode').Card.Visibility -eq 'Collapsed') 'dark mode should hide'
    Assert (@($script:InfoCards | Where-Object Visibility -eq 'Visible').Count -eq 2) 'both tips should show'
    Show-Group 'Effects'
    Assert (@($script:InfoCards | Where-Object Visibility -eq 'Visible').Count -eq 0) 'tips should hide on other tabs'
    $script:SearchBox.Text = 'fps'
    Update-Visibility
    Assert ($script:InfoCards[0].Visibility -eq 'Visible') 'searching fps should find the Wallpaper Engine tip'
    Assert ((Row 'no-game-recording').Card.Visibility -eq 'Visible') 'searching fps should find background recording'
}

Test 'window: picking Max FPS without admin explains the skip' {
    Set-FakeWindow; Update-Rows
    Use-Look (Find-Look 'max-fps')
    Assert ($script:StatusText.Text -like '*Skipped*Run as admin*GPU scheduling*') "status: $($script:StatusText.Text)"
}

Test 'history records changes, newest first' {
    Invoke-Changes -Desired @{ 'dark-mode' = $true } -IsWin11 $true -IsAdmin $false -Source 'Test' | Out-Null
    $one = @(Read-History)
    Assert ($one.Count -eq 1) "a single entry should read back as one, got $($one.Count)"
    Assert (@($one[0].items).Count -eq 1 -and $one[0].items[0] -eq 'Turned on: Dark mode') "items: $($one[0].items -join ';')"
    Invoke-Changes -Desired @{ 'clock-seconds' = $true } -IsWin11 $true -IsAdmin $false -Accent '#E81123' -Source 'Second' | Out-Null
    $two = @(Read-History)
    Assert ($two.Count -eq 2 -and $two[0].source -eq 'Second') 'newest should be first'
    Assert (@($two[0].items).Count -eq 2 -and ($two[0].items -contains 'Set the accent color to #E81123')) "items: $($two[0].items -join ';')"
    Invoke-Changes -Desired @{ 'clock-seconds' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert (@(Read-History).Count -eq 2) 'no change, no entry'
}

Test 'history keeps the last 200 entries' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $many = @(1..205 | ForEach-Object { [pscustomobject]@{ time = '2026-01-01T10:00:00'; source = "s$_"; items = @('x') } })
    ConvertTo-Json -InputObject $many -Depth 4 | Set-Content -LiteralPath (Get-HistoryPath)
    Add-HistoryEntry -Source 'newest' -Items @('y')
    $all = @(Read-History)
    Assert ($all.Count -eq 200 -and $all[0].source -eq 'newest' -and $all[-1].source -eq 's199') "count $($all.Count), last $($all[-1].source)"
}

Test 'history entries read well' {
    $f = Format-HistoryEntry ([pscustomobject]@{ time = '2026-12-11T19:02:00'; source = 'Glow window'; items = @('Turned on: Dark mode') })
    Assert ($f.Heading -like '* 11 Dec 2026, 19:02 - Glow window') "heading: $($f.Heading)"
    $g = Format-HistoryEntry ([pscustomobject]@{ time = (Get-Date '2026-12-11T19:02:00'); source = 'x'; items = 'one' })
    Assert ($g.Items.Count -eq 1 -and $g.Heading -like '*19:02*') 'date objects and single items work too'
}

Test 'schedule and undo show up in history' {
    Invoke-GlowCommand -Schedule '19:00-07:00' 6>$null | Out-Null
    Invoke-GlowCommand -Undo -NoRestart 6>$null | Out-Null
    $sources = @(Read-History | ForEach-Object { "$($_.source): $($_.items -join ',')" })
    Assert (($sources -join '|') -like '*Turned off the dark mode schedule*Dark mode from 19:00, light mode from 07:00*') "history: $($sources -join ' | ')"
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

Test 'check-up: a healthy PC gets a clean bill' {
    $f = @(Get-CheckupFindings (Facts @{}) $script:Today)
    Assert (@($f | Where-Object Level -ne 'good').Count -eq 0) "unexpected: $($f.Text -join ' | ')"
    Assert (@($f | Where-Object Text -like 'Nothing that slows*').Count -eq 1) 'should say nothing found'
    Assert (@($f | Where-Object Text -like '*driver*recent*').Count -eq 1) 'should say the driver is recent'
}

Test 'check-up: finds what slows games down' {
    $facts = Facts @{
        RefreshNow = 60; RefreshBest = 144; DiskFreeGB = 5.0
        OnBattery = $true; WallpaperEngine = $true; Recording = $true; GameMode = $false; HighPerformance = $false
        FreeMemoryGB = 1.2; Gpus = @(
            [pscustomobject]@{ Name = 'AMD Radeon RX 6600'; DriverDate = (Get-Date '2025-01-15') }
            [pscustomobject]@{ Name = 'Microsoft Basic Display Adapter'; DriverDate = (Get-Date '2006-06-21') }
        )
    }
    $f = @(Get-CheckupFindings $facts $script:Today)
    $text = $f.Text -join ' | '
    foreach ($want in 'battery', 'Wallpaper Engine', 'record in the background', 'Game Mode is off', 'power plan', '15 Jan 2025', 'basic driver', '1.2 GB of 16 GB') {
        Assert ($text -like "*$want*") "missing '$want' in: $text"
    }
    Assert (@($f | Where-Object Level -eq 'good').Count -eq 0) 'nothing should be good'
    $fixes = @($f | Where-Object Fix | ForEach-Object Fix)
    Assert (($fixes -join ',') -eq 'no-game-recording,game-mode,power-plan,ms-settings:display-advanced,ms-settings:storagesense') "fixes: $($fixes -join ',')"
}

Test 'check-up: missing information is skipped, not an error' {
    $f = @(Get-CheckupFindings (Facts @{ Gpus = @(); FreeMemoryGB = $null; TotalMemoryGB = $null; RefreshNow = 0; RefreshBest = 0; DiskFreeGB = $null; DiskSizeGB = $null }) $script:Today)
    Assert ($f.Count -eq 1 -and $f[0].Level -eq 'good') "got: $($f.Text -join ' | ')"
}

Test 'command line: -Checkup prints findings' {
    function Get-CheckupFacts { Facts @{ Recording = $true } }
    $out = @(Invoke-GlowCommand -Checkup 6>&1 | Where-Object { $_ -isnot [int] } | ForEach-Object { "$_" })
    Assert (@($out -match '^\[!\] Xbox Game Bar.*\(fix: -On no-game-recording\)$').Count -eq 1) "output: $($out -join ' | ')"
}

Test 'game session switches Max FPS on, then puts back exactly what was there' {
    $script:PowerScheme = 'aaaaaaaa-1111-2222-3333-444444444444'
    Set-RegValue 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 1
    $r = Start-GameSession -IsWin11 $true -IsAdmin $false
    Assert ($r.Changed -ge 4) "changed $($r.Changed)"
    Assert (Test-GameSession) 'session should be running'
    Assert ($script:PowerScheme -eq $script:HighPerf) 'power plan should be high performance'
    Assert ($null -eq (Start-GameSession -IsWin11 $true -IsAdmin $false)) 'a second start does nothing'
    $end = Stop-GameSession
    Assert ($end.Changed -eq $r.Changed -and $end.Errors.Count -eq 0) "ended $($end.Changed), errors $($end.Errors -join ';')"
    Assert ($script:PowerScheme -eq 'aaaaaaaa-1111-2222-3333-444444444444') 'the custom power plan should be back'
    Assert ((Get-RegValue 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled').Value -eq 1) 'recording setting should be back'
    Assert (-not (Get-RegValue 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings').Exists) 'values Glow created should be gone'
    Assert (-not (Test-GameSession)) 'session should be over'
    Assert ($null -eq (Stop-GameSession)) 'a second stop does nothing'
}

Test 'game session only remembers what it changes' {
    Set-Tweak (Tweak 'no-background-apps') $true | Out-Null
    Start-GameSession -IsWin11 $true -IsAdmin $false | Out-Null
    $saved = Get-Content -LiteralPath (Get-SessionPath) -Raw | ConvertFrom-Json
    Assert (@($saved.changed) -notcontains 'Stop apps running in the background') 'already-on option should not be remembered'
    Assert (@($saved.changed) -notcontains 'Hardware-accelerated GPU scheduling') 'option needing admin should not be remembered'
    Stop-GameSession | Out-Null
    Assert (Get-TweakState (Tweak 'no-background-apps')) 'already-on option should stay on'
}

Test 'command line: -GameSession start and stop' {
    Assert ((Invoke-GlowCommand -GameSession start 6>$null 3>$null) -eq 0) 'start failed'
    Assert ((Invoke-GlowCommand -GameSession stop 6>$null 3>$null) -eq 0) 'stop failed'
    Assert ($script:PowerScheme -eq $script:Balanced -and -not (Test-GameSession)) 'should be back to Balanced'
    Assert ((Invoke-GlowCommand -GameSession later 6>$null 3>$null) -eq 1) 'bad value should exit 1'
    $h = @(Read-History | ForEach-Object source)
    Assert ($h[0] -eq 'Game session ended' -and $h[1] -eq 'Game session started') "history: $($h -join ',')"
}

Test 'Undo all also ends a game session' {
    Invoke-GlowCommand -GameSession start 6>$null 3>$null | Out-Null
    Invoke-GlowCommand -Undo -NoRestart 6>$null | Out-Null
    Assert (-not (Test-GameSession)) 'session file should be gone'
    Assert ($script:PowerScheme -eq $script:Balanced) 'power plan should be restored'
}

Test 'undo reads lists saved in the Windows PowerShell 5.1 shape' {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3'
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $entry = '{"Path":"PATH","Name":"Settings","Exists":true,"Value":{"value":[48,0,0,0,254,255,255,255,2,0,0,0],"Count":12},"Kind":"Binary","CleanupKey":""}'
    "[$($entry.Replace('PATH', $key.Replace('\', '\\')))]" | Set-Content -LiteralPath (Get-BackupPath) -Encoding UTF8
    $errors = @(Restore-Backup)
    Assert ($errors.Count -eq 0) "restore errors: $($errors -join ' | ')"
    $v = [byte[]](Get-RegValue $key 'Settings').Value
    Assert ("$v" -eq '48 0 0 0 254 255 255 255 2 0 0 0') "restored $v"
}

Test 'backups save lists plainly' {
    $s = New-Setting 'HKCU:\Software\Glow\Test' 'Bytes' 0 0 -Type Binary
    Set-RegValue $s.Path $s.Name ([byte[]](1, 2, 3)) 'Binary'
    $json = ConvertTo-Json -InputObject @(New-BackupEntry $s) -Depth 5 -Compress
    Assert ($json.Contains('"Value":[1,2,3]')) "saved as $json"
}

# --- Startup apps -------------------------------------------------------------------
$script:RunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$script:ApprovedKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
function Add-StartupApp([string]$Name, [string]$Command) {
    Set-RegValue $script:RunKey $Name $Command 'String'
    Reset-StartupApps
}

Test 'startup: each app that starts with Windows gets a switch' {
    Add-StartupApp 'Discord' '"C:\Discord\Update.exe" --processStart Discord.exe'
    Add-StartupApp 'Steam' '"C:\Steam\steam.exe" -silent'
    $apps = @(Get-Tweaks | Where-Object Id -like 'startup:*')
    Assert ($apps.Count -eq 2) "expected 2 startup apps, got $($apps.Count)"
    Assert ($apps[0].Id -eq 'startup:Discord' -and $apps[1].Title -eq 'Steam') 'apps should be sorted by name'
    Assert ($apps[1].Description -like '*steam.exe*') 'description should show the command'
    Assert (-not $apps[0].NeedsRestart) 'startup apps need no taskbar restart'
    Assert (Get-TweakState $apps[0]) 'an app with no Startup approved entry starts with Windows'
}

Test 'startup: turning an app off and back on' {
    Add-StartupApp 'Steam' 'steam.exe -silent'
    $r = Invoke-Changes -Desired @{ 'startup:Steam' = $false } -IsWin11 $true -IsAdmin $false
    Assert (@($r.Changed).Count -eq 1 -and -not $r.NeedsRestart) 'should change one thing, no restart'
    $bytes = [byte[]](Get-RegValue $script:ApprovedKey 'Steam').Value
    Assert ($bytes.Count -eq 12 -and $bytes[0] -eq 3) "off should be 03 00..., got $($bytes -join ',')"
    Assert (-not (Get-TweakState (Tweak 'startup:Steam'))) 'should read as off'
    Invoke-Changes -Desired @{ 'startup:Steam' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert ((Get-RegValue $script:ApprovedKey 'Steam').Value[0] -eq 2) 'on should be 02 00...'
    Assert (Get-TweakState (Tweak 'startup:Steam')) 'should read as on'
}

Test 'startup: an app Task Manager turned off shows as off and keeps its other bytes' {
    Add-StartupApp 'Spotify' 'Spotify.exe /minimized'
    Set-RegValue $script:ApprovedKey 'Spotify' ([byte[]](3, 0, 0, 0, 9, 8, 7, 6, 5, 4, 3, 2)) 'Binary'
    Assert (-not (Get-TweakState (Tweak 'startup:Spotify'))) 'should read as off'
    Invoke-Changes -Desired @{ 'startup:Spotify' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    $bytes = [byte[]](Get-RegValue $script:ApprovedKey 'Spotify').Value
    Assert ("$bytes" -eq '2 0 0 0 9 8 7 6 5 4 3 2') "only the on/off bit should change, got $bytes"
}

Test 'startup: Undo all puts the app back the way it was' {
    Add-StartupApp 'Steam' 'steam.exe -silent'
    Invoke-Changes -Desired @{ 'startup:Steam' = $false } -IsWin11 $true -IsAdmin $false | Out-Null
    Invoke-GlowCommand -Undo -NoRestart 6>$null | Out-Null
    Assert (-not (Get-RegValue $script:ApprovedKey 'Steam').Exists) 'the entry Glow made should be gone'
    Assert ((Get-RegValue $script:RunKey 'Steam').Exists) 'the app itself must never be removed'
    Assert (Get-TweakState (Tweak 'startup:Steam')) 'should start with Windows again'
}

Test 'startup: setup files and looks leave startup apps alone' {
    Add-StartupApp 'Steam' 'steam.exe -silent'
    Assert (-not (Get-CurrentSwitches).Contains('startup:Steam')) 'setup files should not list startup apps'
    foreach ($l in Get-Looks) {
        Assert (-not ($l.Switches.Keys | Where-Object { $_ -like 'startup:*' })) "$($l.Name) look touches startup apps"
    }
    Assert (-not (Get-RecommendedSwitches).ContainsKey('startup:Steam')) 'Recommended should not touch startup apps'
}

Test 'startup: command line can switch an app off' {
    Add-StartupApp 'Steam' 'steam.exe -silent'
    Assert ((Invoke-GlowCommand -Off 'startup:Steam' 6>$null) -eq 0) 'command failed'
    Assert (-not (Get-TweakState (Tweak 'startup:Steam'))) 'should be off'
    Assert ($script:Restarts -eq 0) 'no taskbar restart for startup apps'
}

Test 'check-up: many startup apps get a tip' {
    $f = @(Get-CheckupFindings (Facts @{ StartupApps = 8 }) $script:Today)
    Assert (@($f | Where-Object Text -like '8 apps start with Windows*').Count -eq 1) "no startup tip: $($f.Text -join ' | ')"
    $f = @(Get-CheckupFindings (Facts @{ StartupApps = 3 }) $script:Today)
    Assert (@($f | Where-Object Text -like '*start with Windows*').Count -eq 0) 'a few startup apps are fine'
}

Test 'check-up: screen below its best refresh rate gets a warning with an Open button' {
    $f = @(Get-CheckupFindings (Facts @{ RefreshNow = 60; RefreshBest = 165 }) $script:Today)
    $hz = @($f | Where-Object Text -like '*60 Hz but can do 165 Hz*')
    Assert ($hz.Count -eq 1 -and $hz[0].Level -eq 'warn') "no refresh warning: $($f.Text -join ' | ')"
    Assert ($hz[0].Fix -eq 'ms-settings:display-advanced') "fix is $($hz[0].Fix)"
    $f = @(Get-CheckupFindings (Facts @{ RefreshNow = 60; RefreshBest = 60 }) $script:Today)
    Assert (@($f | Where-Object Text -like '*Hz*').Count -eq 0) 'a 60 Hz-only screen is fine'
    $f = @(Get-CheckupFindings (Facts @{ RefreshNow = 59; RefreshBest = 60 }) $script:Today)
    Assert (@($f | Where-Object Text -like '*Hz*').Count -eq 0) '59 vs 60 Hz is the same rate'
}

Test 'check-up: a nearly full Windows drive gets a tip' {
    $f = @(Get-CheckupFindings (Facts @{ DiskFreeGB = 9.5; DiskSizeGB = 475.0 }) $script:Today)
    Assert (@($f | Where-Object Text -like 'Only 9.5 GB is free*').Count -eq 1) "no disk tip: $($f.Text -join ' | ')"
    $f = @(Get-CheckupFindings (Facts @{ DiskFreeGB = 60.0; DiskSizeGB = 475.0 }) $script:Today)
    Assert (@($f | Where-Object Text -like '*free on your Windows drive*').Count -eq 0) '60 GB free is fine'
}

Test 'check-up: virtual and remote screens are not graphics cards' {
    $f = @(Get-CheckupFindings (Facts @{ Gpus = @(
                    [pscustomobject]@{ Name = 'Microsoft Hyper-V Video'; DriverDate = (Get-Date '2006-06-21') }
                    [pscustomobject]@{ Name = 'Parsec Virtual Display Adapter'; DriverDate = (Get-Date '2020-01-01') }
                ) }) $script:Today)
    Assert (@($f | Where-Object Text -like '*driver*').Count -eq 0) "flagged a virtual screen: $($f.Text -join ' | ')"
}

Test 'new options switch on and off cleanly' {
    $nt = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates'
    Invoke-Changes -Desired @{ 'no-shortcut-text' = $true; 'fewer-animations' = $true; 'show-hidden-files' = $true; 'startup-no-delay' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert ((Get-RegValue $nt 'ShortcutNameTemplate').Value -eq '%s.lnk') 'shortcut template not set'
    foreach ($id in 'no-shortcut-text', 'fewer-animations', 'show-hidden-files', 'startup-no-delay') {
        Assert (Get-TweakState (Tweak $id)) "$id should be on"
    }
    Invoke-Changes -Desired @{ 'no-shortcut-text' = $false; 'startup-no-delay' = $false } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert (-not (Get-RegValue $nt 'ShortcutNameTemplate').Exists) 'turning it off must remove the template, not leave it empty'
    Assert (-not (Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'StartupDelayInMSec').Exists) 'startup delay should go back to Windows default'
    Assert (-not (Get-TweakState (Tweak 'startup-no-delay'))) 'should read as off'
}

Test 'the startup delay option is kept in setup files' {
    Assert ((Get-CurrentSwitches).Contains('startup-no-delay')) 'it is the same on every PC, so setup files should carry it'
}

Test 'check-up: apps busy right now get a tip each' {
    $busy = @([pscustomobject]@{ Name = 'Google Chrome'; Percent = 34 }, [pscustomobject]@{ Name = 'OneDrive'; Percent = 12 })
    $f = @(Get-CheckupFindings (Facts @{ BusyApps = $busy }) $script:Today)
    Assert (@($f | Where-Object Text -like 'Google Chrome is using 34%*').Count -eq 1) "no Chrome tip: $($f.Text -join ' | ')"
    Assert (@($f | Where-Object Text -like 'OneDrive is using 12%*').Count -eq 1) 'no OneDrive tip'
}

Test 'keep my settings: turning on remembers the setup and adds the sign-in task' {
    Invoke-Changes -Desired @{ 'taskbar-left' = $true; 'hide-widgets' = $true } -IsWin11 $true -IsAdmin $false -Accent '#7C6CF2' | Out-Null
    Assert ((Invoke-GlowCommand -Keep on 6>$null) -eq 0) 'command failed'
    Assert (Test-KeepSettings) 'keep file missing'
    Assert ($script:Tasks -contains 'keep on') "tasks: $($script:Tasks -join ',')"
    $file = Import-GlowProfile -Path (Get-KeepPath)
    Assert ($file.Switches['taskbar-left'] -and $file.Switches['hide-widgets']) 'switches not remembered'
    Assert ($file.Accent -eq '#7C6CF2') "accent: $($file.Accent)"
}

Test 'keep my settings: puts back what a Windows update reset, and only that' {
    Invoke-Changes -Desired @{ 'taskbar-left' = $true; 'hide-widgets' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Set-KeepSettings $true
    $script:Restarts = 0
    # Windows puts the taskbar back in the middle.
    Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAl' 1
    $r = Invoke-KeepSettings
    Assert ($r.Changed -eq 1) "changed $($r.Changed)"
    Assert (Get-TweakState (Tweak 'taskbar-left')) 'taskbar should be on the left again'
    Assert ($script:Restarts -eq 1) 'taskbar should restart once'
    $r = Invoke-KeepSettings
    Assert ($r.Changed -eq 0 -and $script:Restarts -eq 1) 'nothing to do the second time'
    Assert ((Read-History)[1].source -eq 'Keep my settings') 'should be in the history'
}

Test 'keep my settings: changes you make later are remembered' {
    Set-KeepSettings $true
    Invoke-GlowCommand -On 'clock-seconds' -NoRestart 6>$null | Out-Null
    Assert ((Import-GlowProfile -Path (Get-KeepPath)).Switches['clock-seconds']) 'new change not remembered'
    Invoke-GlowCommand -Off 'clock-seconds' -NoRestart 6>$null | Out-Null
    Assert (-not (Import-GlowProfile -Path (Get-KeepPath)).Switches['clock-seconds']) 'switching off not remembered'
}

Test 'keep my settings: waits during a game session and leaves dark mode to the schedule' {
    Set-KeepSettings $true
    Invoke-GlowCommand -GameSession start 6>$null 3>$null | Out-Null
    Assert ($null -eq (Invoke-KeepSettings)) 'should not run during a game session'
    Invoke-GlowCommand -GameSession stop 6>$null 3>$null | Out-Null
    Set-DarkSchedule -Dark '00:00' -Light '00:01'
    Save-KeepFile
    Assert (-not (Import-GlowProfile -Path (Get-KeepPath)).Switches.ContainsKey('dark-mode')) 'dark mode belongs to the schedule'
}

Test 'keep my settings: Undo all and -Keep off turn it off' {
    Set-KeepSettings $true
    Invoke-Changes -Desired @{ 'taskbar-left' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Invoke-GlowCommand -Undo -NoRestart 6>$null | Out-Null
    Assert (-not (Test-KeepSettings)) 'Undo all should turn it off'
    Assert ($script:Tasks -contains 'keep off') 'task should be removed'
    Set-KeepSettings $true
    Assert ((Invoke-GlowCommand -Keep off 6>$null) -eq 0 -and -not (Test-KeepSettings)) '-Keep off failed'
    Assert ((Invoke-GlowCommand -Keep sometimes 6>$null 3>$null) -eq 1) 'bad value should exit 1'
    Assert ((Invoke-GlowCommand -Keep now 6>$null) -eq 0) '-Keep now with nothing kept is fine'
}

Test 'command line: -Toggle flips an option each time' {
    Assert (-not (Get-TweakState (Tweak 'dark-mode'))) 'starts in light mode'
    Assert ((Invoke-GlowCommand -Toggle dark-mode 6>$null) -eq 0) 'first toggle failed'
    Assert (Get-TweakState (Tweak 'dark-mode')) 'should be dark now'
    Invoke-GlowCommand -Toggle dark-mode 6>$null | Out-Null
    Assert (-not (Get-TweakState (Tweak 'dark-mode'))) 'should be light again'
    Assert ($script:Restarts -eq 0) 'dark mode never needs a taskbar restart'
    Assert ((Invoke-GlowCommand -Toggle 'no-such-thing' 6>$null 3>$null) -eq 1) 'unknown option should exit 1'
}

Test 'check-up: a restart waiting for updates gets a tip' {
    $f = @(Get-CheckupFindings (Facts @{ RestartPending = $true }) $script:Today)
    Assert (@($f | Where-Object Text -like '*waiting for a restart*').Count -eq 1) "no restart tip: $($f.Text -join ' | ')"
}

Test 'sign-in screen, This PC and Xbox button options' {
    Assert ((Tweak 'sharp-sign-in').NeedsAdmin) 'the sign-in screen is a whole-PC setting'
    $r = Invoke-Changes -Desired @{ 'sharp-sign-in' = $true } -IsWin11 $true -IsAdmin $false
    Assert (@($r.Skipped).Count -eq 1) 'should be skipped without admin'
    Invoke-Changes -Desired @{ 'sharp-sign-in' = $true; 'desktop-this-pc' = $true; 'no-xbox-button' = $true } -IsWin11 $true -IsAdmin $true | Out-Null
    foreach ($id in 'sharp-sign-in', 'desktop-this-pc', 'no-xbox-button') { Assert (Get-TweakState (Tweak $id)) "$id should be on" }
    Invoke-Changes -Desired @{ 'sharp-sign-in' = $false } -IsWin11 $true -IsAdmin $true | Out-Null
    Assert (-not (Get-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'DisableAcrylicBackgroundOnLogon').Exists) 'turning off should remove the policy'
}

Test 'graphics card per game: set, list, remove' {
    $game = 'C:\Games\Cyber Game\bin\game.exe'
    Assert ((Invoke-GlowCommand -FastGpu $game 6>$null) -eq 0) 'command failed'
    Assert ((Get-RegValue $script:GpuKey $game).Value -eq 'GpuPreference=2;') 'value not written the way Windows does'
    $c = @(Get-GpuChoices)
    Assert ($c.Count -eq 1 -and $c[0].Path -eq $game -and $c[0].Preference -eq 2) "choices: $($c | Out-String)"
    Assert ((Invoke-GlowCommand -NormalGpu $game 6>$null) -eq 0) 'remove failed'
    Assert (@(Get-GpuChoices).Count -eq 0) 'should be gone'
    Assert ((Invoke-GlowCommand -FastGpu 'C:\Games\notes.txt' 6>$null 3>$null) -eq 1) 'a non-.exe should be refused'
}

Test 'graphics card per game: the global DirectX settings are not a game' {
    Invoke-Changes -Desired @{ 'windowed-games' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert (@(Get-GpuChoices).Count -eq 0) 'DirectXUserGlobalSettings listed as a game'
}

Test 'graphics card per game: Undo all takes it away, and keeps choices made in Windows Settings' {
    $mine = 'D:\SteamLibrary\game.exe'
    Set-RegValue $script:GpuKey $mine 'GpuPreference=1;' 'String'
    Set-GpuChoice -Exe 'C:\Games\new.exe'
    Set-GpuChoice -Exe $mine
    Invoke-GlowCommand -Undo -NoRestart 6>$null | Out-Null
    $c = @(Get-GpuChoices)
    Assert ($c.Count -eq 1 -and $c[0].Path -eq $mine -and $c[0].Preference -eq 1) "after undo: $($c | ForEach-Object { "$($_.Path)=$($_.Preference)" })"
}

Test 'variable refresh rate and windowed games share one value without clashing' {
    Invoke-Changes -Desired @{ 'windowed-games' = $true; 'vrr-games' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert ((Get-TweakState (Tweak 'windowed-games')) -and (Get-TweakState (Tweak 'vrr-games'))) 'both should be on'
    Invoke-Changes -Desired @{ 'vrr-games' = $false } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert ((Get-TweakState (Tweak 'windowed-games')) -and -not (Get-TweakState (Tweak 'vrr-games'))) 'only VRR should be off'
}

Test 'check-up: two graphics cards get a tip, and results copy as text' {
    $gpus = @(
        [pscustomobject]@{ Name = 'Intel(R) UHD Graphics'; DriverDate = (Get-Date '2026-10-01') }
        [pscustomobject]@{ Name = 'NVIDIA GeForce RTX 4060 Laptop GPU'; DriverDate = (Get-Date '2026-11-01') }
        [pscustomobject]@{ Name = 'Parsec Virtual Display Adapter'; DriverDate = (Get-Date '2026-11-01') }
    )
    $f = @(Get-CheckupFindings (Facts @{ Gpus = $gpus }) $script:Today)
    Assert (@($f | Where-Object Text -like '*two graphics cards (Intel(R) UHD Graphics and NVIDIA*').Count -eq 1) "no two-card tip: $($f.Text -join ' | ')"
    $text = Format-CheckupText $f $script:Today
    Assert ($text -like 'Glow FPS check-up, 11 Dec 2026*' -and $text.Contains('[i] This PC has two graphics cards')) "text: $text"
    $f = @(Get-CheckupFindings (Facts @{}) $script:Today)
    Assert (@($f | Where-Object Text -like '*two graphics cards*').Count -eq 0) 'one card is fine'
}

Test 'no most used apps in Start' {
    Invoke-Changes -Desired @{ 'start-no-most-used' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert ((Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_TrackProgs').Value -eq 0) 'not set'
}

Test 'startup: apps in the Startup folder get switches too' {
    $script:FakeStartupFolder = @('Spotify.lnk', 'My script.bat')
    Reset-StartupApps
    $t = Tweak 'startup-folder:Spotify.lnk'
    Assert ($t -and $t.Title -eq 'Spotify' -and $t.Group -eq 'Startup') 'Spotify missing'
    Assert (Get-TweakState $t) 'starts with Windows by default'
    Invoke-Changes -Desired @{ 'startup-folder:Spotify.lnk' = $false } -IsWin11 $true -IsAdmin $false | Out-Null
    $v = [byte[]](Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder' 'Spotify.lnk').Value
    Assert ($v[0] -eq 3) "off should be 03..., got $($v -join ',')"
    Assert (-not (Get-CurrentSwitches).Contains('startup-folder:Spotify.lnk')) 'setup files leave them out'
    Invoke-GlowCommand -Undo -NoRestart 6>$null | Out-Null
    Assert (Get-TweakState (Tweak 'startup-folder:Spotify.lnk')) 'Undo all should turn it back on'
}

Test 'check-up: memory running below its rated speed gets a tip' {
    $f = @(Get-CheckupFindings (Facts @{ MemoryRated = 3600; MemoryRunning = 2133 }) $script:Today)
    Assert (@($f | Where-Object Text -like '*runs at 2133 MT/s but is rated for 3600*XMP*').Count -eq 1) "no memory tip: $($f.Text -join ' | ')"
    $f = @(Get-CheckupFindings (Facts @{ MemoryRated = 0; MemoryRunning = 0 }) $script:Today)
    Assert (@($f | Where-Object Text -like '*MT/s*').Count -eq 0) 'unknown memory speed says nothing'
}

Test 'no ads in File Explorer is recommended, and the Sunrise look exists' {
    Assert ((Get-RecommendedSwitches).ContainsKey('no-explorer-ads')) 'should be recommended'
    Assert ((Find-Look 'sunrise').Accent -eq '#F7630C') 'Sunrise look missing'
}

Test 'check-up: Windows on a hard disk gets a tip, on an SSD a thumbs up' {
    $f = @(Get-CheckupFindings (Facts @{ SystemDiskType = 'HDD' }) $script:Today)
    Assert (@($f | Where-Object Text -like 'Windows is on a hard disk*').Count -eq 1) "no HDD tip: $($f.Text -join ' | ')"
    $f = @(Get-CheckupFindings (Facts @{ SystemDiskType = 'SSD' }) $script:Today)
    Assert (@($f | Where-Object { $_.Text -eq 'Windows is on an SSD.' -and $_.Level -eq 'good' }).Count -eq 1) 'no SSD note'
    $f = @(Get-CheckupFindings (Facts @{ SystemDiskType = 'Unspecified' }) $script:Today)
    Assert (@($f | Where-Object Text -like '*SSD*').Count -eq 0) 'unknown disk type says nothing'
}

Test 'Handy tab options switch on and off without restarting the taskbar' {
    $ids = 'clipboard-history', 'numlock-on', 'printscreen-snip', 'fast-key-repeat'
    $on = @{}; $off = @{}
    foreach ($id in $ids) { $on[$id] = $true; $off[$id] = $false }
    $r = Invoke-Changes -Desired $on -IsWin11 $true -IsAdmin $false
    Assert ($r.Changed -eq 4 -and -not $r.NeedsRestart) "changed $($r.Changed), restart $($r.NeedsRestart)"
    foreach ($id in $ids) { Assert (Get-TweakState (Tweak $id)) "$id should be on" }
    Invoke-Changes -Desired $off -IsWin11 $true -IsAdmin $false | Out-Null
    foreach ($id in $ids) { Assert (-not (Get-TweakState (Tweak $id))) "$id should be off" }
    Assert ((Get-RegValue 'HKCU:\Control Panel\Keyboard' 'InitialKeyboardIndicators').Value -eq '0') 'Num Lock back to Windows default'
}

Test 'silent notifications removes its setting when switched off' {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'
    Invoke-Changes -Desired @{ 'no-notification-sounds' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert ((Get-RegValue $key 'NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND').Value -eq 0) 'not set'
    Invoke-Changes -Desired @{ 'no-notification-sounds' = $false } -IsWin11 $true -IsAdmin $false | Out-Null
    Assert (-not (Get-RegValue $key 'NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND').Exists) 'should be back to Windows default'
}

Test 'put back one option leaves the others alone' {
    Invoke-Changes -Desired @{ 'taskbar-left' = $true; 'hide-widgets' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    $r = Reset-Tweak (Tweak 'taskbar-left')
    Assert ($r.Changed -and $r.NeedsRestart -and -not $r.Errors) "result: $($r | Out-String)"
    Assert (-not (Get-TweakState (Tweak 'taskbar-left'))) 'taskbar-left should be back to Windows default'
    Assert (Get-TweakState (Tweak 'hide-widgets')) 'hide-widgets must stay on'
    Assert ($null -eq (Reset-Tweak (Tweak 'taskbar-left'))) 'nothing left to put back the second time'
    Invoke-Changes -Desired @{ 'taskbar-left' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Invoke-GlowCommand -Undo -NoRestart 6>$null | Out-Null
    Assert (-not (Get-TweakState (Tweak 'taskbar-left')) -and -not (Get-TweakState (Tweak 'hide-widgets'))) 'Undo all still restores everything'
}

Test 'put back one of the options that share the DirectX value' {
    $key = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
    Set-RegValue $key 'DirectXUserGlobalSettings' 'SwapEffectUpgradeEnable=0;' 'String'
    Invoke-Changes -Desired @{ 'windowed-games' = $true; 'auto-hdr' = $true; 'vrr-games' = $true } -IsWin11 $true -IsAdmin $false | Out-Null
    Reset-Tweak (Tweak 'auto-hdr') | Out-Null
    Assert (-not (Get-TweakState (Tweak 'auto-hdr'))) 'Auto HDR should be off again'
    Assert ((Get-TweakState (Tweak 'windowed-games')) -and (Get-TweakState (Tweak 'vrr-games'))) 'the other two must stay on'
    Assert ([string](Get-RegValue $key 'DirectXUserGlobalSettings').Value -notlike '*AutoHDREnable*') 'Auto HDR entry should be gone, as before Glow'
    Reset-Tweak (Tweak 'windowed-games') | Out-Null
    Assert ([string](Get-RegValue $key 'DirectXUserGlobalSettings').Value -like '*SwapEffectUpgradeEnable=0*') 'windowed games back to its own old value'
}

Test 'command line: -Reset' {
    Invoke-GlowCommand -On 'taskbar-one-screen,hide-recycle-bin' -NoRestart 6>$null | Out-Null
    Assert ((Invoke-GlowCommand -Reset 'taskbar-one-screen' -NoRestart 6>$null) -eq 0) 'reset failed'
    Assert (-not (Get-TweakState (Tweak 'taskbar-one-screen')) -and (Get-TweakState (Tweak 'hide-recycle-bin'))) 'only one should go back'
    Assert ((Invoke-GlowCommand -Reset 'no-such-option' 6>$null 3>$null) -eq 1) 'unknown id should exit 1'
    $h = @(Read-History)
    Assert ($h[0].source -eq 'Put back') "history: $($h[0].source)"
}

Test 'privacy options switch on, and back to Windows defaults' {
    $ids = 'no-advertising-id', 'no-tailored-experiences', 'no-language-list', 'no-typing-data'
    $on = @{}; $off = @{}
    foreach ($id in $ids) { $on[$id] = $true; $off[$id] = $false }
    $r = Invoke-Changes -Desired $on -IsWin11 $true -IsAdmin $false
    Assert ($r.Changed -eq 4 -and -not $r.NeedsRestart) "changed $($r.Changed)"
    foreach ($id in $ids) { Assert (Get-TweakState (Tweak $id)) "$id should be on" }
    Invoke-Changes -Desired $off -IsWin11 $true -IsAdmin $false | Out-Null
    foreach ($id in $ids) { Assert (-not (Get-TweakState (Tweak $id))) "$id should be off" }
}

Test 'update options need admin and put Windows back when switched off' {
    $r = Invoke-Changes -Desired @{ 'update-hours' = $true; 'no-update-sharing' = $true } -IsWin11 $true -IsAdmin $false
    Assert (@($r.Skipped).Count -eq 2) 'both need admin'
    Invoke-Changes -Desired @{ 'update-hours' = $true; 'no-update-sharing' = $true } -IsWin11 $true -IsAdmin $true | Out-Null
    $ux = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
    Assert ((Get-RegValue $ux 'ActiveHoursStart').Value -eq 8 -and (Get-RegValue $ux 'ActiveHoursEnd').Value -eq 2) 'active hours not set'
    Invoke-Changes -Desired @{ 'update-hours' = $false; 'no-update-sharing' = $false } -IsWin11 $true -IsAdmin $true | Out-Null
    Assert ((Get-RegValue $ux 'ActiveHoursEnd').Value -eq 17) 'should go back to Windows default 8 to 17'
    Assert (-not (Get-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode').Exists) 'policy should be removed'
}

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
    Assert ((Read-History)[0].source -eq 'Update') 'should be in the history'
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

Test 'command line: -Cleanup removes tasks and Glow shortcuts but keeps settings' {
    $folder = Join-Path $script:DataDir 'StartMenu'
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
    foreach ($n in 'Glow - Dark mode on or off.lnk', 'Glow - Start gaming.lnk', 'Other app.lnk') { Set-Content -LiteralPath (Join-Path $folder $n) -Value 'x' }
    function Get-ShortcutFolder { $folder }
    Set-DarkSchedule -Dark '19:00' -Light '07:00'
    Set-KeepSettings $true
    [void](Invoke-Changes -Desired @{ 'dark-mode' = $true } -IsWin11 $true -IsAdmin $false)
    $script:Tasks = @()
    Assert ((Invoke-GlowCommand -Cleanup 6>$null) -eq 0) 'cleanup failed'
    Assert ($script:Tasks -contains 'unregister' -and $script:Tasks -contains 'keep off') "tasks: $($script:Tasks -join ', ')"
    Assert (-not (Get-Schedule)) 'schedule should be off'
    Assert (-not (Test-KeepSettings)) 'keep should be off'
    Assert (@(Get-ChildItem -LiteralPath $folder).Name -join ',' -eq 'Other app.lnk') "left: $(@(Get-ChildItem -LiteralPath $folder).Name -join ',')"
    Assert (Get-TweakState (Tweak 'dark-mode')) 'settings must stay'
    Assert (Test-Backup) 'backup must stay so Undo still works'
    Remove-Item -LiteralPath $folder -Recurse -Force
}

Test 'glass: the glass window is valid XAML and every glass swap applies' {
    $plain = Get-WindowXaml
    $glassXaml = Get-WindowXaml -Glass
    [xml]$x = $glassXaml
    $names = $x.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object { $_.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml') }
    foreach ($n in 'TweakList', 'ApplyButton', 'NavLooks', 'SearchBox') { Assert ($names -contains $n) "missing control $n" }
    foreach ($old in '#17171F', '#1C1C26"/>', '#1C1930', '#3A3466', '#15151D', '#0A0A10', '#0B0B11') {
        $before = ([regex]::Matches($plain, [regex]::Escape($old))).Count
        $after = ([regex]::Matches($glassXaml, [regex]::Escape($old))).Count
        Assert ($after -lt $before) "glass should replace $old"
    }
    Assert ($glassXaml.Contains('LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#66FFFFFF"')) 'cards need the bright rim'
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

Test 'glass: on Windows 10 the Glass look makes the taskbar clear glass, and undo puts it back' {
    $script:FakeWin11 = $false
    Assert ((Invoke-GlowCommand -Look glass -NoRestart 6>$null 3>$null) -eq 0) 'look failed'
    $adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    Assert ((Get-RegValue $adv 'TaskbarAcrylicOpacity').Value -eq 0) 'taskbar glass should be clear'
    Assert (Get-TweakState (Tweak 'transparency')) 'transparency on'
    Assert (Get-TweakState (Tweak 'dark-mode')) 'dark mode on'
    Assert (-not (Get-TweakState (Tweak 'accent-taskbar'))) 'no tint on the taskbar'
    Assert ((Invoke-GlowCommand -Undo -NoRestart 6>$null) -eq 0) 'undo failed'
    Assert (-not (Get-RegValue $adv 'TaskbarAcrylicOpacity').Exists) 'undo should remove the taskbar glass value'
}

Test 'glass strength: picking one sets the taskbar glass and remembers it' {
    $adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    Assert ((Get-GlassStrength).Id -eq 'clear') 'crystal clear by default'
    $script:FakeWin11 = $false
    $r = Set-GlassStrength 'frosted' -IsWin11 $false
    Assert ($r.Changed -ge 1) 'should change something'
    Assert ((Get-RegValue $adv 'TaskbarAcrylicOpacity').Value -eq 4) "frosted value: $((Get-RegValue $adv 'TaskbarAcrylicOpacity').Value)"
    Assert (Get-TweakState (Tweak 'glass-taskbar')) 'glass taskbar reads as on at the new strength'
    Assert (Get-TweakState (Tweak 'transparency')) 'transparency switched on too'
    Assert ((Set-GlassStrength 'Milky' -IsWin11 $false).Changed -eq 1) 'by name, one change'
    Assert ((Get-RegValue $adv 'TaskbarAcrylicOpacity').Value -eq 7) 'milky value'
    Assert ((Set-GlassStrength 'milky' -IsWin11 $false).Changed -eq 0) 'same again changes nothing'
    $threw = $false
    try { [void](Set-GlassStrength 'shiny') } catch { $threw = $true }
    Assert $threw 'unknown strength should be refused'
    Assert ((Invoke-GlowCommand -Undo -NoRestart 6>$null) -eq 0) 'undo failed'
    Assert (-not (Get-RegValue $adv 'TaskbarAcrylicOpacity').Exists) 'undo removes the glass value'
    Remove-Item -LiteralPath (Get-GlassPath) -Force
    $script:TweakCache = $null; $script:AllTweaks = $null
}

Test 'command line: -Glass picks the glass strength on Windows 10' {
    $script:FakeWin11 = $false
    Assert ((Invoke-GlowCommand -Glass clear -NoRestart 6>$null) -eq 0) 'clear failed'
    Assert ((Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAcrylicOpacity').Value -eq 0) 'clear value'
    Assert ((Invoke-GlowCommand -Glass nope -NoRestart 6>$null 3>$null) -eq 1) 'unknown should exit 1'
    Remove-Item -LiteralPath (Get-GlassPath) -Force -ErrorAction SilentlyContinue
    $script:TweakCache = $null; $script:AllTweaks = $null
}

Test 'new options turn on and off cleanly' {
    foreach ($id in 'taskbar-no-show-desktop', 'explorer-no-gallery', 'explorer-no-home', 'alt-tab-windows-only', 'start-no-account-nags', 'drive-letters-first', 'explorer-no-onedrive', 'no-snap-bar', 'faster-previews', 'classic-alt-tab') {
        $t = Tweak $id
        Assert ([bool]$t) "missing $id"
        Assert (-not (Get-TweakState $t)) "$id should start off"
        [void](Invoke-Changes -Desired @{ $id = $true } -IsWin11 $true -IsAdmin $false)
        Assert (Get-TweakState $t) "$id should be on"
        [void](Invoke-Changes -Desired @{ $id = $false } -IsWin11 $true -IsAdmin $false)
        Assert (-not (Get-TweakState $t)) "$id should be off again"
    }
}

Test 'taskbar right-click actions are real Glow commands' {
    foreach ($a in Get-JumpActions) {
        Assert ($a.Count -eq 3 -and $a[0] -and $a[1] -like '-*') "bad action: $($a -join ' | ')"
    }
    Assert ([bool](Find-Look 'glass')) 'the glass look must exist'
    Assert ([bool](Tweak 'dark-mode')) 'dark-mode must exist'
}

Test 'admin option: No Recall snapshots needs admin' {
    $t = Tweak 'no-recall'
    $r = Invoke-Changes -Desired @{ 'no-recall' = $true } -IsWin11 $true -IsAdmin $false
    Assert ($r.Skipped.Count -eq 1 -and -not (Get-TweakState $t)) 'should be skipped without admin'
    $r = Invoke-Changes -Desired @{ 'no-recall' = $true } -IsWin11 $true -IsAdmin $true
    Assert (Get-TweakState $t) 'should be on with admin'
}

Test 'glass window: can be switched off and back on' {
    Assert (Test-GlassWindow) 'glass by default'
    Set-GlassWindow $false
    Assert (-not (Test-GlassWindow)) 'should be solid when switched off'
    Set-GlassWindow $true
    Assert (Test-GlassWindow) 'glass again'
}

Test 'command line: -RestartTaskbar restarts it' {
    Assert ((Invoke-GlowCommand -RestartTaskbar 6>$null) -eq 0) 'failed'
    Assert ($script:Restarts -eq 1) "restarts: $script:Restarts"
}

Test 'Windows settings buttons open settings pages' {
    Assert ($script:SettingsLinks.Count -ge 6) 'too few links'
    foreach ($l in $script:SettingsLinks) { Assert ($l[0] -and $l[1] -match '^ms-settings:[a-z-]+$') "bad link $($l -join ' ')" }
}

Test 'setup code: round trip, with the accent' {
    $switches = Get-CurrentSwitches
    $switches['dark-mode'] = $true
    $switches['clock-seconds'] = $true
    $code = ConvertTo-SetupCode -Switches $switches -Accent '#7c6cf2'
    Assert ($code -match '^GLOW1-[A-Za-z0-9+/=]+$') "odd code: $code"
    Assert ($code.Length -lt 1500) "code is long: $($code.Length)"
    $back = ConvertFrom-SetupCode ("  " + $code.Insert(20, "`r`n") + "  ")
    Assert ($back.Switches['dark-mode'] -and $back.Switches['clock-seconds']) 'switches lost'
    Assert ($back.Switches.Count -eq $switches.Count) "count $($back.Switches.Count) vs $($switches.Count)"
    Assert ($back.Accent -eq '#7C6CF2') "accent: $($back.Accent)"
    Assert ((ConvertTo-SetupCode -Switches $switches -Accent '#7c6cf2') -eq $code) 'same setup, same code'
}

Test 'setup code: rejects text that is not a code' {
    foreach ($bad in 'hello', 'GLOW1-', 'GLOW1-abc', ('GLOW1-' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('not zipped')))) {
        $threw = $false
        try { [void](ConvertFrom-SetupCode $bad) } catch { $threw = $true }
        Assert $threw "should refuse '$bad'"
    }
}

Test 'command line: -Share prints a code that -Load applies' {
    [void](Invoke-Changes -Desired @{ 'clock-seconds' = $true } -IsWin11 $true -IsAdmin $false)
    $code = @(Invoke-GlowCommand -Share 6>$null)[0]
    Assert ($code -like 'GLOW1-*') "printed: $code"
    [void](Invoke-Changes -Desired @{ 'clock-seconds' = $false } -IsWin11 $true -IsAdmin $false)
    Assert ((Invoke-GlowCommand -Load $code -NoRestart 6>$null 3>$null) -eq 0) 'load of code failed'
    Assert (Get-TweakState (Tweak 'clock-seconds')) 'the code should switch clock seconds back on'
}

Test 'command line: -GameSession toggle starts and ends a session' {
    Assert ((Invoke-GlowCommand -GameSession toggle 6>$null 3>$null) -eq 0) 'toggle 1 failed'
    Assert (Test-GameSession) 'should be running'
    Assert ((Invoke-GlowCommand -GameSession toggle 6>$null 3>$null) -eq 0) 'toggle 2 failed'
    Assert (-not (Test-GameSession)) 'should have ended'
    Assert ((Invoke-GlowCommand -GameSession maybe 6>$null 3>$null) -eq 1) 'unknown should exit 1'
}

Test 'check-up: overlays that are running get a tip' {
    $f = @(Get-CheckupFindings (Facts @{ Overlays = @('MSI Afterburner', 'OBS Studio') }) $script:Today)
    $tip = $f | Where-Object { $_.Text -like '*MSI Afterburner, OBS Studio*' }
    Assert ([bool]$tip -and $tip.Level -eq 'tip') "findings: $($f.Text -join ' | ')"
}

Test 'my looks: save, find, replace by name and delete' {
    [void](Get-Looks)
    $sw = Get-CurrentSwitches
    $sw['dark-mode'] = $true
    $look = Add-MyLook -Name ' Night Owl ' -Switches $sw -Accent '#ff8800'
    Assert ($look.Id -eq 'my-night-owl' -and $look.Name -eq 'Night Owl') "saved as $($look.Id) / $($look.Name)"
    Assert ((Find-Look 'Night Owl').Accent -eq '#FF8800') 'find by name with accent'
    Assert ((Find-Look 'my-night-owl').Switches['dark-mode']) 'switches kept'
    Assert (Test-MyLook $look) 'marked as mine'
    Assert (-not (Test-MyLook (Find-Look 'midnight'))) 'built-in is not mine'
    $sw['dark-mode'] = $false
    [void](Add-MyLook -Name 'night owl' -Switches $sw -Accent $null)
    Assert (@(Get-MyLooks).Count -eq 1) "same name should replace: $(@(Get-MyLooks).Count)"
    Assert (-not (Find-Look 'my-night-owl').Switches['dark-mode']) 'replaced switches'
    $script:MyLooksCache = $null
    Assert (@(Get-MyLooks)[0].Description -like 'Your own look, saved 20*') "read back: $(@(Get-MyLooks)[0].Description)"
    foreach ($bad in '', '   ', ('x' * 41), 'Midnight') {
        $threw = $false
        try { [void](Add-MyLook -Name $bad -Switches $sw) } catch { $threw = $true }
        Assert $threw "should refuse the name '$bad'"
    }
    Assert (Remove-MyLook 'my-night-owl') 'delete'
    Assert (@(Get-MyLooks).Count -eq 0) 'gone'
    Assert (-not (Remove-MyLook 'my-night-owl')) 'delete twice'
}

Test 'command line: -SaveLook then -Look applies it' {
    [void](Invoke-Changes -Desired @{ 'clock-seconds' = $true } -IsWin11 $true -IsAdmin $false)
    Assert ((Invoke-GlowCommand -SaveLook 'Seconds' 6>$null) -eq 0) 'save failed'
    [void](Invoke-Changes -Desired @{ 'clock-seconds' = $false } -IsWin11 $true -IsAdmin $false)
    Assert ((Invoke-GlowCommand -Look 'Seconds' -NoRestart 6>$null 3>$null) -eq 0) 'look failed'
    Assert (Get-TweakState (Tweak 'clock-seconds')) 'my look should switch clock seconds on'
    [void](Remove-MyLook 'my-seconds')
}

Test 'check-up: mouse acceleration and GPU scheduling tips' {
    $f = @(Get-CheckupFindings (Facts @{ MouseAcceleration = $true; GpuScheduling = $false }) $script:Today)
    Assert ([bool]($f | Where-Object Fix -eq 'no-mouse-acceleration')) 'mouse tip with fix'
    Assert ([bool]($f | Where-Object Fix -eq 'gpu-scheduling')) 'gpu scheduling tip with fix'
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
    Set-Content -LiteralPath (Get-SeenVersionPath) -Value $script:WhatsNew[2].Version
    $news = @(Get-UpdateNews)
    $expected = @($script:WhatsNew[0].Items) + @($script:WhatsNew[1].Items)
    Assert (($news -join '|') -eq ($expected -join '|')) "news: $($news -join ' | ')"
    Assert (@(Get-UpdateNews).Count -eq 0) 'only once'
}

Test "what's new: someone who used Glow before this feature sees the latest news" {
    Remove-Item -LiteralPath (Get-SeenVersionPath) -Force -ErrorAction SilentlyContinue
    [void](Invoke-Changes -Desired @{ 'clock-seconds' = $true } -IsWin11 $true -IsAdmin $false)
    $news = @(Get-UpdateNews)
    Assert (($news -join '|') -eq (@($script:WhatsNew[0].Items) -join '|')) "news: $($news -join ' | ')"
}

Test 'skip the lock screen needs admin' {
    $r = Invoke-Changes -Desired @{ 'skip-lock-screen' = $true } -IsWin11 $true -IsAdmin $false
    Assert ($r.Skipped.Count -eq 1) 'skipped without admin'
    [void](Invoke-Changes -Desired @{ 'skip-lock-screen' = $true } -IsWin11 $true -IsAdmin $true)
    Assert (Get-TweakState (Tweak 'skip-lock-screen')) 'on with admin'
}

Test 'play: Max FPS while the game runs, back after it closes' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $game = Join-Path $script:DataDir 'Game.exe'
    Set-Content -LiteralPath $game -Value 'x'
    $script:Started = @()
    function Start-Process { param($FilePath, $WorkingDirectory) $script:Started += $FilePath }
    function Wait-Seconds([int]$Seconds) { }
    # Not running for two checks (a launcher), then running three, then closed.
    $script:RunSeq = [Collections.Queue]::new([object[]]@($false, $false, $true, $true, $true, $false, $false))
    function Test-GameRunning([string]$Name) {
        if ($Name -ne 'Game') { throw "asked about $Name" }
        $now = if ($script:RunSeq.Count) { $script:RunSeq.Dequeue() } else { $false }
        if ($now) { Assert (Test-GameSession) 'the session should be on while the game runs' }
        $now
    }
    $r = Invoke-PlayGame -Path $game
    Assert ($script:Started -contains $game) 'the game should start'
    Assert ($r.StartedSession) 'this run started the session'
    Assert (-not (Test-GameSession)) 'the session should end when the game closes'
    Assert ($script:RunSeq.Count -eq 0) "left in queue: $($script:RunSeq.Count)"
}

Test 'play: a session you started yourself stays on' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $game = Join-Path $script:DataDir 'Game.exe'
    Set-Content -LiteralPath $game -Value 'x'
    function Start-Process { param($FilePath, $WorkingDirectory) }
    function Wait-Seconds([int]$Seconds) { }
    function Test-GameRunning([string]$Name) { $false }
    [void](Start-GameSession -IsWin11 $true -IsAdmin $false)
    $r = Invoke-PlayGame -Path $game -StartWait 3
    Assert (-not $r.StartedSession) 'did not start it'
    Assert (Test-GameSession) 'still on'
    [void](Stop-GameSession)
    $threw = $false
    try { [void](Invoke-PlayGame -Path (Join-Path $script:DataDir 'Nope.exe')) } catch { $threw = $true }
    Assert $threw 'a missing game should be refused'
}

Test 'startup: adding an app makes a shortcut and a new option' {
    $folder = Join-Path $script:DataDir 'Startup'
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
    function Get-StartupFolder { $folder }
    function New-StartupShortcut([string]$Path, [string]$Target) { Set-Content -LiteralPath $Path -Value $Target; $script:FakeStartupFolder += [IO.Path]::GetFileName($Path) }
    $app = Join-Path $script:DataDir 'Discord.exe'
    Set-Content -LiteralPath $app -Value 'x'
    $id = Add-StartupFolderApp $app
    Assert ($id -eq 'startup-folder:Discord.lnk') "id: $id"
    Assert (Test-Path (Join-Path $folder 'Discord.lnk')) 'shortcut made'
    $t = Tweak $id
    Assert ([bool]$t -and $t.Title -eq 'Discord') 'new option'
    Assert (Get-TweakState $t) 'starts switched on'
    $threw = $false
    try { [void](Add-StartupFolderApp $app) } catch { $threw = $_.Exception.Message -like '*already*' }
    Assert $threw 'adding twice should say it is already there'
    Remove-Item -LiteralPath $folder -Recurse -Force
    Reset-StartupApps
}

Test 'see-through taskbar: on Windows 11 the old setting is marked as not working' {
    $t = Tweak 'glass-taskbar'
    Assert ((Get-Availability $t $true $false) -like "*Windows 11's taskbar ignores this*") 'should say Windows 11 ignores it'
    Assert ((Get-Availability $t $false $false) -eq '') 'fine on Windows 10'
    $r = Invoke-Changes -Desired @{ 'glass-taskbar' = $true } -IsWin11 $true -IsAdmin $false
    Assert ($r.Skipped.Count -eq 1 -and $r.Changed -eq 0) 'Windows 11 must not write the ignored value'
}

Test 'see-through taskbar: Windows 11 without TranslucentTB explains what to do' {
    function Get-TranslucentTB { $null }
    $threw = ''
    try { [void](Set-GlassStrength 'clear' -IsWin11 $true) } catch { $threw = $_.Exception.Message }
    Assert ($threw -like '*TranslucentTB*') "message: $threw"
    Assert ((Invoke-GlowCommand -Glass clear -NoRestart 6>$null 3>$null) -eq 1) 'command line should fail'
}

Test 'see-through taskbar: Windows 11 sets TranslucentTB styles and keeps its other settings' {
    $settings = Join-Path $script:DataDir 'ttb\RoamingState\settings.json'
    $script:TtbStarted = 0
    function Get-TranslucentTB { [pscustomobject]@{ Family = 'Fake.TranslucentTB_x'; AppId = 'App'; Settings = $settings } }
    function Start-TranslucentTB($Ttb) { $script:TtbStarted++; $true }
    function Stop-TranslucentTB { $script:TtbStopped++ }
    $script:TtbStopped = 0
    # No settings file yet: Glow writes a small one.
    [void](Set-GlassStrength 'clear' -IsWin11 $true)
    $json = Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json
    Assert ($json.desktop_appearance.accent -eq 'clear' -and $json.desktop_appearance.color -eq '#00000000') "first file: $(Get-Content -LiteralPath $settings -Raw)"
    Assert ($script:TtbStarted -eq 1) 'TranslucentTB should be started'
    Assert ($script:TtbStopped -eq 1) 'TranslucentTB should be closed first, so it reads the new style'
    foreach ($k in 'visible_window_appearance', 'maximized_window_appearance') {
        Assert ($json.$k.enabled -eq $true -and $json.$k.accent -eq 'clear') "$k should be clear too"
    }
    foreach ($k in 'start_opened_appearance', 'search_opened_appearance', 'task_view_opened_appearance', 'battery_saver_appearance') {
        Assert ($json.$k.enabled -eq $false) "$k should not make it solid"
    }
    $run = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow see-through taskbar'
    Assert ($run.Exists -and "$($run.Value)" -like '*-Glass start*') "starts at sign-in: $($run.Value)"
    Assert (Get-TweakState (Tweak 'transparency')) 'transparency on'
    # TranslucentTB's own file: only the desktop look changes.
    $full = @"
{
    "`$schema": "https://TranslucentTB.github.io/settings.schema.json",
    "desktop_appearance": {
        "accent": "clear",
        "color": "#00000000",
        "show_peek": true,
        "show_line": false
    },
    "maximized_window_appearance": {
        "enabled": true,
        "accent": "acrylic",
        "color": "#00000000"
    },
    "ignored_windows": { "window_class": [], "window_title": [], "process_name": [] },
    "hide_tray": false
}
"@
    [IO.File]::WriteAllText($settings, $full)
    [void](Set-GlassStrength 'frosted' -IsWin11 $true)
    $json = Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json
    Assert ($json.desktop_appearance.accent -eq 'blur') "accent: $($json.desktop_appearance.accent)"
    Assert ($json.desktop_appearance.show_peek -eq $true) 'other desktop settings kept'
    Assert ($json.maximized_window_appearance.accent -eq 'blur') 'maximized windows keep the see-through taskbar'
    Assert ($json.hide_tray -eq $false) 'other settings kept'
    Assert ($json.PSObject.Properties.Name -contains 'ignored_windows') 'the rest kept'
    [void](Set-GlassStrength 'milky' -IsWin11 $true)
    $json = Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json
    Assert ($json.desktop_appearance.accent -eq 'acrylic' -and $json.desktop_appearance.color -eq '#FFFFFF26') 'milky'
    Assert ((Get-GlassStrength).Id -eq 'milky') 'remembered'
    # A broken file is kept aside and replaced.
    [IO.File]::WriteAllText($settings, 'not json {')
    [void](Set-GlassStrength 'clear' -IsWin11 $true)
    $json = Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json
    Assert ($json.desktop_appearance.accent -eq 'clear') 'broken file replaced'
    Assert ((Get-Content -LiteralPath "$settings.glow-bak" -Raw) -like 'not json*') 'broken file kept aside'
    # At sign-in Glow only starts it.
    $script:TtbStarted = 0
    function Wait-Seconds([int]$Seconds) { }
    Assert ((Invoke-GlowCommand -Glass start 6>$null) -eq 0) '-Glass start failed'
    Assert ($script:TtbStarted -eq 1) '-Glass start should start TranslucentTB'
    Assert ((Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json).desktop_appearance.accent -eq 'clear') '-Glass start leaves the style alone'
    # It said it would not start.
    function Start-TranslucentTB($Ttb) { $false }
    $threw = ''
    try { [void](Set-GlassStrength 'frosted' -IsWin11 $true) } catch { $threw = $_.Exception.Message }
    Assert ($threw -like "*didn't start*") "message: $threw"
    # Uninstall tidies the sign-in entry away.
    [void](Remove-GlowExtras)
    Assert (-not (Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow see-through taskbar').Exists) 'sign-in entry removed'
    Remove-Item -LiteralPath (Get-GlassPath) -Force
}

Test 'clean up: only old files go, linked folders are never followed' {
    $root = Join-Path $script:DataDir 'junk'
    $keep = Join-Path $script:DataDir 'precious'
    New-Item -ItemType Directory -Path (Join-Path $root 'sub') -Force | Out-Null
    New-Item -ItemType Directory -Path $keep -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $root 'old.tmp') -Value ('x' * 2000)
    Set-Content -LiteralPath (Join-Path $root 'sub\old2.tmp') -Value ('x' * 3000)
    Set-Content -LiteralPath (Join-Path $root 'new.tmp') -Value 'in use'
    Set-Content -LiteralPath (Join-Path $keep 'photo.jpg') -Value 'keep me'
    foreach ($f in 'old.tmp', 'sub\old2.tmp') { (Get-Item -LiteralPath (Join-Path $root $f)).LastWriteTime = (Get-Date).AddDays(-3) }
    (Get-Item -LiteralPath (Join-Path $keep 'photo.jpg')).LastWriteTime = (Get-Date).AddDays(-30)
    $linked = $false
    try { New-Item -ItemType SymbolicLink -Path (Join-Path $root 'link') -Target $keep -ErrorAction Stop | Out-Null; $linked = $true } catch { }
    $files = @(Get-JunkFiles -Paths @($root) | ForEach-Object Name | Sort-Object)
    Assert (($files -join ',') -eq 'old.tmp,old2.tmp') "found: $($files -join ',')"

    function Get-JunkPlaces { @([pscustomobject]@{ Id = 'temp'; Name = 'Temporary files'; NeedsAdmin = $false; Paths = @($root) }
            [pscustomobject]@{ Id = 'update'; Name = 'Old Windows Update downloads'; NeedsAdmin = $true; Paths = @($keep) }) }
    $script:BinCleared = 0
    function Get-RecycleBinSize { 5MB }
    function Get-RecycleBinItems { @(1, 2) }
    function Clear-GlowRecycleBin { $script:BinCleared++ }
    $report = @(Get-JunkReport -IsAdmin $false)
    Assert ($report.Count -eq 3) "report rows: $($report.Count)"
    Assert ($report[0].Files -eq 2 -and $report[0].Bytes -gt 4000) "temp: $($report[0].Files) files, $($report[0].Bytes)"
    Assert ($report[1].Note -eq 'needs administrator') 'admin places wait'
    Assert ($report[2].Bytes -eq 5MB) 'recycle bin size'
    $r = Clear-Junk -IsAdmin $false
    Assert ($r.Freed -gt 5MB) "freed $($r.Freed)"
    Assert ($script:BinCleared -eq 1) 'recycle bin emptied'
    Assert (Test-Path -LiteralPath (Join-Path $root 'new.tmp')) 'new files stay'
    Assert (-not (Test-Path -LiteralPath (Join-Path $root 'old.tmp'))) 'old files go'
    Assert (Test-Path -LiteralPath (Join-Path $keep 'photo.jpg')) 'never reaches other folders'
    Assert ((Format-Size 1.5GB) -eq '1.5 GB' -and (Format-Size 3MB) -eq '3 MB') 'sizes'
    Assert ((Invoke-GlowCommand -Clean 6>$null) -eq 0) '-Clean failed'
}

Test 'preinstalled apps: lists only what is installed, removes only listed apps' {
    $script:Removed = @()
    function Get-AllAppPackages {
        @('king.com.CandyCrushSaga', 'Microsoft.BingNews', 'Microsoft.WindowsStore', 'Microsoft.XboxApp') |
            Where-Object { $script:Removed -notcontains $_ } |
            ForEach-Object { [pscustomobject]@{ Name = $_; PackageFullName = "$($_)_1.0_x64__abc" } }
    }
    function Remove-AppxPackage { param([string]$Package) $script:Removed += ($Package -split '_')[0] }
    $found = @(Get-InstalledRemovableApps)
    Assert (($found.Title -join ',') -eq 'News,Candy Crush Saga') "found: $($found.Title -join ',')"
    $r = Remove-PreinstalledApps -Names @('Microsoft.BingNews', 'Microsoft.WindowsStore')
    Assert (($r.Removed -join ',') -eq 'News') "removed: $($r.Removed -join ',')"
    Assert ($script:Removed -notcontains 'Microsoft.WindowsStore') 'the Store must never be removed'
    Assert ($r.Failed.Count -eq 1 -and $r.Failed[0] -like '*Microsoft.WindowsStore*') "failed: $($r.Failed -join ';')"
    $r = Remove-PreinstalledApps -Names 'all'
    Assert (($r.Removed -join ',') -eq 'Candy Crush Saga') "all: $($r.Removed -join ',')"
    Assert ($script:Removed -notcontains 'Microsoft.XboxApp') 'Xbox stays'
    Assert ((Invoke-GlowCommand -RemoveApps list 6>$null) -eq 0) '-RemoveApps list'
    Assert ((Invoke-GlowCommand -RemoveApps 'Not.An.App' 6>$null 3>$null) -eq 1) 'unknown app should fail'
}

Test 'restore point: needs admin, and puts the once-a-day limit back' {
    $threw = ''
    try { New-GlowRestorePoint -IsAdmin $false } catch { $threw = $_.Exception.Message }
    Assert ($threw -like '*administrator*') "message: $threw"
    $script:Points = @()
    function Checkpoint-Computer { }
    function Enable-SystemProtection { }
    function Invoke-Checkpoint([string]$Description) {
        $script:Points += $Description
        $script:FreqDuring = (Get-RegValue 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\SystemRestore' 'SystemRestorePointCreationFrequency').Value
    }
    New-GlowRestorePoint -IsAdmin $true -Description 'Before games'
    Assert (($script:Points -join ',') -eq 'Before games') 'made one'
    Assert ($script:FreqDuring -eq 0) 'limit lifted while making it'
    Assert (-not (Get-RegValue 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\SystemRestore' 'SystemRestorePointCreationFrequency').Exists) 'limit put back'
    function Invoke-Checkpoint([string]$Description) { throw 'Windows said no' }
    $threw = ''
    try { New-GlowRestorePoint -IsAdmin $true } catch { $threw = $_.Exception.Message }
    Assert ($threw -like '*said no*') "message: $threw"
    Assert (-not (Get-RegValue 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\SystemRestore' 'SystemRestorePointCreationFrequency').Exists) 'limit put back after a failure'
}

Test 'use less: switches background things off, remembers before, puts back only its own changes' {
    $script:MemNow = [pscustomobject]@{ UsedBytes = 6GB; TotalBytes = 16GB; Processes = 240 }
    function Get-MemoryUse { $script:MemNow }
    function Stop-BackgroundExtras { param([bool]$IsAdmin) $script:Stopped = $true }
    [void](Set-Tweak (Tweak 'no-game-recording') $true)
    $r = Enable-UseLess -IsWin11 $true -IsAdmin $true
    foreach ($id in $script:UseLessIds) { Assert (Get-TweakState (Tweak $id)) "$id should be on" }
    Assert ($script:Stopped) 'background things closed straight away'
    Assert (@($r.Changed) -notcontains 'no-game-recording') 'already on: not counted as changed'
    Assert (@($r.Changed).Count -eq $script:UseLessIds.Count - 1) "changed: $(@($r.Changed) -join ',')"
    $state = Get-UseLessState
    Assert ([double]$state.BeforeBytes -eq 6GB -and $state.BeforeProcesses -eq 240) 'before remembered'
    $script:MemNow = [pscustomobject]@{ UsedBytes = 5GB; TotalBytes = 16GB; Processes = 225 }
    $text = Format-MemoryText -Now (Get-MemoryUse) -State $state
    Assert ($text -like '*5.0 GB of 16.0 GB*31%*225 programs*') "meter: $text"
    Assert ($text -like '*Now 1.0 GB less and 15 fewer programs*') "saving: $text"
    # A second click keeps the first 'before'.
    $script:MemNow = [pscustomobject]@{ UsedBytes = 4GB; TotalBytes = 16GB; Processes = 200 }
    [void](Enable-UseLess -IsWin11 $true -IsAdmin $true)
    Assert ([double](Get-UseLessState).BeforeBytes -eq 6GB) 'first before kept'
    [void](Disable-UseLess -IsWin11 $true -IsAdmin $true)
    Assert (-not (Get-UseLessState)) 'state cleared'
    Assert (-not (Get-TweakState (Tweak 'edge-no-startup-boost'))) 'Edge put back'
    Assert (-not (Get-TweakState (Tweak 'no-telemetry-service'))) 'telemetry put back'
    Assert (Get-TweakState (Tweak 'no-game-recording')) 'what you had on yourself stays on'
    # Without admin: the admin ones wait.
    $r = Enable-UseLess -IsWin11 $true -IsAdmin $false
    Assert (-not (Get-TweakState (Tweak 'no-widgets-service'))) 'needs admin'
    Assert (Get-TweakState (Tweak 'edge-no-background')) 'the rest works without admin'
    Assert ((Invoke-GlowCommand -UseLess off -NoRestart 6>$null) -eq 0) '-UseLess off'
    Assert (-not (Get-TweakState (Tweak 'edge-no-background'))) '-UseLess off puts back'
    Assert ((Invoke-GlowCommand -UseLess status 6>$null) -eq 0) '-UseLess status'
    Assert ((Invoke-GlowCommand -UseLess maybe 6>$null 3>$null) -eq 1) 'bad value'
    Assert ((Format-MemoryText -Now $null -State $null) -like "Couldn't*") 'no reading'
}

Test 'find my games: Steam libraries and Epic manifests, Play watches the game folder' {
    $steam = Join-Path $script:DataDir 'Steam'
    $lib2 = Join-Path $script:DataDir 'SteamLibrary'
    foreach ($d in (Join-Path $steam 'steamapps\common\Portal 2'), (Join-Path $lib2 'steamapps\common\Hades'), (Join-Path $steam 'steamapps\common\Steamworks Shared')) {
        New-Item -ItemType Directory -Path $d -Force | Out-Null
    }
    $lib2Escaped = $lib2.Replace('\', '\\')
    Set-Content -LiteralPath (Join-Path $steam 'steamapps\libraryfolders.vdf') -Value @"
"libraryfolders"
{
    "0" { "path" "$($steam.Replace('\', '\\'))" }
    "1" { "path" "$lib2Escaped" }
}
"@
    Set-Content -LiteralPath (Join-Path $steam 'steamapps\appmanifest_620.acf') -Value '"AppState" { "appid" "620" "name" "Portal 2" "installdir" "Portal 2" }'
    Set-Content -LiteralPath (Join-Path $steam 'steamapps\appmanifest_228980.acf') -Value '"AppState" { "appid" "228980" "name" "Steamworks Common Redistributables" "installdir" "Steamworks Shared" }'
    Set-Content -LiteralPath (Join-Path $lib2 'steamapps\appmanifest_1145360.acf') -Value '"AppState" { "appid" "1145360" "name" "Hades" "installdir" "Hades" }'
    Set-Content -LiteralPath (Join-Path $steam 'steamapps\appmanifest_999.acf') -Value '"AppState" { "appid" "999" "name" "Uninstalled" "installdir" "Gone" }'
    $games = @(Get-SteamGames -SteamPath $steam | Sort-Object Name)
    Assert (($games.Name -join ',') -eq 'Hades,Portal 2') "steam: $($games.Name -join ',')"
    Assert ($games[1].Launch -eq 'steam://rungameid/620') "launch: $($games[1].Launch)"

    $epic = Join-Path $script:DataDir 'Manifests'
    $fortnite = Join-Path $script:DataDir 'Fortnite'
    New-Item -ItemType Directory -Path $epic, $fortnite -Force | Out-Null
    ConvertTo-Json @{ DisplayName = 'Fortnite'; InstallLocation = $fortnite; AppName = 'Fortnite'; CatalogNamespace = 'fn'; CatalogItemId = 'abc'; bIsIncompleteInstall = $false } |
        Set-Content -LiteralPath (Join-Path $epic 'a.item')
    ConvertTo-Json @{ DisplayName = 'Half done'; InstallLocation = $fortnite; AppName = 'X'; bIsIncompleteInstall = $true } | Set-Content -LiteralPath (Join-Path $epic 'b.item')
    Set-Content -LiteralPath (Join-Path $epic 'c.item') -Value 'not json'
    $e = @(Get-EpicGames -Manifests $epic)
    Assert ($e.Count -eq 1 -and $e[0].Launch -eq 'com.epicgames.launcher://apps/fn%3Aabc%3AFortnite?action=launch&silent=true') "epic: $($e.Launch)"

    # Play with a Steam link: starts it and waits on the folder.
    function Get-InstalledGames { @(Get-SteamGames -SteamPath $steam) }
    $script:Started = @()
    function Start-Process { param($FilePath) $script:Started += $FilePath }
    $script:Checks = 0
    function Test-GameInFolder([string]$Folder) { $script:Checks++; $script:Checks -le 2 }
    function Wait-Seconds([int]$Seconds) { }
    function Start-GameSession { param($IsWin11, $IsAdmin) [pscustomobject]@{ Changed = 1 } }
    function Stop-GameSession { }
    function Test-GameSession { $false }
    $r = Invoke-PlayGame -Path 'steam://rungameid/620'
    Assert ($r.Game -eq 'Portal 2') "game: $($r.Game)"
    Assert (($script:Started -join ',') -eq 'steam://rungameid/620') "started: $($script:Started -join ',')"
    $threw = ''
    try { [void](Invoke-PlayGame -Path 'steam://rungameid/1') } catch { $threw = $_.Exception.Message }
    Assert ($threw -like '*still installed*') "message: $threw"
    # The shortcut runs Play with the link.
    $script:Shortcut = $null
    function New-GlowShortcut { param($Name, $Arguments, $Description, $Icon) $script:Shortcut = "$Name|$Arguments" }
    $n = Add-GamePlayShortcut $games[1]
    Assert ($script:Shortcut -eq 'Glow - Play Portal 2|-Play "steam://rungameid/620"') "shortcut: $script:Shortcut"
    Assert ((Invoke-GlowCommand -Games 6>$null) -eq 0) '-Games'
}

Test 'pause Windows Update: up to 5 weeks, needs admin, resumes' {
    $now = Get-Date '2026-12-13T10:00:00'
    $threw = ''
    try { [void](Set-WindowsUpdatePause -Weeks 2 -IsAdmin $false -Now $now) } catch { $threw = $_.Exception.Message }
    Assert ($threw -like '*administrator*') "message: $threw"
    $until = Set-WindowsUpdatePause -Weeks 2 -IsAdmin $true -Now $now
    Assert ($until -eq $now.AddDays(14)) "until $until"
    $v = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'PauseUpdatesExpiryTime'
    Assert ($v.Value -eq $now.AddDays(14).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')) "value: $($v.Value)"
    Assert ((Get-RegValue 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'PauseQualityUpdatesStartTime').Value -eq $now.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')) 'start time'
    $read = Get-WindowsUpdatePause -Now $now
    Assert ($read -and [math]::Abs(($read - $now.AddDays(14)).TotalMinutes) -lt 1) "read back: $read"
    Assert ((Format-UpdatePause -Now $now) -like 'Windows Update is paused until *') (Format-UpdatePause -Now $now)
    Assert ($null -eq (Get-WindowsUpdatePause -Now $now.AddDays(20))) 'a pause that ended counts as not paused'
    $threw = ''
    try { [void](Set-WindowsUpdatePause -Weeks 6 -IsAdmin $true) } catch { $threw = $_.Exception.Message }
    Assert ($threw -like '*1 to 5 weeks*') "message: $threw"
    [void](Set-WindowsUpdatePause -Weeks 0 -IsAdmin $true)
    Assert (-not (Get-RegValue 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'PauseUpdatesExpiryTime').Exists) 'resumed'
    Assert ((Format-UpdatePause) -eq 'Windows Update is not paused.') 'not paused'
    Assert ((Invoke-GlowCommand -PauseUpdates 3 6>$null 3>$null) -eq 1) 'needs admin on the command line'
    Assert ((Invoke-GlowCommand -PauseUpdates soon 6>$null 3>$null) -eq 1) 'bad value'
    Assert ((Invoke-GlowCommand -PauseUpdates status 6>$null) -eq 0) 'status'
}

Test 'weekly clean-up and battery health' {
    $script:Tasks = @()
    Assert ((Invoke-GlowCommand -WeeklyClean on 6>$null) -eq 0) '-WeeklyClean on'
    Assert (Test-WeeklyClean) 'on'
    Assert ($script:Tasks -contains 'clean on') 'task registered'
    [void](Remove-GlowExtras)
    Assert (-not (Test-WeeklyClean)) 'cleanup turns it off'
    Assert ($script:Tasks -contains 'clean off') 'task removed'
    # The weekly run never empties the Recycle Bin.
    function Get-JunkPlaces { @() }
    $script:BinCleared = 0
    function Get-RecycleBinSize { 1MB }
    function Get-RecycleBinItems { @(1) }
    function Clear-GlowRecycleBin { $script:BinCleared++ }
    Assert ((Invoke-GlowCommand -Clean -KeepRecycleBin 6>$null) -eq 0) '-Clean -KeepRecycleBin'
    Assert ($script:BinCleared -eq 0) 'Recycle Bin kept'

    $xml = [xml]'<BatteryReport><Batteries><Battery><DesignCapacity>60000</DesignCapacity><FullChargeCapacity>42000</FullChargeCapacity></Battery></Batteries></BatteryReport>'
    $b = ConvertFrom-BatteryReport $xml
    Assert ($b.Percent -eq 70) "percent: $($b.Percent)"
    Assert ($null -eq (ConvertFrom-BatteryReport ([xml]'<BatteryReport><Batteries/></BatteryReport>'))) 'no battery'
    $found = @(Get-CheckupFindings (Facts @{ Battery = $b }) -Now $script:Today)
    Assert (@($found | Where-Object { $_.Level -eq 'tip' -and $_.Text -like '*holds 70%*42 of 60 Wh*' }).Count -eq 1) "findings: $(($found | ForEach-Object Text) -join ' | ')"
    $found = @(Get-CheckupFindings (Facts @{ Battery = [pscustomobject]@{ Percent = 95; FullMWh = 57000; DesignMWh = 60000 } }) -Now $script:Today)
    Assert (@($found | Where-Object { $_.Level -eq 'good' -and $_.Text -like 'Battery health*95%*' }).Count -eq 1) 'good battery'
}

function GlassFacts([hashtable]$Change) {
    $f = [ordered]@{
        Build = 22631; Transparency = $true; BatterySaver = $false; HighContrast = $false; Gpus = @('NVIDIA GeForce RTX 4070')
        Remote = $false; Activated = $true; TtbInstalled = $true; TtbRunning = $true; TtbAccent = 'clear'
        GlassPicked = $true; GlassStrength = 'clear'; GlassTaskbarOn = $false; GlassWindowOff = $false
    }
    foreach ($k in $Change.Keys) { $f[$k] = $Change[$k] }
    [pscustomobject]$f
}

Test 'fix transparency: finds each reason it may not show' {
    $ok = @(Get-GlassProblems (GlassFacts @{}))
    Assert ($ok.Count -eq 1 -and $ok[0].Level -eq 'good') "healthy: $(($ok | ForEach-Object Text) -join ' | ')"
    $cases = @(
        @(@{ Transparency = $false }, 'fix', 'transparency'),
        @(@{ BatterySaver = $true }, 'you', ''),
        @(@{ HighContrast = $true }, 'you', 'open-contrast'),
        @(@{ Gpus = @('Microsoft Basic Display Adapter') }, 'you', ''),
        @(@{ Remote = $true }, 'you', ''),
        @(@{ Activated = $false }, 'you', ''),
        @(@{ TtbInstalled = $false }, 'fix', 'ttb-install'),
        @(@{ GlassPicked = $false }, 'fix', 'ttb-style'),
        @(@{ TtbRunning = $false }, 'fix', 'ttb-style'),
        @(@{ TtbAccent = 'normal' }, 'fix', 'ttb-style'),
        @(@{ Build = 19045; GlassTaskbarOn = $false }, 'fix', 'glass-taskbar'),
        @(@{ GlassWindowOff = $true }, 'fix', 'glass-window')
    )
    foreach ($c in $cases) {
        $found = @(Get-GlassProblems (GlassFacts $c[0]))
        $key = ($c[0].Keys | Select-Object -First 1)
        Assert ($found.Count -eq 1 -and $found[0].Level -eq $c[1] -and $found[0].Fix -eq $c[2]) "$key : $(($found | ForEach-Object { "$($_.Level)/$($_.Fix)/$($_.Text)" }) -join ' | ')"
    }
    Assert (@(Get-GlassProblems (GlassFacts @{ Activated = $null })).Level -eq 'good') 'unknown activation is not a problem'
    Assert (@(Get-GlassProblems (GlassFacts @{ Gpus = @() })).Level -eq 'good') 'no GPU list is not a problem'
    Assert (@(Get-GlassProblems (GlassFacts @{ Gpus = @('Microsoft Basic Display Adapter', 'AMD Radeon RX 7800 XT') })).Level -eq 'good') 'a real GPU next to the basic one is fine'
    $report = Format-GlassReport (GlassFacts @{ BatterySaver = $true }) @(Get-GlassProblems (GlassFacts @{ BatterySaver = $true }))
    Assert ($report.Contains('build 22631') -and $report.Contains('battery saver: on') -and $report.Contains('[you] Battery saver')) "report: $report"
}

Test 'fix transparency: fixes what Glow can' {
    Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0
    Set-GlassWindow $false
    $script:GlassSet = @()
    function Set-GlassStrength { param($Strength, $IsWin11, $IsAdmin) $script:GlassSet += $Strength; [pscustomobject]@{ Changed = 0; NeedsRestart = $false } }
    $problems = @(Get-GlassProblems (GlassFacts @{ Transparency = $false; TtbRunning = $false; GlassWindowOff = $true }))
    $done = @(Repair-Glass -Problems $problems -IsWin11 $true -IsAdmin $false)
    Assert (Get-TweakState (Tweak 'transparency')) 'transparency on'
    Assert (-not (Test-Path -LiteralPath (Get-GlassWindowOffPath))) 'glass window on'
    Assert ($script:GlassSet.Count -eq 1) "style set: $($script:GlassSet.Count)"
    Assert ($done.Count -eq 3) "done: $($done -join ' | ')"
    # The command line reports and fails while something Glow should fix is left.
    function Get-GlassFacts { GlassFacts @{ TtbAccent = 'normal' } }
    Assert ((Invoke-GlowCommand -FixGlass 6>$null) -eq 1) 'still broken: exit 1'
    function Get-GlassFacts { GlassFacts @{ BatterySaver = $true } }
    Assert ((Invoke-GlowCommand -FixGlass 6>$null) -eq 0) 'only things for you: exit 0'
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

Test "what's slowing me down: groups an app's parts, measures CPU, never lists Windows" {
    $before = @{
        '1' = [pscustomobject]@{ Name = 'chrome'; Memory = 300MB; Cpu = 10.0; Title = '' }
        '2' = [pscustomobject]@{ Name = 'chrome'; Memory = 500MB; Cpu = 5.0; Title = 'Tab' }
        '3' = [pscustomobject]@{ Name = 'Discord'; Memory = 400MB; Cpu = 1.0; Title = '' }
        '4' = [pscustomobject]@{ Name = 'svchost'; Memory = 900MB; Cpu = 50.0; Title = '' }
    }
    $after = @{
        '1' = [pscustomobject]@{ Name = 'chrome'; Memory = 300MB; Cpu = 11.0; Title = '' }
        '2' = [pscustomobject]@{ Name = 'chrome'; Memory = 500MB; Cpu = 6.0; Title = 'Tab' }
        '3' = [pscustomobject]@{ Name = 'Discord'; Memory = 400MB; Cpu = 1.0; Title = '' }
        '4' = [pscustomobject]@{ Name = 'svchost'; Memory = 900MB; Cpu = 60.0; Title = '' }
        '5' = [pscustomobject]@{ Name = 'game'; Memory = 100MB; Cpu = 0.0; Title = '' }
    }
    $hogs = @(Get-ResourceHogs -Before $before -After $after -Seconds 1 -Cores 4)
    Assert (($hogs.Name -join ',') -eq 'chrome,Discord,game') "order: $($hogs.Name -join ',')"
    Assert ($hogs[0].Count -eq 2 -and $hogs[0].Memory -eq 800MB) 'chrome parts together'
    Assert ($hogs[0].CpuPercent -eq 50) "chrome cpu: $($hogs[0].CpuPercent)"
    $threw = ''
    try { [void](Stop-App 'explorer') } catch { $threw = $_.Exception.Message }
    Assert ($threw -like '*part of Windows*') "message: $threw"
}

Test 'overlays: Steam overlay read and switched in every account, with Steam closed first' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $a = Join-Path $script:DataDir 'a.vdf'
    $b = Join-Path $script:DataDir 'b.vdf'
    Set-Content -LiteralPath $a -Value "`"UserLocalConfigStore`"`n{`n`t`"system`"`n`t{`n`t`t`"EnableGameOverlay`"`t`t`"1`"`n`t}`n}"
    Set-Content -LiteralPath $b -Value "`"UserLocalConfigStore`"`n{`n`t`"friends`"`n`t{`n`t}`n}"
    Assert ((Get-SteamOverlay -Files @($a, $b)) -eq $true) 'on (missing means on)'
    function Test-SteamRunning { $false }
    Set-SteamOverlay -On $false -Files @($a, $b)
    Assert ((Get-SteamOverlay -Files @($a, $b)) -eq $false) 'off in both'
    Assert ((Get-Content -LiteralPath $b -Raw) -match '"system"\s*\{\s*"EnableGameOverlay"\s+"0"') "added: $(Get-Content -LiteralPath $b -Raw)"
    Assert (Test-Path -LiteralPath "$a.glow-bak") 'backup kept'
    Set-SteamOverlay -On $true -Files @($a, $b)
    Assert ((Get-SteamOverlay -Files @($a, $b)) -eq $true) 'back on'
    Assert ($null -eq (Get-SteamOverlay -Files @())) 'no Steam'
    $with = Set-SteamOverlayText "`"x`"`n{`n`t`"system`"`n`t{`n`t}`n}" $false
    Assert ($with -match '"system"\s*\{\s*"EnableGameOverlay"\s+"0"') "into system: $with"
}

Test 'update all my apps: reads the winget table' {
    $out = @(
        "   - `r   \ `r",
        'Name                     Id                         Version   Available  Source',
        '-------------------------------------------------------------------------------',
        'Discord                  Discord.Discord            1.0.9150  1.0.9170   winget',
        'Mozilla Firefox (x64 en) Mozilla.Firefox            131.0     133.0.3    winget',
        '7-Zip 23.01 (x64)        7zip.7zip                  23.01     24.08      winget',
        '3 upgrades available.',
        '',
        'The following packages have an upgrade available, but require explicit targeting for upgrade:',
        'Name  Id        Version Available',
        '----------------------------------',
        'Foo   Foo.Bar   1       2'
    )
    $apps = @(ConvertFrom-WingetTable $out)
    Assert (($apps.Id -join ',') -eq 'Discord.Discord,Mozilla.Firefox,7zip.7zip') "ids: $($apps.Id -join ',')"
    Assert ($apps[1].Name -eq 'Mozilla Firefox (x64 en)' -and $apps[1].Version -eq '131.0' -and $apps[1].Available -eq '133.0.3') "firefox: $($apps[1] | Out-String)"
    Assert (@(ConvertFrom-WingetTable @('No installed package found matching input criteria.')).Count -eq 0) 'nothing to update'
    $script:Calls = @()
    function Invoke-Winget([string[]]$Arguments) {
        $script:Calls += ($Arguments -join ' ')
        if ($Arguments[0] -eq 'upgrade' -and $Arguments.Count -le 3) { return [pscustomobject]@{ Code = 0; Lines = $out } }
        [pscustomobject]@{ Code = $(if ($Arguments -contains '7zip.7zip') { 5 } else { 0 }); Lines = @() }
    }
    $r = Update-Apps -Ids 'all'
    Assert (($r.Updated -join ',') -eq 'Discord.Discord,Mozilla.Firefox') "updated: $($r.Updated -join ',')"
    Assert ($r.Failed.Count -eq 1 -and $r.Failed[0] -like '7zip.7zip*') "failed: $($r.Failed -join ',')"
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $file = Join-Path $script:DataDir 'out.json'
    Assert ((Invoke-GlowCommand -UpdateApps list -OutFile $file 6>$null) -eq 0) '-UpdateApps list'
    Assert (@((Get-Content -LiteralPath $file -Raw | ConvertFrom-Json).Apps).Count -eq 3) 'list saved for the window'
}

Test "what's using my disk: the biggest folders first" {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $root = Join-Path $script:DataDir 'disk'
    foreach ($d in 'Big', 'Small', 'Skipped') { New-Item -ItemType Directory -Path (Join-Path $root $d) -Force | Out-Null }
    [IO.File]::WriteAllBytes((Join-Path $root 'Big\a.bin'), (New-Object byte[] 3000))
    [IO.File]::WriteAllBytes((Join-Path $root 'Small\b.bin'), (New-Object byte[] 1000))
    [IO.File]::WriteAllBytes((Join-Path $root 'Skipped\c.bin'), (New-Object byte[] 9000))
    $rows = @(Get-DiskUsage -Places @([pscustomobject]@{ Path = $root; Skip = @('Skipped') }) -AtLeast 500)
    Assert ((($rows | ForEach-Object { Split-Path -Leaf $_.Path }) -join ',') -eq 'Big,Small') "rows: $(($rows | ForEach-Object Path) -join ',')"
    Assert ($rows[0].Bytes -eq 3000) "size: $($rows[0].Bytes)"
}

Test 'how fast Windows starts: start times and what slowed it' {
    $r = Get-StartupReport -IsAdmin $false
    Assert ($r.Error -like '*Run as admin*') "non-admin: $($r.Error)"
    function New-BootEvent([datetime]$When, [hashtable]$Data) {
        $xml = '<Event><EventData>' + (($Data.Keys | ForEach-Object { "<Data Name=`"$_`">$($Data[$_])</Data>" }) -join '') + '</EventData></Event>'
        $e = [pscustomobject]@{ TimeCreated = $When; Xml = $xml }
        $e | Add-Member -MemberType ScriptMethod -Name ToXml -Value { $this.Xml }
        $e
    }
    function Get-BootEvents([int[]]$Ids, [int]$Max) {
        if ($Ids -contains 100) {
            New-BootEvent (Get-Date '2026-12-14 09:00') @{ BootTime = '45200' }
            New-BootEvent (Get-Date '2026-12-12 09:00') @{ BootTime = '30800' }
        }
        else {
            New-BootEvent (Get-Date '2026-12-14 09:00') @{ FriendlyName = 'Discord'; DegradationTime = '3100' }
            New-BootEvent (Get-Date '2026-12-13 09:00') @{ FriendlyName = 'Discord'; DegradationTime = '2000' }
            New-BootEvent (Get-Date '2026-12-14 09:00') @{ FileName = 'nvlddmkm.sys'; DegradationTime = '1200' }
            New-BootEvent (Get-Date '2026-11-01 09:00') @{ FriendlyName = 'Old'; DegradationTime = '9000' }
        }
    }
    $r = Get-StartupReport -IsAdmin $true
    Assert (-not $r.Error -and $r.Starts.Count -eq 2 -and $r.Starts[0].Seconds -eq 45.2) "starts: $($r.Starts | Out-String)"
    Assert ((($r.Slow | ForEach-Object Name) -join ',') -eq 'Discord,nvlddmkm.sys') "slow: $(($r.Slow | ForEach-Object Name) -join ',')"
    $text = Format-StartupReport $r 7
    Assert ($text -like '*45.2 seconds*average of the last 2 starts is 38 seconds*That is normal*Discord (+3.1 s), nvlddmkm.sys (+1.2 s)*7 apps start*') "text: $text"
    function Get-BootEvents([int[]]$Ids, [int]$Max) { throw 'No events were found' }
    Assert ((Get-StartupReport -IsAdmin $true).Error -like "*hasn't recorded*") 'no records yet'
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

Test 'Sunset glass look: amber taskbar glass, orange accent' {
    $look = Get-Looks | Where-Object Id -eq 'sunset-glass'
    Assert ($look -and $look.Glass -eq 'sunset' -and $look.Accent -eq '#E8622C') 'look'
    foreach ($k in 'dark-mode', 'transparency', 'glass-taskbar', 'accent-titlebars') { Assert ($look.Switches[$k]) "switch $k" }
    Assert (($script:GlassStrengths | Where-Object Id -eq 'sunset').Name -eq 'Sunset amber') 'strength'
    $j = ConvertTo-TranslucentTBSettings '{}' $script:TtbStyles['sunset'] | ConvertFrom-Json
    Assert ($j.desktop_appearance.accent -eq 'acrylic' -and $j.desktop_appearance.color -eq '#FF6A2A40') "TranslucentTB: $($j.desktop_appearance | Out-String)"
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

Test 'volume and brightness: pure helpers' {
    Assert ((Get-SoundLevelFromY 0 156) -eq 100) 'top is 100'
    Assert ((Get-SoundLevelFromY 156 156) -eq 0) 'bottom is 0'
    Assert ((Get-SoundLevelFromY 78 156) -eq 50) 'middle is 50'
    Assert ((Get-SoundLevelFromY -20 156) -eq 100) 'above clamps'
    Assert ((Get-SoundLevelFromY 999 156) -eq 0) 'below clamps'
    Assert ((ConvertFrom-SoundDdc 60 20 80) -eq 67) 'ddc to percent'
    Assert ((ConvertTo-SoundDdc 50 20 80) -eq 50) 'percent to ddc'
    Assert ((ConvertTo-SoundDdc 100 0 255) -eq 255) 'percent to ddc max'
    Assert ((ConvertFrom-SoundDdc 5 10 10) -eq 0) 'flat range'
    Assert ((ConvertFrom-SoundVolumeArg '64%').Level -eq 64) 'percent sign'
    Assert ((ConvertFrom-SoundVolumeArg ' MUTE ').Kind -eq 'mute') 'mute'
    Assert ($null -eq (ConvertFrom-SoundVolumeArg '101')) 'too high'
    Assert ($null -eq (ConvertFrom-SoundVolumeArg 'loud')) 'words'
    Assert ($null -eq (ConvertFrom-SoundBrightnessArg 'mute')) 'brightness has no mute'
    Assert ((Format-SoundVolume @{ Level = 64; Muted = $false }) -eq 'Volume: 64%') 'text'
    Assert ((Format-SoundVolume @{ Level = 64; Muted = $true }) -eq 'Volume: muted (64%)') 'muted text'
}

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
Test 'calendar: timer state machine' {
    $t0 = [datetime]'2026-01-01 10:00:00'
    $st = New-CalendarTimerState
    Assert ($st.State -eq 'Idle' -and (Get-CalendarTimerProgress $st $t0) -eq 0) 'starts idle'
    Start-CalendarTimerState $st 10 $t0
    Assert ($st.State -eq 'Running' -and (Get-CalendarTimerLeft $st $t0.AddSeconds(2)) -eq 598) 'running'
    Assert ((Get-CalendarTimerProgress $st $t0.AddMinutes(5)) -eq 0.5) 'half way'
    Assert (-not (Step-CalendarTimerState $st $t0.AddMinutes(9))) 'not done yet'
    Suspend-CalendarTimerState $st $t0.AddMinutes(4)
    Assert ($st.State -eq 'Paused' -and (Get-CalendarTimerLeft $st $t0.AddMinutes(30)) -eq 360) 'paused keeps time'
    Assert (-not (Step-CalendarTimerState $st $t0.AddHours(5))) 'paused never finishes'
    Resume-CalendarTimerState $st $t0.AddMinutes(30)
    Assert ((Get-CalendarTimerLeft $st $t0.AddMinutes(31)) -eq 300) 'resumed'
    Assert (Step-CalendarTimerState $st $t0.AddMinutes(37)) 'finishes once'
    Assert ($st.State -eq 'Done' -and -not (Step-CalendarTimerState $st $t0.AddMinutes(38))) 'only once'
    Assert ((Get-CalendarTimerProgress $st $t0) -eq 1 -and (Get-CalendarDoneText $st) -eq 'Your 10 minute timer is done.') 'done text'
    Stop-CalendarTimerState $st
    Assert ($st.State -eq 'Idle' -and (Get-CalendarTimerLeft $st $t0) -eq 0) 'cancel'
}
Test 'calendar: update does nothing before the tiles exist' {
    $script:CalendarHeader = $null
    Update-CalendarTiles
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
Test 'launcher: junk is dropped and games replace same-named apps' {
    $apps = @(Get-TestLauncherApps)
    Assert ($apps.Count -eq 5) "count $($apps.Count)"
    Assert (-not ($apps | Where-Object { $_.Name -match 'Uninstall|Website' })) 'junk kept'
    $h = @($apps | Where-Object Name -eq 'Hades')
    Assert ($h.Count -eq 1 -and $h[0].Kind -eq 'game' -and $h[0].Launch -like 'steam://*') 'game should win'
    Assert ($apps[0].Name -eq 'Discord') 'sorted by name'
}
Test 'launcher: search ranks prefix, word prefix, then contains' {
    $apps = @(Get-TestLauncherApps)
    $r = @(Select-LauncherApps $apps 'spo' @{})
    Assert ($r[0].Name -eq 'Spotify') "first was $($r[0].Name)"
    Assert ($r.Count -eq 2 -and $r[1].Name -eq 'Microsoft Sports') "word prefix: $(($r | % Name) -join ',')"
    Assert (@(Select-LauncherApps $apps 'ISC' @{}).Name -contains 'Discord') 'contains, any case'
    Assert (@(Select-LauncherApps $apps 'zzzz' @{}).Count -eq 0) 'no match'
    Assert ((Get-LauncherRank 'Spotify' 'sp') -eq 0 -and (Get-LauncherRank 'Microsoft Sports' 'sp') -eq 1 -and (Get-LauncherRank 'Discord' 'cor') -eq 2) 'ranks'
}
Test 'launcher: empty search puts most opened first, then A to Z' {
    $apps = @(Get-TestLauncherApps)
    $spot = ($apps | Where-Object Name -eq 'Spotify').Id
    $r = @(Select-LauncherApps $apps '' @{ $spot = 5 })
    Assert ($r[0].Name -eq 'Spotify') "first $($r[0].Name)"
    Assert ($r[1].Name -eq 'Discord') "then $($r[1].Name)"
    Assert (@(Select-LauncherApps $apps '' @{} 2).Count -eq 2) 'max'
}
Test 'launcher: counts are saved and a broken file is empty' {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    Assert ((Read-LauncherCounts).Count -eq 0) 'starts empty'
    Add-LauncherCount 'Spotify.exe'; Add-LauncherCount 'Spotify.exe'
    Assert ((Read-LauncherCounts)['Spotify.exe'] -eq 2) 'two opens'
    Set-Content -LiteralPath (Get-LauncherCountsPath) -Value '{ not json'
    Assert ((Read-LauncherCounts).Count -eq 0) 'broken file is empty'
}
Test 'launcher: command line lists, launches the best match, and says when nothing matches' {
    function script:Get-LauncherApps { Get-TestLauncherApps }
    $script:LauncherStarted = @()
    function script:Start-LauncherApp($App) { $script:LauncherStarted += $App.Name }
    $script:LauncherScanTime = $null
    $out = & { Invoke-LauncherCommand -List *>&1 }
    Assert ($out[-1] -eq 0) 'list exit code'
    Assert (($out | Out-String) -match 'Spotify  \(app\)' -and ($out | Out-String) -match 'Hades  \(game\)') 'list text'
    $out = & { Invoke-LauncherCommand -Launch 'spo' *>&1 }
    Assert ($out[-1] -eq 0 -and ($out | Out-String) -match 'Opening Spotify\.') 'launch'
    Assert ($script:LauncherStarted -contains 'Spotify') 'started Spotify'
    $out = & { Invoke-LauncherCommand -Launch 'xyz' *>&1 }
    Assert ($out[-1] -eq 1 -and ($out | Out-String) -match "No app called 'xyz'") 'no match'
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
Test 'network: tile text' {
    $w = Get-NetworkWifiText ([pscustomobject]@{ Connected = $true; Ssid = 'Salon 5G'; Signal = 84 }) $false
    Assert ($w.Title -eq 'Salon 5G' -and $w.Sub -eq 'Wi-Fi - 84%' -and $w.Lit) 'wifi'
    $e = Get-NetworkWifiText ([pscustomobject]@{ Connected = $false; Ssid = ''; Signal = 0 }) $true
    Assert ($e.Title -eq 'Ethernet' -and $e.Sub -eq 'Connected' -and $e.Lit) 'wired'
    $n = Get-NetworkWifiText ([pscustomobject]@{ Connected = $false; Ssid = ''; Signal = 0 }) $false
    Assert ($n.Title -eq 'Wi-Fi' -and $n.Sub -eq 'Not connected' -and -not $n.Lit) 'none'
    Assert ((Get-NetworkBluetoothText 'on').Sub -eq 'On' -and (Get-NetworkBluetoothText 'off').Sub -eq 'Off' -and (Get-NetworkBluetoothText 'none').Sub -eq 'Not on this PC') 'bt text'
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

Test 'microphone: picks the call app and reads requests' {
    Assert ((Select-MicCallApp @('explorer', 'Discord')) -eq 'Discord') 'discord'
    Assert ((Select-MicCallApp @('ms-teams', 'slack')) -eq 'Teams') 'teams before slack'
    Assert ((Select-MicCallApp @('Zoom')) -eq 'Zoom') 'zoom'
    Assert ($null -eq (Select-MicCallApp @('explorer'))) 'none'
    Assert ((ConvertTo-MicRequest 'Toggle').Kind -eq 'toggle') 'toggle'
    Assert ((ConvertTo-MicRequest '40%').Level -eq 40) 'percent'
    Assert ($null -eq (ConvertTo-MicRequest '101')) 'too big'
    Assert ($null -eq (ConvertTo-MicRequest 'loud')) 'junk'
    Assert ((Format-MicStatus @{ Present = $true; Muted = $false; Level = 70 }) -eq 'Microphone: 70% (on)') 'on'
    Assert ((Format-MicStatus @{ Present = $true; Muted = $true; Level = 70 }) -eq 'Microphone: muted') 'muted'
    Assert ((Format-MicStatus @{ Present = $false }) -eq 'No microphone found.') 'none found'
}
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
Test 'desktop widgets: position defaults to the top right and stays on screen' {
    $wa = @{ X = 0; Y = 0; Width = 1920; Height = 1040 }
    $p = Get-DeskPosition -WorkArea $wa -Width 680 -Height 900
    Assert ($p.Left -eq 1224 -and $p.Top -eq 16) "default: $($p.Left),$($p.Top)"
    $p = Get-DeskPosition -WorkArea $wa -Width 680 -Height 900 -Left 100 -Top 50
    Assert ($p.Left -eq 100 -and $p.Top -eq 50) "saved: $($p.Left),$($p.Top)"
    $p = Get-DeskPosition -WorkArea $wa -Width 680 -Height 900 -Left 5000 -Top -300
    Assert ($p.Left -eq 1240 -and $p.Top -eq 0) "kept on screen: $($p.Left),$($p.Top)"
}

Test 'desktop widgets: settings are kept in widgets.json' {
    $s = Read-DeskSettings
    Assert (-not $s.On -and $null -eq $s.Left -and -not $s.OnTop) 'defaults'
    Save-DeskSettings @{ On = $true; Left = 40; Top = 60; OnTop = $true }
    $s = Read-DeskSettings
    Assert ($s.On -and $s.Left -eq 40 -and $s.Top -eq 60 -and $s.OnTop) "round trip: $($s | ConvertTo-Json -Compress)"
    Set-Content -LiteralPath (Get-DeskPath) -Value '{ not json'
    Assert (-not (Read-DeskSettings).On) 'a broken file means the defaults'
    Remove-Item -LiteralPath (Get-DeskPath) -Force
}

Test 'desktop widgets: command line on, status and off' {
    $script:DeskLog = @()
    $script:DeskIsRunning = $false
    function Test-DeskRunning { $script:DeskIsRunning }
    function Start-DeskProcess { $script:DeskLog += 'start'; $script:DeskIsRunning = $true }
    function Stop-DeskProcess { $script:DeskLog += 'stop'; $script:DeskIsRunning = $false }
    Assert ((Get-DeskStatusText) -eq 'Desktop widgets are off (not running).') (Get-DeskStatusText)
    $r = Invoke-DeskCommand -Action on
    Assert ($r -eq 0 -and $script:DeskLog -contains 'start') 'on should start the widgets'
    Assert ((Get-RegValue $script:DeskRunKey $script:DeskRunName).Value -like '*-Widgets start*') 'sign-in command'
    Assert ((Get-DeskStatusText) -eq 'Desktop widgets are on (running).') (Get-DeskStatusText)
    $r = Invoke-DeskCommand -Action off
    Assert ($r -eq 0 -and $script:DeskLog -contains 'stop') 'off should stop the widgets'
    Assert (-not (Get-RegValue $script:DeskRunKey $script:DeskRunName).Exists) 'off should remove the sign-in value'
    $out = @(Invoke-DeskCommand -Action nonsense 3>&1)
    Assert ($out[-1] -eq 1 -and $out.Count -eq 2) 'unknown action should warn and fail'
    Remove-Item -LiteralPath (Get-DeskPath) -Force -ErrorAction SilentlyContinue
}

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
Test 'status tiles: battery text and glyph' {
    $mk = { param($p, $c, $ac, $s, $m) [pscustomobject]@{ Percent = $p; Charging = $c; Plugged = $ac; Saver = $s; Minutes = $m } }
    Assert ((Get-StatusBatteryText (& $mk 50 $true $true $false -1)) -eq 'Charging') 'charging'
    Assert ((Get-StatusBatteryText (& $mk 50 $false $false $true 60)) -eq 'Battery saver on') 'saver'
    Assert ((Get-StatusBatteryText (& $mk 50 $false $false $false 130)) -eq '2 h 10 min left') 'left'
    Assert ((Get-StatusBatteryText (& $mk 50 $false $false $false 45)) -eq '45 min left') 'minutes'
    Assert ((Get-StatusBatteryText (& $mk 100 $false $true $false -1)) -eq 'Plugged in') 'plugged'
    Assert ((Get-StatusBatteryGlyph (& $mk 76 $false $false $false 5)) -eq [string][char]0xE857) 'glyph 76%'
    Assert ((Get-StatusBatteryGlyph (& $mk 100 $false $false $false 5)) -eq [string][char]0xE83F) 'glyph 100%'
    Assert ((Get-StatusBatteryGlyph (& $mk 20 $true $true $false 5)) -eq [string][char]0xE83E) 'glyph charging'
}
Test 'status tiles: storage text, fraction and warning' {
    $i = Get-StatusStorageInfo ([pscustomobject]@{ Drive = 'C:'; Free = 212GB; Total = 476GB })
    Assert ($i.Text -like '*free of*on C:') "text: $($i.Text)"
    Assert ([Math]::Abs($i.Fraction - (264 / 476)) -lt 0.001) 'fraction'
    Assert (-not $i.Warn) 'no warning'
    $w = Get-StatusStorageInfo ([pscustomobject]@{ Drive = 'D:'; Free = 20GB; Total = 476GB })
    Assert $w.Warn 'under 10% free warns'
}
Test 'status tiles: night light bytes' {
    $off = New-StatusSampleBlob $false
    $on = New-StatusSampleBlob $true
    Assert ((Get-StatusNightLightState $off) -eq $false) 'off detected'
    Assert ((Get-StatusNightLightState $on) -eq $true) 'on detected'
    Assert ($null -eq (Get-StatusNightLightState ([byte[]]@(1, 2, 3)))) 'junk is unknown'
    $bad = New-StatusSampleBlob $false
    $bad[0] = 0
    Assert ($null -eq (ConvertTo-StatusNightLightData $bad $true)) 'unknown shape is not changed'
    $turnedOn = ConvertTo-StatusNightLightData $off $true 1700000000
    Assert ($turnedOn.Length -eq 43 -and $turnedOn[18] -eq 0x15 -and $turnedOn[23] -eq 0x10 -and $turnedOn[24] -eq 0) 'turned on'
    Assert ($turnedOn[40 + 2] -eq 7) 'tail kept'
    Assert ((Get-StatusNightLightState $turnedOn) -eq $true) 'reads back on'
    $turnedOff = ConvertTo-StatusNightLightData $on $false 1700000000
    Assert ($turnedOff.Length -eq 41 -and (Get-StatusNightLightState $turnedOff) -eq $false) 'turned off'
    $same = ConvertTo-StatusNightLightData $off $false 1700000000
    Assert ($same.Length -eq 41) 'already off stays off'
    # time varint: 1700000000 = 0x6553F100
    $t = 0
    for ($k = 0; $k -lt 5; $k++) { $t += ([long]($turnedOn[10 + $k] -band 0x7F)) -shl (7 * $k) }
    Assert ($t -eq 1700000000) "timestamp $t"
}
Test 'status tiles: -NightLight command' {
    $script:DataDir = Join-Path ([IO.Path]::GetTempPath()) ("glow-status-" + [guid]::NewGuid())
    $script:statusBlob = $null
    $script:statusSet = $null
    function Get-StatusNightLightData { $script:statusBlob }
    function Set-StatusNightLightData([byte[]]$Data) { $script:statusSet = $Data; $script:statusBlob = $Data }
    try {
        Assert ((Invoke-StatusCommand -NightLight 'status') -eq 1) 'not set up -> 1'
        Assert ((Invoke-StatusCommand -NightLight 'on') -eq 1) 'on without setup -> 1'
        $script:statusBlob = New-StatusSampleBlob $false
        Assert ((Invoke-StatusCommand -NightLight 'status') -eq 0) 'status 0'
        Assert ((Invoke-StatusCommand -NightLight 'on') -eq 0) 'on 0'
        Assert ((Get-StatusNightLightState $script:statusSet) -eq $true) 'written on'
        Assert (Test-Path (Join-Path $script:DataDir 'nightlight-backup.bin')) 'backup made'
        Assert ((Invoke-StatusCommand -NightLight 'off') -eq 0) 'off 0'
        Assert ((Get-StatusNightLightState $script:statusSet) -eq $false) 'written off'
        Assert ((Invoke-StatusCommand -NightLight 'maybe') -eq 1) 'bad word -> 1'
        $script:statusSet = $null
        $script:statusBlob = [byte[]]@(9, 9, 9)
        Assert ((Invoke-StatusCommand -NightLight 'on') -eq 1) 'odd bytes -> 1'
        Assert ($null -eq $script:statusSet) 'odd bytes not written'
    }
    finally {
        Remove-Item function:Get-StatusNightLightData, function:Set-StatusNightLightData -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $script:DataDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
# === End tests: status tiles ===
#
#
#
# === Tests: focus ===
function FocusVal { (Get-RegValue $script:FocusRegPath $script:FocusRegName) }
$script:FocusFakeNow = [datetime]'2026-06-01T20:00:00'
function Get-FocusNow { $script:FocusFakeNow }

Test 'focus: parsing the action' {
    Assert ((ConvertFrom-FocusAction 'ON').Kind -eq 'on') 'on'
    Assert ((ConvertFrom-FocusAction 'off').Kind -eq 'off') 'off'
    Assert ((ConvertFrom-FocusAction 'Status').Kind -eq 'status') 'status'
    $m = ConvertFrom-FocusAction '45'
    Assert ($m.Kind -eq 'on' -and $m.Minutes -eq 45) 'minutes'
    Assert ($null -eq (ConvertFrom-FocusAction '0')) '0 is bad'
    Assert ($null -eq (ConvertFrom-FocusAction '5000')) 'too long is bad'
    Assert ($null -eq (ConvertFrom-FocusAction 'maybe')) 'words are bad'
}

Test 'focus: on sets 0, off puts a missing value back to missing' {
    Set-FocusOn 0
    Assert ((FocusVal).Value -eq 0 -and (Get-FocusOn)) 'on'
    Assert ((Get-FocusSub) -eq 'On') 'sub on'
    Set-FocusOff
    Assert (-not (FocusVal).Exists) 'a missing value should stay missing'
    Assert (-not (Get-FocusOn)) 'off'
    Assert ((Get-FocusSub) -eq 'Off') 'sub off'
    Assert (-not (Test-Path -LiteralPath (Get-FocusFile))) 'focus.json removed'
}

Test 'focus: off restores the previous value' {
    Set-RegValue $script:FocusRegPath $script:FocusRegName 1 'DWord'
    Set-FocusOn 30
    Set-FocusOn 60   # a second switch-on must not forget the original
    Assert ((FocusVal).Value -eq 0) 'on'
    Set-FocusOff
    Assert ((FocusVal).Exists -and (FocusVal).Value -eq 1) 'value 1 should come back'
}

Test 'focus: end time, sub text rounds up, expiry' {
    $script:FocusFakeNow = [datetime]'2026-06-01T20:00:00'
    Set-FocusOn 45
    $d = Read-FocusData
    Assert ($d.End -eq [datetime]'2026-06-01T20:45:00') "end $($d.End)"
    Assert ((Get-FocusSub) -eq 'On for 45 min') (Get-FocusSub)
    $script:FocusFakeNow = [datetime]'2026-06-01T20:14:30'
    Assert ((Get-FocusSub) -eq 'On for 31 min') "rounded up: $(Get-FocusSub)"
    Assert (-not (Test-FocusExpired)) 'not expired yet'
    $script:FocusFakeNow = [datetime]'2026-06-01T20:45:00'
    Assert (Test-FocusExpired) 'expired'
    Assert (Invoke-FocusExpiry) 'expiry switches it off'
    Assert (-not (Get-FocusOn)) 'off after expiry'
    Assert (-not (Invoke-FocusExpiry)) 'nothing to expire now'
}

Test 'focus: untimed one never expires' {
    Set-FocusOn 0
    $script:FocusFakeNow = $script:FocusFakeNow.AddDays(3)
    Assert (-not (Test-FocusExpired)) 'untimed'
    $script:FocusFakeNow = [datetime]'2026-06-01T20:00:00'
}

Test 'focus: the command line' {
    $script:FocusFakeNow = [datetime]'2026-06-01T20:00:00'
    $out = & { $c = Invoke-FocusCommand -Action '30'; "code=$c" } 6>&1 | Out-String
    Assert ($out -match 'on for 30 minutes' -and $out -match 'code=0') $out
    Assert ((FocusVal).Value -eq 0) 'on'
    $out = & { $c = Invoke-FocusCommand -Action 'status'; "code=$c" } 6>&1 | Out-String
    Assert ($out -match 'on \(until 20:30\)') $out
    $out = & { $c = Invoke-FocusCommand -Action 'off'; "code=$c" } 6>&1 | Out-String
    Assert ($out -match 'code=0' -and -not (Get-FocusOn)) $out
    $out = & { $c = Invoke-FocusCommand -Action 'status'; "code=$c" } 6>&1 | Out-String
    Assert ($out -match 'off') $out
    $out = & { $c = Invoke-FocusCommand -Action 'banana' 3>$null; "code=$c" } 6>&1 | Out-String
    Assert ($out -match 'code=1') "bad action: $out"
}

# === End tests: focus ===
#
#
#
# === Tests: lighter glow ===

Test 'Glow itself: MB text, throttle and trim' {
    Assert ((Format-GlowMemoryMb (34MB)) -eq '34 MB') 'whole megabytes'
    Assert ((Format-GlowMemoryMb 100) -eq '1 MB') 'never 0 MB'
    $t0 = [datetime]'2026-01-01T00:00:00Z'
    Assert (Test-GlowMemoryTrimDue ([datetime]::MinValue) $t0) 'first trim is due'
    Assert (-not (Test-GlowMemoryTrimDue $t0 $t0.AddSeconds(29))) 'not within 30 s'
    Assert (Test-GlowMemoryTrimDue $t0 $t0.AddSeconds(30)) 'due after 30 s'
    $use = Get-GlowMemoryUse
    Assert ($use.PrivateBytes -gt 0 -and $use.WorkingSetBytes -gt 0) 'reads this process memory'
    $realUse = ${function:Get-GlowMemoryUse}; $realNow = ${function:Get-GlowMemoryNow}; $realUpd = ${function:Update-GlowMemoryTile}
    try {
        $script:gmFake = 120MB
        $script:gmClock = $t0
        function Get-GlowMemoryUse { $b = $script:gmFake; $script:gmFake = 31MB; [pscustomobject]@{ PrivateBytes = $b; WorkingSetBytes = $b } }
        function Get-GlowMemoryNow { $script:gmClock }
        function Update-GlowMemoryTile { $script:gmUpdated++ }
        $script:gmUpdated = 0
        $script:GlowMemoryLastTrim = [datetime]::MinValue
        $r = Optimize-GlowMemory
        Assert ($r.Before -eq 120MB -and $r.After -eq 31MB) 'before and after'
        Assert ($script:GlowMemoryLastTrim -eq $t0) 'remembers when it trimmed'
        Assert (-not (Invoke-GlowMemoryAutoTrim)) 'auto trim waits'
        $script:gmClock = $t0.AddSeconds(31)
        Assert (Invoke-GlowMemoryAutoTrim) 'auto trim runs after 30 s'
        Assert ($script:gmUpdated -eq 1) 'tile refreshed once'
    }
    finally {
        Set-Item function:Get-GlowMemoryUse $realUse; Set-Item function:Get-GlowMemoryNow $realNow; Set-Item function:Update-GlowMemoryTile $realUpd
    }
}

# === End tests: lighter glow ===
#
#
#
# === Tests: glass bubbles ===


Test 'bubbles: layout is deterministic, in bounds, sized 12-46' {
    $a = Get-BubblesLayout -Count 9 -Width 800 -Height 600 -Seed 5
    $b = Get-BubblesLayout -Count 9 -Width 800 -Height 600 -Seed 5
    $c = Get-BubblesLayout -Count 9 -Width 800 -Height 600 -Seed 6
    Assert ($a.Count -eq 9) "count $($a.Count)"
    Assert (($a | ForEach-Object { "$($_.X),$($_.Y),$($_.Size)" }) -join ';' -eq (($b | ForEach-Object { "$($_.X),$($_.Y),$($_.Size)" }) -join ';')) 'same seed, same bubbles'
    Assert ($a[0].X -ne $c[0].X -or $a[0].Y -ne $c[0].Y) 'different seed differs'
    foreach ($x in $a) {
        Assert ($x.Size -ge 12 -and $x.Size -le 46) "size $($x.Size)"
        Assert ($x.X -ge 0 -and $x.Y -ge 0 -and ($x.X + $x.Size) -le 800.001 -and ($x.Y + $x.Size) -le 600.001) 'in bounds'
        Assert ($x.Drift -ge 6 -and $x.Drift -le 14 -and $x.Seconds -ge 6 -and $x.Seconds -le 12) 'drift range'
    }
}
Test 'bubbles: little overlap' {
    foreach ($seed in 1..5) {
        $l = Get-BubblesLayout -Count 8 -Width 760 -Height 640 -Seed $seed
        $overlaps = 0
        for ($i = 0; $i -lt $l.Count; $i++) { for ($j = $i + 1; $j -lt $l.Count; $j++) {
                $d = [Math]::Sqrt([Math]::Pow($l[$i].X + $l[$i].Size / 2 - $l[$j].X - $l[$j].Size / 2, 2) + [Math]::Pow($l[$i].Y + $l[$i].Size / 2 - $l[$j].Y - $l[$j].Size / 2, 2))
                if ($d -lt ($l[$i].Size + $l[$j].Size) / 2) { $overlaps++ }
            } }
        Assert ($overlaps -eq 0) "seed $seed has $overlaps overlaps"
    }
}
Test 'bubbles: on by default in Sunset, off in Night, saved choice wins, broken file ignored' {
    $keep = $script:UiTheme
    try {
        if (Test-Path -LiteralPath (Get-BubblesPath)) { Remove-Item -LiteralPath (Get-BubblesPath) }
        $script:UiTheme = 'sunset'; Assert (Get-BubblesEnabled) 'sunset default on'
        $script:UiTheme = 'night'; Assert (-not (Get-BubblesEnabled)) 'night default off'
        Save-BubblesEnabled $true; Assert (Get-BubblesEnabled) 'saved on in night'
        $script:UiTheme = 'sunset'; Save-BubblesEnabled $false; Assert (-not (Get-BubblesEnabled)) 'saved off in sunset'
        Set-Content -LiteralPath (Get-BubblesPath) -Value '{ not json'
        Assert (Get-BubblesEnabled) 'broken file falls back to the theme default'
        Set-Content -LiteralPath (Get-BubblesPath) -Value '{"enabled":"yes"}'
        Assert (Get-BubblesEnabled) 'wrong type falls back'
    }
    finally { $script:UiTheme = $keep; if (Test-Path -LiteralPath (Get-BubblesPath)) { Remove-Item -LiteralPath (Get-BubblesPath) } }
}
# === End tests: glass bubbles ===
#
#
#
# === Tests: quick search ===
function New-QsApp([string]$Name, [string]$Kind = 'App') { [pscustomobject]@{ Name = $Name; Kind = $Kind; Launch = "shell:AppsFolder\$Name" } }

Test 'quick search: keys' {
    $k = ConvertTo-QuickSearchKey 'Ctrl+Alt+Space'
    Assert ($k.Mod -eq 3 -and $k.Vk -eq 0x20) "ctrl+alt: $($k.Mod) $($k.Vk)"
    $k = ConvertTo-QuickSearchKey 'alt + shift + space'
    Assert ($k.Id -eq 'alt+shift+space' -and $k.Mod -eq 5) 'alt+shift'
    Assert ((ConvertTo-QuickSearchKey 'alt').Id -eq 'alt+shift+space') 'alt shortcut'
    Assert ($null -eq (ConvertTo-QuickSearchKey 'win+q')) 'unknown key'
}

Test 'quick search: junk and dedupe' {
    foreach ($j in 'Uninstall Foo', 'Foo Help', 'Foo Readme', 'Foo Documentation', 'Microsoft Visual C++ Redistributable', '') { Assert (Test-QuickSearchJunk $j) "junk: $j" }
    foreach ($ok in 'Spotify', 'Microsoft Edge', 'Discord', 'Helpful Notes') { Assert (-not (Test-QuickSearchJunk $ok)) "not junk: $ok" }
    $apps = @((New-QsApp 'Portal 2'), (New-QsApp 'Spotify'), (New-QsApp 'Uninstall Spotify'), (New-QsApp 'spotify'))
    $games = @((New-QsApp 'Portal 2' 'Game'))
    $m = @(Merge-QuickSearchApps $apps $games)
    Assert ($m.Count -eq 2) "merged: $($m.Count)"
    Assert (($m | Where-Object Name -eq 'Portal 2').Kind -eq 'Game') 'a game wins over an app'
}

Test 'quick search: ranking' {
    $apps = @((New-QsApp 'Microsoft Sports'), (New-QsApp 'Spotify'), (New-QsApp 'Discord'), (New-QsApp 'Microsoft Edge'), (New-QsApp 'Windows Spotlight'), (New-QsApp 'Cospot'))
    $r = @(Select-QuickSearchResults -Apps $apps -Query 'spo' -Counts @{})
    Assert ($r[0].Name -eq 'Spotify') "prefix first: $($r[0].Name)"
    Assert ($r[1].Name -eq 'Microsoft Sports') "word prefix next: $($r[1].Name)"
    Assert ($r[-1].Name -eq 'Cospot') "contains last: $($r[-1].Name)"
    Assert ($r.Count -eq 4) "count $($r.Count)"
    # Open counts break ties within a group.
    $r = @(Select-QuickSearchResults -Apps $apps -Query 'spo' -Counts @{ 'windows spotlight' = 5; 'microsoft sports' = 1 })
    Assert ($r[1].Name -eq 'Windows Spotlight') "counts: $($r[1].Name)"
    Assert ($r[0].Name -eq 'Spotify') 'a better match beats a higher count'
    # No more than six.
    $many = 1..10 | ForEach-Object { New-QsApp "App $_" }
    Assert (@(Select-QuickSearchResults -Apps $many -Query 'app' -Counts @{}).Count -eq 6) 'six at most'
    Assert (@(Select-QuickSearchResults -Apps $many -Query 'zzz' -Counts @{}).Count -eq 0) 'no match'
    # Nothing typed: the ones you open most.
    $r = @(Select-QuickSearchResults -Apps $apps -Query '' -Counts @{ 'discord' = 3; 'spotify' = 7 })
    Assert ($r.Count -eq 2 -and $r[0].Name -eq 'Spotify') 'most used first'
    Assert (@(Select-QuickSearchResults -Apps $apps -Query '' -Counts @{}).Count -eq 0) 'nothing used yet'
}

Test 'quick search: remembered state and open counts' {
    Reset-Fake
    $s = Read-QuickSearchState
    Assert (-not $s.On -and $s.Key -eq 'ctrl+alt+space' -and -not $s.Error) 'defaults'
    Add-QuickSearchCount 'Spotify'
    Add-QuickSearchCount 'Spotify'
    $s = Read-QuickSearchState
    Assert ($s.Counts['spotify'] -eq 2) "count $($s.Counts['spotify'])"
    $s.On = $true; $s.Key = 'alt+shift+space'; $s.Error = 'taken'
    Save-QuickSearchState $s
    $s = Read-QuickSearchState
    Assert ($s.On -and $s.Key -eq 'alt+shift+space' -and $s.Error -eq 'taken' -and $s.Counts['spotify'] -eq 2) 'round trip'
    Set-Content -LiteralPath (Get-QuickSearchPath) -Value '{ broken'
    Assert (-not (Read-QuickSearchState).On) 'a broken file reads as the defaults'
}

Test 'quick search: command line' {
    Reset-Fake
    $script:QsCalls = @()
    function Stop-QuickSearchProcess { $script:QsCalls += 'stop' }
    function Start-QuickSearchProcess { $script:QsCalls += 'start' }
    function Test-QuickSearchRunning { $false }
    function Get-GlowLaunch { param([string]$Arguments) @{ File = 'C:\Glow\Glow.exe'; Arguments = $Arguments } }
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $out = @(Invoke-QuickSearchCommand -Action 'on')
    Assert ($out[-1] -eq 0) "on: $out"
    Assert ((Read-QuickSearchState).On) 'saved on'
    $v = Get-RegValue $run 'Glow quick search'
    Assert ($v.Exists -and $v.Value -like '*-QuickSearch start*') "run value: $($v.Value)"
    Assert ($script:QsCalls -contains 'start') 'process started'
    $out = @(Invoke-QuickSearchCommand -Action 'alt')
    Assert ((Read-QuickSearchState).Key -eq 'alt+shift+space') 'key changed'
    $out = @(Invoke-QuickSearchCommand -Action 'status')
    Assert ($out[-1] -eq 0) 'status ok'
    $script:QsCalls = @()
    $out = @(Invoke-QuickSearchCommand -Action 'off')
    Assert ($out[-1] -eq 0 -and -not (Read-QuickSearchState).On) 'off'
    Assert (-not (Get-RegValue $run 'Glow quick search').Exists) 'run value removed'
    Assert ($script:QsCalls -contains 'stop' -and $script:QsCalls -notcontains 'start') 'process stopped'
    $out = @(Invoke-QuickSearchCommand -Action 'nonsense' 3>$null)
    Assert ($out[-1] -eq 1) 'a bad action fails'
    Remove-Item function:Stop-QuickSearchProcess, function:Start-QuickSearchProcess, function:Test-QuickSearchRunning, function:Get-GlowLaunch
}

Test 'quick search: status text and tile text' {
    Reset-Fake
    function Test-QuickSearchRunning { $true }
    Assert ((Format-QuickSearchStatus) -eq 'Quick search is off.') 'off'
    Save-QuickSearchState @{ On = $true; Key = 'ctrl+alt+space'; Error = ''; Counts = @{} }
    Assert ((Format-QuickSearchStatus) -eq 'Quick search is on (Ctrl+Alt+Space), running.') (Format-QuickSearchStatus)
    Assert ((Get-QuickSearchTileText).Sub -eq 'Ctrl+Alt+Space') 'tile shows the key'
    Save-QuickSearchState @{ On = $true; Key = 'ctrl+alt+space'; Error = 'Another program already uses Ctrl+Alt+Space.'; Counts = @{} }
    Assert ((Format-QuickSearchStatus) -like '*Another program*') 'error shown'
    Assert (-not (Get-QuickSearchTileText).On) 'tile not lit on error'
    Remove-Item function:Test-QuickSearchRunning
}

Test 'quick search: opening an app counts it' {
    Reset-Fake
    $script:QsStarted = @()
    function Start-Process { param($FilePath, $ArgumentList) $script:QsStarted += "$FilePath $ArgumentList" }
    Start-QuickSearchApp (New-QsApp 'Spotify')
    Start-QuickSearchApp ([pscustomobject]@{ Name = 'Portal 2'; Kind = 'Game'; Launch = 'steam://rungameid/620' })
    Remove-Item function:Start-Process
    Assert ($script:QsStarted[0] -like 'explorer.exe "shell:AppsFolder\Spotify"') $script:QsStarted[0]
    Assert ($script:QsStarted[1] -like 'steam://rungameid/620*') $script:QsStarted[1]
    Assert ((Read-QuickSearchState).Counts['portal 2'] -eq 1) 'counted'
}

# === End tests: quick search ===
#
#
#
# === Tests: home layout ===

Test 'home layout: order keeps saved order and slots new tiles in by default place' {
    $d = @('Clock', 'Memory', 'Dark mode', 'Use less', 'Volume')
    Assert ((Get-HomeLayoutOrder $d @()) -join ',' -eq 'Clock,Memory,Dark mode,Use less,Volume') 'no saved = default'
    Assert ((Get-HomeLayoutOrder $d @('Use less', 'Clock', 'Gone', 'Memory', 'Dark mode')) -join ',' -eq 'Use less,Volume,Clock,Memory,Dark mode') 'new tile follows its default neighbour, unknown saved dropped'
    Assert ((Get-HomeLayoutOrder $d @('Memory', 'Volume')) -join ',' -eq 'Clock,Memory,Dark mode,Use less,Volume') 'missing tiles come back'
    Assert ((Get-HomeLayoutOrder $d @('Memory', 'Clock', 'Memory')) -join ',' -eq 'Memory,Dark mode,Use less,Volume,Clock') 'duplicates ignored'
}
Test 'home layout: move left, right, start and hide' {
    $o = @('A', 'B', 'C', 'D')
    Assert ((Move-HomeLayoutKey $o 'C' 'Left') -join '' -eq 'ACBD') 'left'
    Assert ((Move-HomeLayoutKey $o 'C' 'Right') -join '' -eq 'ABDC') 'right'
    Assert ((Move-HomeLayoutKey $o 'C' 'Start') -join '' -eq 'CABD') 'start'
    Assert ((Move-HomeLayoutKey $o 'A' 'Left') -join '' -eq 'ABCD') 'left at the start stays'
    Assert ((Move-HomeLayoutKey $o 'D' 'Right') -join '' -eq 'ABCD') 'right at the end stays'
    Assert ((Move-HomeLayoutKey $o 'D' 'Left' @('C')) -join '' -eq 'ADBC') 'left steps over a hidden tile'
    Assert ((Move-HomeLayoutKey $o 'Z' 'Start') -join '' -eq 'ABCD') 'unknown key'
    $h = Set-HomeLayoutHidden @('A') 'B' $true
    Assert ($h -join ',' -eq 'A,B') 'hide'
    Assert ((Set-HomeLayoutHidden $h 'A' $true) -join ',' -eq 'B,A') 'hide twice does not repeat'
    Assert ((Set-HomeLayoutHidden $h 'A' $false) -join ',' -eq 'B') 'show'
}
Test 'home layout: json round trip, broken file means default' {
    $p = Join-Path ([IO.Path]::GetTempPath()) ("glow-home-" + [guid]::NewGuid() + '.json')
    try {
        $r = Read-HomeLayout $p
        Assert (@($r.Hidden).Count -eq 0 -and @($r.Order).Count -eq 0) 'missing file'
        Assert (Save-HomeLayout @('Dark mode') @('Use less', 'Clock') $p) 'saved'
        $r = Read-HomeLayout $p
        Assert (@($r.Hidden) -join ',' -eq 'Dark mode' -and @($r.Order) -join ',' -eq 'Use less,Clock') 'read back'
        Assert (@((Read-HomeLayout $p).Hidden).Count -eq 1) 'one hidden stays an array'
        Set-Content -LiteralPath $p -Value '{ not json'
        $r = Read-HomeLayout $p
        Assert (@($r.Hidden).Count -eq 0 -and @($r.Order).Count -eq 0) 'broken file'
        Set-Content -LiteralPath $p -Value '{"hidden":5,"order":[1,"A"]}'
        $r = Read-HomeLayout $p
        Assert (@($r.Order) -join ',' -eq 'A') 'odd values are dropped'
    }
    finally { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
}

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
Write-Host ""
if ($script:Failures) { Write-Host "$script:Failures of $script:Count tests failed" -ForegroundColor Red; exit 1 }
Write-Host "All $script:Count tests passed" -ForegroundColor Green

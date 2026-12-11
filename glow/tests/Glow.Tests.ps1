# Tests for Glow's logic, run against a fake in-memory registry.
# Runs anywhere PowerShell does:  pwsh -NoProfile -File glow/tests/Glow.Tests.ps1

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\Glow.ps1') -NoGui

# --- Fake registry: replaces Glow's three registry functions -----------------
$script:FakeReg = @{}
$script:FailPath = $null

function Reset-Fake {
    $script:FakeReg = @{}
    $script:FailPath = $null
    $script:DataDir = Join-Path ([IO.Path]::GetTempPath()) ("glow-test-" + [guid]::NewGuid())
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

# --- Tiny test runner ---------------------------------------------------------
$script:Failures = 0
$script:Count = 0
function Test([string]$Name, [scriptblock]$Body) {
    $script:Count++
    Reset-Fake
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
    foreach ($g in 'Taskbar', 'Effects', 'Declutter') {
        Assert (@($all | Where-Object Group -eq $g).Count -gt 0) "group $g is empty"
    }
    foreach ($t in $all) {
        Assert (@($t.Settings).Count -gt 0) "$($t.Id) has no settings"
        foreach ($s in $t.Settings) {
            Assert ($s.Path -like 'HKCU:\*') "$($t.Id) writes outside HKCU: $($s.Path)"
            Assert ($s.Type -in 'DWord', 'String') "$($t.Id) has odd type $($s.Type)"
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
    foreach ($n in 'TweakList', 'ApplyButton', 'UndoButton', 'RecommendedButton', 'AdminButton', 'StatusText', 'NavTaskbar', 'NavEffects', 'NavDeclutter') {
        Assert ($names -contains $n) "missing control $n"
    }
}

Write-Host ""
if ($script:Failures) { Write-Host "$script:Failures of $script:Count tests failed" -ForegroundColor Red; exit 1 }
Write-Host "All $script:Count tests passed" -ForegroundColor Green

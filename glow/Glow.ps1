#Requires -Version 5.1
<#
.SYNOPSIS
    Glow: tidy and restyle the Windows taskbar, Start menu and windows.

.DESCRIPTION
    Shows a window of on/off switches. Glow only changes settings for the
    current user (HKCU), saves the original value of every setting before it
    first changes it, and can put them all back with "Undo all".
    It never touches the wallpaper.

.PARAMETER List
    List every option and whether it is on, without opening the window.

.PARAMETER Recommended
    Switch on the recommended options without opening the window.

.PARAMETER Load
    Apply a setup file saved with "Save setup" or -Save.

.PARAMETER Save
    Save the current setup to a file.

.PARAMETER Undo
    Put every setting Glow changed back the way it was.

.PARAMETER NoRestart
    With -Recommended, -Load or -Undo: don't restart the taskbar afterwards.

.PARAMETER NoGui
    Load Glow's functions without opening the window (used by the tests).

.EXAMPLE
    .\Glow.ps1 -Load '.\My Glow setup.glow.json'
#>
[CmdletBinding()]
param(
    [switch]$List,
    [switch]$Recommended,
    [string]$Load,
    [string]$Save,
    [switch]$Undo,
    [switch]$NoRestart,
    [switch]$NoGui
)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$script:DataDir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Glow'

# ---------------------------------------------------------------------------
# Registry access. Kept to three small functions so the tests can swap them.
# ---------------------------------------------------------------------------

function Get-RegValue {
    param([string]$Path, [string]$Name)
    if (-not (Test-Path -LiteralPath $Path)) {
        return [pscustomobject]@{ Exists = $false; Value = $null; Kind = $null }
    }
    $key = Get-Item -LiteralPath $Path
    if ($key.GetValueNames() -notcontains $Name) {
        return [pscustomobject]@{ Exists = $false; Value = $null; Kind = $null }
    }
    [pscustomobject]@{
        Exists = $true
        Value  = $key.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
        Kind   = $key.GetValueKind($Name).ToString()
    }
}

function Set-RegValue {
    param([string]$Path, [string]$Name, $Value, [string]$Type = 'DWord')
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }
    if ($Name -eq '') {
        # The key's (Default) value.
        Set-Item -LiteralPath $Path -Value $Value
    }
    else {
        New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
    }
}

function Remove-RegValue {
    param([string]$Path, [string]$Name, [string]$CleanupKey)
    if ($CleanupKey) {
        if (Test-Path -LiteralPath $CleanupKey) {
            Remove-Item -LiteralPath $CleanupKey -Recurse -Force
        }
        return
    }
    if (Test-Path -LiteralPath $Path) {
        $key = Get-Item -LiteralPath $Path
        if ($key.GetValueNames() -contains $Name) {
            Remove-ItemProperty -LiteralPath $Path -Name $Name
        }
    }
}

# ---------------------------------------------------------------------------
# The tweaks
# ---------------------------------------------------------------------------

function New-Setting {
    param(
        [string]$Path,
        [string]$Name,
        $On,
        # What Windows does when the value is missing; $null means "turning
        # the tweak off removes the value".
        $Default,
        [string]$Type = 'DWord',
        [string]$CleanupKey = ''
    )
    [pscustomobject]@{
        Path = $Path; Name = $Name; On = $On; Default = $Default
        Type = $Type; CleanupKey = $CleanupKey
    }
}

function New-Tweak {
    param(
        [string]$Id,
        [ValidateSet('Taskbar', 'Effects', 'Declutter')][string]$Group,
        [string]$Title,
        [string]$Description,
        [object[]]$Settings,
        [switch]$Win11Only,
        [switch]$NeedsAdmin,
        [switch]$Recommended,
        [string]$Hint = ''
    )
    [pscustomobject]@{
        Id = $Id; Group = $Group; Title = $Title; Description = $Description
        Settings = $Settings; Win11Only = [bool]$Win11Only; NeedsAdmin = [bool]$NeedsAdmin
        Recommended = [bool]$Recommended; Hint = $Hint
    }
}

function Get-Tweaks {
    $adv     = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    $explorer = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
    $search  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'
    $searchSettings = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings'
    $desktopIcons = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel'
    $theme   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    $dwm     = 'HKCU:\Software\Microsoft\Windows\DWM'
    $cdm     = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    $policy  = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'
    $menuKey = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'

    @(
        # --- Taskbar & Start -------------------------------------------------
        New-Tweak -Id 'taskbar-left' -Group Taskbar -Win11Only `
            -Title 'Move taskbar icons to the left' `
            -Description 'Line the taskbar up on the left, like older versions of Windows.' `
            -Settings @(New-Setting $adv 'TaskbarAl' 0 1)

        New-Tweak -Id 'hide-search' -Group Taskbar -Recommended `
            -Title 'Hide the search box' `
            -Description 'Frees up taskbar space. You can still search by pressing the Windows key and typing.' `
            -Settings @(New-Setting $search 'SearchboxTaskbarMode' 0 1)

        New-Tweak -Id 'hide-taskview' -Group Taskbar -Recommended `
            -Title 'Hide the Task View button' `
            -Description 'Win + Tab still opens Task View.' `
            -Settings @(New-Setting $adv 'ShowTaskViewButton' 0 1)

        New-Tweak -Id 'hide-widgets' -Group Taskbar -Win11Only -Recommended `
            -Title 'Hide the Widgets button' `
            -Description 'Removes the weather and news panel button from the taskbar.' `
            -Hint 'If Windows blocks this, turn Widgets off in Settings > Personalization > Taskbar.' `
            -Settings @(New-Setting $adv 'TaskbarDa' 0 1)

        New-Tweak -Id 'hide-chat' -Group Taskbar -Win11Only -Recommended `
            -Title 'Hide the Chat button' `
            -Description 'Removes the Teams Chat button that some versions of Windows 11 add.' `
            -Settings @(New-Setting $adv 'TaskbarMn' 0 1)

        New-Tweak -Id 'hide-copilot' -Group Taskbar -Win11Only -Recommended `
            -Title 'Hide the Copilot button' `
            -Description 'Removes the Copilot button from the taskbar.' `
            -Settings @(New-Setting $adv 'ShowCopilotButton' 0 1)

        New-Tweak -Id 'taskbar-never-combine' -Group Taskbar `
            -Title 'Show labels, never combine' `
            -Description 'Each open window gets its own taskbar button with its name. Windows 11 needs version 23H2 or newer.' `
            -Settings @(New-Setting $adv 'TaskbarGlomLevel' 2 0)

        New-Tweak -Id 'clock-seconds' -Group Taskbar `
            -Title 'Show seconds on the clock' `
            -Description 'The taskbar clock shows seconds too.' `
            -Settings @(New-Setting $adv 'ShowSecondsInSystemClock' 1 0)

        New-Tweak -Id 'taskbar-end-task' -Group Taskbar -Win11Only `
            -Title 'End task from the taskbar' `
            -Description 'Right-click an app on the taskbar to close it when it is stuck. Windows 11 version 23H2 or newer.' `
            -Settings @(New-Setting "$adv\TaskbarDeveloperSettings" 'TaskbarEndTask' 1 0)

        New-Tweak -Id 'start-more-pins' -Group Taskbar -Win11Only -Recommended `
            -Title 'Show more pinned apps in Start' `
            -Description 'Gives your pinned apps more room in the Start menu.' `
            -Settings @(New-Setting $adv 'Start_Layout' 1 0)

        New-Tweak -Id 'start-no-recommended' -Group Taskbar -Win11Only -Recommended `
            -Title 'Hide recommendations in Start' `
            -Description 'Stops Start listing recent files, tips and suggested apps.' `
            -Settings @(
                New-Setting $adv 'Start_TrackDocs' 0 1
                New-Setting $adv 'Start_IrisRecommendations' 0 1
            )

        New-Tweak -Id 'start-no-web' -Group Taskbar -NeedsAdmin `
            -Title 'No web results in Start search' `
            -Description 'Start search shows only your apps, files and settings, not Bing results.' `
            -Settings @(New-Setting $policy 'DisableSearchBoxSuggestions' 1 $null)

        # --- Window effects --------------------------------------------------
        New-Tweak -Id 'dark-mode' -Group Effects -Recommended `
            -Title 'Dark mode' `
            -Description 'Dark taskbar, Start menu, File Explorer and apps.' `
            -Settings @(
                New-Setting $theme 'AppsUseLightTheme' 0 1
                New-Setting $theme 'SystemUsesLightTheme' 0 1
            )

        New-Tweak -Id 'transparency' -Group Effects -Recommended `
            -Title 'Transparency effects' `
            -Description 'See-through, blurred taskbar, Start menu and window backgrounds.' `
            -Settings @(New-Setting $theme 'EnableTransparency' 1 1)

        New-Tweak -Id 'accent-titlebars' -Group Effects -Recommended `
            -Title 'Accent color on title bars and borders' `
            -Description 'Tints the top bar and edge of the active window with your accent color.' `
            -Settings @(New-Setting $dwm 'ColorPrevalence' 1 0)

        New-Tweak -Id 'accent-taskbar' -Group Effects `
            -Title 'Accent color on Start and taskbar' `
            -Description 'Tints the taskbar and Start menu with your accent color. Needs dark mode.' `
            -Settings @(New-Setting $theme 'ColorPrevalence' 1 0)

        # --- Declutter -------------------------------------------------------
        New-Tweak -Id 'hide-desktop-icons' -Group Declutter `
            -Title 'Hide desktop icons' `
            -Description 'A clean desktop that shows off your wallpaper. Your files stay in the Desktop folder.' `
            -Settings @(New-Setting $adv 'HideIcons' 1 0)

        New-Tweak -Id 'no-suggestions' -Group Declutter -Recommended `
            -Title 'Stop suggestions and ads' `
            -Description 'No suggested apps in Start, tips popping up, or "finish setting up" nags.' `
            -Settings @(
                New-Setting $cdm 'SystemPaneSuggestionsEnabled' 0 1
                New-Setting $cdm 'SubscribedContent-338388Enabled' 0 1
                New-Setting $cdm 'SubscribedContent-338389Enabled' 0 1
                New-Setting $cdm 'SubscribedContent-353694Enabled' 0 1
                New-Setting $cdm 'SubscribedContent-353696Enabled' 0 1
                New-Setting $cdm 'SoftLandingEnabled' 0 1
            )

        New-Tweak -Id 'no-lockscreen-tips' -Group Declutter -Recommended `
            -Title 'No tips on the lock screen' `
            -Description 'Removes fun facts and tips from the lock screen.' `
            -Settings @(
                New-Setting $cdm 'RotatingLockScreenOverlayEnabled' 0 1
                New-Setting $cdm 'SubscribedContent-338387Enabled' 0 1
            )

        New-Tweak -Id 'no-search-highlights' -Group Declutter -Recommended `
            -Title 'No doodles in the search box' `
            -Description 'Removes the daily pictures, trending searches and highlights from search.' `
            -Settings @(New-Setting $searchSettings 'IsDynamicSearchBoxEnabled' 0 1)

        New-Tweak -Id 'hide-spotlight-icon' -Group Declutter -Win11Only `
            -Title 'Hide "Learn about this picture"' `
            -Description 'Removes the icon Windows Spotlight puts on the desktop.' `
            -Settings @(New-Setting $desktopIcons '{2cc5ca98-6485-489a-920e-b3e88a6ccce3}' 1 0)

        New-Tweak -Id 'explorer-no-recent' -Group Declutter -Recommended `
            -Title 'Hide recent files in File Explorer' `
            -Description 'File Explorer stops listing recent files and frequent folders.' `
            -Settings @(
                New-Setting $explorer 'ShowRecent' 0 1
                New-Setting $explorer 'ShowFrequent' 0 1
            )

        New-Tweak -Id 'explorer-this-pc' -Group Declutter `
            -Title 'Open File Explorer to This PC' `
            -Description 'Start on your drives instead of the Home page.' `
            -Settings @(New-Setting $adv 'LaunchTo' 1 2)

        New-Tweak -Id 'classic-menu' -Group Declutter -Win11Only `
            -Title 'Full right-click menu' `
            -Description 'Right-click shows every option straight away, without "Show more options".' `
            -Settings @(New-Setting "$menuKey\InprocServer32" '' '' $null -Type String -CleanupKey $menuKey)
    )
}

# ---------------------------------------------------------------------------
# State, apply and undo
# ---------------------------------------------------------------------------

function Get-TweakState {
    param($Tweak)
    foreach ($s in $Tweak.Settings) {
        $cur = Get-RegValue $s.Path $s.Name
        $val = if ($cur.Exists) { $cur.Value } else { $s.Default }
        if ($null -eq $val -or "$val" -ne "$($s.On)") { return $false }
    }
    $true
}

function Set-Tweak {
    param($Tweak, [bool]$Enable)
    $errors = @()
    foreach ($s in $Tweak.Settings) {
        try {
            if ($Enable) {
                Set-RegValue $s.Path $s.Name $s.On $s.Type
            }
            elseif ($null -eq $s.Default) {
                Remove-RegValue $s.Path $s.Name $s.CleanupKey
            }
            else {
                Set-RegValue $s.Path $s.Name $s.Default $s.Type
            }
        }
        catch {
            $errors += "$($Tweak.Title): $($_.Exception.Message)"
        }
    }
    if ($errors -and $Tweak.Hint) { $errors += "  $($Tweak.Hint)" }
    $errors
}

function Get-BackupPath { Join-Path $script:DataDir 'backup.json' }

function Read-Backup {
    $path = Get-BackupPath
    if (-not (Test-Path -LiteralPath $path)) { return @() }
    @(Get-Content -LiteralPath $path -Raw | ConvertFrom-Json)
}

function Test-Backup { Test-Path -LiteralPath (Get-BackupPath) }

# Records the original value of every setting the tweaks touch, the first
# time Glow touches it. Later saves keep those originals.
function Save-Backup {
    param([object[]]$Tweaks)
    $entries = New-Object System.Collections.ArrayList
    $seen = @{}
    foreach ($e in Read-Backup) {
        [void]$entries.Add($e)
        $seen["$($e.Path)|$($e.Name)"] = $true
    }
    foreach ($t in $Tweaks) {
        foreach ($s in $t.Settings) {
            $k = "$($s.Path)|$($s.Name)"
            if ($seen.ContainsKey($k)) { continue }
            $cur = Get-RegValue $s.Path $s.Name
            [void]$entries.Add([pscustomobject]@{
                    Path = $s.Path; Name = $s.Name; Exists = $cur.Exists
                    Value = $cur.Value; Kind = $cur.Kind; CleanupKey = $s.CleanupKey
                })
            $seen[$k] = $true
        }
    }
    if ($entries.Count -eq 0) { return }
    if (-not (Test-Path -LiteralPath $script:DataDir)) {
        New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    }
    ConvertTo-Json -InputObject @($entries) -Depth 5 |
        Set-Content -LiteralPath (Get-BackupPath) -Encoding UTF8
}

# Puts every setting back the way it was before Glow first changed it.
function Restore-Backup {
    $errors = @()
    foreach ($e in Read-Backup) {
        try {
            if ($e.Exists) {
                $v = $e.Value
                if ($e.Kind -eq 'Binary') { $v = [byte[]]@($v) }
                elseif ($e.Kind -eq 'MultiString') { $v = [string[]]@($v) }
                Set-RegValue $e.Path $e.Name $v $e.Kind
            }
            else {
                Remove-RegValue $e.Path $e.Name $e.CleanupKey
            }
        }
        catch {
            $errors += "$($e.Path)\$($e.Name): $($_.Exception.Message)"
        }
    }
    if (-not $errors) { Remove-Item -LiteralPath (Get-BackupPath) -Force -ErrorAction SilentlyContinue }
    $errors
}

# ---------------------------------------------------------------------------
# Applying a set of choices, setup files and the command line
# ---------------------------------------------------------------------------

# Why a tweak can't be used on this PC, or '' when it can.
function Get-Availability {
    param($Tweak, [bool]$IsWin11, [bool]$IsAdmin)
    if ($Tweak.Win11Only -and -not $IsWin11) { return 'Windows 11 only' }
    if ($Tweak.NeedsAdmin -and -not $IsAdmin) { return 'needs administrator' }
    ''
}

# Makes each tweak in $Desired (id -> on/off) match, backing up first.
function Invoke-Changes {
    param([hashtable]$Desired, [bool]$IsWin11, [bool]$IsAdmin)
    $todo = @()
    $skipped = @()
    foreach ($t in Get-Tweaks) {
        if (-not $Desired.ContainsKey($t.Id)) { continue }
        $want = [bool]$Desired[$t.Id]
        if ((Get-TweakState $t) -eq $want) { continue }
        $reason = Get-Availability $t $IsWin11 $IsAdmin
        if ($reason) { $skipped += "$($t.Title) ($reason)"; continue }
        $todo += [pscustomobject]@{ Tweak = $t; Enable = $want }
    }
    $errors = @()
    if ($todo) {
        Save-Backup -Tweaks @($todo | ForEach-Object { $_.Tweak })
        foreach ($c in $todo) { $errors += @(Set-Tweak $c.Tweak $c.Enable) }
    }
    [pscustomobject]@{ Changed = $todo.Count; Errors = $errors; Skipped = $skipped }
}

function Get-CurrentSwitches {
    $switches = [ordered]@{}
    foreach ($t in Get-Tweaks) { $switches[$t.Id] = Get-TweakState $t }
    $switches
}

function Get-RecommendedSwitches {
    $switches = @{}
    foreach ($t in Get-Tweaks) { if ($t.Recommended) { $switches[$t.Id] = $true } }
    $switches
}

function Export-GlowProfile {
    param([string]$Path, [System.Collections.IDictionary]$Switches)
    $data = [ordered]@{ app = 'Glow'; version = 1; switches = $Switches }
    ConvertTo-Json -InputObject $data -Depth 3 | Set-Content -LiteralPath $Path -Encoding UTF8
}

# Reads a setup file. Returns the switches it sets, plus any names Glow
# doesn't know (from a newer or edited file), which are ignored.
function Import-GlowProfile {
    param([string]$Path)
    $data = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    if (-not $data -or
        $data.PSObject.Properties.Name -notcontains 'app' -or
        $data.PSObject.Properties.Name -notcontains 'switches' -or
        $data.app -ne 'Glow') {
        throw "This isn't a Glow setup file."
    }
    $known = @{}
    foreach ($t in Get-Tweaks) { $known[$t.Id] = $true }
    $switches = @{}
    $unknown = @()
    foreach ($p in $data.switches.PSObject.Properties) {
        if ($known.ContainsKey($p.Name) -and $p.Value -is [bool]) { $switches[$p.Name] = $p.Value }
        else { $unknown += $p.Name }
    }
    [pscustomobject]@{ Switches = $switches; Unknown = $unknown }
}

# Runs Glow without the window. Returns the exit code.
function Invoke-GlowCommand {
    param(
        [switch]$List, [switch]$Recommended, [string]$Load, [string]$Save,
        [switch]$Undo, [switch]$NoRestart
    )
    $isWin11 = (Get-WindowsBuild) -ge 22000
    $isAdmin = Test-IsAdmin

    if ($List) {
        foreach ($t in Get-Tweaks) {
            $state = if (Get-TweakState $t) { 'on ' } else { 'off' }
            $line = '{0}  {1,-24} {2}' -f $state, $t.Id, $t.Title
            $note = Get-Availability $t $isWin11 $isAdmin
            if ($note) { $line += "  ($note)" }
            Write-Host $line
        }
        return 0
    }

    if ($Save) {
        Export-GlowProfile -Path $Save -Switches (Get-CurrentSwitches)
        Write-Host "Saved your current setup to $Save"
        return 0
    }

    if ($Undo) {
        if (-not (Test-Backup)) { Write-Host 'Nothing to undo.'; return 0 }
        $errors = @(Restore-Backup)
        if (-not $NoRestart) { Restart-Explorer }
        if ($errors) { foreach ($e in $errors) { Write-Warning $e }; return 1 }
        Write-Host 'Everything is back the way it was.'
        return 0
    }

    $desired = @{}
    if ($Recommended) { $desired = Get-RecommendedSwitches }
    if ($Load) {
        $file = Import-GlowProfile -Path $Load
        foreach ($u in $file.Unknown) { Write-Warning "Ignoring unknown option '$u' in $Load" }
        foreach ($k in $file.Switches.Keys) { $desired[$k] = $file.Switches[$k] }
    }
    $result = Invoke-Changes -Desired $desired -IsWin11 $isWin11 -IsAdmin $isAdmin
    foreach ($s in $result.Skipped) { Write-Warning "Skipped $s" }
    foreach ($e in $result.Errors) { Write-Warning $e }
    if ($result.Changed -and -not $NoRestart) { Restart-Explorer }
    $plural = if ($result.Changed -eq 1) { '' } else { 's' }
    Write-Host "Applied $($result.Changed) change$plural."
    if ($result.Errors) { return 1 }
    0
}

# ---------------------------------------------------------------------------
# Windows helpers
# ---------------------------------------------------------------------------

function Get-WindowsBuild {
    try {
        [int](Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuildNumber
    }
    catch { [Environment]::OSVersion.Version.Build }
}

function Test-IsAdmin {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        (New-Object Security.Principal.WindowsPrincipal $id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    }
    catch { $false }
}

# The taskbar only picks up most of these settings when Explorer restarts.
function Restart-Explorer {
    Get-Process -Name explorer -ErrorAction SilentlyContinue | Stop-Process -Force
    # Windows normally restarts Explorer by itself; give it a few seconds.
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 250
        if (Get-Process -Name explorer -ErrorAction SilentlyContinue) { return }
    }
    # Starting it from an elevated Glow would run the desktop as admin, so
    # only do that when Glow isn't elevated.
    if (-not (Test-IsAdmin)) { Start-Process explorer.exe }
}

# ---------------------------------------------------------------------------
# The window
# ---------------------------------------------------------------------------

function Get-WindowXaml {
    @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Glow" Width="760" Height="700" MinWidth="600" MinHeight="500"
        WindowStartupLocation="CenterScreen" Background="#14141C" Foreground="#ECECF4"
        FontFamily="Segoe UI" FontSize="13" UseLayoutRounding="True">
  <Window.Resources>
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Width="44" Height="22" Background="Transparent">
              <Border x:Name="Track" CornerRadius="11" Background="#2C2C3C" BorderBrush="#55556E" BorderThickness="1"/>
              <Ellipse x:Name="Knob" Width="14" Height="14" Fill="#B8B8CC" HorizontalAlignment="Left" Margin="4,0,0,0"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Track" Property="Background" Value="#7C6CF2"/>
                <Setter TargetName="Track" Property="BorderBrush" Value="#7C6CF2"/>
                <Setter TargetName="Knob" Property="Fill" Value="White"/>
                <Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
                <Setter TargetName="Knob" Property="Margin" Value="0,0,4,0"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.35"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="NavButton" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#A8A8BC"/>
      <Setter Property="Margin" Value="0,0,8,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="Bd" CornerRadius="16" Padding="16,7" Background="Transparent" BorderBrush="#33334A" BorderThickness="1">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="#55556E"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#2E2A55"/>
                <Setter TargetName="Bd" Property="BorderBrush" Value="#7C6CF2"/>
                <Setter Property="Foreground" Value="White"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="BaseButton" TargetType="Button">
      <Setter Property="Foreground" Value="#ECECF4"/>
      <Setter Property="Background" Value="#262634"/>
      <Setter Property="Padding" Value="16,9"/>
      <Setter Property="Margin" Value="8,0,0,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="Opacity" Value="0.85"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="Bd" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="PrimaryButton" TargetType="Button" BasedOn="{StaticResource BaseButton}">
      <Setter Property="Background" Value="#7C6CF2"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
  </Window.Resources>

  <Grid Margin="28,22,28,20">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <Grid Grid.Row="0">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition Width="Auto"/>
      </Grid.ColumnDefinitions>
      <StackPanel Grid.Column="0">
        <TextBlock Text="Glow" FontSize="30" FontWeight="SemiBold"/>
        <TextBlock Text="Switch on what you like, then click Apply. Undo all puts everything back."
                   Foreground="#A8A8BC" Margin="0,2,0,0" TextWrapping="Wrap"/>
      </StackPanel>
      <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Top" Margin="12,8,0,0">
        <Button x:Name="LoadButton" Style="{StaticResource BaseButton}" Content="Load setup"/>
        <Button x:Name="SaveButton" Style="{StaticResource BaseButton}" Content="Save setup"/>
      </StackPanel>
    </Grid>

    <StackPanel Grid.Row="1" Orientation="Horizontal" Margin="0,18,0,14">
      <RadioButton x:Name="NavTaskbar" Style="{StaticResource NavButton}" Content="Taskbar &amp; Start" IsChecked="True"/>
      <RadioButton x:Name="NavEffects" Style="{StaticResource NavButton}" Content="Window effects"/>
      <RadioButton x:Name="NavDeclutter" Style="{StaticResource NavButton}" Content="Declutter"/>
    </StackPanel>

    <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto" Padding="0,0,6,0">
      <StackPanel x:Name="TweakList"/>
    </ScrollViewer>

    <Grid Grid.Row="3" Margin="0,16,0,0">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition Width="Auto"/>
      </Grid.ColumnDefinitions>
      <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,12,0">
        <TextBlock x:Name="StatusText" TextWrapping="Wrap" Foreground="#ECECF4"/>
        <TextBlock Text="Applying restarts the taskbar, so open File Explorer windows will close."
                   Foreground="#7A7A90" FontSize="11" TextWrapping="Wrap" Margin="0,2,0,0"/>
      </StackPanel>
      <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
        <Button x:Name="AdminButton" Style="{StaticResource BaseButton}" Content="Run as admin" Visibility="Collapsed"/>
        <Button x:Name="RecommendedButton" Style="{StaticResource BaseButton}" Content="Recommended"/>
        <Button x:Name="UndoButton" Style="{StaticResource BaseButton}" Content="Undo all"/>
        <Button x:Name="ApplyButton" Style="{StaticResource PrimaryButton}" Content="Apply"/>
      </StackPanel>
    </Grid>
  </Grid>
</Window>
'@
}

function ConvertTo-Brush([string]$Color) {
    (New-Object Windows.Media.BrushConverter).ConvertFromString($Color)
}

function New-TweakRow {
    param($Window, $Tweak, [string]$Unavailable)

    $title = New-Object Windows.Controls.TextBlock
    $title.Text = $Tweak.Title
    $title.FontSize = 14
    $title.FontWeight = [Windows.FontWeights]::SemiBold
    $title.TextWrapping = 'Wrap'

    $desc = New-Object Windows.Controls.TextBlock
    $desc.Text = if ($Unavailable) { "$($Tweak.Description) ($Unavailable)" } else { $Tweak.Description }
    $desc.Foreground = ConvertTo-Brush '#9A9AB0'
    $desc.FontSize = 12
    $desc.TextWrapping = 'Wrap'
    $desc.Margin = '0,3,0,0'

    $text = New-Object Windows.Controls.StackPanel
    $text.Margin = '0,0,16,0'
    [void]$text.Children.Add($title)
    [void]$text.Children.Add($desc)

    $switch = New-Object Windows.Controls.CheckBox
    $switch.Style = $Window.FindResource('Switch')
    $switch.VerticalAlignment = 'Center'
    $switch.IsEnabled = -not $Unavailable
    [Windows.Controls.Grid]::SetColumn($switch, 1)

    $grid = New-Object Windows.Controls.Grid
    $c0 = New-Object Windows.Controls.ColumnDefinition
    $c0.Width = '*'
    $c1 = New-Object Windows.Controls.ColumnDefinition
    $c1.Width = 'Auto'
    [void]$grid.ColumnDefinitions.Add($c0)
    [void]$grid.ColumnDefinitions.Add($c1)
    [void]$grid.Children.Add($text)
    [void]$grid.Children.Add($switch)

    $card = New-Object Windows.Controls.Border
    $card.CornerRadius = '10'
    $card.Background = ConvertTo-Brush '#1E1E2A'
    $card.BorderBrush = ConvertTo-Brush '#2A2A3A'
    $card.BorderThickness = '1'
    $card.Padding = '16,12'
    $card.Margin = '0,0,0,8'
    $card.Child = $grid
    $card.Tag = $switch
    if (-not $Unavailable) { $card.Cursor = 'Hand' }

    # Clicking anywhere on the card flips the switch.
    $card.Add_MouseLeftButtonUp({
            param($src, $e)
            $sw = $src.Tag
            if ($sw.IsEnabled) { $sw.IsChecked = -not [bool]$sw.IsChecked }
        })

    [pscustomobject]@{ Tweak = $Tweak; Card = $card; Switch = $switch; IsOn = $false }
}

function Update-Rows {
    foreach ($r in $script:Rows) {
        $r.IsOn = Get-TweakState $r.Tweak
        $r.Switch.IsChecked = $r.IsOn
    }
    Update-Buttons
}

function Get-PendingRows {
    @($script:Rows | Where-Object { $_.Switch.IsEnabled -and ([bool]$_.Switch.IsChecked -ne $_.IsOn) })
}

function Update-Buttons {
    $n = (Get-PendingRows).Count
    $script:ApplyButton.IsEnabled = $n -gt 0
    $script:ApplyButton.Content = if ($n -eq 0) { 'Apply' } elseif ($n -eq 1) { 'Apply 1 change' } else { "Apply $n changes" }
    $script:UndoButton.IsEnabled = Test-Backup
}

function Show-Group([string]$Group) {
    foreach ($r in $script:Rows) {
        $r.Card.Visibility = if ($r.Tweak.Group -eq $Group) { 'Visible' } else { 'Collapsed' }
    }
}

function Set-Status([string]$Text) { $script:StatusText.Text = $Text }

function Invoke-Apply {
    $pending = Get-PendingRows
    if (-not $pending) { return }
    $desired = @{}
    foreach ($r in $pending) { $desired[$r.Tweak.Id] = [bool]$r.Switch.IsChecked }
    $script:Window.Cursor = 'Wait'
    try {
        $result = Invoke-Changes -Desired $desired -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin
        if ($result.Changed) { Restart-Explorer }
        Update-Rows
        if ($result.Errors) {
            Set-Status ("Done, but some changes didn't stick:`n" + ($result.Errors -join "`n"))
        }
        else {
            $n = $result.Changed
            Set-Status ("Done! Applied $n change" + $(if ($n -ne 1) { 's' }) + '.')
        }
    }
    catch {
        Set-Status "Something went wrong: $($_.Exception.Message)"
    }
    finally {
        $script:Window.Cursor = $null
        $script:Window.Activate() | Out-Null
    }
}

function Invoke-Undo {
    $answer = [Windows.MessageBox]::Show(
        'Put every setting Glow changed back the way it was before you first used Glow?',
        'Undo all', 'YesNo', 'Question')
    if ($answer -ne 'Yes') { return }
    $script:Window.Cursor = 'Wait'
    try {
        $errors = @(Restore-Backup)
        Restart-Explorer
        Update-Rows
        if ($errors) { Set-Status ("Some settings couldn't be put back:`n" + ($errors -join "`n")) }
        else { Set-Status 'Everything is back the way it was.' }
    }
    finally {
        $script:Window.Cursor = $null
        $script:Window.Activate() | Out-Null
    }
}

function Invoke-Recommended {
    foreach ($r in $script:Rows) {
        if ($r.Switch.IsEnabled -and $r.Tweak.Recommended) { $r.Switch.IsChecked = $true }
    }
    Set-Status 'Recommended options are switched on. Click Apply to use them.'
}

$script:SetupFilter = 'Glow setup (*.glow.json)|*.glow.json|All files (*.*)|*.*'

function Invoke-SaveSetup {
    $dlg = New-Object Microsoft.Win32.SaveFileDialog
    $dlg.Filter = $script:SetupFilter
    $dlg.FileName = 'My Glow setup.glow.json'
    if (-not $dlg.ShowDialog($script:Window)) { return }
    $switches = [ordered]@{}
    foreach ($r in $script:Rows) { $switches[$r.Tweak.Id] = [bool]$r.Switch.IsChecked }
    try {
        Export-GlowProfile -Path $dlg.FileName -Switches $switches
        Set-Status "Saved your setup to $($dlg.FileName)."
    }
    catch { Set-Status "Couldn't save your setup: $($_.Exception.Message)" }
}

function Invoke-LoadSetup {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = $script:SetupFilter
    if (-not $dlg.ShowDialog($script:Window)) { return }
    try { $file = Import-GlowProfile -Path $dlg.FileName }
    catch { Set-Status "Couldn't load that file: $($_.Exception.Message)"; return }
    $skipped = @()
    foreach ($r in $script:Rows) {
        if (-not $file.Switches.ContainsKey($r.Tweak.Id)) { continue }
        $want = $file.Switches[$r.Tweak.Id]
        if ($r.Switch.IsEnabled) { $r.Switch.IsChecked = $want }
        elseif ($want -ne $r.IsOn) { $skipped += $r.Tweak.Title }
    }
    $msg = "Loaded $([IO.Path]::GetFileName($dlg.FileName)). Click Apply to use it."
    if ($skipped) { $msg += "`nNot available on this PC: " + ($skipped -join ', ') }
    if ($file.Unknown) { $msg += "`nIgnored options this version of Glow doesn't know: " + ($file.Unknown -join ', ') }
    Set-Status $msg
}

function Restart-AsAdmin {
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
    try {
        Start-Process powershell.exe -Verb RunAs -ArgumentList $argList
        $script:Window.Close()
    }
    catch {
        Set-Status 'Glow was not restarted as administrator.'
    }
}

function Enable-DarkTitleBar($Window) {
    try {
        if (-not ('GlowNative.Dwm' -as [type])) {
            Add-Type -Namespace GlowNative -Name Dwm -MemberDefinition @'
[DllImport("dwmapi.dll")]
public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);
'@
        }
        $handle = (New-Object Windows.Interop.WindowInteropHelper $Window).Handle
        $on = 1
        [void][GlowNative.Dwm]::DwmSetWindowAttribute($handle, 20, [ref]$on, 4)
    }
    catch { }
}

function Show-GlowWindow {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    $script:Window = [Windows.Markup.XamlReader]::Parse((Get-WindowXaml))
    $script:ApplyButton = $script:Window.FindName('ApplyButton')
    $script:UndoButton = $script:Window.FindName('UndoButton')
    $script:StatusText = $script:Window.FindName('StatusText')
    $adminButton = $script:Window.FindName('AdminButton')
    $list = $script:Window.FindName('TweakList')

    $script:IsWin11 = (Get-WindowsBuild) -ge 22000
    $script:IsAdmin = Test-IsAdmin
    $isAdmin = $script:IsAdmin

    $script:Rows = @()
    foreach ($t in Get-Tweaks) {
        $unavailable = Get-Availability $t $script:IsWin11 $isAdmin
        if ($unavailable -eq 'needs administrator') { $unavailable = 'click Run as admin to use this' }
        $row = New-TweakRow -Window $script:Window -Tweak $t -Unavailable $unavailable
        $row.Switch.Add_Checked({ Update-Buttons })
        $row.Switch.Add_Unchecked({ Update-Buttons })
        [void]$list.Children.Add($row.Card)
        $script:Rows += $row
    }

    if (-not $isAdmin -and ($script:Rows | Where-Object { $_.Tweak.NeedsAdmin })) {
        $adminButton.Visibility = 'Visible'
    }

    $script:Window.FindName('NavTaskbar').Add_Checked({ Show-Group 'Taskbar' })
    $script:Window.FindName('NavEffects').Add_Checked({ Show-Group 'Effects' })
    $script:Window.FindName('NavDeclutter').Add_Checked({ Show-Group 'Declutter' })
    $script:ApplyButton.Add_Click({ Invoke-Apply })
    $script:UndoButton.Add_Click({ Invoke-Undo })
    $script:Window.FindName('RecommendedButton').Add_Click({ Invoke-Recommended })
    $adminButton.Add_Click({ Restart-AsAdmin })
    $script:Window.FindName('SaveButton').Add_Click({ Invoke-SaveSetup })
    $script:Window.FindName('LoadButton').Add_Click({ Invoke-LoadSetup })
    $script:Window.Add_SourceInitialized({ param($src, $e) Enable-DarkTitleBar $src })

    Update-Rows
    Show-Group 'Taskbar'
    Set-Status ''
    [void]$script:Window.ShowDialog()
}

# ---------------------------------------------------------------------------
# Start
# ---------------------------------------------------------------------------

if ($NoGui) { return }

if ($env:OS -ne 'Windows_NT') {
    Write-Error 'Glow only runs on Windows.'
    return
}

if ($List -or $Recommended -or $Load -or $Save -or $Undo) {
    exit (Invoke-GlowCommand -List:$List -Recommended:$Recommended -Load $Load -Save $Save -Undo:$Undo -NoRestart:$NoRestart)
}

# WPF needs a single-threaded apartment; relaunch if this host isn't one.
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
    return
}

try {
    Show-GlowWindow
}
catch {
    Add-Type -AssemblyName PresentationFramework
    [void][Windows.MessageBox]::Show("Glow hit a problem and has to close:`n`n$($_.Exception.Message)", 'Glow', 'OK', 'Error')
}

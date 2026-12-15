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

.PARAMETER Accent
    Set the accent color, as a hex code like #7C6CF2.

.PARAMETER Look
    Apply one of the ready-made looks: clean, midnight, wallpaper or classic.

.PARAMETER On
    Switch on options by id (see -List), e.g. -On dark-mode,clock-seconds

.PARAMETER Off
    Switch off options by id.

.PARAMETER Schedule
    Dark mode schedule: '19:00-07:00' for dark from 19:00 and light from
    07:00, or 'off'.

.PARAMETER ApplySchedule
    Set dark or light mode for the current time (Windows runs this).

.PARAMETER GameSession
    'start' switches on the Max FPS options and remembers how they were;
    'stop' puts them back; 'toggle' does whichever fits.

.PARAMETER Checkup
    Look for things that slow games down on this PC.

.PARAMETER Toggle
    Switch options to the opposite of how they are now, e.g. -Toggle dark-mode

.PARAMETER FastGpu
    Run a game on the high performance graphics card, e.g.
    -FastGpu 'C:\Games\Game.exe'.

.PARAMETER NormalGpu
    Let Windows pick the graphics card for that game again.

.PARAMETER Reset
    Put options back the way they were before Glow changed them, by id,
    e.g. -Reset taskbar-left. Undo all does this for everything.

.PARAMETER Update
    Check GitHub for a newer Glow and install it.

.PARAMETER Keep
    'on' re-applies your current setup each time you sign in, in case a
    Windows update reset something; 'off' stops that; 'now' re-applies it
    straight away (Windows runs this).

.PARAMETER Undo
    Put every setting Glow changed back the way it was, and turn off the
    dark mode schedule.

.PARAMETER Glass
    How see-through the clear glass taskbar is: clear, frosted, milky or sunset.
    Switches the glass taskbar on.

.PARAMETER Share
    Print a setup code for your current setup, to paste to a friend. Load it
    with -Load followed by the code.

.PARAMETER Play
    Play a game with the Max FPS options on: starts a game session, starts
    the game, and ends the session when the game is closed.

.PARAMETER RestartTaskbar
    Restart the taskbar (Windows Explorer), to fix a stuck taskbar or Start.

.PARAMETER Cleanup
    Remove the scheduled tasks and Start menu shortcuts Glow made, and leave
    your settings as they are. The uninstaller runs this.

.PARAMETER Clean
    Deletes temporary files, old Windows Update downloads, crash dumps and
    the Recycle Bin (files older than a day; files in use stay).
.PARAMETER RemoveApps
    'list' shows the preinstalled apps Glow can remove that are on this PC;
    names (comma-separated) or 'all' removes them.
.PARAMETER RestorePoint
    Makes a Windows restore point (needs administrator).
.PARAMETER UseLess
    'on' switches off what Windows keeps running in the background (Edge
    preloading, Widgets, Copilot, telemetry, background apps); 'off' puts
    it back; 'status' shows memory use.
.PARAMETER KeepRecycleBin
    With -Clean: leaves the Recycle Bin alone.
.PARAMETER WeeklyClean
    'on' cleans up junk files every Sunday (never the Recycle Bin); 'off' stops it.
.PARAMETER PauseUpdates
    1 to 5 pauses Windows Update for that many weeks; 'off' resumes; 'status'
    shows it. Needs administrator.
.PARAMETER Games
    Lists the Steam and Epic games Glow finds, with the link -Play takes.
.PARAMETER FixGlass
    Checks everything that can stop transparency and the see-through taskbar
    from showing, fixes what Glow can, and prints a report.
.PARAMETER Hogs
    Lists the apps using the most memory and CPU right now.
.PARAMETER SteamOverlay
    'on', 'off' or 'status' for Steam's in-game overlay (Steam restarts).
.PARAMETER UpdateApps
    'list' shows apps with a newer version (winget); ids (comma-separated)
    or 'all' updates them.
.PARAMETER DiskUsage
    Lists the biggest folders.
.PARAMETER StartupReport
    How long Windows took to start and what slowed it (needs administrator).
.PARAMETER OutFile
    With -UpdateApps or -DiskUsage: also writes the result as JSON here.
.PARAMETER Theme
    Glow's own look: 'sunset' (warm amber glass) or 'night' (dark purple).
.PARAMETER Volume
    Sound volume: 0 to 100, 'mute', 'unmute' or 'status'.
.PARAMETER Brightness
    Screen brightness: 0 to 100 or 'status'.
.PARAMETER Media
    What's playing: 'playpause', 'next', 'previous' or 'status'.
.PARAMETER ListApps
    Lists the apps and games the launcher on Home can open.
.PARAMETER Launch
    Opens an app or game by name (part of the name is enough).
.PARAMETER Bluetooth
    'on', 'off' or 'status' for Bluetooth; also shows the Wi-Fi network.
.PARAMETER Power
    'screenshot', 'lock', 'sleep', 'restart' or 'shutdown'.
.PARAMETER Mic
    Microphone: 'mute', 'unmute', 'toggle', 0 to 100 or 'status'.
.PARAMETER Dock
    The glass dock: 'on', 'off', 'start' or 'status'.
.PARAMETER NightLight
    'on', 'off' or 'status' for Windows' night light (warmer screen at night).
.PARAMETER Focus
    'on', 'off' or 'status' for do not disturb (no notification pop-ups).
.PARAMETER Widgets
    Desktop widgets (a glass control centre on the desktop): 'on', 'off', 'start' or 'status'.
.PARAMETER QuickSearch
    The quick search key: 'on', 'off', 'start' or 'status'.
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
    [string]$Accent,
    [string]$Look,
    [string[]]$On,
    [string[]]$Off,
    [string[]]$Toggle,
    [string[]]$Reset,
    [string]$Schedule,
    [switch]$ApplySchedule,
    [string]$GameSession,
    [switch]$Checkup,
    [string]$Keep,
    [switch]$Update,
    [string]$FastGpu,
    [string]$NormalGpu,
    [string]$Glass,
    [switch]$RestartTaskbar,
    [switch]$Share,
    [string]$SaveLook,
    [string]$Play,
    [switch]$Undo,
    [switch]$Cleanup,
    [switch]$Clean,
    [string]$RemoveApps,
    [switch]$RestorePoint,
    [string]$UseLess,
    [switch]$KeepRecycleBin,
    [string]$WeeklyClean,
    [string]$PauseUpdates,
    [switch]$Games,
    [switch]$FixGlass,
    [switch]$Hogs,
    [string]$SteamOverlay,
    [string]$UpdateApps,
    [switch]$DiskUsage,
    [switch]$StartupReport,
    [string]$OutFile,
    [string]$Theme,
    [string]$Volume,
    [string]$Brightness,
    [string]$Media,
    [switch]$ListApps,
    [string]$Launch,
    [string]$Bluetooth,
    [string]$Power,
    [string]$Mic,
    [string]$Dock,
    [string]$NightLight,
    [string]$Focus,
    [string]$QuickSearch,
    [string]$Widgets,
    [switch]$NoRestart,
    [switch]$NoGui
)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$script:DataDir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Glow'
# This file. Updates replace it, and Windows tasks and shortcuts run it.
$script:GlowPath = $PSCommandPath

# Caches and window state. Set here so strict mode never sees them unset.
$script:TweakCache = $null
$script:NativeError = ''
$script:GlassUi = $false
$script:RestartTaskbarCard = $null
$script:KeysCard = $null
$script:AddStartupCard = $null
$script:TtbStatus = $null
$script:TtbReady = $false
$script:AllTweaks = $null
$script:StartupTweaks = @()
$script:StartupLoaded = $false
$script:LooksCache = $null
$script:MyLooksCache = $null
$script:BrushCache = @{}
$script:LookCountText = @{}
$script:InfoCards = @()
$script:ExtraCards = @()
$script:HistoryPanel = $null
$script:HistoryHeaderCount = 0
$script:SessionButton = $null
$script:KeepButton = $null
$script:PageTitle = $null
$script:UpdateTask = $null
$script:UpdateTimer = $null
$script:UpdateReady = $false
$script:UpdateText = $null
$script:UpdateToggle = $null
$script:UpdateRestart = $null
$script:NavButtons = $null
$script:PageDescription = $null
$script:GpuList = $null
$script:CheckupCopy = $null
$script:CheckupText = ''
$script:KeepText = $null
$script:CheckupResults = $null
$script:Batch = 0
$script:ButtonUpdates = 0
$script:HasBackup = $false

# ---------------------------------------------------------------------------
# Registry access. Kept to four small functions so the tests can swap them.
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

function Get-RegValueNames {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return }
    (Get-Item -LiteralPath $Path).GetValueNames()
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
        [string]$CleanupKey = '',
        # For Type BinaryBit: which byte of the binary value, and which bit.
        [int]$Index = -1,
        [int]$Mask = 0,
        # BinaryBit: 'on' means the bit is clear rather than set.
        [switch]$Invert,
        # BinaryBit: the bytes to start from when Windows hasn't made the value.
        [byte[]]$Template = $null,
        # For Type ListItem: the entry inside a 'name=value;name=value;' string.
        [string]$Key = '',
        # What turning the tweak off writes, when Windows' default is the same
        # as 'on' (so writing the default would leave it on).
        $OffValue = $null
    )
    [pscustomobject]@{
        Path = $Path; Name = $Name; On = $On; Default = $Default
        Type = $Type; CleanupKey = $CleanupKey; Index = $Index; Mask = $Mask; Key = $Key
        Invert = [bool]$Invert; Template = $Template; OffValue = $OffValue
    }
}

function New-Tweak {
    param(
        [string]$Id,
        [ValidateSet('Taskbar', 'Effects', 'Declutter', 'Privacy', 'Handy', 'Gaming', 'Startup')][string]$Group,
        [string]$Title,
        [string]$Description,
        [object[]]$Settings,
        [switch]$Win11Only,
        # Windows 11's taskbar ignores it.
        [switch]$Win10Only,
        [switch]$NeedsAdmin,
        [switch]$Recommended,
        # Windows picks this change up without restarting Explorer.
        [switch]$NoRestart,
        [string]$Hint = ''
    )
    [pscustomobject]@{
        Id = $Id; Group = $Group; Title = $Title; Description = $Description
        Settings = $Settings; Win11Only = [bool]$Win11Only; Win10Only = [bool]$Win10Only; NeedsAdmin = [bool]$NeedsAdmin
        Recommended = [bool]$Recommended; NeedsRestart = -not $NoRestart; Hint = $Hint
    }
}

# Every option: the built-in ones, then one per startup app. Built once and
# reused; Reset-StartupApps re-reads the startup apps.
function Get-Tweaks {
    if (-not $script:AllTweaks) { $script:AllTweaks = @(Get-StaticTweaks) + @(Get-StartupTweaks) }
    $script:AllTweaks
}

function Reset-StartupApps {
    $script:StartupLoaded = $false
    $script:AllTweaks = $null
}

# Apps that start when you sign in, for your account. Turning one off is
# what Task Manager's Startup apps page does: a flag Windows checks.
function Get-StartupTweaks {
    if ($script:StartupLoaded) { return $script:StartupTweaks }
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $approved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    $template = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    $list = @()
    foreach ($name in @(Get-RegValueNames $run | Where-Object { $_ } | Sort-Object)) {
        $command = [string](Get-RegValue $run $name).Value
        if ($command.Length -gt 110) { $command = $command.Substring(0, 107) + '...' }
        $list += New-Tweak -Id "startup:$name" -NoRestart -Group Startup -Title $name `
            -Description "Starts with Windows: $command" `
            -Settings @(New-Setting $approved $name 1 1 -Type BinaryBit -Index 0 -Mask 1 -Invert -Template $template)
    }
    $folderApproved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'
    foreach ($file in @(Get-StartupFolderItems | Sort-Object)) {
        $list += New-Tweak -Id "startup-folder:$file" -NoRestart -Group Startup -Title ([IO.Path]::GetFileNameWithoutExtension($file)) `
            -Description "In your Startup folder: $file" `
            -Settings @(New-Setting $folderApproved $file 1 1 -Type BinaryBit -Index 0 -Mask 1 -Invert -Template $template)
    }
    $script:StartupTweaks = $list
    $script:StartupLoaded = $true
    $list
}

# Puts a shortcut to an app in your Startup folder, so it starts when you
# sign in. Returns the new option's id.
function Add-StartupFolderApp([string]$Path) {
    if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { throw "Can't find $Path" }
    $folder = Get-StartupFolder
    $file = [IO.Path]::GetFileNameWithoutExtension($Path) + '.lnk'
    $lnkPath = Join-Path $folder $file
    if (Test-Path -LiteralPath $lnkPath) { throw "$([IO.Path]::GetFileNameWithoutExtension($Path)) is already in your Startup folder." }
    New-StartupShortcut -Path $lnkPath -Target $Path
    Add-HistoryEntry -Source 'Startup' -Items @("Added $([IO.Path]::GetFileNameWithoutExtension($Path)) to startup")
    Reset-StartupApps
    "startup-folder:$file"
}
function Get-StartupFolder { [Environment]::GetFolderPath('Startup') }
function New-StartupShortcut([string]$Path, [string]$Target) {
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($Path)
    $lnk.TargetPath = $Target
    $lnk.WorkingDirectory = Split-Path -Parent $Target
    $lnk.Save()
}

# Shortcuts and files in your own Startup folder (shell:startup).
function Get-StartupFolderItems {
    $folder = Get-StartupFolder
    if (-not $folder -or -not (Test-Path -LiteralPath $folder)) { return }
    Get-ChildItem -LiteralPath $folder -File | Where-Object { $_.Name -ne 'desktop.ini' } | ForEach-Object Name
}

# The built-in options, built once.
function Get-StaticTweaks {
    if ($script:TweakCache) { return $script:TweakCache }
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

    $script:TweakCache = @(
        # --- Taskbar & Start -------------------------------------------------
        New-Tweak -Id 'taskbar-left' -Group Taskbar -Win11Only `
            -Title 'Move taskbar icons to the left' `
            -Description 'Line the taskbar up on the left, like older versions of Windows.' `
            -Settings @(New-Setting $adv 'TaskbarAl' 0 1)

        New-Tweak -Id 'taskbar-one-screen' -Group Taskbar `
            -Title 'Taskbar only on the main screen' `
            -Description 'With more than one screen, the others stay clear for games, videos or your wallpaper. Does nothing with one screen.' `
            -Settings @(New-Setting $adv 'MMTaskbarEnabled' 0 1)

        New-Tweak -Id 'taskbar-autohide' -Group Taskbar `
            -Title 'Auto-hide the taskbar' `
            -Description 'The taskbar slides away until you move the mouse to the bottom of the screen, so your wallpaper fills it.' `
            -Hint 'If this did not work, turn on "Automatically hide the taskbar" in Settings > Personalization > Taskbar.' `
            -Settings @(New-Setting "$explorer\StuckRects3" 'Settings' 1 0 -Type BinaryBit -Index 8 -Mask 1)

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

        New-Tweak -Id 'hide-badges' -Group Taskbar -Win11Only `
            -Title 'Hide badges on taskbar apps' `
            -Description 'No unread counts or alert dots on taskbar icons.' `
            -Settings @(New-Setting $adv 'TaskbarBadges' 0 1)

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

        New-Tweak -Id 'taskbar-no-show-desktop' -Group Taskbar -Win11Only `
            -Title 'No show-desktop corner' `
            -Description 'Clicking the far right end of the taskbar no longer hides all your windows. Handy if you hit it by accident mid-game. Win+D still shows the desktop.' `
            -Settings @(New-Setting $adv 'TaskbarSd' 0 1)

        New-Tweak -Id 'taskbar-end-task' -Group Taskbar -Win11Only `
            -Title 'End task from the taskbar' `
            -Description 'Right-click an app on the taskbar to close it when it is stuck. Windows 11 version 23H2 or newer.' `
            -Settings @(New-Setting "$adv\TaskbarDeveloperSettings" 'TaskbarEndTask' 1 0)

        New-Tweak -Id 'start-more-pins' -Group Taskbar -Win11Only -Recommended `
            -Title 'Show more pinned apps in Start' `
            -Description 'Gives your pinned apps more room in the Start menu.' `
            -Settings @(New-Setting $adv 'Start_Layout' 1 0)

        New-Tweak -Id 'start-no-most-used' -Group Taskbar `
            -Title 'No most used apps in Start' `
            -Description "Start stops listing the apps you use most, so it only shows what you've chosen." `
            -Settings @(New-Setting $adv 'Start_TrackProgs' 0 1)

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
        New-Tweak -Id 'dark-mode' -NoRestart -Group Effects -Recommended `
            -Title 'Dark mode' `
            -Description 'Dark taskbar, Start menu, File Explorer and apps.' `
            -Settings @(
                New-Setting $theme 'AppsUseLightTheme' 0 1
                New-Setting $theme 'SystemUsesLightTheme' 0 1
            )

        New-Tweak -Id 'transparency' -NoRestart -Group Effects -Recommended `
            -Title 'Transparency effects' `
            -Description 'See-through, blurred taskbar, Start menu and window backgrounds.' `
            -Settings @(New-Setting $theme 'EnableTransparency' 1 1 -OffValue 0)

        New-Tweak -Id 'glass-taskbar' -Group Effects -Win10Only `
            -Title 'Clear glass taskbar' `
            -Description 'Windows 10: a clearer, frosted-glass taskbar that lets your wallpaper shine through, like the glass on a phone. Needs Transparency effects. On Windows 11, use See-through taskbar below.' `
            -Settings @(New-Setting $adv 'TaskbarAcrylicOpacity' (Get-GlassStrength).Value $null)

        New-Tweak -Id 'accent-titlebars' -NoRestart -Group Effects -Recommended `
            -Title 'Accent color on title bars and borders' `
            -Description 'Tints the top bar and edge of the active window with your accent color.' `
            -Settings @(New-Setting $dwm 'ColorPrevalence' 1 0)

        New-Tweak -Id 'faster-menus' -NoRestart -Group Effects `
            -Title 'Snappier menus' `
            -Description 'Menus open faster when you hover over them. Takes effect after you sign out and back in.' `
            -Settings @(New-Setting 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' '100' '400' -Type String)

        New-Tweak -Id 'fewer-animations' -Group Effects `
            -Title 'Fewer animations' `
            -Description 'Windows minimize, restore and open on the taskbar straight away instead of sliding. Feels snappier, especially on slower PCs. Fully takes effect after you sign out and back in.' `
            -Settings @(
                New-Setting $adv 'TaskbarAnimations' 0 1
                New-Setting 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' '0' '1' -Type String
            )

        New-Tweak -Id 'always-scrollbars' -NoRestart -Win11Only -Group Effects `
            -Title 'Always show scrollbars' `
            -Description "Scrollbars stay full size instead of shrinking to a thin line when you're not using them, so they're easier to see and grab. Takes effect in apps you open afterwards." `
            -Settings @(New-Setting 'HKCU:\Control Panel\Accessibility' 'DynamicScrollbars' 0 1)

        New-Tweak -Id 'skip-lock-screen' -NoRestart -NeedsAdmin -Group Effects `
            -Title 'Skip the lock screen' `
            -Description 'Go straight to the sign-in box, without first swiping away the lock screen picture. Takes effect the next time you lock or sign in.' `
            -Settings @(New-Setting 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization' 'NoLockScreen' 1 $null)

        New-Tweak -Id 'faster-previews' -Group Effects `
            -Title 'Faster taskbar previews' `
            -Description 'Window previews pop up as soon as you point at a taskbar button, instead of after a short wait.' `
            -Settings @(New-Setting $adv 'ExtendedUIHoverTime' 50 $null)

        New-Tweak -Id 'classic-alt-tab' -Group Effects `
            -Title 'Classic Alt+Tab' `
            -Description 'Alt+Tab shows a small row of app icons, like older Windows, instead of big window previews. Quicker to read at a glance.' `
            -Settings @(New-Setting $explorer 'AltTabSettings' 1 $null)

        New-Tweak -Id 'sharp-sign-in' -NoRestart -NeedsAdmin -Group Effects `
            -Title 'Sharp sign-in screen' `
            -Description 'The picture behind the password box stays sharp instead of blurred. Takes effect the next time you sign in.' `
            -Settings @(New-Setting 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'DisableAcrylicBackgroundOnLogon' 1 $null)

        New-Tweak -Id 'accent-taskbar' -Group Effects `
            -Title 'Accent color on Start and taskbar' `
            -Description 'Tints the taskbar and Start menu with your accent color. Needs dark mode.' `
            -Settings @(New-Setting $theme 'ColorPrevalence' 1 0)

        # --- Declutter -------------------------------------------------------
        New-Tweak -Id 'hide-recycle-bin' -Group Declutter `
            -Title 'No Recycle Bin on the desktop' `
            -Description 'Keeps the desktop clear. The Recycle Bin is still in File Explorer''s address bar and Start search.' `
            -Settings @(New-Setting $desktopIcons '{645FF040-5081-101B-9F08-00AA002F954E}' 1 0)

        New-Tweak -Id 'hide-desktop-icons' -Group Declutter `
            -Title 'Hide desktop icons' `
            -Description 'A clean desktop that shows off your wallpaper. Your files stay in the Desktop folder.' `
            -Settings @(New-Setting $adv 'HideIcons' 1 0)

        New-Tweak -Id 'no-suggestions' -NoRestart -Group Declutter -Recommended `
            -Title 'Stop suggestions and ads' `
            -Description 'No suggested apps in Start, tips popping up, or "finish setting up" nags.' `
            -Settings @(
                New-Setting $cdm 'SystemPaneSuggestionsEnabled' 0 1
                New-Setting $cdm 'SubscribedContent-338388Enabled' 0 1
                New-Setting $cdm 'SubscribedContent-338389Enabled' 0 1
                New-Setting $cdm 'SubscribedContent-353694Enabled' 0 1
                New-Setting $cdm 'SubscribedContent-353696Enabled' 0 1
                New-Setting 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0 1
                New-Setting $cdm 'SoftLandingEnabled' 0 1
            )

        New-Tweak -Id 'no-lockscreen-tips' -NoRestart -Group Declutter -Recommended `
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

        New-Tweak -Id 'explorer-compact' -Group Declutter -Win11Only `
            -Title 'Compact File Explorer' `
            -Description 'Tighter spacing in File Explorer, so you see more files at once.' `
            -Settings @(New-Setting $adv 'UseCompactMode' 1 0)

        New-Tweak -Id 'show-extensions' -Group Declutter `
            -Title 'Show file extensions' `
            -Description 'See .jpg, .pdf or .exe at the end of file names, so you can tell files apart.' `
            -Settings @(New-Setting $adv 'HideFileExt' 0 1)

        New-Tweak -Id 'no-snap-flyout' -Win11Only -Group Declutter `
            -Title 'No snap layouts pop-up on the maximize button' `
            -Description 'Hovering over a window''s maximize button no longer opens the layouts box. Snapping with the mouse or Windows+arrow keys still works, and Windows+Z still shows the layouts.' `
            -Settings @(New-Setting $adv 'EnableSnapAssistFlyout' 0 1)

        New-Tweak -Id 'no-notification-sounds' -NoRestart -Group Declutter `
            -Title 'Silent notifications' `
            -Description 'Notifications still pop up, without the sound. Handy while you play or watch something. You may need to sign out and back in.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings' 'NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND' 0 $null)

        New-Tweak -Id 'no-explorer-ads' -Group Declutter -Recommended `
            -Title 'No ads in File Explorer' `
            -Description 'Stops the banners at the top of File Explorer that push OneDrive and Microsoft 365.' `
            -Settings @(New-Setting $adv 'ShowSyncProviderNotifications' 0 1)

        New-Tweak -Id 'desktop-this-pc' -Group Declutter `
            -Title 'This PC on the desktop' `
            -Description 'Puts the This PC icon on the desktop, for quick access to your drives. Does nothing while desktop icons are hidden.' `
            -Settings @(New-Setting $desktopIcons '{20D04FE0-3AEA-1069-A2D8-08002B30309D}' 0 1)

        New-Tweak -Id 'show-hidden-files' -Group Declutter `
            -Title 'Show hidden files' `
            -Description 'File Explorer shows hidden files and folders, faded, such as AppData where many games keep saves and settings.' `
            -Settings @(New-Setting $adv 'Hidden' 1 2)

        New-Tweak -Id 'no-shortcut-text' -Group Declutter `
            -Title "No ' - Shortcut' on new shortcuts" `
            -Description "New shortcuts are named just 'Steam' instead of 'Steam - Shortcut'. Shortcuts you already have keep their names." `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates' 'ShortcutNameTemplate' '%s.lnk' $null -Type String)

        New-Tweak -Id 'no-sticky-keys' -NoRestart -Group Declutter `
            -Title 'No Sticky Keys pop-up' `
            -Description 'Pressing Shift five times (easy to do in games) no longer asks about Sticky Keys. Takes effect after you sign out and back in.' `
            -Settings @(New-Setting 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' '510' -Type String)

        New-Tweak -Id 'start-no-account-nags' -Group Declutter -Win11Only `
            -Title 'No account reminders in Start' `
            -Description 'Start stops showing "back up your PC" and Microsoft account reminders next to your name.' `
            -Settings @(New-Setting $adv 'Start_AccountNotifications' 0 1)

        New-Tweak -Id 'explorer-no-gallery' -Group Declutter -Win11Only `
            -Title 'No Gallery in File Explorer' `
            -Description 'Removes Gallery from the left side of File Explorer. Your photos stay in the Pictures folder.' `
            -Settings @(New-Setting "HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}" 'System.IsPinnedToNameSpaceTree' 0 $null -CleanupKey "HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}")

        New-Tweak -Id 'explorer-no-home' -Group Declutter -Win11Only `
            -Title 'No Home in File Explorer' `
            -Description 'Removes Home from the left side of File Explorer, leaving your folders and drives. Goes well with "Open File Explorer to This PC".' `
            -Settings @(New-Setting "HKCU:\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}" 'System.IsPinnedToNameSpaceTree' 0 $null -CleanupKey "HKCU:\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}")

        New-Tweak -Id 'explorer-no-onedrive' -Group Declutter `
            -Title 'No OneDrive in File Explorer' `
            -Description "Removes OneDrive from the left side of File Explorer. OneDrive keeps syncing, and your files stay where they are." `
            -Settings @(New-Setting "HKCU:\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}" 'System.IsPinnedToNameSpaceTree' 0 $null -CleanupKey "HKCU:\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}")

        New-Tweak -Id 'explorer-this-pc' -Group Declutter `
            -Title 'Open File Explorer to This PC' `
            -Description 'Start on your drives instead of the Home page.' `
            -Settings @(New-Setting $adv 'LaunchTo' 1 2)

        New-Tweak -Id 'classic-menu' -Group Declutter -Win11Only `
            -Title 'Full right-click menu' `
            -Description 'Right-click shows every option straight away, without "Show more options".' `
            -Settings @(New-Setting "$menuKey\InprocServer32" '' '' $null -Type String -CleanupKey $menuKey)

        # --- Gaming ----------------------------------------------------------
        New-Tweak -Id 'game-mode' -NoRestart -Group Gaming `
            -Title 'Game Mode' `
            -Description 'Windows gives the game priority and holds back updates and notifications while you play. On by default; this makes sure it is.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1 1)

        New-Tweak -Id 'no-widgets-service' -NoRestart -Win11Only -NeedsAdmin -Group Declutter `
            -Title 'Turn Widgets off completely' `
            -Description "Widgets (the news and weather panel) stops running in the background at all, not just its button, so it uses no memory. Fully takes effect after a restart." `
            -Settings @(New-Setting 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0 $null)

        New-Tweak -Id 'no-copilot' -NoRestart -Win11Only -Group Declutter `
            -Title 'Turn Copilot off' `
            -Description "Switches Windows Copilot off. Newer Windows 11 versions have Copilot as a separate app instead: remove it with Remove preinstalled apps in Handy." `
            -Settings @(New-Setting 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1 $null)

        New-Tweak -Id 'no-telemetry-service' -NoRestart -NeedsAdmin -Group Privacy `
            -Title 'Stop the telemetry service' `
            -Description "Windows' Connected User Experiences and Telemetry service stops running in the background, so it stops collecting and sending usage data and uses no memory. Fully takes effect after a restart." `
            -Settings @(New-Setting 'HKLM:\SYSTEM\CurrentControlSet\Services\DiagTrack' 'Start' 4 2)

        New-Tweak -Id 'no-recall' -NoRestart -Win11Only -NeedsAdmin -Group Privacy `
            -Title 'No Recall snapshots' `
            -Description "Copilot+ PCs: Windows doesn't save pictures of your screen for Recall. Does nothing on other PCs." `
            -Settings @(New-Setting 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1 $null)

        New-Tweak -Id 'no-advertising-id' -NoRestart -Group Privacy -Recommended `
            -Title 'No advertising ID' `
            -Description 'Apps can no longer use an ID Windows gives you to show ads based on what you do across apps.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0 1)

        New-Tweak -Id 'no-tailored-experiences' -NoRestart -Group Privacy -Recommended `
            -Title 'No tips and ads based on your diagnostic data' `
            -Description 'Microsoft stops using the diagnostic data Windows sends to pick tips, ads and recommendations for you.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0 1)

        New-Tweak -Id 'no-language-list' -NoRestart -Group Privacy `
            -Title "Websites can't read your language list" `
            -Description 'Websites get one language instead of your whole list, which makes you a little harder to track. Takes effect in browsers you open afterwards.' `
            -Settings @(New-Setting 'HKCU:\Control Panel\International\User Profile' 'HttpAcceptLanguageOptOut' 1 0)

        New-Tweak -Id 'no-typing-data' -NoRestart -Group Privacy `
            -Title 'Keep your typing and handwriting to yourself' `
            -Description "Windows stops collecting what you type and write to build a personal dictionary. Typing suggestions still work, they just don't learn from you." `
            -Settings @(
                New-Setting 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitTextCollection' 1 0
                New-Setting 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitInkCollection' 1 0
                New-Setting 'HKCU:\Software\Microsoft\Personalization\Settings' 'AcceptedPrivacyPolicy' 0 1
            )

        New-Tweak -Id 'update-hours' -NoRestart -NeedsAdmin -Group Handy `
            -Title 'No update restarts from 8:00 to 2:00' `
            -Description "Windows won't restart to install updates between 8 in the morning and 2 at night, so it doesn't happen mid-game. Updates still install; restarts wait until the night." `
            -Settings @(
                New-Setting 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'ActiveHoursStart' 8 8
                New-Setting 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'ActiveHoursEnd' 2 17
                New-Setting 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'SmartActiveHoursState' 0 $null
            )

        New-Tweak -Id 'drive-letters-first' -Group Handy `
            -Title 'Drive letters first' `
            -Description 'File Explorer shows drives as "C: Windows" instead of "Windows (C:)", so the letter you look for comes first.' `
            -Settings @(New-Setting $explorer 'ShowDriveLettersFirst' 4 $null)

        New-Tweak -Id 'no-snap-bar' -Group Handy -Win11Only `
            -Title 'No snap bar at the top of the screen' `
            -Description "Dragging a window to the top of the screen no longer drops down the snap layouts bar, so you can move windows around freely. Win+Z still shows the layouts." `
            -Settings @(New-Setting $adv 'EnableSnapBar' 0 1)

        New-Tweak -Id 'alt-tab-windows-only' -Group Handy `
            -Title 'Alt+Tab shows only windows' `
            -Description 'No Edge browser tabs mixed in when you switch with Alt+Tab, so you get back to your game or app faster.' `
            -Settings @(New-Setting $adv 'MultiTaskingAltTabFilter' 3 $null)

        New-Tweak -Id 'clipboard-history' -NoRestart -Group Handy `
            -Title 'Clipboard history' `
            -Description 'Press Windows+V to paste anything you copied recently, not just the last thing. Kept on this PC only, and cleared when you restart.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' 1 0)

        New-Tweak -Id 'numlock-on' -NoRestart -Group Handy `
            -Title 'Num Lock on when you sign in' `
            -Description 'The number keys on the right of the keyboard work straight away. Takes effect the next time you sign in.' `
            -Settings @(New-Setting 'HKCU:\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' '0' -Type String)

        New-Tweak -Id 'printscreen-snip' -NoRestart -Group Handy `
            -Title 'Print Screen opens the snipping tool' `
            -Description 'Press Print Screen to pick the part of the screen you want, then paste or save it. You may need to sign out and back in.' `
            -Settings @(New-Setting 'HKCU:\Control Panel\Keyboard' 'PrintScreenKeyForSnippingEnabled' 1 $null)

        New-Tweak -Id 'fast-key-repeat' -NoRestart -Group Handy `
            -Title 'Faster key repeat' `
            -Description 'Holding a key (like Backspace or an arrow) starts repeating sooner. Takes effect after you sign out and back in.' `
            -Settings @(New-Setting 'HKCU:\Control Panel\Keyboard' 'KeyboardDelay' '0' '1' -Type String)

        New-Tweak -Id 'no-update-sharing' -NoRestart -NeedsAdmin -Group Gaming `
            -Title "Don't upload updates to other PCs" `
            -Description 'Windows stops sharing downloaded updates with other people''s PCs over the internet, so it doesn''t use your upload while you play online. Updates still download as normal.' `
            -Settings @(New-Setting 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0 $null)

        New-Tweak -Id 'no-xbox-button' -NoRestart -Group Gaming `
            -Title "Controller's Xbox button doesn't open Game Bar" `
            -Description 'Pressing the Xbox button on a controller no longer pops Game Bar over your game, handy in Steam and launchers that use the button themselves.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\GameBar' 'UseNexusForGameBarEnabled' 0 1)

        New-Tweak -Id 'no-game-recording' -NoRestart -Group Gaming `
            -Title 'No background game recording' `
            -Description 'Stops Xbox Game Bar capturing gameplay in the background, which costs FPS whenever it is on. You can still take screenshots.' `
            -Settings @(
                New-Setting 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0 1
                New-Setting 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0 1
                New-Setting 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'HistoricalCaptureEnabled' 0 0
            )

        New-Tweak -Id 'windowed-games' -NoRestart -Group Gaming -Win11Only `
            -Title 'Optimizations for windowed games' `
            -Description 'Older DirectX games in windowed or borderless mode run with less lag and often more FPS. Takes effect the next time you start a game.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings' '1' '0' -Type ListItem -Key 'SwapEffectUpgradeEnable')

        New-Tweak -Id 'auto-hdr' -NoRestart -Group Gaming -Win11Only `
            -Title 'Auto HDR' `
            -Description 'Older DirectX 11 and 12 games get brighter highlights and richer colors on an HDR screen. Needs HDR switched on in Settings > Display; does nothing otherwise. Takes effect the next time you start a game.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings' '1' '0' -Type ListItem -Key 'AutoHDREnable')

        New-Tweak -Id 'vrr-games' -NoRestart -Group Gaming -Win11Only `
            -Title 'Variable refresh rate for more games' `
            -Description 'On a G-SYNC or FreeSync screen, lets games that do not ask for it use variable refresh rate too: smoother motion without tearing when FPS drops. Does nothing on other screens. Takes effect the next time you start a game.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings' '1' '0' -Type ListItem -Key 'VRROptimizeEnable')

        New-Tweak -Id 'power-plan' -NoRestart -Group Gaming `
            -Title 'High performance power plan' `
            -Description 'Keeps the processor at full speed instead of saving power. Can raise and steady FPS in CPU-heavy games, but uses more power and makes laptops run warmer.' `
            -Hint 'Your PC may only have the Balanced plan (common on laptops). Use Settings > System > Power > Power mode > Best performance instead.' `
            -Settings @(New-Setting 'powercfg' 'active scheme' '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c' '381b4222-f694-41f0-9685-ff5bb260df2e' -Type PowerPlan)

        New-Tweak -Id 'gpu-scheduling' -NoRestart -Group Gaming -NeedsAdmin `
            -Title 'Hardware-accelerated GPU scheduling' `
            -Description 'Lets the graphics card manage its own memory. Helps some games and does nothing for others; needs a recent graphics card and driver. Takes effect after you restart your PC.' `
            -Settings @(New-Setting 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 1)

        New-Tweak -Id 'no-background-apps' -NoRestart -Group Gaming `
            -Title 'Stop apps running in the background' `
            -Description 'Store apps stop running when you are not using them, leaving a little more for games. Newer Windows 11 versions may ignore this.' `
            -Settings @(New-Setting 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled' 1 0)

        New-Tweak -Id 'edge-no-startup-boost' -NoRestart -Group Gaming `
            -Title "Edge doesn't preload when you sign in" `
            -Description "Microsoft Edge stops starting itself in the background at sign-in (Startup boost), so it isn't sitting in memory when you don't use it. Edge opens a moment slower. Edge's settings then say it's managed by your organization: that only means this setting was chosen for it." `
            -Settings @(New-Setting 'HKCU:\Software\Policies\Microsoft\Edge' 'StartupBoostEnabled' 0 $null)

        New-Tweak -Id 'edge-no-background' -NoRestart -Group Gaming `
            -Title 'Edge closes fully when you close it' `
            -Description "Edge stops running in the background after you close its last window, so it gives its memory back. Edge's settings then say it's managed by your organization." `
            -Settings @(New-Setting 'HKCU:\Software\Policies\Microsoft\Edge' 'BackgroundModeEnabled' 0 $null)

        New-Tweak -Id 'no-mouse-acceleration' -NoRestart -Group Gaming `
            -Title 'No mouse acceleration' `
            -Description 'The pointer moves the same distance however fast you move the mouse, for steadier aim. Not an FPS change. Takes effect after you sign out and back in.' `
            -Settings @(
                New-Setting 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0' '1' -Type String
                New-Setting 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '0' '6' -Type String
                New-Setting 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '0' '10' -Type String
            )

        New-Tweak -Id 'startup-no-delay' -NoRestart -Group Startup `
            -Title 'Open startup apps sooner' `
            -Description 'Windows waits about ten seconds after you sign in before opening the apps below. This skips the wait. Takes effect the next time you sign in.' `
            -Settings @(New-Setting "$explorer\Serialize" 'StartupDelayInMSec' 0 $null)
    )
    $script:TweakCache
}

# ---------------------------------------------------------------------------
# State, apply and undo
# ---------------------------------------------------------------------------

# The power plan in use, as a lowercase GUID.
function Get-ActivePowerScheme {
    $out = (powercfg.exe /getactivescheme) -join ' '
    if ($out -match '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}') {
        return $Matches[0].ToLowerInvariant()
    }
    throw "Couldn't read the power plan."
}

function Set-ActivePowerScheme([string]$Guid) {
    $out = powercfg.exe /setactive $Guid 2>&1
    if ($LASTEXITCODE -ne 0) { throw "Windows couldn't switch to that power plan. $out" }
}

# 'a=1;b=2;' <-> ordered name/value pairs.
function ConvertFrom-ListValue([string]$Text) {
    $map = [ordered]@{}
    foreach ($part in "$Text".Split(';')) {
        $i = $part.IndexOf('=')
        if ($i -gt 0) { $map[$part.Substring(0, $i).Trim()] = $part.Substring($i + 1).Trim() }
    }
    $map
}

function ConvertTo-ListValue($Map) {
    -join ($Map.Keys | ForEach-Object { "$_=$($Map[$_]);" })
}

# What a setting holds now, in the shape Get-RegValue returns.
function Get-SettingRaw($Setting) {
    if ($Setting.Type -eq 'PowerPlan') {
        return [pscustomobject]@{ Exists = $true; Value = (Get-ActivePowerScheme); Kind = 'PowerPlan' }
    }
    Get-RegValue $Setting.Path $Setting.Name
}

function Get-TweakState {
    param($Tweak)
    foreach ($s in $Tweak.Settings) {
        if ($s.Type -eq 'PowerPlan') {
            try { if ((Get-ActivePowerScheme) -ne $s.On) { return $false } } catch { return $false }
            continue
        }
        $cur = Get-RegValue $s.Path $s.Name
        if ($s.Type -eq 'ListItem') {
            $map = ConvertFrom-ListValue $(if ($cur.Exists) { [string]$cur.Value } else { '' })
            $val = if ($map.Contains($s.Key)) { $map[$s.Key] } else { $s.Default }
            if ("$val" -ne "$($s.On)") { return $false }
            continue
        }
        if ($s.Type -eq 'BinaryBit') {
            $bytes = if ($cur.Exists) { [byte[]]@($cur.Value) } elseif ($s.Template) { $s.Template } else { $null }
            if (-not $bytes -or $bytes.Count -le $s.Index) { return $false }
            $bitSet = ($bytes[$s.Index] -band $s.Mask) -ne 0
            if ($bitSet -eq $s.Invert) { return $false }
            continue
        }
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
            if ($s.Type -eq 'PowerPlan') {
                Set-ActivePowerScheme $(if ($Enable) { $s.On } else { $s.Default })
            }
            elseif ($s.Type -eq 'ListItem') {
                $cur = Get-RegValue $s.Path $s.Name
                $map = ConvertFrom-ListValue $(if ($cur.Exists) { [string]$cur.Value } else { '' })
                $map[$s.Key] = if ($Enable) { $s.On } else { $s.Default }
                Set-RegValue $s.Path $s.Name (ConvertTo-ListValue $map) 'String'
            }
            elseif ($s.Type -eq 'BinaryBit') {
                $cur = Get-RegValue $s.Path $s.Name
                $bytes = if ($cur.Exists) { [byte[]]@($cur.Value) } elseif ($s.Template) { [byte[]]$s.Template.Clone() } else { $null }
                if (-not $bytes -or $bytes.Count -le $s.Index) {
                    throw "Windows hasn't created this setting yet."
                }
                if ($Enable -xor $s.Invert) { $bytes[$s.Index] = $bytes[$s.Index] -bor $s.Mask }
                else { $bytes[$s.Index] = $bytes[$s.Index] -band (255 - $s.Mask) }
                Set-RegValue $s.Path $s.Name $bytes 'Binary'
            }
            elseif ($Enable) {
                Set-RegValue $s.Path $s.Name $s.On $s.Type
            }
            elseif ($null -ne $s.OffValue) {
                Set-RegValue $s.Path $s.Name $s.OffValue $s.Type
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

# Reads a file holding a JSON array and outputs its items. Windows
# PowerShell 5.1 hands the whole array back as one object, PowerShell 7
# outputs the items; foreach walks both the same way.
function Read-JsonArray([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $data = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    foreach ($item in $data) { $item }
}

function Read-Backup { Read-JsonArray (Get-BackupPath) }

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
            [void]$entries.Add((New-BackupEntry $s))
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

# A record of what a setting holds now, so it can be put back exactly.
# Windows PowerShell 5.1 can save a list as {"value":[...],"Count":n}
# instead of [...]. A fresh copy of the list saves plainly, and reading
# takes either shape, so older backups still work.
function ConvertTo-PlainValue($Value) {
    if ($Value -is [array]) { return ,([object[]]@(foreach ($x in $Value) { $x })) }
    $Value
}
function ConvertFrom-SavedValue($Value) {
    if ($Value -is [psobject] -and $Value.PSObject.Properties.Name -contains 'value' -and
        $Value.PSObject.Properties.Name -contains 'Count') { return ,@($Value.value) }
    $Value
}

function New-BackupEntry($Setting) {
    $cur = Get-SettingRaw $Setting
    [pscustomobject]@{
        Path = $Setting.Path; Name = $Setting.Name; Exists = $cur.Exists
        Value = (ConvertTo-PlainValue $cur.Value); Kind = $cur.Kind; CleanupKey = $Setting.CleanupKey
    }
}

# Puts every setting back the way it was before Glow first changed it.
# Puts one option back the way it was before Glow first changed it, and
# forgets that original so a later change records it afresh. Returns $null
# when Glow never changed it.
function Reset-Tweak($Tweak) {
    $entries = @(Read-Backup)
    $keys = @{}
    foreach ($s in $Tweak.Settings) { $keys["$($s.Path)|$($s.Name)"] = $s }
    $mine = @($entries | Where-Object { $keys.ContainsKey("$($_.Path)|$($_.Name)") })
    if (-not $mine) { return $null }
    $before = Get-TweakState $Tweak
    $errors = @()
    $restored = @()
    foreach ($e in $mine) {
        $setting = $keys["$($e.Path)|$($e.Name)"]
        try {
            if ($setting.Type -eq 'ListItem') {
                # Several options share this value: put back only this one's part.
                $old = ConvertFrom-ListValue $(if ($e.Exists) { [string](ConvertFrom-SavedValue $e.Value) } else { '' })
                $cur = Get-RegValue $setting.Path $setting.Name
                $map = ConvertFrom-ListValue $(if ($cur.Exists) { [string]$cur.Value } else { '' })
                if ($old.Contains($setting.Key)) { $map[$setting.Key] = $old[$setting.Key] } else { $map.Remove($setting.Key) }
                Set-RegValue $setting.Path $setting.Name (ConvertTo-ListValue $map) 'String'
                continue
            }
            $err = @(Restore-Entries @($e))
            if ($err) { $errors += $err } else { $restored += $e }
        }
        catch { $errors += "$($Tweak.Title): $($_.Exception.Message)" }
    }
    if ($restored) {
        $gone = @{}
        foreach ($e in $restored) { $gone["$($e.Path)|$($e.Name)"] = $true }
        Write-Backup @($entries | Where-Object { -not $gone.ContainsKey("$($_.Path)|$($_.Name)") })
    }
    $after = Get-TweakState $Tweak
    if ($after -ne $before) {
        $word = if ($after) { 'on' } else { 'off' }
        Add-HistoryEntry -Source 'Put back' -Items @("$($Tweak.Title): back to how it was before Glow ($word)")
    }
    [pscustomobject]@{ Changed = ($after -ne $before); Errors = $errors; NeedsRestart = ($Tweak.NeedsRestart -and $after -ne $before) }
}

function Write-Backup([object[]]$Entries) {
    if (-not $Entries) { Remove-Item -LiteralPath (Get-BackupPath) -Force -ErrorAction SilentlyContinue; return }
    ConvertTo-Json -InputObject @($Entries) -Depth 5 | Set-Content -LiteralPath (Get-BackupPath) -Encoding UTF8
}

function Restore-Backup {
    $errors = @(Restore-Entries @(Read-Backup))
    if (-not $errors) { Remove-Item -LiteralPath (Get-BackupPath) -Force -ErrorAction SilentlyContinue }
    $errors
}

function Restore-Entries {
    param([object[]]$Entries)
    $errors = @()
    foreach ($e in $Entries) {
        try {
            if ($e.Kind -eq 'PowerPlan') {
                Set-ActivePowerScheme $e.Value
            }
            elseif ($e.Exists) {
                $v = ConvertFrom-SavedValue $e.Value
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
    $errors
}

# ---------------------------------------------------------------------------
# Accent color
# ---------------------------------------------------------------------------

$script:AccentPresets = @(
    '#0078D4', '#7C6CF2', '#8764B8', '#E3008C', '#E81123', '#F7630C',
    '#FFB900', '#10893E', '#00B294', '#0099BC', '#2D7D9A', '#69797E'
)

# Turns '7c6cf2', '#7C6CF2' or '#abc' into '#7C6CF2'.
function ConvertTo-AccentHex {
    param([string]$Text)
    $h = "$Text".Trim().TrimStart('#')
    if ($h -match '^[0-9a-fA-F]{3}$') { $h = -join ($h.ToCharArray() | ForEach-Object { "$_$_" }) }
    if ($h -notmatch '^[0-9a-fA-F]{6}$') {
        throw "'$Text' isn't a color. Use a hex code like #7C6CF2."
    }
    '#' + $h.ToUpperInvariant()
}

function ConvertFrom-AccentHex {
    param([string]$Hex)
    $h = (ConvertTo-AccentHex $Hex).Substring(1)
    , @([Convert]::ToByte($h.Substring(0, 2), 16), [Convert]::ToByte($h.Substring(2, 2), 16), [Convert]::ToByte($h.Substring(4, 2), 16))
}

# Windows keeps eight shades of the accent color: three lighter, the color
# itself, three darker, and a spare. Each is red, green, blue, 0.
function Get-AccentPalette {
    param([string]$Hex)
    $rgb = ConvertFrom-AccentHex $Hex
    $shades = @(@(255, 0.6), @(255, 0.4), @(255, 0.2), @(0, 0.0), @(0, 0.15), @(0, 0.35), @(0, 0.55))
    $bytes = New-Object byte[] 32
    for ($i = 0; $i -lt 7; $i++) {
        $target = $shades[$i][0]
        $f = $shades[$i][1]
        for ($c = 0; $c -lt 3; $c++) {
            $bytes[$i * 4 + $c] = [byte][math]::Round($rgb[$c] + ($target - $rgb[$c]) * $f)
        }
    }
    $bytes[28] = 0x69; $bytes[29] = 0x79; $bytes[30] = 0x7E
    , $bytes
}

function Get-AccentSettings {
    param([string]$Hex)
    $accentKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
    $dwm = 'HKCU:\Software\Microsoft\Windows\DWM'
    $rgb = ConvertFrom-AccentHex $Hex
    $palette = Get-AccentPalette $Hex
    # Accent values are stored as 0xAABBGGRR, colorization as 0xAARRGGBB.
    $abgr = [BitConverter]::ToInt32([byte[]]@($rgb[0], $rgb[1], $rgb[2], 255), 0)
    $darker = [BitConverter]::ToInt32([byte[]]@($palette[16], $palette[17], $palette[18], 255), 0)
    $argb = [BitConverter]::ToInt32([byte[]]@($rgb[2], $rgb[1], $rgb[0], 0xC4), 0)
    @(
        New-Setting $accentKey 'AccentPalette' $palette $null -Type Binary
        New-Setting $accentKey 'AccentColorMenu' $abgr $null
        New-Setting $accentKey 'StartColorMenu' $darker $null
        New-Setting $dwm 'AccentColor' $abgr $null
        New-Setting $dwm 'ColorizationColor' $argb $null
        New-Setting $dwm 'ColorizationAfterglow' $argb $null
        # Stop Windows picking the accent from the wallpaper.
        New-Setting 'HKCU:\Control Panel\Desktop' 'AutoColorization' 0 $null
    )
}

# The accent color as '#RRGGBB', or $null when Windows picks it from the
# wallpaper or it was never set.
function Get-CurrentAccent {
    $auto = Get-RegValue 'HKCU:\Control Panel\Desktop' 'AutoColorization'
    if ($auto.Exists -and [int]$auto.Value -eq 1) { return $null }
    $c = Get-RegValue 'HKCU:\Software\Microsoft\Windows\DWM' 'AccentColor'
    if (-not $c.Exists) { return $null }
    $b = [BitConverter]::GetBytes([int]$c.Value)
    '#{0:X2}{1:X2}{2:X2}' -f $b[0], $b[1], $b[2]
}

# A tweak-shaped wrapper so the accent settings go through the same backup.
function Get-AccentTweak {
    param([string]$Hex)
    [pscustomobject]@{ Id = 'accent'; Title = 'Accent color'; Hint = ''; NeedsRestart = $true; Settings = @(Get-AccentSettings $Hex) }
}

# ---------------------------------------------------------------------------
# Dark mode schedule
# ---------------------------------------------------------------------------

$script:TaskName = 'Glow dark mode schedule'
$script:TaskPath = '\Glow\'

# Turns '7:00' or '19:30' into '07:00' / '19:30'.
function ConvertTo-ScheduleTime {
    param([string]$Text)
    $t = "$Text".Trim()
    if ($t -match '^(\d{1,2}):(\d{2})$' -and [int]$Matches[1] -lt 24 -and [int]$Matches[2] -lt 60) {
        return '{0:D2}:{1}' -f [int]$Matches[1], $Matches[2]
    }
    throw "'$Text' isn't a time. Use 24-hour time like 19:00."
}

function Get-ScheduleMinutes([string]$Time) {
    $parts = $Time.Split(':')
    [int]$parts[0] * 60 + [int]$parts[1]
}

# Whether it should be dark at $Now, given dark-from and light-from times.
function Test-IsDarkTime {
    param([datetime]$Now, [string]$Dark, [string]$Light)
    $n = $Now.Hour * 60 + $Now.Minute
    $d = Get-ScheduleMinutes $Dark
    $l = Get-ScheduleMinutes $Light
    if ($d -eq $l) { return $false }
    if ($d -gt $l) { return ($n -ge $d -or $n -lt $l) }
    ($n -ge $d -and $n -lt $l)
}

function Get-SchedulePath { Join-Path $script:DataDir 'schedule.json' }

# The saved schedule, or $null when there isn't one.
function Get-Schedule {
    $path = Get-SchedulePath
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try {
        $j = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
        [pscustomobject]@{ Dark = (ConvertTo-ScheduleTime $j.dark); Light = (ConvertTo-ScheduleTime $j.light) }
    }
    catch { $null }
}

# Windows Task Scheduler runs Glow at both times, and catches up after the
# PC was off.
function Register-GlowTask {
    param([string]$Dark, [string]$Light)
    $launch = Get-GlowLaunch '-ApplySchedule'
    $action = New-ScheduledTaskAction -Execute $launch.File -Argument $launch.Arguments
    $triggers = @(
        New-ScheduledTaskTrigger -Daily -At ([datetime]::ParseExact($Dark, 'HH:mm', $null))
        New-ScheduledTaskTrigger -Daily -At ([datetime]::ParseExact($Light, 'HH:mm', $null))
    )
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
    Register-ScheduledTask -TaskName $script:TaskName -TaskPath $script:TaskPath -Action $action `
        -Trigger $triggers -Settings $settings -Description 'Switches between light and dark mode. Made by Glow.' -Force | Out-Null
}

function Unregister-GlowTask {
    Unregister-ScheduledTask -TaskName $script:TaskName -TaskPath $script:TaskPath -Confirm:$false -ErrorAction SilentlyContinue
}

# Sets dark or light mode for the time of day. Returns $true for dark,
# $false for light, $null when there's no schedule.
function Invoke-ScheduledMode {
    param([datetime]$Now = (Get-Date))
    $schedule = Get-Schedule
    if (-not $schedule) { return $null }
    $dark = Test-IsDarkTime -Now $Now -Dark $schedule.Dark -Light $schedule.Light
    $result = Invoke-Changes -Desired @{ 'dark-mode' = $dark } -IsWin11 $true -IsAdmin $false -Source 'Dark mode schedule'
    if ($result.Changed) { Send-ColorChange }
    $dark
}

# Turns the schedule on with the given times, or off when $Dark is empty.
function Set-DarkSchedule {
    param([string]$Dark, [string]$Light)
    if (-not $Dark) {
        $had = [bool](Get-Schedule)
        Unregister-GlowTask
        Remove-Item -LiteralPath (Get-SchedulePath) -Force -ErrorAction SilentlyContinue
        if ($had) { Add-HistoryEntry -Source 'Dark mode schedule' -Items @('Turned off the dark mode schedule') }
        return
    }
    $Dark = ConvertTo-ScheduleTime $Dark
    $Light = ConvertTo-ScheduleTime $Light
    if ($Dark -eq $Light) { throw 'Dark and light mode need different times.' }
    Register-GlowTask -Dark $Dark -Light $Light
    if (-not (Test-Path -LiteralPath $script:DataDir)) {
        New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    }
    ConvertTo-Json -InputObject ([ordered]@{ dark = $Dark; light = $Light }) |
        Set-Content -LiteralPath (Get-SchedulePath) -Encoding UTF8
    Add-HistoryEntry -Source 'Dark mode schedule' -Items @("Dark mode from $Dark, light mode from $Light")
    [void](Invoke-ScheduledMode)
}

# What changed in each version, newest first. Shown on the History page,
# and once after Glow updates itself.
$script:GlowVersion = '2026.12.16.2'
$script:WhatsNew = @(
    [pscustomobject]@{ Version = '2026.12.16.2'; Items = @(
            'Desktop widgets: a glass control centre on your desktop with the clock, Wi-Fi, music, volume, brightness, calendar and timer (Home tile, or -Widgets on)',
            'The glass dock is now warm amber glass in Sunset glass, and follows your theme'
        )
    }
    [pscustomobject]@{ Version = '2026.12.16.1'; Items = @(
            'Home widgets like the video: volume and brightness sliders, now playing, calendar and timer, app launcher',
            'More tiles: Wi-Fi and Bluetooth, microphone, battery, storage, night light, focus, quick actions',
            'Quick search: press Ctrl+Alt+Space anywhere to open apps and games',
            'Glass dock for your favourite apps, and glass bubbles on the tiles',
            'Make Home yours: right-click a tile to move or hide it',
            'New command line options: -Volume -Brightness -Media -ListApps -Launch -Bluetooth -Power -Mic -Dock -NightLight -Focus -QuickSearch'
        )
    }
    [pscustomobject]@{ Version = '2026.12.15.1'; Items = @(
            'New look: Sunset glass, warm amber glass over your own wallpaper (Night, the old look, is a click away in Looks)',
            'Home: big tiles for dark mode, transparency, Use less, memory, clean-up, app updates and more',
            'Sunset glass look for Windows: warm orange accent and an amber see-through taskbar',
            'Command line: -Theme sunset or night'
        )
    }
    [pscustomobject]@{ Version = '2026.12.14.1'; Items = @(
            "What's slowing me down (Gaming): the busiest apps right now, with Close",
            'In-game overlays (Gaming): Steam overlay and Xbox Game Bar on or off, and close running overlay apps',
            'Update all my apps (Handy): newer versions of your apps, updated with one click',
            "What's using my disk (Handy): the biggest folders, with Open",
            'How fast Windows starts (Startup): start time and what slowed it down',
            'Command line: -Hogs, -SteamOverlay, -UpdateApps, -DiskUsage, -StartupReport'
        )
    }
    [pscustomobject]@{ Version = '2026.12.13.3'; Items = @(
            'Glow now updates in the background after you sign in and once a day, so it is always the newest version when you open it',
            'When Glow is open it switches to a new version by itself (unless you have changes waiting)',
            'The Updates card shows which version you have'
        )
    }
    [pscustomobject]@{ Version = '2026.12.13.2'; Items = @(
            "Transparency not working? (Window effects): checks battery saver, contrast themes, graphics driver, Remote Desktop, activation and TranslucentTB, fixes what it can and says what's left",
            'Copy report: one click copies what Glow found, to send when asking for help',
            'Command line: -FixGlass'
        )
    }
    [pscustomobject]@{ Version = '2026.12.13.1'; Items = @(
            'Find my games: Steam and Epic games listed in Play with Max FPS, one click for a Play shortcut',
            'Pause Windows Update for 1, 2 or 5 weeks (Gaming)',
            'Clean up by itself every Sunday (Handy)',
            'Battery health in the FPS check-up, on laptops',
            'Command line: -Games, -PauseUpdates, -WeeklyClean, -Clean -KeepRecycleBin'
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.12'; Items = @(
            'Use less memory and CPU (Gaming): one click switches off what Windows keeps running in the background',
            'A live memory meter shows how much Windows uses, and how much Use less saved',
            'New options: Edge does not preload, Edge closes fully, Widgets fully off, Copilot off, telemetry service off',
            'Command line: -UseLess on, off or status'
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.11'; Items = @(
            'Clean up junk files: temporary files, old Windows Update downloads, crash dumps and the Recycle Bin (Handy)',
            'Remove preinstalled apps like Candy Crush, Clipchamp and News: you pick which (Handy)',
            'Make a restore point: a safety net for the whole PC (Handy)',
            'Command line: -Clean, -RemoveApps list, -RestorePoint'
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.10'; Items = @(
            'See-through taskbar stays see-through with windows open or maximized, and with Start, Search or battery saver',
            'TranslucentTB restarts with your new style straight away, and starts each time you sign in',
            'The Glass look makes the Windows 11 taskbar see-through too',
            "Glow's glass window works on every Windows 10 and 11, even with transparency effects off"
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.9'; Items = @(
            'Turning off Transparency effects now really turns them off',
            'Glow.exe -Share now prints your setup code'
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.8'; Items = @(
            'See-through taskbar on Windows 11: Glow installs TranslucentTB for you and sets it to clear, frosted or milky'
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.7'; Items = @(
            'Play with Max FPS: a shortcut per game that turns on Max FPS while you play'
            'Add any app to startup, on the Startup page'
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.6'; Items = @(
            'Skip the lock screen, faster taskbar previews and classic Alt+Tab'
            'Keyboard shortcuts card on Handy (press F1)'
            "What's new, on the History page"
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.5'; Items = @(
            'Make your own look, on the Looks page'
            'No OneDrive in File Explorer, no snap bar at the top of the screen'
            'Check-up tips for mouse acceleration and GPU scheduling'
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.4'; Items = @(
            'Share your setup as a code, and paste a friend''s'
            'Ctrl+Alt+G starts and ends a game session'
            'The check-up names overlays and recorders that are running'
        )
    }
    [pscustomobject]@{ Version = '2026.12.12.3'; Items = @(
            'Glass mode: the Glass look, a clear glass taskbar and a glass Glow window'
            'Glass strength: crystal clear, frosted or milky'
            'Glow installs as a real app, with quick actions on its taskbar icon'
        )
    }
)
function Get-SeenVersionPath { Join-Path $script:DataDir 'seen-version.txt' }

# The news to show once after an update: the items of every version newer
# than the one you last opened. Empty the first time, and after that until
# Glow updates again. Remembers the current version.
function Get-UpdateNews {
    $path = Get-SeenVersionPath
    $seen = if (Test-Path -LiteralPath $path) { ([string](Get-Content -LiteralPath $path -Raw)).Trim() } else { '' }
    if ($seen -eq $script:GlowVersion) { return @() }
    try {
        if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
        Set-Content -LiteralPath $path -Value $script:GlowVersion
    }
    catch { }
    # First time Glow opens on this PC: nothing is new to you yet.
    if (-not $seen -and -not (Test-Backup)) { return @() }
    $items = @()
    foreach ($v in $script:WhatsNew) {
        if ($seen -and [version]$v.Version -le [version]$seen) { break }
        $items += $v.Items
    }
    if (-not $seen) { $items = @($script:WhatsNew[0].Items) }
    $items
}

# Glow.exe sits next to this file when Glow was installed with Glow-Setup.exe.
# It starts Glow without a console window, so shortcuts, tasks and restarts
# use it when it's there.
$script:AppId = 'Glow.App'
function Get-GlowLauncher {
    $exe = Join-Path (Split-Path -Parent $script:GlowPath) 'Glow.exe'
    if (Test-Path -LiteralPath $exe) { $exe } else { '' }
}

# The program and arguments that run Glow with the given arguments:
# @{ File; Arguments }.
function Get-GlowLaunch {
    param([string]$Arguments = '')
    $exe = Get-GlowLauncher
    if ($exe) { return @{ File = $exe; Arguments = $Arguments.Trim() } }
    @{
        File      = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        Arguments = ("-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$script:GlowPath`" $Arguments").Trim()
    }
}

# Starts another copy of Glow with the given arguments.
function Start-Glow {
    param([string]$Arguments = '', [switch]$AsAdmin)
    $launch = Get-GlowLaunch $Arguments
    $start = @{ FilePath = $launch.File }
    if ($launch.Arguments) { $start.ArgumentList = $launch.Arguments }
    if ($AsAdmin) { $start.Verb = 'RunAs' }
    Start-Process @start
}

# Where Start menu shortcuts go.
function Get-ShortcutFolder { [Environment]::GetFolderPath('Programs') }

# Adds Glow to the Start menu's app list.
function New-GlowShortcut {
    param(
        [string]$Name = 'Glow',
        [string]$Arguments = '',
        [string]$Description = 'Make Windows look better',
        # A key combination that runs the shortcut from anywhere, e.g. 'Ctrl+Alt+D'.
        [string]$Hotkey = '',
        # Another icon, e.g. a game's .exe; Glow's own when empty.
        [string]$Icon = ''
    )
    $path = Join-Path (Get-ShortcutFolder) "$Name.lnk"
    $launch = Get-GlowLaunch $Arguments
    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut($path)
    $lnk.TargetPath = $launch.File
    $lnk.Arguments = $launch.Arguments
    $lnk.WorkingDirectory = Split-Path -Parent $script:GlowPath
    $icon = Join-Path (Split-Path -Parent $script:GlowPath) 'Glow.ico'
    if ($Icon) { $lnk.IconLocation = "$Icon,0" }
    elseif (Test-Path -LiteralPath $icon) { $lnk.IconLocation = "$icon,0" }
    $lnk.WindowStyle = 7
    $lnk.Description = $Description
    if ($Hotkey) { $lnk.Hotkey = $Hotkey }
    $lnk.Save()
    $path
}

# ---------------------------------------------------------------------------
# Applying a set of choices, setup files and the command line
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Tidy up: junk files, preinstalled apps and restore points
# ---------------------------------------------------------------------------

function Format-Size([double]$Bytes) {
    if ($Bytes -ge 1GB) { return '{0:N1} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:N0} MB' -f ($Bytes / 1MB) }
    '{0:N0} KB' -f ($Bytes / 1KB)
}

# Folders where Windows and apps leave files nobody needs.
function Get-JunkPlaces {
    $local = [string]$env:LOCALAPPDATA
    $win = [string]$env:SystemRoot
    @(
        [pscustomobject]@{ Id = 'temp'; Name = 'Temporary files'; NeedsAdmin = $false; Paths = @([IO.Path]::GetTempPath()) }
        [pscustomobject]@{ Id = 'crash'; Name = 'Crash dumps and error reports'; NeedsAdmin = $false
            Paths = @(if ($local) { [IO.Path]::Combine($local, 'CrashDumps'); [IO.Path]::Combine($local, 'Microsoft\Windows\WER') }) }
        [pscustomobject]@{ Id = 'windows-temp'; Name = 'Windows temporary files'; NeedsAdmin = $true
            Paths = @(if ($win) { [IO.Path]::Combine($win, 'Temp') }) }
        [pscustomobject]@{ Id = 'update'; Name = 'Old Windows Update downloads'; NeedsAdmin = $true
            Paths = @(if ($win) { [IO.Path]::Combine($win, 'SoftwareDistribution\Download') }) }
    )
}

# The files in those folders older than $Before (a day by default), so
# nothing an app is using right now is touched. Linked folders are skipped,
# so nothing outside the folder is ever reached.
function Get-JunkFiles {
    param([string[]]$Paths, [datetime]$Before = (Get-Date).AddDays(-1))
    $stack = [Collections.Generic.Stack[string]]::new()
    foreach ($p in $Paths) { if ($p -and (Test-Path -LiteralPath $p -PathType Container)) { $stack.Push($p) } }
    while ($stack.Count) {
        $dir = $stack.Pop()
        foreach ($item in @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($item.PSIsContainer) { $stack.Push($item.FullName) }
            elseif ($item.LastWriteTime -lt $Before) { $item }
        }
    }
}

function Get-RecycleBinItems {
    try { @((New-Object -ComObject Shell.Application).Namespace(10).Items()) } catch { @() }
}
function Get-RecycleBinSize {
    $sum = 0.0
    foreach ($i in Get-RecycleBinItems) { try { $sum += [double]$i.ExtendedProperty('Size') } catch { } }
    $sum
}
function Clear-GlowRecycleBin { Clear-RecycleBin -Force -ErrorAction SilentlyContinue }

# What could be cleaned: one entry per place, with its size.
function Get-JunkReport {
    param([bool]$IsAdmin)
    foreach ($place in Get-JunkPlaces) {
        if ($place.NeedsAdmin -and -not $IsAdmin) {
            [pscustomobject]@{ Id = $place.Id; Name = $place.Name; Bytes = 0.0; Files = 0; Note = 'needs administrator' }
            continue
        }
        $files = @(Get-JunkFiles -Paths $place.Paths)
        $bytes = 0.0
        foreach ($f in $files) { $bytes += $f.Length }
        [pscustomobject]@{ Id = $place.Id; Name = $place.Name; Bytes = $bytes; Files = $files.Count; Note = '' }
    }
    $bin = Get-RecycleBinSize
    [pscustomobject]@{ Id = 'recycle'; Name = 'Recycle Bin'; Bytes = $bin; Files = @(Get-RecycleBinItems).Count; Note = '' }
}

# Deletes the junk in the places picked (all of them when $Ids is empty).
# Files that are in use stay. Returns @{ Freed; Left }.
function Clear-Junk {
    param([string[]]$Ids, [bool]$IsAdmin, [switch]$KeepRecycleBin)
    $all = -not $Ids
    $freed = 0.0
    $left = 0
    $done = @()
    foreach ($place in Get-JunkPlaces) {
        if (-not $all -and $Ids -notcontains $place.Id) { continue }
        if ($place.NeedsAdmin -and -not $IsAdmin) { continue }
        $before = $freed
        foreach ($f in @(Get-JunkFiles -Paths $place.Paths)) {
            $size = $f.Length
            try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $freed += $size }
            catch { $left++ }
        }
        if ($freed -gt $before) { $done += "$($place.Name): $(Format-Size ($freed - $before))" }
    }
    if (-not $KeepRecycleBin -and ($all -or $Ids -contains 'recycle')) {
        $bin = Get-RecycleBinSize
        if ($bin -gt 0 -or @(Get-RecycleBinItems).Count) {
            Clear-GlowRecycleBin
            $freed += $bin
            $done += "Recycle Bin: $(Format-Size $bin)"
        }
    }
    if ($done) { Add-HistoryEntry -Source 'Clean up' -Items $done }
    [pscustomobject]@{ Freed = $freed; Left = $left }
}

# Apps that come with Windows that most people never use. Only these can be
# removed by Glow, and each one can be installed again from the Microsoft
# Store. The Store, Xbox apps, Photos, Calculator and the like are never here.
$script:RemovableApps = @(
    @('Microsoft.BingNews', 'News'), @('Microsoft.BingWeather', 'Weather'), @('Microsoft.BingSearch', 'Bing Search')
    @('Microsoft.GetHelp', 'Get Help'), @('Microsoft.Getstarted', 'Tips'), @('Microsoft.WindowsFeedbackHub', 'Feedback Hub')
    @('Microsoft.MicrosoftSolitaireCollection', 'Solitaire Collection'), @('king.com.CandyCrushSaga', 'Candy Crush Saga')
    @('king.com.CandyCrushSodaSaga', 'Candy Crush Soda Saga'), @('Clipchamp.Clipchamp', 'Clipchamp')
    @('Microsoft.MicrosoftOfficeHub', 'Microsoft 365 (Office) app'), @('Microsoft.Todos', 'Microsoft To Do')
    @('Microsoft.PowerAutomateDesktop', 'Power Automate'), @('Microsoft.People', 'People'), @('Microsoft.WindowsMaps', 'Maps')
    @('Microsoft.ZuneVideo', 'Movies & TV'), @('Microsoft.549981C3F5F10', 'Cortana'), @('MicrosoftTeams', 'Teams (free, personal)')
    @('Microsoft.Windows.DevHome', 'Dev Home'), @('Microsoft.MixedReality.Portal', 'Mixed Reality Portal')
    @('Microsoft.SkypeApp', 'Skype'), @('Microsoft.Messaging', 'Messaging'), @('Microsoft.3DBuilder', '3D Builder')
    @('Microsoft.Microsoft3DViewer', '3D Viewer'), @('Microsoft.OneConnect', 'Mobile Plans'), @('Microsoft.Copilot', 'Copilot')
)
function Get-AllAppPackages { @(Get-AppxPackage -ErrorAction Stop) }

# The removable apps that are on this PC: @{ Name; Title }.
function Get-InstalledRemovableApps {
    $installed = @{}
    foreach ($pkg in Get-AllAppPackages) { $installed[[string]$pkg.Name] = $true }
    foreach ($a in $script:RemovableApps) {
        if ($installed.ContainsKey($a[0])) { [pscustomobject]@{ Name = $a[0]; Title = $a[1] } }
    }
}

# Removes the apps named (package names or titles; 'all' for every one on
# the list). Returns @{ Removed; Failed }.
function Remove-PreinstalledApps {
    param([string[]]$Names)
    $wanted = @($Names | ForEach-Object { "$_".Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $packages = @(Get-AllAppPackages)
    $removed = @()
    $failed = @()
    foreach ($a in $script:RemovableApps) {
        if ($wanted -notcontains 'all' -and $wanted -notcontains $a[0] -and $wanted -notcontains $a[1]) { continue }
        foreach ($pkg in @($packages | Where-Object { $_.Name -eq $a[0] })) {
            try { Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction Stop; if ($removed -notcontains $a[1]) { $removed += $a[1] } }
            catch { $failed += "$($a[1]): $($_.Exception.Message)" }
        }
    }
    foreach ($w in $wanted) {
        if ($w -ne 'all' -and -not ($script:RemovableApps | Where-Object { $_[0] -eq $w -or $_[1] -eq $w })) {
            $failed += "$w isn't one of the apps Glow removes"
        }
    }
    if ($removed) { Add-HistoryEntry -Source 'Preinstalled apps' -Items @($removed | ForEach-Object { "Removed $_" }) }
    [pscustomobject]@{ Removed = $removed; Failed = $failed }
}

# A Windows restore point, so the whole PC can go back to how it is now
# (Settings > System > Recovery, or search 'Create a restore point').
function Invoke-Checkpoint([string]$Description) { Checkpoint-Computer -Description $Description -RestorePointType MODIFY_SETTINGS -ErrorAction Stop }
function Enable-SystemProtection { Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop }
function New-GlowRestorePoint {
    param([bool]$IsAdmin, [string]$Description = 'Glow')
    if (-not $IsAdmin) { throw 'Making a restore point needs administrator. Click Run as admin first.' }
    if (-not (Get-Command Checkpoint-Computer -ErrorAction SilentlyContinue)) { throw "This version of Windows can't make restore points." }
    try { Enable-SystemProtection }
    catch { throw "System Protection is off on $env:SystemDrive and Windows wouldn't turn it on: $($_.Exception.Message)" }
    # Windows makes at most one a day unless this says otherwise.
    $key = 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $old = Get-RegValue $key 'SystemRestorePointCreationFrequency'
    try {
        Set-RegValue $key 'SystemRestorePointCreationFrequency' 0
        Invoke-Checkpoint $Description
    }
    finally {
        if ($old.Exists) { Set-RegValue $key 'SystemRestorePointCreationFrequency' $old.Value }
        else { Remove-RegValue $key 'SystemRestorePointCreationFrequency' '' }
    }
    Add-HistoryEntry -Source 'Restore point' -Items @("Made the restore point '$Description'")
}

# --- Use less: Windows uses less memory and CPU --------------------------------
# The options that stop things running in the background.
$script:UseLessIds = @(
    'no-background-apps', 'no-game-recording', 'no-update-sharing', 'edge-no-startup-boost', 'edge-no-background',
    'hide-widgets', 'no-widgets-service', 'no-copilot', 'no-telemetry-service'
)

# How much memory Windows is using now: @{ UsedBytes; TotalBytes; Processes }, or $null.
function Get-MemoryUse {
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        $total = [double]$os.TotalVisibleMemorySize * 1KB
        [pscustomobject]@{
            UsedBytes  = $total - [double]$os.FreePhysicalMemory * 1KB
            TotalBytes = $total
            Processes  = @(Get-Process -ErrorAction SilentlyContinue).Count
        }
    }
    catch { $null }
}

function Get-UseLessPath { Join-Path $script:DataDir 'use-less.json' }
# @{ Changed; BeforeBytes; BeforeProcesses; At } while Use less is on, else $null.
function Get-UseLessState {
    $path = Get-UseLessPath
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try { Get-Content -LiteralPath $path -Raw | ConvertFrom-Json } catch { $null }
}

# Closes what the options just switched off, so the memory comes back now
# instead of after a restart. Edge is only closed when none of its windows
# are open.
function Stop-BackgroundExtras {
    param([bool]$IsAdmin)
    if (Get-TweakState (Get-Tweak 'no-widgets-service')) {
        Get-Process -Name 'Widgets', 'WidgetService' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    if (Get-TweakState (Get-Tweak 'edge-no-background')) {
        $edge = @(Get-Process -Name 'msedge' -ErrorAction SilentlyContinue)
        if ($edge -and -not ($edge | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero })) {
            $edge | Stop-Process -Force -ErrorAction SilentlyContinue
        }
    }
    if ($IsAdmin -and (Get-TweakState (Get-Tweak 'no-telemetry-service'))) {
        try { Stop-Service -Name 'DiagTrack' -Force -ErrorAction Stop } catch { }
    }
}

# Switches on every Use less option this PC can use. Returns @{ Result;
# Before; Changed }; Undo all or Disable-UseLess puts it back.
function Enable-UseLess {
    param([bool]$IsWin11, [bool]$IsAdmin)
    $before = Get-MemoryUse
    $desired = @{}
    $changed = @()
    foreach ($id in $script:UseLessIds) {
        $t = Get-Tweak $id
        $desired[$id] = $true
        if (-not (Get-TweakState $t) -and -not (Get-Availability $t $IsWin11 $IsAdmin)) { $changed += $id }
    }
    $result = Invoke-Changes -Desired $desired -IsWin11 $IsWin11 -IsAdmin $IsAdmin -Source 'Use less'
    try { Stop-BackgroundExtras -IsAdmin $IsAdmin } catch { }
    $old = Get-UseLessState
    if ($old) { $changed = @(@($old.Changed) + $changed | Select-Object -Unique) }
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    $state = [ordered]@{
        Changed         = @($changed)
        BeforeBytes     = $(if ($old) { $old.BeforeBytes } elseif ($before) { $before.UsedBytes } else { 0 })
        BeforeProcesses = $(if ($old) { $old.BeforeProcesses } elseif ($before) { $before.Processes } else { 0 })
        At              = $(if ($old) { $old.At } else { (Get-Date).ToString('o') })
    }
    ConvertTo-Json -InputObject $state | Set-Content -LiteralPath (Get-UseLessPath) -Encoding UTF8
    [pscustomobject]@{ Result = $result; Before = $before; Changed = $changed }
}

# Puts back the options Use less switched on (only those).
function Disable-UseLess {
    param([bool]$IsWin11, [bool]$IsAdmin)
    $state = Get-UseLessState
    $desired = @{}
    if ($state) { foreach ($id in @($state.Changed)) { if ($id) { $desired[[string]$id] = $false } } }
    $result = Invoke-Changes -Desired $desired -IsWin11 $IsWin11 -IsAdmin $IsAdmin -Source 'Use less off'
    Remove-Item -LiteralPath (Get-UseLessPath) -Force -ErrorAction SilentlyContinue
    $result
}

# What the meter says: memory in use now, and compared with before Use less.
function Format-MemoryText {
    param($Now, $State)
    if (-not $Now) { return "Couldn't read how much memory Windows is using." }
    $pct = if ($Now.TotalBytes) { [math]::Round($Now.UsedBytes / $Now.TotalBytes * 100) } else { 0 }
    $text = "Windows is using $(Format-Size $Now.UsedBytes) of $(Format-Size $Now.TotalBytes) memory ($pct%), with $($Now.Processes) programs running."
    if ($State -and $State.BeforeBytes) {
        $saved = [double]$State.BeforeBytes - $Now.UsedBytes
        $fewer = [int]$State.BeforeProcesses - $Now.Processes
        $text += "`nBefore Use less: $(Format-Size $State.BeforeBytes) and $($State.BeforeProcesses) programs. "
        if ($saved -gt 0) { $text += "Now $(Format-Size $saved) less" } else { $text += 'Memory use goes up and down with what you have open' }
        if ($fewer -gt 0) { $text += " and $fewer fewer programs" }
        $text += '. Some changes only free memory after you restart the PC.'
    }
    $text
}

# --- Pause Windows Update -----------------------------------------------------
# The same values Settings > Windows Update > Pause updates writes.
$script:WuPauseKey = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
$script:WuPauseNames = @('PauseFeatureUpdatesStartTime', 'PauseFeatureUpdatesEndTime', 'PauseQualityUpdatesStartTime',
    'PauseQualityUpdatesEndTime', 'PauseUpdatesStartTime', 'PauseUpdatesExpiryTime')
# When the pause ends, or $null when updates aren't paused.
function Get-WindowsUpdatePause {
    param([datetime]$Now = (Get-Date))
    $v = Get-RegValue $script:WuPauseKey 'PauseUpdatesExpiryTime'
    if (-not $v.Exists -or -not $v.Value) { return $null }
    $until = [datetime]::MinValue
    if (-not [datetime]::TryParse([string]$v.Value, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$until)) { return $null }
    $until = [datetime]::SpecifyKind($until, 'Utc').ToLocalTime()
    if ($until -le $Now) { return $null }
    $until
}
# Pauses updates for 1 to 5 weeks; 0 weeks resumes them.
function Set-WindowsUpdatePause {
    param([int]$Weeks, [bool]$IsAdmin, [datetime]$Now = (Get-Date))
    if (-not $IsAdmin) { throw 'Pausing Windows Update needs administrator. Click Run as admin first.' }
    if ($Weeks -lt 0 -or $Weeks -gt 5) { throw 'Windows Update can be paused for 1 to 5 weeks.' }
    if ($Weeks -eq 0) {
        foreach ($n in $script:WuPauseNames) { Remove-RegValue $script:WuPauseKey $n '' }
        Add-HistoryEntry -Source 'Windows Update' -Items @('Updates resumed')
        return $null
    }
    $start = $Now.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', [Globalization.CultureInfo]::InvariantCulture)
    $endTime = $Now.AddDays(7 * $Weeks)
    $end = $endTime.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', [Globalization.CultureInfo]::InvariantCulture)
    foreach ($n in $script:WuPauseNames) {
        Set-RegValue $script:WuPauseKey $n $(if ($n -like '*Start*') { $start } else { $end }) 'String'
    }
    Add-HistoryEntry -Source 'Windows Update' -Items @("Paused until $($endTime.ToString('d MMMM'))")
    $endTime
}
function Format-UpdatePause {
    param([datetime]$Now = (Get-Date))
    $until = Get-WindowsUpdatePause -Now $Now
    if ($until) { "Windows Update is paused until $($until.ToString('dddd d MMMM'))." } else { 'Windows Update is not paused.' }
}

# --- Weekly clean-up ------------------------------------------------------------
$script:CleanTaskName = 'Glow weekly clean-up'
function Get-WeeklyCleanPath { Join-Path $script:DataDir 'weekly-clean' }
function Test-WeeklyClean { Test-Path -LiteralPath (Get-WeeklyCleanPath) }
function Register-CleanTask {
    $launch = Get-GlowLaunch '-Clean -KeepRecycleBin'
    $action = New-ScheduledTaskAction -Execute $launch.File -Argument $launch.Arguments
    $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At ([datetime]::ParseExact('12:00', 'HH:mm', $null))
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
    Register-ScheduledTask -TaskName $script:CleanTaskName -TaskPath $script:TaskPath -Action $action `
        -Trigger $trigger -Settings $settings -Description 'Cleans up temporary files once a week (never the Recycle Bin). Made by Glow.' -Force | Out-Null
}
function Unregister-CleanTask {
    Unregister-ScheduledTask -TaskName $script:CleanTaskName -TaskPath $script:TaskPath -Confirm:$false -ErrorAction SilentlyContinue
}
function Set-WeeklyClean([bool]$On) {
    if ($On) {
        Register-CleanTask
        if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
        Set-Content -LiteralPath (Get-WeeklyCleanPath) -Value 'Glow cleans up junk files every Sunday.'
        Add-HistoryEntry -Source 'Clean up' -Items @('Turned on: clean up every week')
        return
    }
    $had = Test-WeeklyClean
    Unregister-CleanTask
    Remove-Item -LiteralPath (Get-WeeklyCleanPath) -Force -ErrorAction SilentlyContinue
    if ($had) { Add-HistoryEntry -Source 'Clean up' -Items @('Turned off: clean up every week') }
}

# --- Battery health ---------------------------------------------------------------
# From Windows' battery report: how much the battery holds now compared with
# new, in percent, with both capacities, or $null without a battery.
function ConvertFrom-BatteryReport([xml]$Report) {
    $design = 0.0
    $full = 0.0
    foreach ($b in @($Report.GetElementsByTagName('Battery'))) {
        $d = $b.GetElementsByTagName('DesignCapacity') | Select-Object -First 1
        $f = $b.GetElementsByTagName('FullChargeCapacity') | Select-Object -First 1
        if ($d -and $f) { $design += [double]$d.InnerText; $full += [double]$f.InnerText }
    }
    if ($design -le 0) { return $null }
    [pscustomobject]@{ Percent = [math]::Round($full / $design * 100); FullMWh = $full; DesignMWh = $design }
}
function Get-BatteryHealth {
    try {
        if (-not @(Get-CimInstance -ClassName Win32_Battery -ErrorAction Stop)) { return $null }
        $file = Join-Path ([IO.Path]::GetTempPath()) ("glow-battery-$PID.xml")
        & powercfg.exe /batteryreport /xml /output $file 2>&1 | Out-Null
        if (-not (Test-Path -LiteralPath $file)) { return $null }
        try { ConvertFrom-BatteryReport ([xml][IO.File]::ReadAllText($file)) }
        finally { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
    }
    catch { $null }
}

# --- Fix transparency: every reason it may not show, and what fixes it ---------
function Test-BatterySaver { try { (Initialize-Native) -and [GlowNative.Win32]::BatterySaverOn() } catch { $false } }
function Test-HighContrast {
    $v = Get-RegValue 'HKCU:\Control Panel\Accessibility\HighContrast' 'Flags'
    $flags = 0
    $v.Exists -and [int]::TryParse([string]$v.Value, [ref]$flags) -and ($flags -band 1)
}
function Get-GpuNames { try { @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop | ForEach-Object { [string]$_.Name }) } catch { @() } }
# $true, $false, or $null when Windows wouldn't say.
function Test-WindowsActivated {
    try {
        $p = @(Get-CimInstance -ClassName SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL AND Name LIKE 'Windows%'" -ErrorAction Stop)
        if (-not $p) { return $null }
        [bool]($p | Where-Object { $_.LicenseStatus -eq 1 })
    }
    catch { $null }
}

# Everything that decides whether transparency shows on this PC.
function Get-GlassFacts {
    $build = Get-WindowsBuild
    $t = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency'
    $ttb = $null
    if ($build -ge 22000) { $ttb = Get-TranslucentTB }
    $ttbAccent = ''
    if ($ttb -and (Test-Path -LiteralPath $ttb.Settings)) {
        try { $ttbAccent = [string]([IO.File]::ReadAllText($ttb.Settings) | ConvertFrom-Json).desktop_appearance.accent } catch { $ttbAccent = 'unreadable' }
    }
    [pscustomobject]@{
        Build          = $build
        Transparency   = -not ($t.Exists -and "$($t.Value)" -eq '0')
        BatterySaver   = [bool](Test-BatterySaver)
        HighContrast   = [bool](Test-HighContrast)
        Gpus           = @(Get-GpuNames)
        Remote         = ([string]$env:SESSIONNAME) -like 'RDP*'
        Activated      = Test-WindowsActivated
        TtbInstalled   = [bool]$ttb
        TtbRunning     = [bool]($ttb -and (Test-TranslucentTBRunning))
        TtbAccent      = $ttbAccent
        GlassPicked    = Test-Path -LiteralPath (Get-GlassPath)
        GlassStrength  = (Get-GlassStrength).Id
        GlassTaskbarOn = $(if ($build -lt 22000) { [bool](Get-TweakState (Get-Tweak 'glass-taskbar')) } else { $false })
        GlassWindowOff = Test-Path -LiteralPath (Get-GlassWindowOffPath)
    }
}

function New-GlassProblem([string]$Level, [string]$Text, [string]$Fix = '') {
    [pscustomobject]@{ Level = $Level; Text = $Text; Fix = $Fix }
}
# What's stopping transparency: @{ Level ('fix' Glow can fix it, 'you' you
# need to do it, 'good'); Text; Fix }.
function Get-GlassProblems($Facts) {
    $found = @()
    if (-not $Facts.Transparency) { $found += New-GlassProblem 'fix' 'Transparency effects are off in Windows.' 'transparency' }
    if ($Facts.BatterySaver) { $found += New-GlassProblem 'you' 'Battery saver (Energy saver) is on, and Windows switches transparency off while it is. Plug in, or turn it off in Quick Settings (Windows key + A).' }
    if ($Facts.HighContrast) { $found += New-GlassProblem 'you' 'A contrast theme is on, and those are never see-through. Turn it off in Settings > Accessibility > Contrast themes (choose None).' 'open-contrast' }
    $real = @($Facts.Gpus | Where-Object { $_ -and $_ -notmatch 'Basic Display|Basic Render|Remote Display|Hyper-V|Virtual' })
    if (@($Facts.Gpus).Count -and -not $real) { $found += New-GlassProblem 'you' "Windows has no graphics driver yet (it is using '$(@($Facts.Gpus)[0])'), and without one it can't draw see-through or blur. Install the driver for your graphics card from NVIDIA, AMD or Intel, or run Windows Update." }
    if ($Facts.Remote) { $found += New-GlassProblem 'you' "You're using this PC over Remote Desktop, which never shows transparency. Check it on the PC itself." }
    if ($Facts.Activated -eq $false) { $found += New-GlassProblem 'you' "Windows isn't activated, so it may lock or undo personalization settings like transparency. Activate it in Settings > System > Activation." }
    if ($Facts.Build -ge 22000) {
        if (-not $Facts.TtbInstalled) { $found += New-GlassProblem 'fix' "Windows 11's taskbar is never see-through on its own: it needs TranslucentTB, a free app from the Microsoft Store. Glow installs it." 'ttb-install' }
        elseif (-not $Facts.GlassPicked) { $found += New-GlassProblem 'fix' 'TranslucentTB is installed, but no see-through style is picked yet.' 'ttb-style' }
        else {
            if (-not $Facts.TtbRunning) { $found += New-GlassProblem 'fix' "TranslucentTB isn't running, so the taskbar is solid." 'ttb-style' }
            $want = $script:TtbStyles[$Facts.GlassStrength].Accent
            if ($Facts.TtbAccent -ne $want) { $found += New-GlassProblem 'fix' "TranslucentTB's style doesn't match the one you picked ($($Facts.GlassStrength))." 'ttb-style' }
        }
    }
    elseif (-not $Facts.GlassTaskbarOn) { $found += New-GlassProblem 'fix' 'The clear glass taskbar is off.' 'glass-taskbar' }
    if ($Facts.GlassWindowOff) { $found += New-GlassProblem 'fix' "Glow's own window is set to solid." 'glass-window' }
    if (-not $found) {
        $found += New-GlassProblem 'good' 'Everything Glow can check is right. If anything still looks solid, restart the PC once: some graphics drivers only pick up transparency after a restart.'
    }
    $found
}

# Fixes what Glow can. Returns what it did, one line each.
function Repair-Glass {
    param($Problems, [bool]$IsWin11, [bool]$IsAdmin, [switch]$WaitForInstall)
    $fixes = @($Problems | Where-Object { $_.Level -eq 'fix' } | ForEach-Object Fix | Select-Object -Unique)
    $done = @()
    if ($fixes -contains 'transparency') {
        [void](Invoke-Changes -Desired @{ 'transparency' = $true } -IsWin11 $IsWin11 -IsAdmin $IsAdmin -Source 'Fix transparency')
        Send-ColorChange
        $done += 'Switched transparency effects on.'
    }
    if ($fixes -contains 'glass-window') { Set-GlassWindow $true; $done += "Glow's window is glass again (from the next time it opens)." }
    if ($fixes -contains 'ttb-install' -and $WaitForInstall) {
        $w = Start-TranslucentTBInstall
        if ($w) { [void]$w.WaitForExit(300000) }
        for ($i = 0; $i -lt 10 -and -not (Get-TranslucentTB); $i++) { Start-Sleep -Seconds 1 }
        if (Get-TranslucentTB) { $done += 'Installed TranslucentTB.'; $fixes += 'ttb-style' }
        else {
            if ($w) { Start-Process "ms-windows-store://pdp/?ProductId=$script:TtbStoreId" }
            $done += "TranslucentTB didn't install, so the Microsoft Store opened on it. Click Get, then check again."
        }
    }
    if ($fixes -contains 'ttb-style' -or $fixes -contains 'glass-taskbar') {
        try {
            $r = Set-GlassStrength (Get-GlassStrength).Id -IsWin11 $IsWin11 -IsAdmin $IsAdmin
            if (-not $IsWin11 -and $r.Changed -and $r.NeedsRestart) { Restart-Explorer }
            $done += "See-through taskbar set to $((Get-GlassStrength).Name)."
        }
        catch { $done += "See-through taskbar: $($_.Exception.Message)" }
    }
    if (@($Problems | Where-Object { $_.Fix -eq 'open-contrast' })) {
        try { Start-Process 'ms-settings:easeofaccess-highcontrast' } catch { }
        $done += 'Opened the Contrast themes settings.'
    }
    $done
}

# A plain report to copy and send when asking for help.
function Format-GlassReport($Facts, $Problems) {
    $onOff = { param($b) if ($b) { 'on' } else { 'off' } }
    $lines = @("Glow $script:GlowVersion transparency check")
    $lines += "Windows build $($Facts.Build); graphics: $(@($Facts.Gpus) -join ', ')"
    $lines += "Transparency effects: $(& $onOff $Facts.Transparency); battery saver: $(& $onOff $Facts.BatterySaver); contrast theme: $(& $onOff $Facts.HighContrast); remote: $($Facts.Remote); activated: $($Facts.Activated)"
    if ($Facts.Build -ge 22000) {
        $lines += "TranslucentTB: installed $($Facts.TtbInstalled), running $($Facts.TtbRunning), style '$($Facts.TtbAccent)'; picked: $(if ($Facts.GlassPicked) { $Facts.GlassStrength } else { 'none' })"
    }
    foreach ($p in $Problems) {
        $mark = @{ fix = '[fix]'; you = '[you]'; good = '[ok]' }[$p.Level]
        $lines += "$mark $($p.Text)"
    }
    $lines -join "`r`n"
}

# --- What's slowing me down: the apps using the most memory and CPU ------------
# Parts of Windows that must keep running: never listed, never closed.
$script:ProtectedProcesses = @('Idle', 'System', 'Registry', 'smss', 'csrss', 'wininit', 'winlogon', 'services', 'lsass', 'lsaiso',
    'svchost', 'dwm', 'explorer', 'fontdrvhost', 'sihost', 'ctfmon', 'Memory Compression', 'MemCompression', 'audiodg', 'conhost',
    'RuntimeBroker', 'StartMenuExperienceHost', 'ShellExperienceHost', 'SearchHost', 'TextInputHost', 'SecurityHealthService',
    'MsMpEng', 'NisSrv', 'spoolsv', 'WmiPrvSE', 'dllhost', 'taskhostw', 'SystemSettings', 'LockApp', 'smartscreen', 'Secure System',
    'vmmem', 'vmmemWSL', 'wudfhost', 'WUDFHost', 'dasHost', 'SgrmBroker', 'MpDefenderCoreService', 'TranslucentTB')
function Get-ProcessSample {
    $sample = @{}
    foreach ($p in @(Get-Process -ErrorAction SilentlyContinue)) {
        $cpu = 0.0
        try { $cpu = [double]$p.TotalProcessorTime.TotalSeconds } catch { }
        $sample[[string]$p.Id] = [pscustomobject]@{ Name = $p.ProcessName; Memory = [double]$p.WorkingSet64; Cpu = $cpu; Title = $p.MainWindowTitle }
    }
    $sample
}
# One row per app (all its processes together), busiest first:
# @{ Name; Memory; CpuPercent; Count }. CPU is measured between two samples.
function Get-ResourceHogs {
    param($Before, $After, [double]$Seconds, [int]$Top = 12, [int]$Cores = [Environment]::ProcessorCount)
    $apps = @{}
    foreach ($id in $After.Keys) {
        $a = $After[$id]
        if ($script:ProtectedProcesses -contains $a.Name -or $id -eq [string]$PID) { continue }
        if (-not $apps.ContainsKey($a.Name)) { $apps[$a.Name] = [pscustomobject]@{ Name = $a.Name; Memory = 0.0; CpuSeconds = 0.0; Count = 0 } }
        $row = $apps[$a.Name]
        $row.Memory += $a.Memory
        $row.Count++
        if ($Before -and $Before.ContainsKey($id) -and $Before[$id].Name -eq $a.Name) { $row.CpuSeconds += [math]::Max(0, $a.Cpu - $Before[$id].Cpu) }
    }
    $apps.Values | ForEach-Object {
        $pct = if ($Seconds -gt 0 -and $Cores -gt 0) { [math]::Round($_.CpuSeconds / $Seconds / $Cores * 100, 1) } else { 0 }
        [pscustomobject]@{ Name = $_.Name; Memory = $_.Memory; CpuPercent = $pct; Count = $_.Count }
    } | Sort-Object @{ Expression = { $_.CpuPercent * 1GB / 10 + $_.Memory } } -Descending | Select-Object -First $Top
}
# Closes an app: asks its windows to close first (so it can save), then
# ends whatever is left. Never touches the protected parts of Windows.
function Stop-App {
    param([string]$Name, [int]$WaitSeconds = 3)
    if ($script:ProtectedProcesses -contains $Name) { throw "$Name is part of Windows and has to keep running." }
    $procs = @(Get-Process -Name $Name -ErrorAction SilentlyContinue)
    if (-not $procs) { return 0 }
    foreach ($p in $procs) { try { if ($p.MainWindowHandle -ne [IntPtr]::Zero) { [void]$p.CloseMainWindow() } } catch { } }
    for ($i = 0; $i -lt $WaitSeconds * 5 -and @(Get-Process -Name $Name -ErrorAction SilentlyContinue).Count; $i++) { Start-Sleep -Milliseconds 200 }
    Get-Process -Name $Name -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Add-HistoryEntry -Source 'Slowing me down' -Items @("Closed $Name")
    $procs.Count
}

# --- Overlays: the in-game overlays that can cost FPS ---------------------------
# Steam's overlay is a setting in each Steam account's localconfig.vdf.
function Get-SteamConfigFiles {
    param([string]$SteamPath = (Get-SteamPath))
    if (-not $SteamPath) { return }
    $users = Join-Path $SteamPath 'userdata'
    if (-not (Test-Path -LiteralPath $users)) { return }
    foreach ($u in @(Get-ChildItem -LiteralPath $users -Directory -ErrorAction SilentlyContinue)) {
        $f = Join-Path $u.FullName 'config\localconfig.vdf'
        if (Test-Path -LiteralPath $f) { $f }
    }
}
# $true/$false, or $null without Steam.
function Get-SteamOverlay {
    param([string[]]$Files = @(Get-SteamConfigFiles))
    if (-not $Files) { return $null }
    foreach ($f in $Files) {
        $m = [regex]::Match([IO.File]::ReadAllText($f), '"EnableGameOverlay"\s+"(\d)"')
        if (-not $m.Success -or $m.Groups[1].Value -ne '0') { return $true }
    }
    $false
}
function Set-SteamOverlayText([string]$Text, [bool]$On) {
    $v = if ($On) { '1' } else { '0' }
    if ($Text -match '"EnableGameOverlay"\s+"\d"') { return [regex]::Replace($Text, '("EnableGameOverlay"\s+")\d(")', "`${1}$v`${2}") }
    $m = [regex]::Match($Text, '"system"\s*\{')
    if ($m.Success) { return $Text.Insert($m.Index + $m.Length, "`n`t`t`"EnableGameOverlay`"`t`t`"$v`"") }
    $last = $Text.LastIndexOf('}')
    if ($last -lt 0) { throw "Steam's settings file isn't the shape Glow expects." }
    $Text.Insert($last, "`t`"system`"`n`t{`n`t`t`"EnableGameOverlay`"`t`t`"$v`"`n`t}`n")
}
function Test-SteamRunning { [bool](Get-Process -Name 'steam' -ErrorAction SilentlyContinue) }
# Steam rewrites its settings when it closes, so it is closed first (the
# way its own Exit does) and started again afterwards.
function Set-SteamOverlay {
    param([bool]$On, [string[]]$Files = @(Get-SteamConfigFiles))
    if (-not $Files) { throw "Glow can't find Steam's settings. Is Steam installed and have you signed in once?" }
    $wasRunning = Test-SteamRunning
    if ($wasRunning) {
        Start-Process 'steam://exit'
        for ($i = 0; $i -lt 60 -and (Test-SteamRunning); $i++) { Start-Sleep -Milliseconds 500 }
        if (Test-SteamRunning) { throw "Steam didn't close. Close Steam (right-click its icon by the clock > Exit) and try again." }
    }
    foreach ($f in $Files) {
        $text = [IO.File]::ReadAllText($f)
        Copy-Item -LiteralPath $f -Destination "$f.glow-bak" -Force
        [IO.File]::WriteAllText($f, (Set-SteamOverlayText $text $On), [Text.UTF8Encoding]::new($false))
    }
    Add-HistoryEntry -Source 'Overlays' -Items @("Steam overlay $(if ($On) { 'on' } else { 'off' })")
    if ($wasRunning) { try { Start-Process 'steam://open/main' } catch { } }
}
# Overlay apps running now that can simply be closed: @{ Process; Name }.
function Get-OverlayProcesses {
    $names = @(Get-Process -ErrorAction SilentlyContinue | ForEach-Object ProcessName | Select-Object -Unique)
    foreach ($k in $script:OverlayApps.Keys) { if ($names -contains $k) { [pscustomobject]@{ Process = $k; Name = $script:OverlayApps[$k] } } }
}

# --- Update all my apps (winget) --------------------------------------------------
# Reads winget's table of apps with a newer version: @{ Name; Id; Version; Available }.
function ConvertFrom-WingetTable([string[]]$Lines) {
    $lines = @($Lines | ForEach-Object { ([string]$_ -split "`r") | Select-Object -Last 1 })
    $dash = -1
    for ($i = 1; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^-{10,}\s*$') { $dash = $i; break } }
    if ($dash -lt 1) { return }
    $header = $lines[$dash - 1]
    $starts = @([regex]::Matches($header, '(?<=^|\s)\S') | ForEach-Object Index)
    if ($starts.Count -lt 4) { return }
    for ($i = $dash + 1; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if (-not $line.Trim()) { break }
        if ($line.Length -le $starts[2]) { break }
        $cut = {
            param($n)
            $from = $starts[$n]
            if ($from -ge $line.Length) { return '' }
            $to = if ($n + 1 -lt $starts.Count) { [math]::Min($starts[$n + 1], $line.Length) } else { $line.Length }
            $line.Substring($from, $to - $from).Trim()
        }
        $id = & $cut 1
        if (-not $id -or $id -match '\s') { continue }
        [pscustomobject]@{ Name = (& $cut 0); Id = $id; Version = (& $cut 2); Available = (& $cut 3) }
    }
}
function Get-WingetPath {
    $w = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($w) { $w.Source } else { '' }
}
function Invoke-Winget([string[]]$Arguments) {
    $winget = Get-WingetPath
    if (-not $winget) { throw "winget (App Installer) isn't on this PC. Get App Installer from the Microsoft Store." }
    $old = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = [Text.Encoding]::UTF8
        $out = & $winget @Arguments 2>&1 | ForEach-Object { [string]$_ }
        [pscustomobject]@{ Code = $LASTEXITCODE; Lines = @($out) }
    }
    finally { [Console]::OutputEncoding = $old }
}
function Get-AppUpdates {
    $r = Invoke-Winget @('upgrade', '--accept-source-agreements', '--disable-interactivity')
    @(ConvertFrom-WingetTable $r.Lines)
}
# Updates the apps by id ('all' for every one). Returns @{ Updated; Failed }.
function Update-Apps {
    param([string[]]$Ids)
    $ids = @($Ids | ForEach-Object { "$_".Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if ($ids -contains 'all') { $ids = @(Get-AppUpdates | ForEach-Object Id) }
    $updated = @()
    $failed = @()
    foreach ($id in $ids) {
        $r = Invoke-Winget @('upgrade', '--id', $id, '--exact', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
        if ($r.Code -eq 0) { $updated += $id } else { $failed += "$id (winget code $($r.Code))" }
    }
    if ($updated) { Add-HistoryEntry -Source 'App updates' -Items @($updated | ForEach-Object { "Updated $_" }) }
    [pscustomobject]@{ Updated = $updated; Failed = $failed }
}

# --- What's using my disk -----------------------------------------------------------
function Get-FolderSize([string]$Path) {
    if ((Initialize-Native) -and ('GlowNative.Win32' -as [type])) { return [double][GlowNative.Win32]::FolderSize($Path) }
    $total = 0.0
    foreach ($f in @(Get-JunkFiles -Paths @($Path) -Before ([datetime]::MaxValue))) { $total += $f.Length }
    $total
}
function Get-FolderSizes([string[]]$Paths) {
    if (-not $Paths) { return @() }
    if ((Initialize-Native) -and ('GlowNative.Win32' -as [type])) { return @([GlowNative.Win32]::FolderSizes($Paths) | ForEach-Object { [double]$_ }) }
    @($Paths | ForEach-Object { Get-FolderSize $_ })
}
# The folders whose contents are worth sizing up, one level down from each.
function Get-DiskPlaces {
    $u = [string]$env:USERPROFILE
    $roots = @()
    if ($u) {
        $roots += [pscustomobject]@{ Path = $u; Skip = @('AppData') }
        $roots += [pscustomobject]@{ Path = (Join-Path $u 'AppData\Local'); Skip = @() }
        $roots += [pscustomobject]@{ Path = (Join-Path $u 'AppData\Roaming'); Skip = @() }
    }
    foreach ($v in 'ProgramFiles', 'ProgramFiles(x86)', 'ProgramData') {
        $p = [Environment]::GetEnvironmentVariable($v)
        if ($p) { $roots += [pscustomobject]@{ Path = $p; Skip = @() } }
    }
    $steam = Get-SteamPath
    $libs = @(Get-SteamGames | ForEach-Object { Split-Path -Parent $_.Folder } | Select-Object -Unique)
    foreach ($l in $libs) { if ($l -and -not ($roots | Where-Object { $l.StartsWith($_.Path + '\', [StringComparison]::OrdinalIgnoreCase) })) { $roots += [pscustomobject]@{ Path = $l; Skip = @() } } }
    $roots | Where-Object { Test-Path -LiteralPath $_.Path }
}
# The biggest folders: @{ Path; Bytes }, biggest first.
function Get-DiskUsage {
    param($Places = @(Get-DiskPlaces), [int]$Top = 20, [double]$AtLeast = 200MB)
    $dirs = @()
    foreach ($place in $Places) {
        foreach ($d in @(Get-ChildItem -LiteralPath $place.Path -Directory -Force -ErrorAction SilentlyContinue)) {
            if ($place.Skip -contains $d.Name -or ($d.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
            $dirs += ($d.FullName -replace '(?<=.)\\{2,}', '\')
        }
    }
    $sizes = @(Get-FolderSizes $dirs)
    $rows = @()
    for ($i = 0; $i -lt $dirs.Count; $i++) {
        if ($sizes[$i] -ge $AtLeast) { $rows += [pscustomobject]@{ Path = $dirs[$i]; Bytes = $sizes[$i] } }
    }
    $rows | Sort-Object Bytes -Descending | Select-Object -First $Top
}

# --- Startup speed report ---------------------------------------------------------------
# Windows writes how long each start took (event 100) and what slowed it
# (events 101 to 110) to its Diagnostics-Performance log, which needs
# administrator to read.
function Get-BootEvents([int[]]$Ids, [int]$Max = 50) {
    Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = $Ids } -MaxEvents $Max -ErrorAction Stop
}
function Get-EventData($Event) {
    $data = @{}
    try {
        $xml = [xml]$Event.ToXml()
        foreach ($d in @($xml.Event.EventData.Data)) { $data[[string]$d.Name] = [string]$d.'#text' }
    }
    catch { }
    $data
}
# @{ Starts (latest first: @{ When; Seconds }); Slow (@{ Name; Seconds }); Error }.
function Get-StartupReport {
    param([bool]$IsAdmin)
    if (-not $IsAdmin) { return [pscustomobject]@{ Starts = @(); Slow = @(); Error = "Windows only shows how long it took to start to administrators. Click Run as admin first." } }
    $starts = @()
    $slow = @()
    try {
        foreach ($e in @(Get-BootEvents -Ids 100 -Max 10)) {
            $d = Get-EventData $e
            $ms = 0.0
            if ($d.ContainsKey('BootTime') -and [double]::TryParse($d['BootTime'], [ref]$ms) -and $ms -gt 0) {
                $starts += [pscustomobject]@{ When = $e.TimeCreated; Seconds = [math]::Round($ms / 1000, 1) }
            }
        }
        $since = if ($starts) { ($starts | Select-Object -Last 1).When.AddMinutes(-5) } else { (Get-Date).AddDays(-30) }
        $byName = @{}
        foreach ($e in @(Get-BootEvents -Ids (101..110) -Max 100)) {
            if ($e.TimeCreated -lt $since) { continue }
            $d = Get-EventData $e
            $name = @('FriendlyName', 'Name', 'FileName') | Where-Object { $d.ContainsKey($_) -and $d[$_] } | Select-Object -First 1
            if (-not $name) { continue }
            $label = $d[$name]
            $ms = 0.0
            if (-not ($d.ContainsKey('DegradationTime') -and [double]::TryParse($d['DegradationTime'], [ref]$ms))) { continue }
            if (-not $byName.ContainsKey($label) -or $byName[$label] -lt $ms) { $byName[$label] = $ms }
        }
        $slow = @($byName.Keys | ForEach-Object { [pscustomobject]@{ Name = $_; Seconds = [math]::Round($byName[$_] / 1000, 1) } } | Sort-Object Seconds -Descending | Select-Object -First 8)
    }
    catch {
        if (-not $starts) { return [pscustomobject]@{ Starts = @(); Slow = @(); Error = "Windows hasn't recorded a start yet. Restart the PC (not shut down) and look again." } }
    }
    if (-not $starts) { return [pscustomobject]@{ Starts = @(); Slow = @(); Error = "Windows hasn't recorded a start yet. Restart the PC (not shut down) and look again." } }
    [pscustomobject]@{ Starts = $starts; Slow = $slow; Error = '' }
}
function Format-StartupReport($Report, [int]$StartupApps = -1) {
    if ($Report.Error) { return $Report.Error }
    $latest = $Report.Starts[0]
    $avg = [math]::Round((($Report.Starts | Measure-Object Seconds -Average).Average), 1)
    $lines = @("Windows took $($latest.Seconds) seconds to start last time ($($latest.When.ToString('d MMM HH:mm'))); the average of the last $(@($Report.Starts).Count) starts is $avg seconds.")
    if ($latest.Seconds -le 30) { $lines += 'That is quick.' }
    elseif ($latest.Seconds -le 60) { $lines += 'That is normal.' }
    else { $lines += 'That is slow: turning off startup apps you do not need below helps most.' }
    if ($Report.Slow) {
        $lines += 'What slowed it down most: ' + (($Report.Slow | ForEach-Object { "$($_.Name) (+$($_.Seconds) s)" }) -join ', ') + '.'
    }
    if ($StartupApps -ge 0) { $lines += "$StartupApps apps start with Windows (switch them off below)." }
    $lines += 'Times are for full restarts; with Fast startup on, a shutdown and power on is not counted.'
    $lines -join "`n"
}

# Why a tweak can't be used on this PC, or '' when it can.
function Get-Availability {
    param($Tweak, [bool]$IsWin11, [bool]$IsAdmin)
    if ($Tweak.Win11Only -and -not $IsWin11) { return 'Windows 11 only' }
    if ($Tweak.Win10Only -and $IsWin11) { return "Windows 11's taskbar ignores this: use See-through taskbar below" }
    if ($Tweak.NeedsAdmin -and -not $IsAdmin) { return 'needs administrator' }
    ''
}

# Makes each tweak in $Desired (id -> on/off) match, backing up first.
function Invoke-Changes {
    param([hashtable]$Desired, [bool]$IsWin11, [bool]$IsAdmin, [string]$Accent, [string]$Source = 'Glow')
    if (-not $Desired) { $Desired = @{} }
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
    if ($Accent) {
        $hex = ConvertTo-AccentHex $Accent
        if ($hex -ne (Get-CurrentAccent)) {
            $todo += [pscustomobject]@{ Tweak = (Get-AccentTweak $hex); Enable = $true }
        }
    }
    $errors = @()
    if ($todo) {
        Save-Backup -Tweaks @($todo | ForEach-Object { $_.Tweak })
        foreach ($c in $todo) { $errors += @(Set-Tweak $c.Tweak $c.Enable) }
    }
    $needsRestart = $false
    $items = @()
    foreach ($c in $todo) {
        if ($c.Tweak.NeedsRestart) { $needsRestart = $true }
        $items += if ($c.Tweak.Id -eq 'accent') { "Set the accent color to $hex" }
        elseif ($c.Enable) { "Turned on: $($c.Tweak.Title)" }
        else { "Turned off: $($c.Tweak.Title)" }
    }
    Add-HistoryEntry -Source $Source -Items $items
    [pscustomobject]@{ Changed = $todo.Count; NeedsRestart = $needsRestart; Errors = $errors; Skipped = $skipped }
}

function Get-CurrentSwitches {
    $switches = [ordered]@{}
    foreach ($t in Get-StaticTweaks) { $switches[$t.Id] = Get-TweakState $t }
    $switches
}

function Get-RecommendedSwitches {
    $switches = @{}
    foreach ($t in Get-Tweaks) { if ($t.Recommended) { $switches[$t.Id] = $true } }
    $switches
}

# Ready-made combinations of switches and an accent color. A look only sets
# the options it lists and leaves the rest alone.
function Get-Looks {
    if ($script:LooksCache) { return $script:LooksCache }
    $clean = Get-RecommendedSwitches
    $clean['dark-mode'] = $false
    $clean['explorer-this-pc'] = $true
    $tidyTaskbar = @{
        'hide-search' = $true; 'hide-taskview' = $true; 'hide-widgets' = $true
        'hide-chat' = $true; 'hide-copilot' = $true; 'no-search-highlights' = $true
    }
    $midnight = $tidyTaskbar.Clone()
    foreach ($k in 'dark-mode', 'transparency', 'accent-titlebars', 'accent-taskbar', 'no-suggestions') { $midnight[$k] = $true }
    $wallpaper = $tidyTaskbar.Clone()
    foreach ($k in 'hide-desktop-icons', 'taskbar-autohide', 'hide-spotlight-icon', 'dark-mode', 'transparency') { $wallpaper[$k] = $true }
    $glass = $tidyTaskbar.Clone()
    foreach ($k in 'dark-mode', 'transparency', 'glass-taskbar', 'no-suggestions') { $glass[$k] = $true }
    foreach ($k in 'accent-titlebars', 'accent-taskbar') { $glass[$k] = $false }
    $sunsetGlass = $tidyTaskbar.Clone()
    foreach ($k in 'dark-mode', 'transparency', 'glass-taskbar', 'accent-titlebars', 'accent-taskbar', 'no-suggestions') { $sunsetGlass[$k] = $true }
    $sunrise = $tidyTaskbar.Clone()
    foreach ($k in 'transparency', 'accent-titlebars', 'no-suggestions') { $sunrise[$k] = $true }
    foreach ($k in 'dark-mode', 'accent-taskbar') { $sunrise[$k] = $false }
    $script:LooksCache = @(
        [pscustomobject]@{
            Id = 'clean'; Name = 'Clean & light'; Accent = $null; Switches = $clean
            Description = 'Everything from Recommended, in light mode: a tidy taskbar and Start, no ads, no clutter.'
        }
        [pscustomobject]@{
            Id = 'midnight'; Name = 'Midnight'; Accent = '#7C6CF2'; Switches = $midnight
            Description = 'Dark mode with see-through glass, and a purple accent on title bars, Start and the taskbar.'
        }
        [pscustomobject]@{
            Id = 'sunset-glass'; Name = 'Sunset glass'; Accent = '#E8622C'; Switches = $sunsetGlass; Glass = 'sunset'
            Description = 'Warm amber glass, like a sunset: an amber see-through taskbar, orange title bars and Start, dark mode, over your own wallpaper.'
        }
        [pscustomobject]@{
            Id = 'glass'; Name = 'Glass'; Accent = $null; Switches = $glass
            Description = 'Clear frosted glass, like a phone: a see-through taskbar and Start that let your wallpaper shine through, dark mode and no colored tints. Glow''s own window turns to glass too.'
        }
        [pscustomobject]@{
            Id = 'wallpaper'; Name = 'Wallpaper first'; Accent = $null; Switches = $wallpaper
            Description = 'Made for Wallpaper Engine: no desktop icons, a taskbar that hides itself, dark see-through menus.'
        }
        [pscustomobject]@{
            Id = 'sunrise'; Name = 'Sunrise'; Accent = '#F7630C'; Switches = $sunrise
            Description = 'Light mode with see-through glass and warm orange title bars, on a tidy taskbar.'
        }
        [pscustomobject]@{
            Id = 'max-fps'; Name = 'Max FPS'; Accent = $null
            Description = 'Game Mode on, no background recording, windowed-game optimizations, the high performance power plan and no background apps. Leaves your look alone.'
            Switches = @{
                'game-mode' = $true; 'no-game-recording' = $true; 'windowed-games' = $true
                'power-plan' = $true; 'no-background-apps' = $true; 'gpu-scheduling' = $true
            }
        }
        [pscustomobject]@{
            Id = 'classic'; Name = 'Classic'; Accent = '#0078D4'
            Description = 'Feels like older Windows: icons on the left, labelled taskbar buttons, the full right-click menu and blue title bars.'
            Switches = @{
                'taskbar-left' = $true; 'taskbar-never-combine' = $true; 'classic-menu' = $true
                'explorer-this-pc' = $true; 'clock-seconds' = $true; 'dark-mode' = $false
                'accent-titlebars' = $true; 'accent-taskbar' = $false
            }
        }
    )
    $script:LooksCache
}

# Looks you saved yourself, kept in looks.json.
function Get-MyLooksPath { Join-Path $script:DataDir 'looks.json' }
function Get-MyLooks {
    if ($null -ne $script:MyLooksCache) { return $script:MyLooksCache }
    $list = @()
    foreach ($entry in @(Read-JsonArray (Get-MyLooksPath))) {
        try {
            $switches = @{}
            foreach ($p in $entry.switches.PSObject.Properties) { if ($p.Value -is [bool]) { $switches[$p.Name] = $p.Value } }
            $accent = $null
            if ($entry.PSObject.Properties.Name -contains 'accent' -and $entry.accent) { $accent = ConvertTo-AccentHex $entry.accent }
            $on = @($switches.Values | Where-Object { $_ }).Count
            $list += [pscustomobject]@{
                Id = [string]$entry.id; Name = [string]$entry.name; Accent = $accent; Switches = $switches; Mine = $true
                Description = "Your own look, saved $([string]$entry.saved): $on options on$(if ($accent) { ", accent $accent" })."
            }
        }
        catch { }
    }
    $script:MyLooksCache = $list
    $list
}
function Save-MyLooks([object[]]$Looks) {
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    $plain = @($Looks | ForEach-Object {
            $sw = [ordered]@{}
            foreach ($k in @($_.Switches.Keys | Sort-Object)) { $sw[$k] = [bool]$_.Switches[$k] }
            $saved = if ($_.Description -match 'saved (\d{4}-\d\d-\d\d)') { $Matches[1] } else { (Get-Date).ToString('yyyy-MM-dd') }
            [ordered]@{ id = $_.Id; name = $_.Name; accent = $_.Accent; switches = $sw; saved = $saved }
        })
    ConvertTo-Json -InputObject $plain -Depth 4 | Set-Content -LiteralPath (Get-MyLooksPath) -Encoding UTF8
    $script:MyLooksCache = $null
}

# Saves a setup as a look with your own name. The same name replaces it.
# Returns the look.
function Add-MyLook {
    param([string]$Name, [System.Collections.IDictionary]$Switches, [string]$Accent)
    $Name = $Name.Trim()
    if (-not $Name) { throw 'Give your look a name first.' }
    if ($Name.Length -gt 40) { throw 'Keep the name to 40 letters or fewer.' }
    $slug = ($Name.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    if (-not $slug) { $slug = 'look' }
    $id = "my-$slug"
    if ($script:LooksCache -and @($script:LooksCache | Where-Object { $_.Name -eq $Name -or $_.Id -eq $slug })) {
        throw "'$Name' is one of Glow's own looks. Pick another name."
    }
    $sw = @{}
    foreach ($k in $Switches.Keys) { $sw[$k] = [bool]$Switches[$k] }
    if ($Accent) { $Accent = ConvertTo-AccentHex $Accent } else { $Accent = $null }
    $look = [pscustomobject]@{
        Id = $id; Name = $Name; Accent = $Accent; Switches = $sw; Mine = $true
        Description = "Your own look, saved $((Get-Date).ToString('yyyy-MM-dd'))."
    }
    $others = @(Get-MyLooks | Where-Object { $_.Id -ne $id })
    Save-MyLooks (@($others) + $look)
    Find-Look $id
}
function Remove-MyLook([string]$Id) {
    $mine = @(Get-MyLooks)
    if (-not ($mine | Where-Object Id -eq $Id)) { return $false }
    Save-MyLooks @($mine | Where-Object { $_.Id -ne $Id })
    $true
}
function Test-MyLook($Look) { [bool]($Look.PSObject.Properties['Mine'] -and $Look.Mine) }

function Find-Look {
    param([string]$Name)
    @(Get-Looks) + @(Get-MyLooks) | Where-Object { $_.Id -eq $Name -or $_.Name -eq $Name } | Select-Object -First 1
}

function Get-Tweak([string]$Id) {
    foreach ($t in Get-Tweaks) { if ($t.Id -eq $Id) { return $t } }
}

# ---------------------------------------------------------------------------
# History: what Glow changed and when, newest first
# ---------------------------------------------------------------------------

function Get-HistoryPath { Join-Path $script:DataDir 'history.json' }

function Read-History { Read-JsonArray (Get-HistoryPath) }

function Add-HistoryEntry {
    param([string]$Source, [string[]]$Items, [datetime]$Time = (Get-Date))
    if (-not $Items) { return }
    # History is a nice extra: it never gets in the way of a change.
    try {
        $entry = [pscustomobject]@{ time = $Time.ToString('s'); source = $Source; items = @($Items) }
        $entries = @($entry) + @(Read-History)
        if ($entries.Count -gt 200) { $entries = $entries[0..199] }
        if (-not (Test-Path -LiteralPath $script:DataDir)) {
            New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
        }
        ConvertTo-Json -InputObject $entries -Depth 4 | Set-Content -LiteralPath (Get-HistoryPath) -Encoding UTF8
    }
    catch { }
}

function Format-HistoryEntry($Entry) {
    $time = if ($Entry.time -is [datetime]) { $Entry.time }
    else { [datetime]::Parse($Entry.time, [Globalization.CultureInfo]::InvariantCulture) }
    [pscustomobject]@{
        Heading = '{0} - {1}' -f $time.ToString('ddd d MMM yyyy, HH:mm'), $Entry.source
        Items   = @($Entry.items)
    }
}

# ---------------------------------------------------------------------------
# FPS check-up
# ---------------------------------------------------------------------------

# What Windows says about this PC. Each part is optional: a part Windows
# won't answer is left out rather than failing the check-up.
# Apps using a lot of processor right now, measured over a second and
# added up per app (a browser runs as many processes): name and percent of
# the whole processor, busiest first.
# Windows Update has installed something that needs a restart to finish.
function Test-RestartPending {
    (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or
    (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')
}

function Get-BusyApps {
    param([int]$Milliseconds = 1000)
    $skip = @('Idle', 'System', 'Registry', 'Memory Compression', 'Secure System', 'dwm', 'csrss', 'audiodg', 'powershell', 'pwsh')
    $before = @{}
    foreach ($p in Get-Process) { if ($p.CPU) { $before[$p.Id] = $p.CPU } }
    $clock = [Diagnostics.Stopwatch]::StartNew()
    Start-Sleep -Milliseconds $Milliseconds
    $seconds = $clock.Elapsed.TotalSeconds * [Environment]::ProcessorCount
    $used = @{}
    $sample = @{}
    foreach ($p in Get-Process) {
        if (-not $p.CPU -or -not $before.ContainsKey($p.Id) -or $p.Id -eq $PID -or $skip -contains $p.ProcessName) { continue }
        $used[$p.ProcessName] = [double]$used[$p.ProcessName] + ($p.CPU - $before[$p.Id])
        $sample[$p.ProcessName] = $p
    }
    foreach ($name in @($used.Keys | Sort-Object { $used[$_] } -Descending | Select-Object -First 3)) {
        $percent = [int][math]::Round(100 * $used[$name] / $seconds)
        if ($percent -lt 10) { continue }
        # A friendlier name, such as 'Google Chrome' for chrome, where Windows lets us read it.
        $label = $name
        try {
            $description = $sample[$name].MainModule.FileVersionInfo.FileDescription
            if ($description) { $label = $description }
        }
        catch { }
        [pscustomobject]@{ Name = $label; Percent = $percent }
    }
}

# Apps that draw over games or record them, by process name.
$script:OverlayApps = [ordered]@{
    'RTSS' = 'RivaTuner Statistics Server'; 'MSIAfterburner' = 'MSI Afterburner'; 'Overwolf' = 'Overwolf'
    'NVIDIA Share' = 'NVIDIA overlay (GeForce Experience or the NVIDIA app)'; 'Medal' = 'Medal'
    'MedalEncoder' = 'Medal'; 'Outplayed' = 'Outplayed'; 'obs64' = 'OBS Studio'; 'Streamlabs OBS' = 'Streamlabs'
}
function Get-RunningOverlays {
    $names = @(Get-Process -ErrorAction SilentlyContinue | ForEach-Object ProcessName)
    @($script:OverlayApps.Keys | Where-Object { $names -contains $_ } | ForEach-Object { $script:OverlayApps[$_] } | Select-Object -Unique)
}

function Get-CheckupFacts {
    $facts = [ordered]@{
        OnBattery = $false; WallpaperEngine = $false; Gpus = @()
        FreeMemoryGB = $null; TotalMemoryGB = $null
        GameMode = $true; Recording = $false; HighPerformance = $false; StartupApps = 0
        RefreshNow = 0; RefreshBest = 0; DiskFreeGB = $null; DiskSizeGB = $null
        BusyApps = @(); RestartPending = $false; Overlays = @(); MouseAcceleration = $false; GpuScheduling = $true
        MemoryRated = 0; MemoryRunning = 0; SystemDiskType = ''; Battery = $null
    }
    try {
        $batteries = @(Get-CimInstance -ClassName Win32_Battery -ErrorAction Stop)
        $facts.OnBattery = [bool]($batteries | Where-Object { $_.BatteryStatus -eq 1 })
    }
    catch { }
    $facts.WallpaperEngine = [bool](Get-Process -Name wallpaper32, wallpaper64 -ErrorAction SilentlyContinue)
    $facts.Battery = Get-BatteryHealth
    $facts.Overlays = @(Get-RunningOverlays)
    try { $facts.MouseAcceleration = -not (Get-TweakState (Get-Tweak 'no-mouse-acceleration')) } catch { }
    try { $facts.GpuScheduling = [bool](Get-TweakState (Get-Tweak 'gpu-scheduling')) } catch { }
    try {
        $facts.Gpus = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop | ForEach-Object {
                [pscustomobject]@{ Name = $_.Name; DriverDate = $_.DriverDate }
            })
    }
    catch { }
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        $facts.FreeMemoryGB = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
        $facts.TotalMemoryGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    }
    catch { }
    try {
        if (Initialize-Native) {
            $rates = [GlowNative.Win32]::RefreshRates()
            $facts.RefreshNow = $rates[0]
            $facts.RefreshBest = $rates[1]
        }
    }
    catch { }
    try {
        $drive = $env:SystemDrive
        if (-not $drive) { $drive = 'C:' }
        $disk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$drive'" -ErrorAction Stop
        if ($disk.Size) {
            $facts.DiskFreeGB = [math]::Round($disk.FreeSpace / 1GB, 1)
            $facts.DiskSizeGB = [math]::Round($disk.Size / 1GB, 1)
        }
    }
    catch { }
    try { $facts.BusyApps = @(Get-BusyApps) } catch { }
    $facts.RestartPending = Test-RestartPending
    try {
        $letter = ([string]$env:SystemDrive).TrimEnd(':')
        if (-not $letter) { $letter = 'C' }
        $number = (Get-Partition -DriveLetter $letter -ErrorAction Stop).DiskNumber
        $disk = Get-PhysicalDisk -ErrorAction Stop | Where-Object { [string]$_.DeviceId -eq [string]$number } | Select-Object -First 1
        if ($disk) { $facts.SystemDiskType = [string]$disk.MediaType }
    }
    catch { }
    try {
        $sticks = @(Get-CimInstance -ClassName Win32_PhysicalMemory -ErrorAction Stop)
        $rated = @($sticks | ForEach-Object { [int]$_.Speed } | Where-Object { $_ -gt 0 })
        $running = @($sticks | ForEach-Object { [int]$_.ConfiguredClockSpeed } | Where-Object { $_ -gt 0 })
        if ($rated -and $running) {
            $facts.MemoryRated = ($rated | Measure-Object -Minimum).Minimum
            $facts.MemoryRunning = ($running | Measure-Object -Minimum).Minimum
        }
    }
    catch { }
    $facts.GameMode = Get-TweakState (Get-Tweak 'game-mode')
    $facts.Recording = -not (Get-TweakState (Get-Tweak 'no-game-recording'))
    $facts.HighPerformance = Get-TweakState (Get-Tweak 'power-plan')
    $facts.StartupApps = @(Get-StartupTweaks | Where-Object { Get-TweakState $_ }).Count
    [pscustomobject]$facts
}

# The findings as plain text, for pasting into a help forum or chat.
function Format-CheckupText($Findings, [datetime]$Now = (Get-Date)) {
    $mark = @{ warn = '[!]'; tip = '[i]'; good = '[ok]' }
    $lines = @("Glow FPS check-up, $($Now.ToString('d MMM yyyy HH:mm'))")
    foreach ($f in $Findings) { $lines += "$($mark[$f.Level]) $($f.Text)" }
    $lines -join [Environment]::NewLine
}

function New-Finding([string]$Level, [string]$Text, [string]$Fix = '') {
    [pscustomobject]@{ Level = $Level; Text = $Text; Fix = $Fix }
}

# Turns the facts into findings: 'warn' slows games down, 'tip' might,
# 'good' is fine. A Fix names the Glow option that deals with it.
function Get-CheckupFindings {
    param($Facts, [datetime]$Now = (Get-Date))
    $found = @()
    if ($Facts.OnBattery) {
        $found += New-Finding 'warn' 'Your PC is running on battery. Most gaming laptops are much slower unplugged.'
    }
    if ($Facts.WallpaperEngine) {
        $found += New-Finding 'tip' 'Wallpaper Engine is running. Set it to pause while you play (see the tip below), or it keeps using your graphics card.'
    }
    if ($Facts.MouseAcceleration) {
        $found += New-Finding 'tip' 'Mouse acceleration (Enhance pointer precision) is on, so how far your aim moves depends on how fast you move the mouse. Most shooter players turn it off.' 'no-mouse-acceleration'
    }
    if (-not $Facts.GpuScheduling) {
        $found += New-Finding 'tip' 'Hardware-accelerated GPU scheduling is off. It can lower input lag and is needed for DLSS Frame Generation. Click Run as admin to switch it on.' 'gpu-scheduling'
    }
    if (@($Facts.Overlays).Count) {
        $found += New-Finding 'tip' "Running now: $(@($Facts.Overlays) -join ', '). Overlays and recorders draw over your game and can cost FPS or add stutter. Close the ones you aren't using while you play."
    }
    if ($Facts.Recording) {
        $found += New-Finding 'warn' 'Xbox Game Bar can record in the background, which costs FPS.' 'no-game-recording'
    }
    if (-not $Facts.GameMode) {
        $found += New-Finding 'warn' 'Game Mode is off.' 'game-mode'
    }
    if (-not $Facts.HighPerformance) {
        $found += New-Finding 'tip' 'Your power plan saves power. The high performance plan can help in CPU-heavy games.' 'power-plan'
    }
    if ($Facts.RefreshNow -gt 1 -and $Facts.RefreshBest -gt $Facts.RefreshNow + 5) {
        $found += New-Finding 'warn' "Your screen runs at $($Facts.RefreshNow) Hz but can do $($Facts.RefreshBest) Hz, so you never see more than $($Facts.RefreshNow) FPS. Pick $($Facts.RefreshBest) Hz under Advanced display." 'ms-settings:display-advanced'
    }
    elseif ($Facts.RefreshNow -gt 60) {
        $found += New-Finding 'good' "Your screen runs at its best refresh rate, $($Facts.RefreshNow) Hz."
    }
    if ($Facts.DiskSizeGB -and $Facts.DiskFreeGB -ne $null -and
        ($Facts.DiskFreeGB -lt 15 -or ($Facts.DiskFreeGB / $Facts.DiskSizeGB) -lt 0.1)) {
        $found += New-Finding 'tip' "Only $($Facts.DiskFreeGB) GB is free on your Windows drive. Games can stutter and updates fail when it fills up. Storage Sense can clear temporary files." 'ms-settings:storagesense'
    }
    foreach ($gpu in @($Facts.Gpus)) {
        # Remote, virtual and streaming screens aren't graphics cards.
        if ($gpu.Name -match 'Hyper-V|Remote Display|Virtual Display|Indirect Display|Parsec|Meta Virtual|Spacedesk') { continue }
        if ($gpu.Name -match 'Basic Display|Basic Render') {
            $found += New-Finding 'warn' "Windows is using a basic driver for '$($gpu.Name)'. Install the proper driver from NVIDIA, AMD or Intel."
        }
        elseif ($gpu.DriverDate -is [datetime] -and ($Now - $gpu.DriverDate).TotalDays -gt 180) {
            $found += New-Finding 'warn' ("The driver for $($gpu.Name) is from {0}, more than 6 months old. New drivers often add FPS in recent games." -f $gpu.DriverDate.ToString('d MMM yyyy'))
        }
        elseif ($gpu.DriverDate -is [datetime]) {
            $found += New-Finding 'good' ("The driver for $($gpu.Name) is recent ({0})." -f $gpu.DriverDate.ToString('d MMM yyyy'))
        }
    }
    if ($Facts.TotalMemoryGB -and $Facts.FreeMemoryGB -ne $null -and ($Facts.FreeMemoryGB / $Facts.TotalMemoryGB) -lt 0.15) {
        $found += New-Finding 'tip' "Only $($Facts.FreeMemoryGB) GB of $($Facts.TotalMemoryGB) GB memory is free. Close browsers and launchers you don't need before playing."
    }
    foreach ($app in @($Facts.BusyApps)) {
        $found += New-Finding 'tip' "$($app.Name) is using $($app.Percent)% of your processor right now. If you don't need it while you play, close it first."
    }
    $real = @(Get-RealGpus $Facts.Gpus)
    if ($real.Count -ge 2) {
        $found += New-Finding 'tip' ("This PC has two graphics cards ({0}). If a game runs slowly, make it use the faster one under 'Graphics card for a game' below." -f (($real | ForEach-Object Name) -join ' and '))
    }
    if ($Facts.MemoryRunning -gt 0 -and $Facts.MemoryRunning -lt $Facts.MemoryRated * 0.95) {
        $found += New-Finding 'tip' "Your memory runs at $($Facts.MemoryRunning) MT/s but is rated for $($Facts.MemoryRated). On a desktop PC, turning on XMP (Intel) or EXPO (AMD) in the BIOS lets it run at full speed, which helps in CPU-heavy games."
    }
    if ($Facts.SystemDiskType -eq 'HDD') {
        $found += New-Finding 'tip' 'Windows is on a hard disk, not an SSD. Moving to an SSD makes games load and stutter far less, and makes the whole PC feel faster.'
    }
    elseif ($Facts.SystemDiskType -eq 'SSD') {
        $found += New-Finding 'good' 'Windows is on an SSD.'
    }
    if ($Facts.RestartPending) {
        $found += New-Finding 'tip' 'Windows has updates waiting for a restart. Restart before a long gaming session, so updates don''t finish in the background while you play.'
    }
    if ($Facts.PSObject.Properties['Battery'] -and $Facts.Battery) {
        $b = $Facts.Battery
        if ($b.Percent -lt 80) {
            $found += New-Finding 'tip' "Your battery holds $($b.Percent)% of what it did when new ($([math]::Round($b.FullMWh / 1000)) of $([math]::Round($b.DesignMWh / 1000)) Wh), so it runs out sooner. Keeping it plugged in while gaming, or a new battery, helps."
        }
        else { $found += New-Finding 'good' "Battery health: it holds $($b.Percent)% of what it did when new." }
    }
    if ($Facts.StartupApps -ge 6) {
        $found += New-Finding 'tip' "$($Facts.StartupApps) apps start with Windows and keep running in the background. Turn off the ones you don't need on the Startup tab."
    }
    if (-not ($found | Where-Object { $_.Level -ne 'good' })) {
        $found += New-Finding 'good' 'Nothing that slows games down that Glow can see.'
    }
    $found
}

# ---------------------------------------------------------------------------
# Game session: Max FPS while you play, then back to how it was
# ---------------------------------------------------------------------------

function Get-SessionPath { Join-Path $script:DataDir 'game-session.json' }

function Test-GameSession { Test-Path -LiteralPath (Get-SessionPath) }

# Remembers exactly what the Max FPS options are about to change (power
# plan included), then switches them on.
function Start-GameSession {
    param([bool]$IsWin11, [bool]$IsAdmin)
    if (Test-GameSession) { return $null }
    $look = Find-Look 'max-fps'
    $entries = @()
    $changing = @()
    foreach ($id in $look.Switches.Keys) {
        $t = Get-Tweak $id
        if (Get-Availability $t $IsWin11 $IsAdmin) { continue }
        if ((Get-TweakState $t) -eq [bool]$look.Switches[$id]) { continue }
        $changing += $t.Title
        foreach ($s in $t.Settings) { $entries += New-BackupEntry $s }
    }
    if (-not (Test-Path -LiteralPath $script:DataDir)) {
        New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    }
    $data = [ordered]@{ started = (Get-Date).ToString('s'); changed = @($changing); entries = @($entries) }
    ConvertTo-Json -InputObject $data -Depth 5 | Set-Content -LiteralPath (Get-SessionPath) -Encoding UTF8
    Invoke-Changes -Desired $look.Switches -IsWin11 $IsWin11 -IsAdmin $IsAdmin -Source 'Game session started'
}

# Puts back exactly what the game session changed.
function Stop-GameSession {
    if (-not (Test-GameSession)) { return $null }
    $data = Get-Content -LiteralPath (Get-SessionPath) -Raw | ConvertFrom-Json
    $entries = @(foreach ($e in $data.entries) { $e })
    $changed = @(foreach ($c in $data.changed) { $c })
    $errors = @(Restore-Entries $entries)
    Remove-Item -LiteralPath (Get-SessionPath) -Force
    Add-HistoryEntry -Source 'Game session ended' -Items @($changed | ForEach-Object { "Put back: $_" })
    [pscustomobject]@{ Changed = $changed.Count; NeedsRestart = $false; Errors = $errors; Skipped = @() }
}

# ---------------------------------------------------------------------------
# Graphics card per game: on PCs with two (most gaming laptops), Windows
# sometimes runs a game on the slower, power-saving one.
# ---------------------------------------------------------------------------

$script:GpuKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'

# Games you've chosen a graphics card for: path and preference
# (1 power saving, 2 high performance).
# Play a game with the Max FPS options on: start a game session, start the
# game, wait until it's closed, and put everything back. Waits for the
# game's own process, so it also works when a launcher like Steam starts
# the game.
function Test-GameRunning([string]$Name) { [bool](Get-Process -Name $Name -ErrorAction SilentlyContinue) }
# Is anything from this game's folder running? (For games started through Steam or Epic.)
function Test-GameInFolder([string]$Folder) {
    $prefix = $Folder.TrimEnd('\') + '\'
    [bool](Get-Process -ErrorAction SilentlyContinue | Where-Object {
            try { $_.Path -and $_.Path.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) } catch { $false }
        })
}

# --- Find my games: what Steam and Epic have installed -------------------------
function Get-SteamPath {
    $v = Get-RegValue 'HKCU:\Software\Valve\Steam' 'SteamPath'
    if ($v.Exists -and $v.Value) { ([string]$v.Value).Replace('/', '\') } else { '' }
}
# Steam's tools that aren't games.
$script:SteamNotGames = @('228980', '1070560', '1391110', '1628350', '1493710', '1826330', '2180100')
function Get-SteamGames {
    param([string]$SteamPath = (Get-SteamPath))
    if (-not $SteamPath -or -not (Test-Path -LiteralPath $SteamPath)) { return }
    $libraries = @($SteamPath)
    $vdf = Join-Path $SteamPath 'steamapps\libraryfolders.vdf'
    if (Test-Path -LiteralPath $vdf) {
        foreach ($m in [regex]::Matches([IO.File]::ReadAllText($vdf), '"path"\s+"([^"]+)"')) {
            $libraries += $m.Groups[1].Value.Replace('\\', '\')
        }
    }
    $seen = @{}
    foreach ($lib in $libraries) {
        $key = $lib.TrimEnd('\').ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $apps = Join-Path $lib 'steamapps'
        if (-not (Test-Path -LiteralPath $apps)) { continue }
        foreach ($acf in @(Get-ChildItem -LiteralPath $apps -Filter 'appmanifest_*.acf' -ErrorAction SilentlyContinue)) {
            $text = [IO.File]::ReadAllText($acf.FullName)
            $id = [regex]::Match($text, '"appid"\s+"(\d+)"').Groups[1].Value
            $name = [regex]::Match($text, '"name"\s+"([^"]+)"').Groups[1].Value
            $dir = [regex]::Match($text, '"installdir"\s+"([^"]+)"').Groups[1].Value
            if (-not $id -or -not $name -or -not $dir -or $script:SteamNotGames -contains $id -or $name -like 'Steamworks*') { continue }
            $folder = Join-Path $apps "common\$dir"
            if (-not (Test-Path -LiteralPath $folder)) { continue }
            [pscustomobject]@{ Name = $name; Store = 'Steam'; Folder = $folder; Launch = "steam://rungameid/$id" }
        }
    }
}
function Get-EpicGames {
    param([string]$Manifests = $(if ($env:ProgramData) { [IO.Path]::Combine($env:ProgramData, 'Epic\EpicGamesLauncher\Data\Manifests') } else { '' }))
    if (-not $Manifests -or -not (Test-Path -LiteralPath $Manifests)) { return }
    foreach ($item in @(Get-ChildItem -LiteralPath $Manifests -Filter '*.item' -ErrorAction SilentlyContinue)) {
        try { $m = [IO.File]::ReadAllText($item.FullName) | ConvertFrom-Json } catch { continue }
        $props = $m.PSObject.Properties.Name
        if ($props -contains 'bIsIncompleteInstall' -and $m.bIsIncompleteInstall) { continue }
        if (-not ($props -contains 'DisplayName' -and $props -contains 'InstallLocation' -and $props -contains 'AppName')) { continue }
        if (-not $m.InstallLocation -or -not (Test-Path -LiteralPath $m.InstallLocation)) { continue }
        $ns = if ($props -contains 'CatalogNamespace') { $m.CatalogNamespace } else { '' }
        $item2 = if ($props -contains 'CatalogItemId') { $m.CatalogItemId } else { '' }
        $launch = if ($ns -and $item2) { "com.epicgames.launcher://apps/$ns%3A$item2%3A$($m.AppName)?action=launch&silent=true" }
        else { "com.epicgames.launcher://apps/$($m.AppName)?action=launch&silent=true" }
        [pscustomobject]@{ Name = [string]$m.DisplayName; Store = 'Epic'; Folder = [string]$m.InstallLocation; Launch = $launch }
    }
}
# Every game Glow can find, sorted by name.
function Get-InstalledGames {
    @(@(Get-SteamGames) + @(Get-EpicGames) | Where-Object { $_ } | Sort-Object Name)
}
# The game's own icon: the biggest program in its folder.
function Get-GameIcon([string]$Folder) {
    try {
        $exe = Get-ChildItem -LiteralPath $Folder -Filter '*.exe' -Recurse -Depth 2 -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notmatch '^(unins|crash|setup|redist|vc_redist|dxsetup|ue4prereq)' } |
            Sort-Object Length -Descending | Select-Object -First 1
        if ($exe) { $exe.FullName } else { '' }
    }
    catch { '' }
}
# Adds 'Glow - Play <game>' to the Start menu for a game Glow found.
function Add-GamePlayShortcut($Game) {
    $icon = Get-GameIcon $Game.Folder
    $safe = ($Game.Name -replace '[\\/:*?"<>|]', '').Trim()
    $params = @{ Name = "Glow - Play $safe"; Arguments = "-Play `"$($Game.Launch)`""; Description = "Play $($Game.Name) with the Max FPS options on" }
    if ($icon) { $params.Icon = $icon }
    [void](New-GlowShortcut @params)
    "Glow - Play $safe"
}
function Wait-Seconds([int]$Seconds) { Start-Sleep -Seconds $Seconds }
function Invoke-PlayGame {
    param([string]$Path, [bool]$IsWin11 = $true, [bool]$IsAdmin = $false, [int]$StartWait = 90)
    # A Steam or Epic link (from Find my games): watch the game's folder.
    $folder = ''
    if ($Path -match '^[a-z][a-z0-9+.-]*://') {
        $game = Get-InstalledGames | Where-Object { $_.Launch -eq $Path } | Select-Object -First 1
        if (-not $game) { throw "Can't find that game any more. Is it still installed? Find it again in Play with Max FPS." }
        $name = $game.Name
        $folder = $game.Folder
    }
    elseif (-not $Path -or -not (Test-Path -LiteralPath $Path)) { throw "Can't find the game: $Path" }
    else { $name = [IO.Path]::GetFileNameWithoutExtension($Path) }
    $isRunning = if ($folder) { { Test-GameInFolder $folder } } else { { Test-GameRunning $name } }
    $mine = $null
    if (-not (Test-GameSession)) { $mine = Start-GameSession -IsWin11 $IsWin11 -IsAdmin $IsAdmin }
    try {
        if ($folder) { Start-Process $Path } else { Start-Process -FilePath $Path -WorkingDirectory (Split-Path -Parent $Path) }
        # Give a launcher time to start the game itself.
        $waited = 0
        while (-not (& $isRunning) -and $waited -lt $StartWait) { Wait-Seconds 3; $waited += 3 }
        # Then wait until it has been closed for two checks in a row.
        $gone = 0
        while ($gone -lt 2) {
            Wait-Seconds 5
            if (& $isRunning) { $gone = 0 } else { $gone++ }
        }
    }
    finally {
        # Only end the session this started; one you started yourself stays.
        if ($mine) { [void](Stop-GameSession) }
    }
    [pscustomobject]@{ Game = $name; StartedSession = [bool]$mine }
}

function Get-GpuChoices {
    foreach ($name in @(Get-RegValueNames $script:GpuKey | Where-Object { $_ -and $_ -ne 'DirectXUserGlobalSettings' } | Sort-Object)) {
        $map = ConvertFrom-ListValue ([string](Get-RegValue $script:GpuKey $name).Value)
        $pref = if ($map.Contains('GpuPreference')) { [int]$map['GpuPreference'] } else { 0 }
        [pscustomobject]@{ Path = $name; Preference = $pref }
    }
}

# Same as Settings > System > Display > Graphics. Backed up first, so Undo
# all takes it away again.
function Set-GpuChoice {
    param([string]$Exe, [switch]$Remove)
    if (-not $Exe) { throw 'Choose a game first.' }
    if (-not $Remove -and $Exe -notlike '*.exe') { throw 'Choose the game''s .exe file.' }
    $setting = New-Setting $script:GpuKey $Exe 'GpuPreference=2;' $null -Type String
    Save-Backup -Tweaks @([pscustomobject]@{ Settings = @($setting) })
    $game = [IO.Path]::GetFileNameWithoutExtension($Exe)
    if ($Remove) {
        Remove-RegValue $script:GpuKey $Exe ''
        Add-HistoryEntry -Source 'Graphics card' -Items @("$game uses the graphics card Windows picks again")
    }
    else {
        Set-RegValue $script:GpuKey $Exe 'GpuPreference=2;' 'String'
        Add-HistoryEntry -Source 'Graphics card' -Items @("$game uses the high performance graphics card")
    }
}

# Real graphics cards, leaving out remote and virtual screens.
function Get-RealGpus($Gpus) {
    @($Gpus | Where-Object { $_.Name -notmatch 'Hyper-V|Remote Display|Virtual Display|Indirect Display|Parsec|Meta Virtual|Spacedesk|Basic Display|Basic Render' })
}

# ---------------------------------------------------------------------------
# Updates: Glow fetches the latest Glow.ps1 from GitHub, checks it, keeps
# the old one as Glow.ps1.bak and puts the new one in its place. Your
# settings, backup and history live elsewhere and are not touched.
# ---------------------------------------------------------------------------

$script:UpdateUrl = 'https://raw.githubusercontent.com/Snakes1354/Agrotus/main/glow/Glow.ps1'
function Get-UpdatePath { Join-Path $script:DataDir 'updates.json' }

function Get-UpdatePrefs {
    $p = [ordered]@{ auto = $true; lastCheck = ''; result = ''; message = '' }
    try {
        if (Test-Path -LiteralPath (Get-UpdatePath)) {
            $saved = Get-Content -LiteralPath (Get-UpdatePath) -Raw | ConvertFrom-Json
            foreach ($k in @($p.Keys)) { if ($saved.PSObject.Properties.Name -contains $k) { $p[$k] = $saved.$k } }
        }
    }
    catch { }
    $p
}
function Save-UpdatePrefs($Prefs) {
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    ConvertTo-Json -InputObject $Prefs | Set-Content -LiteralPath (Get-UpdatePath) -Encoding UTF8
}
function Save-UpdateCheck([string]$Result, [string]$Message = '') {
    $p = Get-UpdatePrefs
    $p.lastCheck = (Get-Date).ToString('yyyy-MM-dd HH:mm')
    $p.result = $Result
    $p.message = $Message
    Save-UpdatePrefs $p
}
function Set-AutoUpdate([bool]$On) {
    $p = Get-UpdatePrefs
    $p.auto = $On
    Save-UpdatePrefs $p
    try { Sync-UpdateTask } catch { }
}

# Updates in the background too, so Glow is already the newest version when
# you open it: a few minutes after you sign in, and once a day.
$script:UpdateTaskName = 'Glow updates'
function Register-UpdateTask {
    $launch = Get-GlowLaunch '-Update'
    $action = New-ScheduledTaskAction -Execute $launch.File -Argument $launch.Arguments
    $logon = New-ScheduledTaskTrigger -AtLogOn -User ([Security.Principal.WindowsIdentity]::GetCurrent().Name)
    $logon.Delay = 'PT3M'
    $daily = New-ScheduledTaskTrigger -Daily -At ([datetime]::ParseExact('13:17', 'HH:mm', $null))
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -RunOnlyIfNetworkAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
    Register-ScheduledTask -TaskName $script:UpdateTaskName -TaskPath $script:TaskPath -Action $action `
        -Trigger @($logon, $daily) -Settings $settings -Description 'Keeps Glow up to date. Made by Glow.' -Force | Out-Null
}
function Unregister-UpdateTask {
    Unregister-ScheduledTask -TaskName $script:UpdateTaskName -TaskPath $script:TaskPath -Confirm:$false -ErrorAction SilentlyContinue
}
# Remembers which Glow the task runs, so it is only made again when that changes.
function Get-UpdateTaskMarker { Join-Path $script:DataDir 'update-task' }
function Sync-UpdateTask {
    $marker = Get-UpdateTaskMarker
    $want = (Get-GlowLaunch '-Update').File + '|' + $script:GlowPath
    if ((Get-UpdatePrefs).auto) {
        $have = if (Test-Path -LiteralPath $marker) { (Get-Content -LiteralPath $marker -Raw).Trim() } else { '' }
        if ($have -eq $want) { return }
        Register-UpdateTask
        if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
        Set-Content -LiteralPath $marker -Value $want
    }
    elseif (Test-Path -LiteralPath $marker) {
        Unregister-UpdateTask
        Remove-Item -LiteralPath $marker -Force
    }
}

function New-UpdateClient {
    # Windows PowerShell 5.1 may not offer TLS 1.2 on its own; GitHub needs it.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $client = [Net.WebClient]::new()
    $client.Headers['User-Agent'] = 'Glow'
    $client.Encoding = [Text.Encoding]::UTF8
    $client
}
function Get-RemoteGlow { (New-UpdateClient).DownloadString($script:UpdateUrl) }
function Start-RemoteGlowDownload { (New-UpdateClient).DownloadStringTaskAsync($script:UpdateUrl) }

# Installs $Text as the new Glow.ps1 if it is a whole, working Glow and
# differs from this one. Returns 'current' or 'updated'; throws otherwise.
function Install-GlowUpdate {
    param([string]$Text, [string]$ScriptPath = $script:GlowPath)
    if (-not $ScriptPath) { throw "Can't tell where Glow is." }
    $new = ($Text.TrimStart([char]0xFEFF) -replace "`r`n", "`n")
    if ($new.Length -lt 50000 -or $new -notmatch 'function Get-WindowXaml' -or $new -notmatch 'function Invoke-GlowCommand') {
        throw "The download isn't a whole copy of Glow."
    }
    if ($new -match '[^\x00-\x7F]') { throw "The download has characters Glow can't use." }
    $errors = $null
    [void][Management.Automation.Language.Parser]::ParseInput($new, [ref]$null, [ref]$errors)
    if (@($errors).Count) { throw "The download doesn't run: $(@($errors)[0].Message)" }
    $old = ([IO.File]::ReadAllText($ScriptPath) -replace "`r`n", "`n")
    if ($old -eq $new) { return 'current' }
    $crlf = $new -replace "`n", "`r`n"
    $temp = "$ScriptPath.new"
    [IO.File]::WriteAllText($temp, $crlf, [Text.Encoding]::ASCII)
    Copy-Item -LiteralPath $ScriptPath -Destination "$ScriptPath.bak" -Force
    Move-Item -LiteralPath $temp -Destination $ScriptPath -Force
    Add-HistoryEntry -Source 'Update' -Items @('Glow was updated to the latest version')
    'updated'
}

# ---------------------------------------------------------------------------
# Keep my settings: big Windows updates sometimes put settings back to
# Windows' own. With this on, Glow re-applies your setup when you sign in.
# ---------------------------------------------------------------------------

$script:KeepTaskName = 'Glow keep my settings'
function Get-KeepPath { Join-Path $script:DataDir 'keep.glow.json' }
function Test-KeepSettings { Test-Path -LiteralPath (Get-KeepPath) }

function Register-KeepTask {
    $launch = Get-GlowLaunch '-Keep now'
    $action = New-ScheduledTaskAction -Execute $launch.File -Argument $launch.Arguments
    $trigger = New-ScheduledTaskTrigger -AtLogOn -User ([Security.Principal.WindowsIdentity]::GetCurrent().Name)
    $trigger.Delay = 'PT1M'
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
    Register-ScheduledTask -TaskName $script:KeepTaskName -TaskPath $script:TaskPath -Action $action `
        -Trigger $trigger -Settings $settings -Description 'Puts back your Glow setup if Windows reset it. Made by Glow.' -Force | Out-Null
}
function Unregister-KeepTask {
    Unregister-ScheduledTask -TaskName $script:KeepTaskName -TaskPath $script:TaskPath -Confirm:$false -ErrorAction SilentlyContinue
}

# Remembers the setup as it is now. The dark mode schedule owns dark mode,
# so it is left out while a schedule is on.
function Save-KeepFile {
    if (-not (Test-Path -LiteralPath $script:DataDir)) {
        New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    }
    $switches = Get-CurrentSwitches
    if (Get-Schedule) { $switches.Remove('dark-mode') }
    Export-GlowProfile -Path (Get-KeepPath) -Switches $switches -Accent (Get-CurrentAccent)
}

# After you change something on purpose, remember the new setup.
function Update-KeepFile { if (Test-KeepSettings) { Save-KeepFile } }

function Set-KeepSettings([bool]$On) {
    if ($On) {
        Register-KeepTask
        Save-KeepFile
        Add-HistoryEntry -Source 'Keep my settings' -Items @('Turned on: your setup is put back each time you sign in')
        return
    }
    $had = Test-KeepSettings
    Unregister-KeepTask
    Remove-Item -LiteralPath (Get-KeepPath) -Force -ErrorAction SilentlyContinue
    if ($had) { Add-HistoryEntry -Source 'Keep my settings' -Items @('Turned off') }
}

# Puts back anything that no longer matches. Skipped during a game session,
# which has its own way back.
function Invoke-KeepSettings {
    if (-not (Test-KeepSettings) -or (Test-GameSession)) { return $null }
    $file = Import-GlowProfile -Path (Get-KeepPath)
    $switches = $file.Switches
    if (Get-Schedule) { $switches.Remove('dark-mode') }
    $isWin11 = (Get-WindowsBuild) -ge 22000
    $result = Invoke-Changes -Desired $switches -IsWin11 $isWin11 -IsAdmin (Test-IsAdmin) -Accent $file.Accent -Source 'Keep my settings'
    if ($result.NeedsRestart) { Restart-Explorer }
    elseif ($result.Changed) { Send-ColorChange }
    $result
}

function ConvertTo-GlowProfileJson {
    param([System.Collections.IDictionary]$Switches, [string]$Accent, [switch]$Compress)
    $data = [ordered]@{ app = 'Glow'; version = 1; switches = $Switches }
    if ($Accent) { $data.accent = ConvertTo-AccentHex $Accent }
    ConvertTo-Json -InputObject $data -Depth 3 -Compress:$Compress
}
function Export-GlowProfile {
    param([string]$Path, [System.Collections.IDictionary]$Switches, [string]$Accent)
    ConvertTo-GlowProfileJson -Switches $Switches -Accent $Accent | Set-Content -LiteralPath $Path -Encoding UTF8
}

# A setup as one line of text, to paste in a chat: GLOW1- and the setup
# file, squeezed and written in letters and digits.
function ConvertTo-SetupCode {
    param([System.Collections.IDictionary]$Switches, [string]$Accent)
    # Sorted, so the same setup always gives the same code.
    $sorted = [ordered]@{}
    foreach ($k in @($Switches.Keys | Sort-Object)) { $sorted[$k] = [bool]$Switches[$k] }
    $bytes = [Text.Encoding]::UTF8.GetBytes((ConvertTo-GlowProfileJson -Switches $sorted -Accent $Accent -Compress))
    $mem = New-Object IO.MemoryStream
    $zip = New-Object IO.Compression.GZipStream($mem, [IO.Compression.CompressionMode]::Compress)
    $zip.Write($bytes, 0, $bytes.Length)
    $zip.Close()
    'GLOW1-' + [Convert]::ToBase64String($mem.ToArray())
}
function ConvertFrom-SetupCode([string]$Code) {
    $text = ($Code -replace '\s', '')
    if ($text -notmatch '^GLOW1-(.+)$') { throw "That isn't a Glow setup code. Codes start with GLOW1-." }
    try {
        $mem = New-Object IO.MemoryStream(, [Convert]::FromBase64String($Matches[1]))
        $zip = New-Object IO.Compression.GZipStream($mem, [IO.Compression.CompressionMode]::Decompress)
        $reader = New-Object IO.StreamReader($zip, [Text.Encoding]::UTF8)
        $json = $reader.ReadToEnd()
        $reader.Close()
    }
    catch { throw "That Glow setup code is incomplete. Copy the whole code and try again." }
    ConvertFrom-GlowProfileText $json
}

# Reads a setup file. Returns the switches it sets, plus any names Glow
# doesn't know (from a newer or edited file), which are ignored.
function Import-GlowProfile {
    param([string]$Path)
    if ($Path -match '^\s*GLOW1-') { return ConvertFrom-SetupCode $Path }
    ConvertFrom-GlowProfileText (Get-Content -LiteralPath $Path -Raw)
}
function ConvertFrom-GlowProfileText([string]$Text) {
    try { $data = $Text | ConvertFrom-Json } catch { $data = $null }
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
    $accent = $null
    if ($data.PSObject.Properties.Name -contains 'accent') {
        try { $accent = ConvertTo-AccentHex $data.accent } catch { $unknown += 'accent' }
    }
    [pscustomobject]@{ Switches = $switches; Unknown = $unknown; Accent = $accent }
}

# Runs Glow without the window. Returns the exit code.
# Takes away what Glow added outside its own folder: the scheduled tasks and
# the Start menu shortcuts it made. Your settings stay as they are. Used when
# Glow is uninstalled. Returns what it did.
function Remove-GlowExtras {
    if (Get-Schedule) { Set-DarkSchedule; 'Turned off the dark mode schedule.' } else { Unregister-GlowTask }
    if (Test-KeepSettings) { Set-KeepSettings $false; 'Turned off Keep my settings.' } else { Unregister-KeepTask }
    if (Test-WeeklyClean) { Set-WeeklyClean $false; 'Turned off the weekly clean-up.' } else { Unregister-CleanTask }
    Unregister-UpdateTask
    Remove-Item -LiteralPath (Get-UpdateTaskMarker) -Force -ErrorAction SilentlyContinue
    $folder = Get-ShortcutFolder
    if ($folder -and (Test-Path -LiteralPath $folder)) {
        foreach ($lnk in @(Get-ChildItem -LiteralPath $folder -Filter 'Glow - *.lnk' -ErrorAction SilentlyContinue)) {
            Remove-Item -LiteralPath $lnk.FullName -Force
            "Removed the shortcut $($lnk.BaseName)."
        }
    }
    if ((Get-RegValue $script:TtbRunKey $script:TtbRunName).Exists) {
        Set-TranslucentTBAtSignIn $false
        'TranslucentTB no longer starts through Glow when you sign in.'
    }
    $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    foreach ($pair in @(@('Glow quick search', 'Stop-QuickSearchProcess', 'Quick search'), @('Glow glass dock', 'Stop-DockProcess', 'The glass dock'), @('Glow desktop widgets', 'Stop-DeskProcess', 'Desktop widgets'))) {
        if (Get-Command $pair[1] -ErrorAction SilentlyContinue) { try { & $pair[1] | Out-Null } catch { Write-Verbose $_.Exception.Message } }
        if ((Get-RegValue $runKey $pair[0]).Exists) {
            Remove-ItemProperty -Path $runKey -Name $pair[0] -ErrorAction SilentlyContinue
            "$($pair[2]) no longer starts when you sign in."
        }
    }
    'Glow has tidied up. Your settings are as you left them.'
}

function Invoke-GlowCommand {
    param(
        [switch]$List, [switch]$Recommended, [string]$Load, [string]$Save,
        [string]$Accent, [string]$Look, [string[]]$On, [string[]]$Off, [string[]]$Toggle, [string[]]$Reset,
        [string]$Schedule, [switch]$ApplySchedule, [string]$GameSession, [switch]$Checkup,
        [string]$Keep, [switch]$Update, [string]$FastGpu, [string]$NormalGpu, [string]$Glass, [switch]$RestartTaskbar, [switch]$Share, [string]$SaveLook, [string]$Play, [switch]$Undo, [switch]$Cleanup, [switch]$NoRestart,
        [switch]$Clean, [string]$RemoveApps, [switch]$RestorePoint, [string]$UseLess,
        [switch]$KeepRecycleBin, [string]$WeeklyClean, [string]$PauseUpdates, [switch]$Games, [switch]$FixGlass,
        [switch]$Hogs, [string]$SteamOverlay, [string]$UpdateApps, [switch]$DiskUsage, [switch]$StartupReport, [string]$OutFile, [string]$Theme,
        [string]$Volume, [string]$Brightness, [string]$Media, [switch]$ListApps, [string]$Launch,
        [string]$Bluetooth, [string]$Power, [string]$Mic, [string]$Dock,
        [string]$NightLight, [string]$Focus, [string]$QuickSearch, [string]$Widgets
    )
    $isWin11 = (Get-WindowsBuild) -ge 22000
    $isAdmin = Test-IsAdmin

    if ($Accent) {
        try { $Accent = ConvertTo-AccentHex $Accent }
        catch { Write-Warning $_.Exception.Message; return 1 }
    }

    if ($WeeklyClean) {
        switch ($WeeklyClean) {
            'on' { Set-WeeklyClean $true; Write-Host 'Glow cleans up junk files every Sunday (never the Recycle Bin).' }
            'off' { Set-WeeklyClean $false; Write-Host 'The weekly clean-up is off.' }
            default { Write-Warning 'Use -WeeklyClean on or off.'; return 1 }
        }
        return 0
    }

    if ($PauseUpdates) {
        if ($PauseUpdates -ne 'status') {
            $weeks = 0
            if ($PauseUpdates -eq 'off') { $weeks = 0 }
            elseif (-not [int]::TryParse($PauseUpdates, [ref]$weeks) -or $weeks -lt 1) { Write-Warning 'Use -PauseUpdates 1 to 5 (weeks), off or status.'; return 1 }
            try { [void](Set-WindowsUpdatePause -Weeks $weeks -IsAdmin $isAdmin) }
            catch { Write-Warning $_.Exception.Message; return 1 }
        }
        Write-Host (Format-UpdatePause)
        return 0
    }

    # Results for the window, when it runs this in the background.
    $saveOut = {
        param($Data)
        if ($OutFile) { ConvertTo-Json -InputObject $Data -Depth 5 | Set-Content -LiteralPath $OutFile -Encoding UTF8 }
    }

    # Home widgets on the command line; each widget section defines its command.
    if ($Volume -or $Brightness) { return (Invoke-SoundCommand -Volume $Volume -Brightness $Brightness) }
    if ($Media) { return (Invoke-MediaCommand -Action $Media) }
    if ($ListApps -or $Launch) { return (Invoke-LauncherCommand -List:$ListApps -Launch $Launch) }
    if ($Bluetooth) { return (Invoke-NetworkCommand -Bluetooth $Bluetooth) }
    if ($Power) { return (Invoke-PowerCommand -Action $Power) }
    if ($Mic) { return (Invoke-MicCommand -Mic $Mic) }
    if ($Dock) { return (Invoke-DockCommand -Action $Dock) }
    if ($NightLight) { return (Invoke-StatusCommand -NightLight $NightLight) }
    if ($Focus) { return (Invoke-FocusCommand -Action $Focus) }
    if ($QuickSearch) { return (Invoke-QuickSearchCommand -Action $QuickSearch) }
    if ($Widgets) { return (Invoke-DeskCommand -Action $Widgets) }

    if ($Theme) {
        try { Set-GlowTheme $Theme }
        catch { Write-Warning $_.Exception.Message; return 1 }
        Restart-GlowExtrasForTheme
        Write-Host "Glow's theme is $((Get-GlowThemeInfo (Get-GlowTheme)).Name) the next time Glow opens."
        return 0
    }

    if ($Hogs) {
        $before = Get-ProcessSample
        Start-Sleep -Seconds 1
        foreach ($h in @(Get-ResourceHogs -Before $before -After (Get-ProcessSample) -Seconds 1)) {
            Write-Host ('{0,-32} {1,10} {2,6}% CPU' -f $h.Name, (Format-Size $h.Memory), $h.CpuPercent)
        }
        return 0
    }

    if ($SteamOverlay) {
        try {
            if ($SteamOverlay -in 'on', 'off') { Set-SteamOverlay -On ($SteamOverlay -eq 'on') }
            elseif ($SteamOverlay -ne 'status') { Write-Warning 'Use -SteamOverlay on, off or status.'; return 1 }
            $state = Get-SteamOverlay
            Write-Host $(if ($null -eq $state) { 'Steam is not installed.' } elseif ($state) { 'Steam overlay is on.' } else { 'Steam overlay is off.' })
            return 0
        }
        catch { Write-Warning $_.Exception.Message; return 1 }
    }

    if ($UpdateApps) {
        try {
            if ($UpdateApps -eq 'list') {
                $apps = @(Get-AppUpdates)
                & $saveOut ([ordered]@{ Apps = $apps })
                if (-not $apps) { Write-Host 'All your apps are up to date.' }
                foreach ($a in $apps) { Write-Host ('{0,-36} {1,-40} {2} > {3}' -f $a.Name, $a.Id, $a.Version, $a.Available) }
                return 0
            }
            $r = Update-Apps -Ids $UpdateApps
            & $saveOut ([ordered]@{ Updated = @($r.Updated); Failed = @($r.Failed) })
            foreach ($u in $r.Updated) { Write-Host "Updated $u" }
            foreach ($f in $r.Failed) { Write-Warning "Couldn't update $f" }
            return $(if ($r.Failed) { 1 } else { 0 })
        }
        catch {
            & $saveOut ([ordered]@{ Error = $_.Exception.Message; Apps = @() })
            Write-Warning $_.Exception.Message
            return 1
        }
    }

    if ($DiskUsage) {
        $folders = @(Get-DiskUsage)
        $free = ''
        try {
            $drive = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'" -ErrorAction Stop
            $free = "$(Format-Size $drive.FreeSpace) free of $(Format-Size $drive.Size) on $env:SystemDrive."
        }
        catch { }
        & $saveOut ([ordered]@{ Folders = @($folders); Free = $free })
        foreach ($f in $folders) { Write-Host ('{0,10}  {1}' -f (Format-Size $f.Bytes), $f.Path) }
        if ($free) { Write-Host $free }
        return 0
    }

    if ($StartupReport) {
        $report = Get-StartupReport -IsAdmin $isAdmin
        Write-Host (Format-StartupReport $report)
        return $(if ($report.Error) { 1 } else { 0 })
    }

    if ($FixGlass) {
        $problems = @(Get-GlassProblems (Get-GlassFacts))
        foreach ($d in @(Repair-Glass -Problems $problems -IsWin11 $isWin11 -IsAdmin $isAdmin -WaitForInstall)) { Write-Host "Fixed: $d" }
        $facts = Get-GlassFacts
        $after = @(Get-GlassProblems $facts)
        Write-Host (Format-GlassReport $facts $after)
        return $(if ($after | Where-Object { $_.Level -eq 'fix' }) { 1 } else { 0 })
    }

    if ($Games) {
        $found = @(Get-InstalledGames)
        if (-not $found) { Write-Host 'No Steam or Epic games found.' }
        foreach ($g in $found) { Write-Host ('{0,-40} {1,-6} {2}' -f $g.Name, $g.Store, $g.Launch) }
        return 0
    }

    if ($UseLess) {
        switch ($UseLess) {
            'on' {
                $r = Enable-UseLess -IsWin11 $isWin11 -IsAdmin $isAdmin
                if ($r.Result.Changed -and $r.Result.NeedsRestart -and -not $NoRestart) { Restart-Explorer }
                Write-Host "Use less is on: switched off $(@($r.Changed).Count) things running in the background."
                if ($r.Result.Skipped) { foreach ($k in $r.Result.Skipped) { Write-Warning "Skipped $k" } }
            }
            'off' {
                $r = Disable-UseLess -IsWin11 $isWin11 -IsAdmin $isAdmin
                if ($r.Changed -and $r.NeedsRestart -and -not $NoRestart) { Restart-Explorer }
                Write-Host 'Use less is off: everything it switched off is back.'
            }
            'status' { }
            default { Write-Warning "Use -UseLess on, off or status."; return 1 }
        }
        Write-Host (Format-MemoryText -Now (Get-MemoryUse) -State (Get-UseLessState))
        return 0
    }

    if ($Clean) {
        foreach ($r in Get-JunkReport -IsAdmin $isAdmin) {
            $note = if ($r.Note) { "  ($($r.Note))" } else { '' }
            Write-Host ('{0,-32} {1,10}{2}' -f $r.Name, (Format-Size $r.Bytes), $note)
        }
        $result = Clear-Junk -IsAdmin $isAdmin -KeepRecycleBin:$KeepRecycleBin
        Write-Host "Freed $(Format-Size $result.Freed)."
        if ($result.Left) { Write-Host "$($result.Left) files are in use and stayed." }
        return 0
    }

    if ($RemoveApps) {
        if ($RemoveApps -eq 'list') {
            $found = @(Get-InstalledRemovableApps)
            if (-not $found) { Write-Host 'None of the preinstalled apps Glow removes are on this PC.' }
            foreach ($a in $found) { Write-Host ('{0,-40} {1}' -f $a.Name, $a.Title) }
            return 0
        }
        $result = Remove-PreinstalledApps -Names $RemoveApps
        foreach ($r in $result.Removed) { Write-Host "Removed $r" }
        foreach ($f in $result.Failed) { Write-Warning $f }
        if (-not $result.Removed -and -not $result.Failed) { Write-Host 'Nothing to remove: those apps are not on this PC.' }
        return $(if ($result.Failed) { 1 } else { 0 })
    }

    if ($RestorePoint) {
        try { New-GlowRestorePoint -IsAdmin $isAdmin }
        catch { Write-Warning $_.Exception.Message; return 1 }
        Write-Host 'Made a restore point.'
        return 0
    }

    if ($List) {
        foreach ($t in Get-Tweaks) {
            $state = if (Get-TweakState $t) { 'on ' } else { 'off' }
            $line = '{0}  {1,-24} {2}' -f $state, $t.Id, $t.Title
            $note = Get-Availability $t $isWin11 $isAdmin
            if ($note) { $line += "  ($note)" }
            Write-Host $line
        }
        $current = Get-CurrentAccent
        Write-Host ('{0}  {1,-24} {2}' -f 'set', 'accent', $(if ($current) { "Accent color $current" } else { 'Accent color: automatic or Windows default' }))
        return 0
    }

    if ($Save) {
        Export-GlowProfile -Path $Save -Switches (Get-CurrentSwitches) -Accent (Get-CurrentAccent)
        Write-Host "Saved your current setup to $Save"
        return 0
    }

    if ($Play) {
        try { $r = Invoke-PlayGame -Path $Play -IsWin11 $isWin11 -IsAdmin $isAdmin }
        catch { Write-Warning $_.Exception.Message; return 1 }
        Write-Host $(if ($r.StartedSession) { "$($r.Game) closed. The Max FPS options are back the way they were." } else { "$($r.Game) closed. Your game session is still on." })
        return 0
    }

    if ($SaveLook) {
        try { $saved = Add-MyLook -Name $SaveLook -Switches (Get-CurrentSwitches) -Accent (Get-CurrentAccent) }
        catch { Write-Warning $_.Exception.Message; return 1 }
        Write-Host "Saved your look '$($saved.Name)'. Use it any time with -Look '$($saved.Name)'."
        return 0
    }

    if ($Share) {
        Write-Output (ConvertTo-SetupCode -Switches (Get-CurrentSwitches) -Accent (Get-CurrentAccent))
        return 0
    }

    if ($RestartTaskbar) {
        Restart-Explorer
        Write-Host 'The taskbar restarted.'
        return 0
    }

    if ($Glass -eq 'start') {
        # At sign-in: give the taskbar a moment, then make sure TranslucentTB runs.
        $ttb = Get-TranslucentTB
        if (-not $ttb) { Write-Host 'TranslucentTB is not installed.'; return 0 }
        if (-not (Test-Path -LiteralPath (Get-GlassPath))) { return 0 }
        Wait-Seconds 5
        if (Start-TranslucentTB $ttb) { Write-Host 'TranslucentTB is running.'; return 0 }
        Write-Warning "TranslucentTB didn't start."
        return 1
    }
    if ($Glass) {
        try { $r = Set-GlassStrength $Glass -IsWin11 $isWin11 -IsAdmin $isAdmin }
        catch { Write-Warning $_.Exception.Message; return 1 }
        if ($r.Changed -and $r.NeedsRestart -and -not $NoRestart) { Restart-Explorer }
        Write-Host "Glass taskbar: $((Get-GlassStrength).Name)"
        if ($r.Skipped) { foreach ($k in $r.Skipped) { Write-Warning "Skipped $k" } }
        return 0
    }

    if ($Checkup) {
        foreach ($f in Get-CheckupFindings (Get-CheckupFacts)) {
            $mark = @{ warn = '[!]'; tip = '[i]'; good = '[ok]' }[$f.Level]
            $line = "$mark $($f.Text)"
            if ($f.Fix -like 'ms-settings:*') { $line += "  (open: $($f.Fix))" }
            elseif ($f.Fix) { $line += "  (fix: -On $($f.Fix))" }
            Write-Host $line
        }
        return 0
    }

    if ($GameSession) {
        if ($GameSession -notin 'start', 'stop', 'toggle') { Write-Warning "Use -GameSession start, stop or toggle."; return 1 }
        if ($GameSession -eq 'toggle') { $GameSession = if (Test-GameSession) { 'stop' } else { 'start' } }
        $result = if ($GameSession -eq 'start') { Start-GameSession -IsWin11 $isWin11 -IsAdmin $isAdmin }
        else { Stop-GameSession }
        if ($null -eq $result) {
            Write-Host $(if ($GameSession -eq 'start') { 'A game session is already running.' } else { 'No game session is running.' })
            return 0
        }
        foreach ($s in $result.Skipped) { Write-Warning "Skipped $s" }
        foreach ($e in $result.Errors) { Write-Warning $e }
        Write-Host $(if ($GameSession -eq 'start') { "Game session started: $($result.Changed) changes. Run -GameSession stop when you're done." } else { "Game session ended: $($result.Changed) changes put back." })
        if ($result.Errors) { return 1 }
        return 0
    }

    if ($Reset) {
        $restart = $false
        $failed = $false
        foreach ($id in @($Reset | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
            $t = Get-Tweak $id
            if (-not $t) { Write-Warning "There's no option called '$id'. Run with -List to see them all."; return 1 }
            $r = Reset-Tweak $t
            if ($null -eq $r) { Write-Host "Glow hasn't changed '$id', so there's nothing to put back."; continue }
            foreach ($e in $r.Errors) { Write-Warning $e; $failed = $true }
            if ($r.NeedsRestart) { $restart = $true }
            Write-Host "Put back '$id' the way it was before Glow."
        }
        if ($restart -and -not $NoRestart) { Restart-Explorer } else { Send-ColorChange }
        Update-KeepFile
        if ($failed) { return 1 }
        return 0
    }

    if ($Update) {
        try {
            $result = Install-GlowUpdate (Get-RemoteGlow)
            Save-UpdateCheck $result
            Write-Host $(if ($result -eq 'updated') { 'Glow was updated. The new version runs the next time you open it.' } else { 'Glow is up to date.' })
            return 0
        }
        catch {
            Save-UpdateCheck 'failed' $_.Exception.Message
            Write-Warning "Couldn't update: $($_.Exception.Message)"
            return 1
        }
    }

    if ($FastGpu -or $NormalGpu) {
        try {
            if ($FastGpu) {
                Set-GpuChoice -Exe $FastGpu
                Write-Host "$FastGpu will use the high performance graphics card the next time it starts."
            }
            if ($NormalGpu) {
                Set-GpuChoice -Exe $NormalGpu -Remove
                Write-Host "Windows picks the graphics card for $NormalGpu again."
            }
        }
        catch { Write-Warning $_.Exception.Message; return 1 }
        return 0
    }

    if ($Keep) {
        if ($Keep -notin 'on', 'off', 'now') { Write-Warning 'Use -Keep on, -Keep off or -Keep now.'; return 1 }
        try {
            if ($Keep -eq 'on') { Set-KeepSettings $true; Write-Host 'Glow will put your setup back each time you sign in.'; return 0 }
            if ($Keep -eq 'off') { Set-KeepSettings $false; Write-Host 'Keep my settings is off.'; return 0 }
            $result = Invoke-KeepSettings
            if ($null -eq $result) { Write-Host 'Nothing to keep (it is off, or a game session is running).'; return 0 }
            foreach ($e in $result.Errors) { Write-Warning $e }
            Write-Host "Put back $($result.Changed) setting$(if ($result.Changed -ne 1) { 's' })."
            if ($result.Errors) { return 1 }
            return 0
        }
        catch { Write-Warning $_.Exception.Message; return 1 }
    }

    if ($ApplySchedule) {
        $dark = Invoke-ScheduledMode
        if ($null -eq $dark) { Write-Host 'There is no dark mode schedule.' }
        else { Write-Host $(if ($dark) { 'Dark mode is on.' } else { 'Light mode is on.' }) }
        return 0
    }

    if ($Schedule) {
        try {
            if ($Schedule -eq 'off') {
                Set-DarkSchedule
                Write-Host 'The dark mode schedule is off.'
            }
            else {
                $times = $Schedule.Split('-')
                if ($times.Count -ne 2) { throw "Use -Schedule '19:00-07:00' (dark from, light from) or -Schedule off." }
                Set-DarkSchedule -Dark $times[0] -Light $times[1]
                $now = Get-Schedule
                Write-Host "Dark mode from $($now.Dark), light mode from $($now.Light)."
            }
        }
        catch { Write-Warning $_.Exception.Message; return 1 }
        return 0
    }

    if ($Cleanup) {
        foreach ($line in @(Remove-GlowExtras)) { Write-Host $line }
        return 0
    }

    if ($Undo) {
        if (Get-Schedule) { Set-DarkSchedule; Write-Host 'Turned off the dark mode schedule.' }
        if (Test-KeepSettings) { Set-KeepSettings $false; Write-Host 'Turned off Keep my settings.' }
        Remove-Item -LiteralPath (Get-SessionPath) -Force -ErrorAction SilentlyContinue
        if (-not (Test-Backup)) { Write-Host 'Nothing to undo.'; return 0 }
        $errors = @(Restore-Backup)
        Add-HistoryEntry -Source 'Command line' -Items @('Undo all: put everything back')
        if (-not $NoRestart) { Restart-Explorer }
        if ($errors) { foreach ($e in $errors) { Write-Warning $e }; return 1 }
        Write-Host 'Everything is back the way it was.'
        return 0
    }

    $desired = @{}
    $lookAccent = $null
    if ($Recommended) { $desired = Get-RecommendedSwitches }
    if ($Look) {
        $chosen = Find-Look $Look
        if (-not $chosen) {
            Write-Warning "There's no look called '$Look'. Try: $((Get-Looks | ForEach-Object Id) -join ', ')"
            return 1
        }
        foreach ($k in $chosen.Switches.Keys) { $desired[$k] = $chosen.Switches[$k] }
        if ($chosen.Accent -and -not $Accent) { $lookAccent = $chosen.Accent }
    }
    $known = @{}
    foreach ($t in Get-Tweaks) { $known[$t.Id] = $true }
    foreach ($pair in @(@($On, $true), @($Off, $false), @($Toggle, 'toggle'))) {
        foreach ($id in @($pair[0] | Where-Object { $_ } | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
            if (-not $known.ContainsKey($id)) {
                Write-Warning "There's no option called '$id'. Run with -List to see them all."
                return 1
            }
            $desired[$id] = if ($pair[1] -eq 'toggle') { -not (Get-TweakState (Get-Tweak $id)) } else { $pair[1] }
        }
    }
    if ($Load) {
        try { $file = Import-GlowProfile -Path $Load }
        catch { Write-Warning "Couldn't load ${Load}: $($_.Exception.Message)"; return 1 }
        foreach ($u in $file.Unknown) { Write-Warning "Ignoring unknown option '$u' in $Load" }
        foreach ($k in $file.Switches.Keys) { $desired[$k] = $file.Switches[$k] }
        if ($file.Accent -and -not $Accent) { $Accent = $file.Accent }
    }
    if (-not $Accent -and $lookAccent) { $Accent = $lookAccent }
    $result = Invoke-Changes -Desired $desired -IsWin11 $isWin11 -IsAdmin $isAdmin -Accent $Accent -Source 'Command line'
    if ($result.Changed) { Update-KeepFile }
    foreach ($s in $result.Skipped) { Write-Warning "Skipped $s" }
    foreach ($e in $result.Errors) { Write-Warning $e }
    if ($result.NeedsRestart -and -not $NoRestart) { Restart-Explorer }
    elseif ($result.Changed) { Send-ColorChange }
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
    $back = $false
    for ($i = 0; $i -lt 20 -and -not $back; $i++) {
        Start-Sleep -Milliseconds 250
        $back = [bool](Get-Process -Name explorer -ErrorAction SilentlyContinue)
    }
    # Starting it from an elevated Glow would run the desktop as admin, so
    # only do that when Glow isn't elevated.
    if (-not $back -and -not (Test-IsAdmin)) { Start-Process explorer.exe }
    Send-ColorChange
}

$script:NativeSource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowNative {
    public static class Win32 {
        [DllImport("dwmapi.dll")]
        public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, UIntPtr wParam, string lParam, uint flags, uint timeout, out UIntPtr result);
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
        public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);

        [StructLayout(LayoutKind.Sequential)]
        struct MARGINS { public int Left, Right, Top, Bottom; }
        [DllImport("dwmapi.dll")]
        static extern int DwmExtendFrameIntoClientArea(IntPtr hwnd, ref MARGINS margins);
        // Lets the blur Windows draws behind a window show through all of it.
        public static int ExtendFrame(IntPtr hwnd) {
            MARGINS m = new MARGINS();
            m.Left = -1; m.Right = -1; m.Top = -1; m.Bottom = -1;
            return DwmExtendFrameIntoClientArea(hwnd, ref m);
        }

        [StructLayout(LayoutKind.Sequential)]
        struct ACCENTPOLICY { public int State, Flags, Color, Animation; }
        [StructLayout(LayoutKind.Sequential)]
        struct COMPOSITIONDATA { public int Attribute; public IntPtr Data; public int Size; }
        // Bytes in a folder and everything under it. Linked folders are skipped
        // and folders Windows won't open are left out, so it never fails.
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct FINDDATA {
            public uint Attributes;
            public uint C1, C2, A1, A2, W1, W2;
            public uint SizeHigh, SizeLow, R0, R1;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string Name;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string Alt;
        }
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern IntPtr FindFirstFileExW(string name, int infoLevel, out FINDDATA data, int searchOp, IntPtr filter, int flags);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        static extern bool FindNextFileW(IntPtr handle, out FINDDATA data);
        [DllImport("kernel32.dll")]
        static extern bool FindClose(IntPtr handle);
        // Adds up a folder the fast way (basic info, large fetch), never
        // following links, so a folder is never counted twice.
        public static long FolderSize(string path) {
            if (Environment.OSVersion.Platform != PlatformID.Win32NT) { return SlowFolderSize(path); }
            long total = 0;
            System.Collections.Generic.Stack<string> stack = new System.Collections.Generic.Stack<string>();
            stack.Push(path.StartsWith(@"\\") ? path : @"\\?\" + path);
            while (stack.Count > 0) {
                string dir = stack.Pop();
                FINDDATA d;
                IntPtr h = FindFirstFileExW(dir + @"\*", 1, out d, 0, IntPtr.Zero, 2);
                if (h == new IntPtr(-1)) { continue; }
                try {
                    do {
                        if ((d.Attributes & 0x400) != 0) { continue; }
                        if ((d.Attributes & 0x10) != 0) {
                            if (d.Name != "." && d.Name != "..") { stack.Push(dir + @"\" + d.Name); }
                        } else {
                            total += ((long)d.SizeHigh << 32) | d.SizeLow;
                        }
                    } while (FindNextFileW(h, out d));
                } finally { FindClose(h); }
            }
            return total;
        }
        static long SlowFolderSize(string path) {
            long total = 0;
            System.Collections.Generic.Stack<string> stack = new System.Collections.Generic.Stack<string>();
            stack.Push(path);
            while (stack.Count > 0) {
                string dir = stack.Pop();
                try {
                    foreach (System.IO.FileSystemInfo item in new System.IO.DirectoryInfo(dir).EnumerateFileSystemInfos()) {
                        if ((item.Attributes & System.IO.FileAttributes.ReparsePoint) != 0) { continue; }
                        System.IO.FileInfo file = item as System.IO.FileInfo;
                        if (file != null) { total += file.Length; } else { stack.Push(item.FullName); }
                    }
                } catch { }
            }
            return total;
        }
        // Several folders at once: disks answer faster with a few asks in flight.
        public static long[] FolderSizes(string[] paths) {
            long[] sizes = new long[paths.Length];
            System.Threading.Tasks.ParallelOptions o = new System.Threading.Tasks.ParallelOptions();
            o.MaxDegreeOfParallelism = 8;
            System.Threading.Tasks.Parallel.For(0, paths.Length, o, i => { sizes[i] = FolderSize(paths[i]); });
            return sizes;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct POWERSTATUS { public byte ACLineStatus, BatteryFlag, BatteryLifePercent, SystemStatusFlag; public int BatteryLifeTime, BatteryFullLifeTime; }
        [DllImport("kernel32.dll")]
        static extern bool GetSystemPowerStatus(out POWERSTATUS status);
        // Battery saver (Energy saver) is on: Windows turns transparency off while it is.
        public static bool BatterySaverOn() {
            POWERSTATUS s;
            return GetSystemPowerStatus(out s) && s.SystemStatusFlag == 1;
        }

        [DllImport("user32.dll")]
        static extern int SetWindowCompositionAttribute(IntPtr hwnd, ref COMPOSITIONDATA data);
        // The blur Windows 10 and 11 draw behind a window, the same way
        // TranslucentTB blurs the taskbar. State 3 = blur; color is AABBGGRR.
        public static bool AccentBlur(IntPtr hwnd, int state, int color) {
            ACCENTPOLICY accent = new ACCENTPOLICY();
            accent.State = state; accent.Flags = 2; accent.Color = color;
            int size = Marshal.SizeOf(accent);
            IntPtr ptr = Marshal.AllocHGlobal(size);
            try {
                Marshal.StructureToPtr(accent, ptr, false);
                COMPOSITIONDATA data = new COMPOSITIONDATA();
                data.Attribute = 19; data.Data = ptr; data.Size = size;
                return SetWindowCompositionAttribute(hwnd, ref data) != 0;
            }
            finally { Marshal.FreeHGlobal(ptr); }
        }

        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        public struct DEVMODE {
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
            public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra;
            public int dmFields, dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput;
            public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
            public short dmLogPixels;
            public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
            public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
        }
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        static extern bool EnumDisplaySettings(string device, int mode, ref DEVMODE devMode);

        // The main screen's refresh rate now, and the highest it can do at
        // the same resolution: { current, best }.
        public static int[] RefreshRates() {
            DEVMODE now = new DEVMODE();
            now.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
            if (!EnumDisplaySettings(null, -1, ref now)) { return new int[] { 0, 0 }; }
            int best = now.dmDisplayFrequency;
            DEVMODE m = new DEVMODE();
            m.dmSize = now.dmSize;
            for (int i = 0; EnumDisplaySettings(null, i, ref m); i++) {
                if (m.dmPelsWidth == now.dmPelsWidth && m.dmPelsHeight == now.dmPelsHeight && m.dmDisplayFrequency > best) {
                    best = m.dmDisplayFrequency;
                }
            }
            return new int[] { now.dmDisplayFrequency, best };
        }
    }
}
'@

# Compiling C# takes a second or more in Windows PowerShell, so it's done
# once and the result kept next to the backup. Returns $true when ready.
function Initialize-Native {
    if ('GlowNative.Win32' -as [type]) { return $true }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:NativeSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowNative-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) {
                New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
            }
            Add-Type -TypeDefinition $script:NativeSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowNative.Win32' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        $script:NativeError = $_.Exception.Message
        try { Add-Type -TypeDefinition $script:NativeSource; return $true } catch { return $false }
    }
}

# Tells open windows that the theme colors changed, so title bars update.
function Send-ColorChange {
    try {
        if (-not (Initialize-Native)) { return }
        $result = [UIntPtr]::Zero
        [void][GlowNative.Win32]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'ImmersiveColorSet', 2, 2000, [ref]$result)
    }
    catch { }
}

# ---------------------------------------------------------------------------
# The window
# ---------------------------------------------------------------------------

# How see-through the clear glass taskbar is: 0 is clearest, 10 is solid.
$script:GlassStrengths = @(
    [pscustomobject]@{ Id = 'clear'; Name = 'Crystal clear'; Value = 0 }
    [pscustomobject]@{ Id = 'frosted'; Name = 'Frosted'; Value = 4 }
    [pscustomobject]@{ Id = 'milky'; Name = 'Milky'; Value = 7 }
    [pscustomobject]@{ Id = 'sunset'; Name = 'Sunset amber'; Value = 5 }
)
function Get-GlassPath { Join-Path $script:DataDir 'glass.json' }
function Get-GlassStrength {
    $id = 'clear'
    if (Test-Path -LiteralPath (Get-GlassPath)) {
        try { $id = [string](Get-Content -LiteralPath (Get-GlassPath) -Raw | ConvertFrom-Json).strength } catch { }
    }
    $found = $script:GlassStrengths | Where-Object Id -eq $id | Select-Object -First 1
    if ($found) { $found } else { $script:GlassStrengths[0] }
}

# --- See-through taskbar on Windows 11, with TranslucentTB ------------------
# Windows 11's taskbar can't be made see-through with a setting, so Glow
# sets up TranslucentTB, a free app from the Microsoft Store that does it.
$script:TtbStoreId = '9PF4KZ2VN4W9'
$script:TtbStyles = @{
    clear   = @{ Accent = 'clear'; Color = '#00000000' }
    frosted = @{ Accent = 'blur'; Color = '#00000000' }
    milky   = @{ Accent = 'acrylic'; Color = '#FFFFFF26' }
    sunset  = @{ Accent = 'acrylic'; Color = '#FF6A2A40' }
}

# TranslucentTB as installed for you: @{ Family; AppId; Settings }, or $null.
function Get-TranslucentTB {
    try { $pkg = Get-AppxPackage -Name '*TranslucentTB*' -ErrorAction Stop | Select-Object -First 1 } catch { return $null }
    if (-not $pkg) { return $null }
    $appId = 'TranslucentTB'
    try { $appId = [string](@((Get-AppxPackageManifest $pkg).Package.Applications.Application)[0].Id) } catch { }
    [pscustomobject]@{
        Family   = $pkg.PackageFamilyName
        AppId    = $appId
        Settings = Join-Path $env:LOCALAPPDATA "Packages\$($pkg.PackageFamilyName)\RoamingState\settings.json"
    }
}

# Starts installing it from the Microsoft Store with winget. Returns the
# winget process, or $null when winget isn't there (then the Store opens).
function Start-TranslucentTBInstall {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) {
        Start-Process "ms-windows-store://pdp/?ProductId=$script:TtbStoreId"
        return $null
    }
    Start-Process -FilePath $winget.Source -WindowStyle Hidden -PassThru -ArgumentList @(
        'install', '--id', $script:TtbStoreId, '--source', 'msstore', '--exact',
        '--accept-package-agreements', '--accept-source-agreements', '--silent'
    )
}

function Test-TranslucentTBRunning {
    [bool](Get-Process -Name 'TranslucentTB' -ErrorAction SilentlyContinue)
}

# Closes TranslucentTB so it can't keep its old settings in memory.
function Stop-TranslucentTB {
    $procs = @(Get-Process -Name 'TranslucentTB' -ErrorAction SilentlyContinue)
    if (-not $procs) { return }
    $procs | Stop-Process -Force -ErrorAction SilentlyContinue
    for ($i = 0; $i -lt 30 -and (Test-TranslucentTBRunning); $i++) { Start-Sleep -Milliseconds 100 }
}

# Starts TranslucentTB unless it's running. Returns $true once it runs.
function Start-TranslucentTB($Ttb) {
    if (-not $Ttb) { return $false }
    if (Test-TranslucentTBRunning) { return $true }
    Start-Process "shell:AppsFolder\$($Ttb.Family)!$($Ttb.AppId)"
    for ($i = 0; $i -lt 50; $i++) {
        if (Test-TranslucentTBRunning) { return $true }
        Start-Sleep -Milliseconds 200
    }
    $false
}

# Sets a value on an object read from JSON, adding it when it's missing.
function Set-JsonValue($Object, [string]$Name, $Value) {
    if ($Object.PSObject.Properties[$Name]) { $Object.$Name = $Value }
    else { $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value }
}

# The text of TranslucentTB's settings file with the taskbar see-through in
# every situation: over the desktop, with windows open or maximized, and
# with Start, Search, Task View or battery saver open (those would make it
# solid again). Everything else in the file is kept.
function ConvertTo-TranslucentTBSettings {
    param([string]$Text, [hashtable]$Style)
    $settings = $null
    if ($Text -and $Text.Trim()) { $settings = $Text | ConvertFrom-Json }
    if (-not $settings) { $settings = [pscustomobject]@{} }
    if (-not $settings.PSObject.Properties['$schema']) { Set-JsonValue $settings '$schema' 'https://TranslucentTB.github.io/settings.schema.json' }
    foreach ($name in 'desktop_appearance', 'visible_window_appearance', 'maximized_window_appearance') {
        $a = if ($settings.PSObject.Properties[$name] -and $settings.$name) { $settings.$name } else { [pscustomobject]@{} }
        if ($name -ne 'desktop_appearance') { Set-JsonValue $a 'enabled' $true }
        Set-JsonValue $a 'accent' $Style.Accent
        Set-JsonValue $a 'color' $Style.Color
        Set-JsonValue $settings $name $a
    }
    foreach ($name in 'start_opened_appearance', 'search_opened_appearance', 'task_view_opened_appearance', 'battery_saver_appearance') {
        $a = if ($settings.PSObject.Properties[$name] -and $settings.$name) { $settings.$name } else { [pscustomobject]@{} }
        Set-JsonValue $a 'enabled' $false
        Set-JsonValue $settings $name $a
    }
    ConvertTo-Json -InputObject $settings -Depth 10
}

# Writes the style into TranslucentTB's settings file. A file TranslucentTB
# can't have written (not JSON) is kept as settings.json.glow-bak and
# replaced. Returns $true when the file was written.
function Set-TranslucentTBStyle {
    param($Ttb, [string]$Strength)
    $style = $script:TtbStyles[$Strength]
    if (-not $Ttb -or -not $style) { return $false }
    $path = $Ttb.Settings
    $folder = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    $old = if (Test-Path -LiteralPath $path) { [IO.File]::ReadAllText($path) } else { '' }
    try { $text = ConvertTo-TranslucentTBSettings -Text $old -Style $style }
    catch {
        Copy-Item -LiteralPath $path -Destination "$path.glow-bak" -Force
        $text = ConvertTo-TranslucentTBSettings -Text '' -Style $style
    }
    [IO.File]::WriteAllText($path, $text, [Text.UTF8Encoding]::new($false))
    $true
}

# Starts TranslucentTB each time you sign in (through Glow, which only
# starts it when it isn't running already).
$script:TtbRunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$script:TtbRunName = 'Glow see-through taskbar'
function Set-TranslucentTBAtSignIn([bool]$On) {
    if ($On) {
        $launch = Get-GlowLaunch '-Glass start'
        Set-RegValue $script:TtbRunKey $script:TtbRunName ("`"$($launch.File)`" $($launch.Arguments)") 'String'
    }
    else { Remove-RegValue $script:TtbRunKey $script:TtbRunName '' }
}

# Picks how see-through the glass taskbar is, and switches it on. Returns
# what Invoke-Changes returns.
function Set-GlassStrength {
    param([string]$Strength, [bool]$IsWin11 = $true, [bool]$IsAdmin = $false)
    $found = $script:GlassStrengths | Where-Object { $_.Id -eq $Strength -or $_.Name -eq $Strength } | Select-Object -First 1
    if (-not $found) { throw "There's no glass called '$Strength'. Try: $(($script:GlassStrengths | ForEach-Object Id) -join ', ')" }
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    ConvertTo-Json -InputObject ([ordered]@{ strength = $found.Id }) | Set-Content -LiteralPath (Get-GlassPath) -Encoding UTF8
    if ($IsWin11) {
        $ttb = Get-TranslucentTB
        if (-not $ttb) { throw "Windows 11's taskbar needs TranslucentTB to be see-through. Click Install TranslucentTB in Window effects, or run Glow with -Glass after installing it from the Microsoft Store." }
        # Closed first, so it reads the new settings when it starts again.
        Stop-TranslucentTB
        $written = Set-TranslucentTBStyle -Ttb $ttb -Strength $found.Id
        if (-not $written) { throw "Couldn't change TranslucentTB's settings. Right-click its icon in the taskbar corner to pick a style." }
        $result = Invoke-Changes -Desired @{ 'transparency' = $true } -IsWin11 $IsWin11 -IsAdmin $IsAdmin -Source "Glass: $($found.Name)"
        try { Set-TranslucentTBAtSignIn $true } catch { }
        Add-HistoryEntry -Source 'See-through taskbar' -Items @("TranslucentTB set to $($found.Name)")
        if ((Start-TranslucentTB $ttb) -eq $false) {
            throw "TranslucentTB didn't start. Open TranslucentTB from the Start menu once (click Continue if it shows a welcome window), then pick the style again."
        }
        return $result
    }
    # The option's value changed, so build the options again.
    $script:TweakCache = $null
    $script:AllTweaks = $null
    $result = Invoke-Changes -Desired @{ 'glass-taskbar' = $true; 'transparency' = $true } -IsWin11 $IsWin11 -IsAdmin $IsAdmin -Source "Glass: $($found.Name)"
    if ($result.Changed) { Update-KeepFile }
    $result
}

# --- Glow's own theme ----------------------------------------------------------------
# Night is the dark purple look; Sunset is warm amber glass over your
# wallpaper. Each Night color is swapped for its Sunset partner.
$script:UiTheme = 'night'
$script:GlowThemes = @(
    [pscustomobject]@{ Id = 'sunset'; Name = 'Sunset glass'; Description = 'Warm amber glass over your own wallpaper.' }
    [pscustomobject]@{ Id = 'night'; Name = 'Night'; Description = 'The dark purple look.' }
)
$script:SunsetColors = @{
    # Surfaces
    '#0E0E15' = '#2A0F0A'; '#0A0A10' = '#220B08'; '#0B0B11' = '#220B08'; '#16132A' = '#5A2412'
    '#17171F' = '#3A1710'; '#1C1C26' = '#451C12'; '#1C1C27' = '#4A2216'; '#262633' = '#5C2C1C'
    '#15151D' = '#2E110B'; '#191924' = '#3D1810'; '#211E38' = '#5A2614'; '#1C1930' = '#4A1F10'
    '#3A3466' = '#8A4322'; '#2A2545' = '#6A3018'; '#23232F' = '#4A2216'; '#30303F' = '#6A3420'
    '#55556E' = '#A0583A'; '#262636' = '#4A2216'; '#4A4A62' = '#8A4A30'; '#6A6A86' = '#B0684A'
    '#B8B8CC' = '#F2DCCB'; '#34344A' = '#7A3A22'; '#4E4E6A' = '#A05A3A'; '#14141C' = '#2E110B'
    '#33334A' = '#7A3A22'; '#2A2350' = '#5A2A14'; '#C8BEFF' = '#FFD2B0'; '#3A3460' = '#6A3020'
    '#C8C0FF' = '#FFDCC4'
    # Accent: amber to red-orange
    '#7C6CF2' = '#FF8A3D'; '#8B7BFF' = '#FFB347'; '#D06CF0' = '#FF5A36'; '#B4A9FF' = '#FFC48A'
    '#7C9CF2' = '#FFD27A'
    # Text
    '#F0F0F7' = '#FFF6EF'; '#ECECF4' = '#FFF3EA'; '#E6E6F0' = '#FCEDE2'; '#E4E4EE' = '#FFF0E5'
    '#C8C8DA' = '#F5DAC8'; '#A4A4BA' = '#ECC9B3'; '#9A9AB0' = '#E8C2AA'; '#9696AC' = '#E6BFA6'
    '#9090A8' = '#E0B8A0'; '#7E7E96' = '#D6A88E'; '#7A7A90' = '#D2A389'; '#6A6A80' = '#C99A80'
    # Glass: warm amber panels over the blurred wallpaper
    '#14FFFFFF' = '#2EFFAE78'; '#21FFFFFF' = '#40FFAE78'; '#2E8B7BFF' = '#47FF8A3D'; '#808B7BFF' = '#A6FFA060'
    '#59000000' = '#40260802'; '#4D000000' = '#40260802'; '#730E0E15' = '#8C3A1208'
    '#4D16132A' = '#59FF7A30'; '#260E0E15' = '#1A2A0A04'
}
function Get-ThemePath { Join-Path $script:DataDir 'theme' }
# 'sunset' unless you picked Night.
function Get-GlowTheme {
    if ($env:GLOW_THEME -in 'sunset', 'night') { return $env:GLOW_THEME }
    try {
        if ((Test-Path -LiteralPath (Get-ThemePath)) -and ((Get-Content -LiteralPath (Get-ThemePath) -Raw).Trim() -eq 'night')) { return 'night' }
    }
    catch { }
    'sunset'
}
function Get-GlowThemeInfo([string]$Id) { $script:GlowThemes | Where-Object Id -eq $Id | Select-Object -First 1 }
function Set-GlowTheme([string]$Theme) {
    $found = $script:GlowThemes | Where-Object { $_.Id -eq $Theme -or $_.Name -eq $Theme } | Select-Object -First 1
    if (-not $found) { throw "There's no theme called '$Theme'. Try: sunset, night" }
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    Set-Content -LiteralPath (Get-ThemePath) -Value $found.Id
}
# A Night color as the theme shows it.
function Get-ThemeColor([string]$Color) {
    if ($script:UiTheme -ne 'sunset' -or -not $Color) { return $Color }
    $swap = $script:SunsetColors[$Color.ToUpperInvariant()]
    if ($swap) { $swap } else { $Color }
}
# The window's XAML in the theme: colors swapped and rounder corners.
function ConvertTo-ThemeXaml([string]$Xaml, [string]$Theme = 'sunset') {
    if ($Theme -ne 'sunset') { return $Xaml }
    $Xaml = [regex]::Replace($Xaml, '#[0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?\b', {
            param($m)
            $swap = $script:SunsetColors[$m.Value.ToUpperInvariant()]
            if ($swap) { $swap } else { $m.Value }
        })
    $Xaml = $Xaml.Replace('<Setter Property="CornerRadius" Value="12"/>', '<Setter Property="CornerRadius" Value="18"/>')
    $Xaml = $Xaml.Replace('BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"', 'BorderThickness="1" CornerRadius="12" Padding="{TemplateBinding Padding}"')
    $Xaml.Replace('<Border x:Name="Bd" CornerRadius="8" Padding="12,9"', '<Border x:Name="Bd" CornerRadius="12" Padding="12,9"')
}

# Glow's window as frosted glass: see-through panels and cards with a bright
# rim, over the blurred desktop that Windows draws behind the window.
function ConvertTo-GlassXaml([string]$Xaml) {
    $rim = '<LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#66FFFFFF" Offset="0"/><GradientStop Color="#1AFFFFFF" Offset="0.45"/><GradientStop Color="#0DFFFFFF" Offset="1"/></LinearGradientBrush>'
    $swaps = [ordered]@{
        '<Setter Property="Background" Value="#17171F"/>
      <Setter Property="BorderBrush" Value="#262633"/>' = "<Setter Property=`"Background`" Value=`"#14FFFFFF`"/>
      <Setter Property=`"BorderBrush`"><Setter.Value>$rim</Setter.Value></Setter>"
        '<Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#1C1C26"/>' = '<Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#21FFFFFF"/>'
        '<Setter Property="Background" Value="#1C1930"/>
      <Setter Property="BorderBrush" Value="#3A3466"/>' = "<Setter Property=`"Background`" Value=`"#2E8B7BFF`"/>
      <Setter Property=`"BorderBrush`" Value=`"#808B7BFF`"/>"
        'Value="#1C1930"/>
        </Trigger>' = 'Value="#2E8B7BFF"/>
        </Trigger>'
        'Background="#15151D" BorderBrush="#262633"' = 'Background="#14FFFFFF" BorderBrush="#33FFFFFF"'
        '<Border Grid.Column="0" Background="#0A0A10" BorderBrush="#1C1C27"' = '<Border Grid.Column="0" Background="#59000000" BorderBrush="#1FFFFFFF"'
        '<Border Grid.Row="2" Background="#0B0B11" BorderBrush="#1C1C27"' = '<Border Grid.Row="2" Background="#4D000000" BorderBrush="#1FFFFFFF"'
        # The page lets the glass show through too.
        '<GradientStop Color="#16132A" Offset="0"/>' = '<GradientStop Color="#4D16132A" Offset="0"/>'
        '<GradientStop Color="#0E0E15" Offset="0.45"/>' = '<GradientStop Color="#260E0E15" Offset="0.45"/>'
    }
    foreach ($k in $swaps.Keys) { $Xaml = $Xaml.Replace($k, $swaps[$k]) }
    $Xaml
}

# Glass unless you switched it off: every Windows 10 and 11 can blur
# behind a window (with transparency effects on or off).
function Get-GlassWindowOffPath { Join-Path $script:DataDir 'glass-window-off' }
function Set-GlassWindow([bool]$On) {
    if ($On) { Remove-Item -LiteralPath (Get-GlassWindowOffPath) -Force -ErrorAction SilentlyContinue; return }
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    Set-Content -LiteralPath (Get-GlassWindowOffPath) -Value 'Glow uses a solid window.'
}
function Test-GlassWindow {
    if ($env:GLOW_GLASS -eq '0') { return $false }
    if (Test-Path -LiteralPath (Get-GlassWindowOffPath)) { return $false }
    # Every Windows 10 and 11 can blur behind a window.
    (Get-WindowsBuild) -ge 10240
}

# How Glow's window gets its glass on this PC: 'acrylic' (Windows 11 2022
# Update or newer, with transparency effects on) or 'blur' (every other
# Windows 10 and 11, and with transparency effects off).
function Get-GlassMethod {
    param([int]$Build = (Get-WindowsBuild))
    $t = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency'
    $transparency = -not ($t.Exists -and "$($t.Value)" -eq '0')
    if ($Build -ge 22621 -and $transparency) { 'acrylic' } else { 'blur' }
}

# Asks Windows to blur the desktop behind the window. Returns how ('acrylic'
# or 'blur'), or '' when Windows said no (the window then stays solid).
function Enable-GlassBackdrop($Window) {
    try {
        if (-not (Initialize-Native)) { return '' }
        $handle = [Windows.Interop.WindowInteropHelper]::new($Window).Handle
        $how = ''
        if ((Get-GlassMethod) -eq 'acrylic') {
            $acrylic = 3
            if ([GlowNative.Win32]::DwmSetWindowAttribute($handle, 38, [ref]$acrylic, 4) -eq 0) { $how = 'acrylic' }
        }
        if (-not $how) {
            # A light dark tint; Glow's own panels add the rest.
            $tint = if ($script:UiTheme -eq 'sunset') { 0x40081238 } else { 0x20150E0E }
            if ([GlowNative.Win32]::AccentBlur($handle, 3, $tint)) { $how = 'blur' }
        }
        if (-not $how) { return '' }
        [void][GlowNative.Win32]::ExtendFrame($handle)
        [Windows.Interop.HwndSource]::FromHwnd($handle).CompositionTarget.BackgroundColor = [Windows.Media.Colors]::Transparent
        $Window.Background = ConvertTo-Brush '#730E0E15'
        return $how
    }
    catch { return '' }
}

function Get-WindowXaml {
    param([switch]$Glass)
    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Glow" Width="1020" Height="720" MinWidth="840" MinHeight="560"
        WindowStartupLocation="CenterScreen" Background="#0E0E15" Foreground="#F0F0F7"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True"
        TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <SolidColorBrush x:Key="Accent" Color="#7C6CF2"/>
    <LinearGradientBrush x:Key="AccentGlow" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#8B7BFF" Offset="0"/>
      <GradientStop Color="#D06CF0" Offset="1"/>
    </LinearGradientBrush>

    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Width="44" Height="22" Background="Transparent">
              <Border x:Name="Track" CornerRadius="11" Background="#262636" BorderBrush="#4A4A62" BorderThickness="1"/>
              <Ellipse x:Name="Knob" Width="14" Height="14" Fill="#B8B8CC" HorizontalAlignment="Left" Margin="4,0,0,0"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Track" Property="BorderBrush" Value="#6A6A86"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Track" Property="Background" Value="{StaticResource AccentGlow}"/>
                <Setter TargetName="Track" Property="BorderBrush" Value="Transparent"/>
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
      <Setter Property="Foreground" Value="#A4A4BA"/>
      <Setter Property="Margin" Value="0,0,0,2"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FontSize" Value="13.5"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Grid>
              <Border x:Name="Bd" CornerRadius="8" Padding="12,9" Background="Transparent">
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                  </Grid.ColumnDefinitions>
                  <TextBlock x:Name="Icon" Text="{TemplateBinding Tag}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets"
                             FontSize="15" Width="22" Margin="0,0,10,0" VerticalAlignment="Center" Foreground="#7E7E96"/>
                  <ContentPresenter Grid.Column="1" VerticalAlignment="Center"/>
                  <Border x:Name="Badge" Grid.Column="2" Visibility="Collapsed" CornerRadius="9" MinWidth="20" Height="18"
                          Padding="6,0" Background="{StaticResource AccentGlow}" VerticalAlignment="Center">
                    <TextBlock x:Name="BadgeText" FontSize="11" FontWeight="SemiBold" Foreground="White"
                               HorizontalAlignment="Center" VerticalAlignment="Center"/>
                  </Border>
                </Grid>
              </Border>
              <Border x:Name="Marker" Width="3" Height="16" CornerRadius="2" HorizontalAlignment="Left"
                      Background="{StaticResource AccentGlow}" Visibility="Collapsed"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#191924"/>
                <Setter Property="Foreground" Value="#E4E4EE"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#211E38"/>
                <Setter TargetName="Marker" Property="Visibility" Value="Visible"/>
                <Setter TargetName="Icon" Property="Foreground" Value="#B4A9FF"/>
                <Setter Property="Foreground" Value="White"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="SideButton" TargetType="Button">
      <Setter Property="Foreground" Value="#9090A8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,0,0,2"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" CornerRadius="8" Padding="12,7" Background="Transparent">
              <StackPanel Orientation="Horizontal">
                <TextBlock Text="{TemplateBinding Tag}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets"
                           FontSize="13" Width="22" Margin="0,0,10,0" VerticalAlignment="Center"/>
                <ContentPresenter VerticalAlignment="Center"/>
              </StackPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#191924"/>
                <Setter Property="Foreground" Value="#E4E4EE"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <ControlTemplate x:Key="Swatch" TargetType="Button">
      <Grid Background="Transparent">
        <Ellipse x:Name="Ring" Stroke="{TemplateBinding BorderBrush}" StrokeThickness="2"/>
        <Ellipse Fill="{TemplateBinding Background}" Margin="4"/>
      </Grid>
      <ControlTemplate.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter TargetName="Ring" Property="Stroke" Value="#9A9AB0"/>
        </Trigger>
      </ControlTemplate.Triggers>
    </ControlTemplate>

    <Style x:Key="BaseButton" TargetType="Button">
      <Setter Property="Foreground" Value="#ECECF4"/>
      <Setter Property="Background" Value="#23232F"/>
      <Setter Property="BorderBrush" Value="#30303F"/>
      <Setter Property="Padding" Value="16,8"/>
      <Setter Property="Margin" Value="8,0,0,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="#55556E"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="Bd" Property="Opacity" Value="0.8"/>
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
      <Setter Property="Background" Value="{StaticResource AccentGlow}"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="24,8"/>
      <Style.Triggers>
        <Trigger Property="IsEnabled" Value="False">
          <Setter Property="Background" Value="#3A3460"/>
          <Setter Property="Foreground" Value="#C8C0FF"/>
        </Trigger>
      </Style.Triggers>
    </Style>

    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="#17171F"/>
      <Setter Property="BorderBrush" Value="#262633"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="12"/>
      <Setter Property="Padding" Value="18,14"/>
      <Setter Property="Margin" Value="0,0,0,10"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#1C1C26"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="InfoCard" TargetType="Border" BasedOn="{StaticResource Card}">
      <Setter Property="Background" Value="#1C1930"/>
      <Setter Property="BorderBrush" Value="#3A3466"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#1C1930"/>
        </Trigger>
      </Style.Triggers>
    </Style>

    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="10"/>
      <Setter Property="MinWidth" Value="10"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True" Margin="2,4">
              <Track.Thumb>
                <Thumb>
                  <Thumb.Template>
                    <ControlTemplate TargetType="Thumb">
                      <Border x:Name="T" CornerRadius="3" Background="#34344A"/>
                      <ControlTemplate.Triggers>
                        <Trigger Property="IsMouseOver" Value="True">
                          <Setter TargetName="T" Property="Background" Value="#4E4E6A"/>
                        </Trigger>
                      </ControlTemplate.Triggers>
                    </ControlTemplate>
                  </Thumb.Template>
                </Thumb>
              </Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ContextMenu">
      <Setter Property="Foreground" Value="#ECECF4"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ContextMenu">
            <Border Background="#1C1C26" BorderBrush="#30303F" BorderThickness="1" CornerRadius="8" Padding="4">
              <ItemsPresenter/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="MenuItem">
      <Setter Property="Foreground" Value="#ECECF4"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="MenuItem">
            <Border x:Name="Bd" CornerRadius="5" Padding="12,7" Background="Transparent">
              <ContentPresenter ContentSource="Header"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#2A2545"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Search" TargetType="TextBox">
      <Setter Property="Foreground" Value="#ECECF4"/>
      <Setter Property="CaretBrush" Value="#ECECF4"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="Bd" CornerRadius="8" Background="#15151D" BorderBrush="#262633" BorderThickness="1" Padding="32,7,8,7">
              <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="#7C6CF2"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.ColumnDefinitions>
      <ColumnDefinition Width="236"/>
      <ColumnDefinition Width="*"/>
    </Grid.ColumnDefinitions>

    <!-- Sidebar -->
    <Border Grid.Column="0" Background="#0A0A10" BorderBrush="#1C1C27" BorderThickness="0,0,1,0">
      <DockPanel Margin="16,22,16,16">
        <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="8,0,0,22">
          <Grid Width="34" Height="34" Margin="0,0,12,0">
            <Ellipse Fill="{StaticResource AccentGlow}" Opacity="0.25"/>
            <Ellipse Fill="{StaticResource AccentGlow}" Margin="7"/>
          </Grid>
          <StackPanel VerticalAlignment="Center">
            <TextBlock Text="Glow" FontSize="21" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
            <TextBlock Text="Make Windows yours" FontSize="11" Foreground="#7E7E96"/>
          </StackPanel>
        </StackPanel>

        <Grid DockPanel.Dock="Top" Margin="0,0,0,16">
          <TextBox x:Name="SearchBox" Style="{StaticResource Search}"/>
          <TextBlock Text="&#xE721;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="12" Foreground="#6A6A80"
                     Margin="12,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
          <TextBlock x:Name="SearchHint" Text="Search (Ctrl+F)" Foreground="#6A6A80"
                     Margin="33,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
        </Grid>

        <StackPanel DockPanel.Dock="Bottom">
          <Button x:Name="UpdateButton" Style="{StaticResource PrimaryButton}" Content="Restart to update"
                  Margin="0,0,0,12" Visibility="Collapsed" ToolTip="A new version of Glow is installed"/>
          <Border Height="1" Background="#1C1C27" Margin="4,0,4,10"/>
          <Button x:Name="ShortcutButton" Style="{StaticResource SideButton}" Tag="&#xE718;" Content="Add to Start" ToolTip="Put Glow in your Start menu"/>
          <Button x:Name="LoadButton" Style="{StaticResource SideButton}" Tag="&#xE8E5;" Content="Load setup" ToolTip="Ctrl+O"/>
          <Button x:Name="SaveButton" Style="{StaticResource SideButton}" Tag="&#xE74E;" Content="Save setup" ToolTip="Ctrl+S"/>
        </StackPanel>

        <ScrollViewer VerticalScrollBarVisibility="Auto">
          <StackPanel>
            <RadioButton x:Name="NavHome" Style="{StaticResource NavButton}" Tag="&#xE80F;" Content="Home" IsChecked="True"/>
            <RadioButton x:Name="NavLooks" Style="{StaticResource NavButton}" Tag="&#xE790;" Content="Looks"/>
            <RadioButton x:Name="NavTaskbar" Style="{StaticResource NavButton}" Tag="&#xE8A9;" Content="Taskbar &amp; Start"/>
            <RadioButton x:Name="NavEffects" Style="{StaticResource NavButton}" Tag="&#xE706;" Content="Window effects"/>
            <RadioButton x:Name="NavDeclutter" Style="{StaticResource NavButton}" Tag="&#xE74D;" Content="Declutter"/>
            <RadioButton x:Name="NavPrivacy" Style="{StaticResource NavButton}" Tag="&#xE72E;" Content="Privacy"/>
            <RadioButton x:Name="NavHandy" Style="{StaticResource NavButton}" Tag="&#xE765;" Content="Handy"/>
            <RadioButton x:Name="NavGaming" Style="{StaticResource NavButton}" Tag="&#xE7FC;" Content="Gaming"/>
            <RadioButton x:Name="NavStartup" Style="{StaticResource NavButton}" Tag="&#xE7E8;" Content="Startup"/>
            <RadioButton x:Name="NavHistory" Style="{StaticResource NavButton}" Tag="&#xE81C;" Content="History"/>
          </StackPanel>
        </ScrollViewer>
      </DockPanel>
    </Border>

    <!-- Page -->
    <Grid x:Name="PageGrid" Grid.Column="1">
      <Grid.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="0.6,1">
          <GradientStop Color="#16132A" Offset="0"/>
          <GradientStop Color="#0E0E15" Offset="0.45"/>
        </LinearGradientBrush>
      </Grid.Background>
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>

      <StackPanel Grid.Row="0" Margin="36,28,36,18">
        <TextBlock x:Name="PageTitle" Text="Looks" FontSize="26" FontWeight="SemiBold"
                   FontFamily="Segoe UI Variable Display, Segoe UI"/>
        <TextBlock x:Name="PageDescription" Foreground="#9696AC" Margin="0,4,0,0" TextWrapping="Wrap"
                   Text="Switch on what you like, then click Apply. Undo all puts everything back."/>
      </StackPanel>

      <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="36,0,26,8">
        <StackPanel x:Name="TweakList" Margin="0,0,10,0"/>
      </ScrollViewer>

      <Border Grid.Row="2" Background="#0B0B11" BorderBrush="#1C1C27" BorderThickness="0,1,0,0" Padding="36,14,36,14">
        <Grid>
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="Auto"/>
          </Grid.ColumnDefinitions>
          <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,12,0">
            <TextBlock x:Name="StatusText" TextWrapping="Wrap" Foreground="#ECECF4"/>
            <TextBlock x:Name="RestartNote" Foreground="#7A7A90" FontSize="11" TextWrapping="Wrap" Margin="0,2,0,0"/>
          </StackPanel>
          <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
            <Button x:Name="AdminButton" Style="{StaticResource BaseButton}" Content="Run as admin" Visibility="Collapsed"/>
            <Button x:Name="RecommendedButton" Style="{StaticResource BaseButton}" Content="Recommended"/>
            <Button x:Name="UndoButton" Style="{StaticResource BaseButton}" Content="Undo all"/>
            <Button x:Name="ApplyButton" Style="{StaticResource PrimaryButton}" Content="Apply" ToolTip="Ctrl+Enter"/>
          </StackPanel>
        </Grid>
      </Border>
    </Grid>
  </Grid>
</Window>
'@
    if ($Glass) { $xaml = ConvertTo-GlassXaml $xaml }
    ConvertTo-ThemeXaml $xaml $script:UiTheme
}

function ConvertTo-Brush([string]$Color, [switch]$Exact) {
    if (-not $Exact) { $Color = Get-ThemeColor $Color }
    $brush = $script:BrushCache[$Color]
    if (-not $brush) {
        $brush = [Windows.Media.BrushConverter]::new().ConvertFromString($Color)
        $brush.Freeze()
        $script:BrushCache[$Color] = $brush
    }
    $brush
}

function New-TweakRow {
    param($Window, $Tweak, [string]$Unavailable)

    $title = [Windows.Controls.TextBlock]::new()
    $title.Text = $Tweak.Title
    $title.FontSize = 14
    $title.FontWeight = [Windows.FontWeights]::SemiBold
    $title.TextWrapping = 'Wrap'

    $desc = [Windows.Controls.TextBlock]::new()
    $desc.Text = if ($Unavailable) { "$($Tweak.Description) ($Unavailable)" } else { $Tweak.Description }
    $desc.Foreground = ConvertTo-Brush '#9A9AB0'
    $desc.FontSize = 12
    $desc.TextWrapping = 'Wrap'
    $desc.Margin = '0,3,0,0'

    # Small labels after the title: why this option is special.
    $head = [Windows.Controls.WrapPanel]::new()
    [void]$head.Children.Add($title)
    $title.Margin = '0,0,8,0'
    $chips = @()
    if ($Tweak.Recommended) { $chips += , @('Recommended', '#2A2350', '#C8BEFF') }
    if ($Tweak.Win11Only) { $chips += , @('Windows 11', '#1E2A3A', '#9CC8F0') }
    if ($Tweak.NeedsAdmin) { $chips += , @('Needs admin', '#3A2A1C', '#F2C08A') }
    if ($Tweak.NeedsRestart) { $chips += , @('Restarts taskbar', '#23232F', '#9A9AB0') }
    foreach ($c in $chips) {
        $chip = [Windows.Controls.Border]::new()
        $chip.CornerRadius = '4'
        $chip.Padding = '6,1'
        $chip.Margin = '0,1,6,1'
        $chip.VerticalAlignment = 'Center'
        $chip.Background = ConvertTo-Brush $c[1]
        $label = [Windows.Controls.TextBlock]::new()
        $label.Text = $c[0]
        $label.FontSize = 10.5
        $label.Foreground = ConvertTo-Brush $c[2]
        $chip.Child = $label
        [void]$head.Children.Add($chip)
    }

    $text = [Windows.Controls.StackPanel]::new()
    $text.Margin = '0,0,16,0'
    [void]$text.Children.Add($head)
    [void]$text.Children.Add($desc)

    $switch = [Windows.Controls.CheckBox]::new()
    $switch.Style = $Window.FindResource('Switch')
    $switch.VerticalAlignment = 'Center'
    $switch.IsEnabled = -not $Unavailable
    [Windows.Controls.Grid]::SetColumn($switch, 1)

    $grid = [Windows.Controls.Grid]::new()
    $c0 = [Windows.Controls.ColumnDefinition]::new()
    $c0.Width = '*'
    $c1 = [Windows.Controls.ColumnDefinition]::new()
    $c1.Width = 'Auto'
    [void]$grid.ColumnDefinitions.Add($c0)
    [void]$grid.ColumnDefinitions.Add($c1)
    [void]$grid.Children.Add($text)
    [void]$grid.Children.Add($switch)

    $card = [Windows.Controls.Border]::new()
    $card.Style = $script:Window.FindResource('Card')
    $card.Child = $grid
    $card.Tag = $switch
    if (-not $Unavailable) { $card.Cursor = 'Hand' }

    # Right-click: put just this option back, or copy its id.
    $menu = [Windows.Controls.ContextMenu]::new()
    $reset = [Windows.Controls.MenuItem]::new()
    $reset.Header = 'Put back how it was before Glow'
    $reset.Tag = $Tweak
    $reset.Add_Click({ param($src, $e) Invoke-ResetRow $src.Tag })
    $copy = [Windows.Controls.MenuItem]::new()
    $copy.Header = "Copy id for the command line ($($Tweak.Id))"
    $copy.Tag = $Tweak.Id
    $copy.Add_Click({
            param($src, $e)
            try { [Windows.Clipboard]::SetText($src.Tag); Set-Status "Copied '$($src.Tag)'." } catch { Set-Status "Couldn't copy: $($_.Exception.Message)" }
        })
    [void]$menu.Items.Add($reset)
    [void]$menu.Items.Add($copy)
    $card.ContextMenu = $menu

    # Clicking anywhere on the card flips the switch.
    $card.Add_MouseLeftButtonUp({
            param($src, $e)
            $sw = $src.Tag
            if ($sw.IsEnabled) { $sw.IsChecked = -not [bool]$sw.IsChecked }
        })

    [pscustomobject]@{ Tweak = $Tweak; Card = $card; Switch = $switch; IsOn = $false }
}

function New-AccentCard {
    param($Window)

    $title = [Windows.Controls.TextBlock]::new()
    $title.Text = 'Accent color'
    $title.FontSize = 14
    $title.FontWeight = [Windows.FontWeights]::SemiBold

    $desc = [Windows.Controls.TextBlock]::new()
    $desc.Text = 'Used by the accent switches above. Picking one stops Windows choosing a color from your wallpaper.'
    $desc.Foreground = ConvertTo-Brush '#9A9AB0'
    $desc.FontSize = 12
    $desc.TextWrapping = 'Wrap'
    $desc.Margin = '0,3,0,10'

    $swatches = [Windows.Controls.WrapPanel]::new()
    $script:Swatches = @()
    foreach ($hex in $script:AccentPresets) {
        $b = [Windows.Controls.Button]::new()
        $b.Template = $Window.FindResource('Swatch')
        $b.Width = 34
        $b.Height = 34
        $b.Margin = '0,0,6,6'
        $b.Cursor = 'Hand'
        $b.Tag = $hex
        $b.ToolTip = $hex
        $b.Background = ConvertTo-Brush -Exact $hex
        $b.BorderBrush = ConvertTo-Brush '#00000000'
        $b.Add_Click({ param($src, $e) Select-Accent $src.Tag })
        [void]$swatches.Children.Add($b)
        $script:Swatches += $b
    }

    $label = [Windows.Controls.TextBlock]::new()
    $label.Text = 'Or a hex code:'
    $label.Foreground = ConvertTo-Brush '#9A9AB0'
    $label.VerticalAlignment = 'Center'
    $label.Margin = '0,0,8,0'

    $script:AccentBox = [Windows.Controls.TextBox]::new()
    $script:AccentBox.Width = 90
    $script:AccentBox.Padding = '6,4'
    $script:AccentBox.Background = ConvertTo-Brush '#14141C'
    $script:AccentBox.Foreground = ConvertTo-Brush '#ECECF4'
    $script:AccentBox.BorderBrush = ConvertTo-Brush '#33334A'
    $script:AccentBox.CaretBrush = ConvertTo-Brush '#ECECF4'
    $script:AccentBox.VerticalContentAlignment = 'Center'
    $script:AccentBox.Add_KeyDown({ param($src, $e) if ($e.Key -eq 'Return') { Select-Accent $src.Text } })

    $use = [Windows.Controls.Button]::new()
    $use.Style = $Window.FindResource('BaseButton')
    $use.Content = 'Use'
    $use.Padding = '12,5'
    $use.Add_Click({ Select-Accent $script:AccentBox.Text })

    $script:AccentPreview = [Windows.Controls.Border]::new()
    $script:AccentPreview.Width = 26
    $script:AccentPreview.Height = 26
    $script:AccentPreview.CornerRadius = '6'
    $script:AccentPreview.Margin = '10,0,0,0'

    $script:AccentNow = [Windows.Controls.TextBlock]::new()
    $script:AccentNow.Foreground = ConvertTo-Brush '#9A9AB0'
    $script:AccentNow.FontSize = 12
    $script:AccentNow.VerticalAlignment = 'Center'
    $script:AccentNow.Margin = '12,0,0,0'

    $custom = [Windows.Controls.StackPanel]::new()
    $custom.Orientation = 'Horizontal'
    $custom.Margin = '0,4,0,0'
    foreach ($c in $label, $script:AccentBox, $use, $script:AccentPreview, $script:AccentNow) { [void]$custom.Children.Add($c) }

    $stack = [Windows.Controls.StackPanel]::new()
    foreach ($c in $title, $desc, $swatches, $custom) { [void]$stack.Children.Add($c) }

    $card = [Windows.Controls.Border]::new()
    $card.Style = $script:Window.FindResource('Card')
    $card.Child = $stack
    $card
}

function New-TimeBox([string]$Text) {
    $box = [Windows.Controls.TextBox]::new()
    $box.Width = 64
    $box.Padding = '6,4'
    $box.Text = $Text
    $box.Background = ConvertTo-Brush '#14141C'
    $box.Foreground = ConvertTo-Brush '#ECECF4'
    $box.BorderBrush = ConvertTo-Brush '#33334A'
    $box.CaretBrush = ConvertTo-Brush '#ECECF4'
    $box.VerticalContentAlignment = 'Center'
    $box.Add_TextChanged({ Update-Buttons })
    $box
}

function New-Label([string]$Text, [string]$Margin) {
    $l = [Windows.Controls.TextBlock]::new()
    $l.Text = $Text
    $l.Foreground = ConvertTo-Brush '#9A9AB0'
    $l.VerticalAlignment = 'Center'
    $l.Margin = $Margin
    $l
}

function New-ScheduleCard {
    param($Window)

    $title = [Windows.Controls.TextBlock]::new()
    $title.Text = 'Dark mode schedule'
    $title.FontSize = 14
    $title.FontWeight = [Windows.FontWeights]::SemiBold

    $desc = [Windows.Controls.TextBlock]::new()
    $desc.Text = 'Dark mode in the evening, light mode in the morning, switched automatically. Windows runs Glow from this folder to do it, so keep the folder where it is.'
    $desc.Foreground = ConvertTo-Brush '#9A9AB0'
    $desc.FontSize = 12
    $desc.TextWrapping = 'Wrap'
    $desc.Margin = '0,3,0,10'

    $script:SchedDark = New-TimeBox '19:00'
    $script:SchedLight = New-TimeBox '07:00'
    $times = [Windows.Controls.StackPanel]::new()
    $times.Orientation = 'Horizontal'
    foreach ($c in (New-Label 'Dark from' '0,0,8,0'), $script:SchedDark, (New-Label 'Light from' '16,0,8,0'), $script:SchedLight) {
        [void]$times.Children.Add($c)
    }

    $text = [Windows.Controls.StackPanel]::new()
    $text.Margin = '0,0,16,0'
    foreach ($c in $title, $desc, $times) { [void]$text.Children.Add($c) }

    $script:SchedSwitch = [Windows.Controls.CheckBox]::new()
    $script:SchedSwitch.Style = $Window.FindResource('Switch')
    $script:SchedSwitch.VerticalAlignment = 'Top'
    $script:SchedSwitch.Margin = '0,2,0,0'
    $script:SchedSwitch.Add_Checked({ Update-Buttons })
    $script:SchedSwitch.Add_Unchecked({ Update-Buttons })
    [Windows.Controls.Grid]::SetColumn($script:SchedSwitch, 1)

    $grid = [Windows.Controls.Grid]::new()
    foreach ($w in '*', 'Auto') {
        $cd = [Windows.Controls.ColumnDefinition]::new()
        $cd.Width = $w
        [void]$grid.ColumnDefinitions.Add($cd)
    }
    [void]$grid.Children.Add($text)
    [void]$grid.Children.Add($script:SchedSwitch)

    $card = [Windows.Controls.Border]::new()
    $card.Style = $script:Window.FindResource('Card')
    $card.Child = $grid
    $card
}

function Update-ScheduleCard {
    $script:ScheduleCurrent = Get-Schedule
    $script:SchedSwitch.IsChecked = [bool]$script:ScheduleCurrent
    if ($script:ScheduleCurrent) {
        $script:SchedDark.Text = $script:ScheduleCurrent.Dark
        $script:SchedLight.Text = $script:ScheduleCurrent.Light
    }
}

function Test-SchedulePending {
    $on = [bool]$script:SchedSwitch.IsChecked
    if ($on -ne [bool]$script:ScheduleCurrent) { return $true }
    if (-not $on) { return $false }
    try {
        ((ConvertTo-ScheduleTime $script:SchedDark.Text) -ne $script:ScheduleCurrent.Dark) -or
        ((ConvertTo-ScheduleTime $script:SchedLight.Text) -ne $script:ScheduleCurrent.Light)
    }
    catch { $true }
}

# Shows the chosen (or current) accent on the swatches and preview.
function Update-AccentCard {
    $shown = if ($script:AccentPending) { $script:AccentPending } else { $script:AccentCurrent }
    foreach ($b in $script:Swatches) {
        $b.BorderBrush = ConvertTo-Brush $(if ($b.Tag -eq $shown) { '#FFFFFF' } else { '#00000000' })
    }
    $script:AccentBox.Text = if ($shown) { $shown } else { '' }
    $script:AccentPreview.Background = ConvertTo-Brush -Exact $(if ($shown) { $shown } else { '#00000000' })
    $script:AccentPreview.BorderBrush = ConvertTo-Brush '#55556E'
    $script:AccentPreview.BorderThickness = $(if ($shown) { '0' } else { '1' })
    $script:AccentNow.Text = if ($script:AccentPending) { 'Not applied yet' }
    elseif ($script:AccentCurrent) { 'Current color' }
    else { 'Windows is choosing the color now' }
}

function Select-Accent([string]$Text) {
    try { $hex = ConvertTo-AccentHex $Text }
    catch { Set-Status $_.Exception.Message; return }
    $script:AccentPending = if ($hex -eq $script:AccentCurrent) { $null } else { $hex }
    Update-AccentCard
    # A color is only visible with an accent switch on, so turn on the title bar one.
    $titleBars = $script:Rows | Where-Object { $_.Tweak.Id -eq 'accent-titlebars' }
    if ($script:AccentPending -and $titleBars -and $titleBars.Switch.IsEnabled -and -not $titleBars.Switch.IsChecked) {
        $titleBars.Switch.IsChecked = $true
        Set-Status "Picked $hex and switched on 'Accent color on title bars and borders' so you can see it. Click Apply."
    }
    elseif ($script:AccentPending) { Set-Status "Picked $hex. Click Apply to use it." }
    Update-Buttons
}

# Reads every option from the registry and resets the window to match.
# Switch events are held back until the end, so the buttons update once.
function Update-Rows {
    $script:Batch++
    try {
        foreach ($r in $script:Rows) {
            $r.IsOn = Get-TweakState $r.Tweak
            $r.Switch.IsChecked = $r.IsOn
        }
        $script:AccentCurrent = Get-CurrentAccent
        $script:AccentPending = $null
        $script:HasBackup = Test-Backup
        Update-AccentCard
        Update-ScheduleCard
        Update-LookCounts
        Update-SessionCard
        Update-KeepCard
        Update-GpuCard
        if ($script:CurrentGroup -eq 'History') { Update-HistoryCard }
    }
    finally { $script:Batch-- }
    Update-Buttons
}

# How many things each look would change on this PC.
function Update-LookCounts {
    $byId = @{}
    foreach ($r in $script:Rows) { $byId[$r.Tweak.Id] = $r }
    foreach ($look in @(Get-Looks) + @(Get-MyLooks)) {
        $label = $script:LookCountText[$look.Id]
        if (-not $label) { continue }
        $n = 0
        foreach ($id in $look.Switches.Keys) {
            $r = $byId[$id]
            if ($r -and $r.Switch.IsEnabled -and $r.IsOn -ne [bool]$look.Switches[$id]) { $n++ }
        }
        if ($look.Accent -and $look.Accent -ne $script:AccentCurrent) { $n++ }
        $label.Text = if ($n -eq 0) { 'You have this look already' }
        elseif ($n -eq 1) { 'Changes 1 thing on this PC' }
        else { "Changes $n things on this PC" }
    }
}

function Get-PendingRows {
    foreach ($r in $script:Rows) {
        if ($r.Switch.IsEnabled -and ([bool]$r.Switch.IsChecked -ne $r.IsOn)) { $r }
    }
}

function Get-PendingCount {
    @(Get-PendingRows).Count + $(if ($script:AccentPending) { 1 } else { 0 }) + $(if (Test-SchedulePending) { 1 } else { 0 })
}

# A tiny picture of the look: desktop, a window with its title bar, and
# the taskbar, in the look's colors.
function New-LookPreview($Look) {
    $sw = $Look.Switches
    $hasDark = $sw.ContainsKey('dark-mode')
    $dark = $hasDark -and $sw['dark-mode']
    $accent = if ($Look.Accent) { $Look.Accent } else { '#7C6CF2' }
    $frame = [Windows.Controls.Border]::new()
    $frame.Width = 84
    $frame.Height = 58
    $frame.CornerRadius = '8'
    $frame.Margin = '0,0,16,0'
    $frame.VerticalAlignment = 'Center'
    $frame.ClipToBounds = $true
    if (-not $hasDark) {
        # A look that leaves the colors alone (Max FPS): a gauge instead.
        $frame.Background = $script:Window.FindResource('AccentGlow')
        $icon = [Windows.Controls.TextBlock]::new()
        $icon.Text = [string][char]0xE7FC
        $icon.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
        $icon.FontSize = 24
        $icon.Foreground = ConvertTo-Brush -Exact '#FFFFFF'
        $icon.HorizontalAlignment = 'Center'
        $icon.VerticalAlignment = 'Center'
        $frame.Child = $icon
        return $frame
    }
    $glassy = [bool]$sw['glass-taskbar']
    $frame.Background = ConvertTo-Brush -Exact $(if ($dark) { '#23213A' } else { '#C9D3E6' })
    if ($glassy) {
        # Glass shows what's behind it, so the preview gets a colorful wallpaper.
        $frame.Background = [Windows.Media.LinearGradientBrush]::new(
            [Windows.Media.ColorConverter]::ConvertFromString('#3B6FD8'),
            [Windows.Media.ColorConverter]::ConvertFromString('#C04FA8'), 35)
    }
    $grid = [Windows.Controls.Grid]::new()
    $window = [Windows.Controls.Border]::new()
    $window.Width = 50
    $window.Height = 30
    $window.CornerRadius = '3'
    $window.HorizontalAlignment = 'Left'
    $window.VerticalAlignment = 'Top'
    $window.Margin = '10,8,0,0'
    $window.Background = ConvertTo-Brush -Exact $(if ($dark) { '#121219' } else { '#FAFAFC' })
    $titleBar = [Windows.Controls.Border]::new()
    $titleBar.Height = 6
    $titleBar.CornerRadius = '3,3,0,0'
    $titleBar.VerticalAlignment = 'Top'
    $titleBar.Background = ConvertTo-Brush -Exact $(if ($sw['accent-titlebars']) { $accent } elseif ($dark) { '#2A2A36' } else { '#E2E2EA' })
    $window.Child = $titleBar
    if ($glassy) {
        $window.Background = ConvertTo-Brush -Exact '#40FFFFFF'
        $window.BorderBrush = ConvertTo-Brush -Exact '#99FFFFFF'
        $window.BorderThickness = '0.8'
        $window.CornerRadius = '5'
        $titleBar.Background = ConvertTo-Brush -Exact '#26FFFFFF'
    }
    $taskbar = [Windows.Controls.Border]::new()
    $taskbar.Height = 9
    $taskbar.VerticalAlignment = 'Bottom'
    $taskbar.Background = ConvertTo-Brush -Exact $(if ($sw['accent-taskbar']) { $accent } elseif ($dark) { '#0D0D14' } else { '#EEF0F5' })
    $taskbar.Visibility = if ($sw['taskbar-autohide']) { 'Collapsed' } else { 'Visible' }
    if ($glassy) {
        $taskbar.Background = ConvertTo-Brush -Exact '#33FFFFFF'
        $taskbar.BorderBrush = ConvertTo-Brush -Exact '#80FFFFFF'
        $taskbar.BorderThickness = '0,0.8,0,0'
    }
    $dots = [Windows.Controls.StackPanel]::new()
    $dots.Orientation = 'Horizontal'
    $dots.HorizontalAlignment = if ($sw['taskbar-left']) { 'Left' } else { 'Center' }
    $dots.Margin = '6,0,6,0'
    foreach ($i in 1..3) {
        $d = [Windows.Shapes.Rectangle]::new()
        $d.Width = 5
        $d.Height = 5
        $d.RadiusX = 1
        $d.RadiusY = 1
        $d.Margin = '1.5,2,1.5,2'
        $d.Fill = ConvertTo-Brush -Exact $(if ($glassy) { '#E6FFFFFF' } elseif ($dark -or $sw['accent-taskbar']) { '#9A9AB8' } else { '#7A8094' })
        [void]$dots.Children.Add($d)
    }
    $taskbar.Child = $dots
    [void]$grid.Children.Add($window)
    [void]$grid.Children.Add($taskbar)
    $frame.Child = $grid
    $frame
}

function New-LookCard {
    param($Window, $Look)

    $bar = New-LookPreview $Look

    $title = [Windows.Controls.TextBlock]::new()
    $title.Text = $Look.Name
    $title.FontSize = 15
    $title.FontWeight = [Windows.FontWeights]::SemiBold

    $desc = [Windows.Controls.TextBlock]::new()
    $desc.Text = $Look.Description
    $desc.Foreground = ConvertTo-Brush '#9A9AB0'
    $desc.FontSize = 12
    $desc.TextWrapping = 'Wrap'
    $desc.Margin = '0,3,0,0'

    $count = [Windows.Controls.TextBlock]::new()
    $count.Foreground = ConvertTo-Brush '#B4A9FF'
    $count.FontSize = 11
    $count.Margin = '0,6,0,0'
    $script:LookCountText[$Look.Id] = $count

    $text = [Windows.Controls.StackPanel]::new()
    $text.Margin = '0,0,16,0'
    [void]$text.Children.Add($title)
    [void]$text.Children.Add($desc)
    [void]$text.Children.Add($count)

    $use = [Windows.Controls.Button]::new()
    $use.Style = $Window.FindResource('BaseButton')
    $use.Content = 'Use this look'
    $use.VerticalAlignment = 'Center'
    $use.Tag = $Look
    $use.Add_Click({ param($src, $e) Use-Look $src.Tag })

    $grid = [Windows.Controls.Grid]::new()
    foreach ($w in 'Auto', '*', 'Auto') {
        $cd = [Windows.Controls.ColumnDefinition]::new()
        $cd.Width = $w
        [void]$grid.ColumnDefinitions.Add($cd)
    }
    [Windows.Controls.Grid]::SetColumn($text, 1)
    $buttons = [Windows.Controls.StackPanel]::new()
    $buttons.VerticalAlignment = 'Center'
    [void]$buttons.Children.Add($use)
    if (Test-MyLook $Look) {
        $remove = [Windows.Controls.Button]::new()
        $remove.Style = $Window.FindResource('BaseButton')
        $remove.Content = 'Delete'
        $remove.Margin = '0,6,0,0'
        $remove.Tag = $Look
        $remove.Add_Click({ param($src, $e) Invoke-DeleteMyLook $src.Tag })
        [void]$buttons.Children.Add($remove)
    }
    [Windows.Controls.Grid]::SetColumn($buttons, 2)
    foreach ($c in $bar, $text, $buttons) { [void]$grid.Children.Add($c) }

    $card = [Windows.Controls.Border]::new()
    $card.Style = $script:Window.FindResource('Card')
    $card.Child = $grid
    $card
}

# Sets the switches (and accent) to a set of choices without applying them.
# Returns the titles of options this PC can't use.
function Set-Choices {
    param([hashtable]$Switches, [string]$Accent)
    $skipped = @()
    $script:Batch++
    try {
        foreach ($r in $script:Rows) {
            if (-not $Switches.ContainsKey($r.Tweak.Id)) { continue }
            $want = [bool]$Switches[$r.Tweak.Id]
            if ($r.Switch.IsEnabled) { $r.Switch.IsChecked = $want }
            elseif ($want -ne $r.IsOn) { $skipped += $r.Tweak.Title }
        }
        if ($Accent) {
            $script:AccentPending = if ($Accent -eq $script:AccentCurrent) { $null } else { $Accent }
            Update-AccentCard
        }
    }
    finally { $script:Batch-- }
    Update-Buttons
    $skipped
}

function New-MyLookCard {
    param($Window)
    $shell = New-CardShell 'Make your own look' "Set the switches and accent color the way you like, then save them as a look with your own name. It shows up here, and you can use it any time with one click."
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $script:MyLookName = [Windows.Controls.TextBox]::new()
    $script:MyLookName.Style = $Window.FindResource('Search')
    $script:MyLookName.Width = 220
    $script:MyLookName.MaxLength = 40
    $script:MyLookName.Margin = '0,0,8,0'
    $script:MyLookName.ToolTip = 'A name for your look'
    $script:MyLookName.Add_KeyDown({ param($src, $e) if ($e.Key -eq 'Return') { Invoke-SaveMyLook } })
    $save = New-SmallButton $Window 'Save as my look'
    $save.Add_Click({ Invoke-SaveMyLook })
    [void]$row.Children.Add($script:MyLookName)
    [void]$row.Children.Add($save)
    [void]$shell.Panel.Children.Add($row)
    $shell.Card
}
function Invoke-SaveMyLook {
    try {
        $switches = Get-CurrentSwitches
        foreach ($r in @(Get-PendingRows)) { if ($switches.Contains($r.Tweak.Id)) { $switches[$r.Tweak.Id] = [bool]$r.Switch.IsChecked } }
        $accent = if ($script:AccentPending) { $script:AccentPending } else { Get-CurrentAccent }
        $look = Add-MyLook -Name $script:MyLookName.Text -Switches $switches -Accent $accent
    }
    catch { Set-Status $_.Exception.Message; return }
    $list = $script:Window.FindName('TweakList')
    foreach ($old in @($script:LookCards | Where-Object { $_.Tag.Id -eq $look.Id })) {
        $list.Children.Remove($old)
        $script:LookCards = @($script:LookCards | Where-Object { $_ -ne $old })
    }
    $card = New-LookCard -Window $script:Window -Look $look
    $card.Tag = $look
    $list.Children.Insert($list.Children.IndexOf($script:MyLookCard), $card)
    $script:LookCards += $card
    $script:MyLookName.Text = ''
    Update-LookCounts
    Update-Visibility
    Set-Status "Saved your look '$($look.Name)'."
}
function Invoke-DeleteMyLook($Look) {
    if (-not (Confirm-Glow "Delete your look '$($Look.Name)'? Your settings stay as they are." 'Delete look')) { return }
    [void](Remove-MyLook $Look.Id)
    $list = $script:Window.FindName('TweakList')
    foreach ($old in @($script:LookCards | Where-Object { $_.Tag.Id -eq $Look.Id })) { $list.Children.Remove($old) }
    $script:LookCards = @($script:LookCards | Where-Object { $_.Tag.Id -ne $Look.Id })
    Set-Status "Deleted the look '$($Look.Name)'."
}

function Use-Look($Look) {
    $skipped = @(Set-Choices -Switches $Look.Switches -Accent $Look.Accent)
    $msg = "Picked the $($Look.Name) look. Click Apply to use it."
    if ((Get-PendingCount) -eq 0) { $msg = "You already have the $($Look.Name) look." }
    $skipped = @($skipped | Where-Object { $_ -ne (Get-Tweak 'glass-taskbar').Title })
    if ($skipped) { $msg += "`nSkipped (not on this version of Windows, or click Run as admin first): " + ($skipped -join ', ') }
    if ($Look.Switches.ContainsKey('glass-taskbar') -and $script:IsWin11) {
        # Windows 11's taskbar goes see-through with TranslucentTB, straight away.
        if (Get-TranslucentTB) {
            try {
                $strength = if ($Look.PSObject.Properties['Glass'] -and $Look.Glass) { $Look.Glass } else { (Get-GlassStrength).Id }
                [void](Set-GlassStrength $strength -IsWin11 $true -IsAdmin $script:IsAdmin)
                Update-GlassCard
                $msg += "`nYour taskbar is see-through now ($((Get-GlassStrength).Name), with TranslucentTB)."
            }
            catch { $msg += "`nSee-through taskbar: $($_.Exception.Message)" }
        }
        else { $msg += "`nFor the see-through taskbar on Windows 11, click Install TranslucentTB in See-through taskbar." }
    }
    Set-Status $msg
}

function Update-Highlights {
    param([bool]$SchedulePending)
    $pendingBrush = ConvertTo-Brush '#7C6CF2'
    $border = 'Windows.Controls.Border' -as [type]
    $cards = @()
    foreach ($r in $script:Rows) { $cards += , @($r.Card, ($r.Switch.IsEnabled -and ([bool]$r.Switch.IsChecked -ne $r.IsOn))) }
    $cards += , @($script:AccentCard, [bool]$script:AccentPending)
    $cards += , @($script:ScheduleCard, $SchedulePending)
    foreach ($c in $cards) {
        # Not pending: back to the card style's own edge (the glass rim in glass mode).
        if ($c[1]) { $c[0].BorderBrush = $pendingBrush }
        elseif ($border) { $c[0].ClearValue($border::BorderBrushProperty) }
        else { $c[0].BorderBrush = $null }
    }
}

function Test-Match([string]$Text, [string]$Query) {
    $Text.IndexOf($Query, [StringComparison]::OrdinalIgnoreCase) -ge 0
}

function New-InfoCard {
    param([string]$Title, [string[]]$Lines)
    $panel = [Windows.Controls.StackPanel]::new()
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Title
    $t.FontSize = 14
    $t.FontWeight = [Windows.FontWeights]::SemiBold
    [void]$panel.Children.Add($t)
    foreach ($line in $Lines) {
        $l = [Windows.Controls.TextBlock]::new()
        $l.Text = $line
        $l.Foreground = ConvertTo-Brush '#B8B8CC'
        $l.FontSize = 12
        $l.TextWrapping = 'Wrap'
        $l.Margin = '0,4,0,0'
        [void]$panel.Children.Add($l)
    }
    $card = [Windows.Controls.Border]::new()
    $card.Style = $script:Window.FindResource('InfoCard')
    $card.Child = $panel
    $card
}

function New-CardShell {
    param([string]$Title, [string]$Description)
    $panel = [Windows.Controls.StackPanel]::new()
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Title
    $t.FontSize = 14
    $t.FontWeight = [Windows.FontWeights]::SemiBold
    [void]$panel.Children.Add($t)
    if ($Description) {
        $d = [Windows.Controls.TextBlock]::new()
        $d.Text = $Description
        $d.Foreground = ConvertTo-Brush '#9A9AB0'
        $d.FontSize = 12
        $d.TextWrapping = 'Wrap'
        $d.Margin = '0,3,0,10'
        [void]$panel.Children.Add($d)
    }
    $card = [Windows.Controls.Border]::new()
    $card.Style = $script:Window.FindResource('Card')
    $card.Child = $panel
    [pscustomobject]@{ Card = $card; Panel = $panel }
}

function New-SmallButton($Window, [string]$Text) {
    $b = [Windows.Controls.Button]::new()
    $b.Style = $Window.FindResource('BaseButton')
    $b.Content = $Text
    $b.Padding = '12,6'
    $b.Margin = '0,0,8,0'
    $b
}

function Add-ExtraCard($Card, [string]$Group, [string]$Keywords) {
    $script:ExtraCards += [pscustomobject]@{ Card = $Card; Group = $Group; Keywords = $Keywords }
}

function New-CheckupCard {
    param($Window)
    $shell = New-CardShell 'FPS check-up' 'Looks for things on this PC that slow games down: battery, Wallpaper Engine, recording, graphics drivers and memory.'
    $run = New-SmallButton $Window 'Run check-up'
    $run.HorizontalAlignment = 'Left'
    $run.Add_Click({ Invoke-Checkup })
    [void]$shell.Panel.Children.Add($run)
    $script:CheckupCopy = New-SmallButton $Window 'Copy results'
    $script:CheckupCopy.Visibility = 'Collapsed'
    $script:CheckupCopy.Add_Click({
            try {
                [Windows.Clipboard]::SetText($script:CheckupText)
                Set-Status 'Copied the check-up results. Paste them wherever you ask for help.'
            }
            catch { Set-Status "Couldn't copy: $($_.Exception.Message)" }
        })
    $buttons = [Windows.Controls.StackPanel]::new()
    $buttons.Orientation = 'Horizontal'
    $shell.Panel.Children.Remove($run)
    [void]$buttons.Children.Add($run)
    [void]$buttons.Children.Add($script:CheckupCopy)
    [void]$shell.Panel.Children.Add($buttons)
    $script:CheckupResults = [Windows.Controls.StackPanel]::new()
    $script:CheckupResults.Margin = '0,10,0,0'
    [void]$shell.Panel.Children.Add($script:CheckupResults)
    $shell.Card
}

function Invoke-Checkup {
    $script:Window.Cursor = 'Wait'
    try {
        $findings = @(Get-CheckupFindings (Get-CheckupFacts))
        $script:CheckupResults.Children.Clear()
        $colors = @{ warn = '#F2A65A'; tip = '#7C9CF2'; good = '#5AC98A' }
        foreach ($f in $findings) {
            $row = [Windows.Controls.DockPanel]::new()
            $row.Margin = '0,0,0,6'
            $dot = [Windows.Shapes.Ellipse]::new()
            $dot.Width = 8
            $dot.Height = 8
            $dot.Margin = '0,5,10,0'
            $dot.VerticalAlignment = 'Top'
            $dot.Fill = ConvertTo-Brush $colors[$f.Level]
            [Windows.Controls.DockPanel]::SetDock($dot, 'Left')
            [void]$row.Children.Add($dot)
            $fixRow = if ($f.Fix) { $script:Rows | Where-Object { $_.Tweak.Id -eq $f.Fix } } else { $null }
            if ($fixRow -and $fixRow.Switch.IsEnabled) {
                $fix = New-SmallButton $script:Window 'Fix'
                $fix.Padding = '10,3'
                $fix.Margin = '10,0,0,0'
                $fix.VerticalAlignment = 'Top'
                $fix.Tag = $fixRow
                $fix.Add_Click({
                        param($src, $e)
                        $src.Tag.Switch.IsChecked = $true
                        $src.IsEnabled = $false
                        Set-Status "Switched on '$($src.Tag.Tweak.Title)'. Click Apply to use it."
                    })
                [Windows.Controls.DockPanel]::SetDock($fix, 'Right')
                [void]$row.Children.Add($fix)
            }
            elseif ($f.Fix -like 'ms-settings:*') {
                $open = New-SmallButton $script:Window 'Open'
                $open.Padding = '10,3'
                $open.Margin = '10,0,0,0'
                $open.VerticalAlignment = 'Top'
                $open.Tag = $f.Fix
                $open.ToolTip = 'Opens the right page in Windows Settings'
                $open.Add_Click({
                        param($src, $e)
                        try { Start-Process $src.Tag } catch { Set-Status "Couldn't open Settings: $($_.Exception.Message)" }
                    })
                [Windows.Controls.DockPanel]::SetDock($open, 'Right')
                [void]$row.Children.Add($open)
            }
            $text = [Windows.Controls.TextBlock]::new()
            $text.Text = $f.Text
            $text.TextWrapping = 'Wrap'
            $text.FontSize = 12
            [void]$row.Children.Add($text)
            [void]$script:CheckupResults.Children.Add($row)
        }
        $script:CheckupText = Format-CheckupText $findings
        $script:CheckupCopy.Visibility = 'Visible'
        Set-Status 'Check-up done.'
    }
    catch { Set-Status "The check-up didn't finish: $($_.Exception.Message)" }
    finally { $script:Window.Cursor = $null }
}

function New-SessionCard {
    param($Window)
    $shell = New-CardShell 'Game session' 'Switch on the Max FPS options just while you play, then put them back the way they were. Add the shortcuts to start and stop it from the Start menu without opening Glow.'
    $buttons = [Windows.Controls.StackPanel]::new()
    $buttons.Orientation = 'Horizontal'
    $script:SessionButton = New-SmallButton $Window 'Start game session'
    $script:SessionButton.Add_Click({ Invoke-SessionToggle })
    $shortcuts = New-SmallButton $Window 'Add Start menu shortcuts'
    $shortcuts.Add_Click({ Invoke-SessionShortcuts })
    $key = New-SmallButton $Window 'Add the Ctrl+Alt+G key'
    $key.ToolTip = 'Press Ctrl+Alt+G anywhere to start or end a game session'
    $key.Add_Click({ Invoke-GamingKey })
    [void]$buttons.Children.Add($script:SessionButton)
    [void]$buttons.Children.Add($shortcuts)
    [void]$buttons.Children.Add($key)
    [void]$shell.Panel.Children.Add($buttons)
    $shell.Card
}

function New-KeepCard {
    param($Window)
    $shell = New-CardShell 'Keep my settings' "Big Windows updates sometimes put settings back to Windows' own. With this on, Glow checks each time you sign in and quietly puts back anything that changed."
    $script:KeepText = [Windows.Controls.TextBlock]::new()
    $script:KeepText.FontSize = 12
    $script:KeepText.TextWrapping = 'Wrap'
    $script:KeepText.Margin = '0,0,0,8'
    [void]$shell.Panel.Children.Add($script:KeepText)
    $script:KeepButton = New-SmallButton $Window 'Turn on'
    $script:KeepButton.HorizontalAlignment = 'Left'
    $script:KeepButton.Add_Click({ Invoke-KeepToggle })
    [void]$shell.Panel.Children.Add($script:KeepButton)
    $shell.Card
}
function Update-KeepCard {
    if (-not $script:KeepButton) { return }
    $on = Test-KeepSettings
    $script:KeepButton.Content = if ($on) { 'Turn off' } else { 'Turn on' }
    $script:KeepText.Text = if ($on) { 'On. Changes you apply in Glow are remembered too.' } else { 'Off.' }
    $script:KeepText.Foreground = ConvertTo-Brush $(if ($on) { '#5AC98A' } else { '#9A9AB0' })
}
function Invoke-KeepToggle {
    try {
        $on = -not (Test-KeepSettings)
        Set-KeepSettings $on
        Update-KeepCard
        Update-HistoryCard
        Set-Status $(if ($on) { 'Keep my settings is on. Glow will put your setup back each time you sign in.' } else { 'Keep my settings is off.' })
    }
    catch { Set-Status "Keep my settings: $($_.Exception.Message)" }
}
function Update-SessionCard {
    if (-not $script:SessionButton) { return }
    $script:SessionButton.Content = if (Test-GameSession) { 'End game session' } else { 'Start game session' }
}

function Invoke-SessionToggle {
    $script:Window.Cursor = 'Wait'
    try {
        $ending = Test-GameSession
        $result = if ($ending) { Stop-GameSession }
        else { Start-GameSession -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin }
        Update-Rows
        $msg = if ($ending) { "Game session ended: put back $($result.Changed) change(s)." }
        else { "Game session started: $($result.Changed) change(s). Click End game session when you're done." }
        if ($result.Skipped) { $msg += "`nSkipped: " + ($result.Skipped -join ', ') }
        if ($result.Errors) { $msg += "`n" + ($result.Errors -join "`n") }
        Set-Status $msg
    }
    catch { Set-Status "Game session: $($_.Exception.Message)" }
    finally { $script:Window.Cursor = $null }
}

function New-PlayCard {
    param($Window)
    $shell = New-CardShell 'Play with Max FPS' "Pick a game, and Glow adds 'Glow - Play' and the game's name to your Start menu. Start the game from there: the Max FPS options switch on, and go back the way they were when you close the game. Works with games that start through Steam or another launcher too."
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $find = New-SmallButton $Window 'Find my games'
    $find.Add_Click({ Invoke-FindGames })
    $pick = New-SmallButton $Window 'Pick a game...'
    $pick.Add_Click({ Invoke-AddPlayShortcut })
    [void]$row.Children.Add($find)
    [void]$row.Children.Add($pick)
    [void]$shell.Panel.Children.Add($row)
    $script:GamesPanel = [Windows.Controls.StackPanel]::new()
    $script:GamesPanel.Margin = '0,10,0,0'
    [void]$shell.Panel.Children.Add($script:GamesPanel)
    $shell.Card
}

# Lists the Steam and Epic games, each with a button for its Play shortcut.
function Invoke-FindGames {
    $script:GamesPanel.Children.Clear()
    try { $games = @(Get-InstalledGames) }
    catch { Set-Status "Couldn't look for games: $($_.Exception.Message)"; return }
    if (-not $games) {
        Set-Status 'No Steam or Epic games found. Use Pick a game... for other games.'
        return
    }
    foreach ($g in $games) {
        $line = [Windows.Controls.DockPanel]::new()
        $line.Margin = '0,0,0,6'
        $add = New-SmallButton $script:Window 'Add Play shortcut'
        $add.Tag = $g
        $add.Add_Click({
                param($src, $e)
                try {
                    $name = Add-GamePlayShortcut $src.Tag
                    $src.Content = 'Added'
                    $src.IsEnabled = $false
                    Set-Status "Added '$name' to your Start menu. Start the game from there for Max FPS."
                }
                catch { Set-Status "Couldn't add the shortcut: $($_.Exception.Message)" }
            })
        [Windows.Controls.DockPanel]::SetDock($add, 'Right')
        [void]$line.Children.Add($add)
        $label = [Windows.Controls.TextBlock]::new()
        $label.Text = "$($g.Name)   ($($g.Store))"
        $label.Foreground = ConvertTo-Brush '#E6E6F0'
        $label.VerticalAlignment = 'Center'
        $label.TextTrimming = 'CharacterEllipsis'
        [void]$line.Children.Add($label)
        [void]$script:GamesPanel.Children.Add($line)
    }
    Set-Status "Found $($games.Count) games. Add a Play shortcut for the ones you play."
}
function Invoke-AddPlayShortcut {
    $dlg = [Microsoft.Win32.OpenFileDialog]::new()
    $dlg.Filter = 'Games (*.exe)|*.exe'
    $dlg.Title = 'Pick the game'
    if (-not $dlg.ShowDialog($script:Window)) { return }
    try {
        $name = [IO.Path]::GetFileNameWithoutExtension($dlg.FileName)
        [void](New-GlowShortcut -Name "Glow - Play $name" -Arguments "-Play `"$($dlg.FileName)`"" -Description "Play $name with the Max FPS options on" -Icon $dlg.FileName)
        Set-Status "Added 'Glow - Play $name' to your Start menu. Start the game from there, or pin it."
    }
    catch { Set-Status "Couldn't add the shortcut: $($_.Exception.Message)" }
}

function New-GpuCard {
    param($Window)
    $shell = New-CardShell 'Graphics card for a game' "On PCs with two graphics cards, like most gaming laptops, Windows sometimes runs a game on the slower one to save power. Choose a game's .exe file to always run it on the fast one. Does nothing on PCs with one graphics card."
    $choose = New-SmallButton $Window 'Choose a game...'
    $choose.HorizontalAlignment = 'Left'
    $choose.Add_Click({ Invoke-ChooseGpuGame })
    [void]$shell.Panel.Children.Add($choose)
    $script:GpuList = [Windows.Controls.StackPanel]::new()
    $script:GpuList.Margin = '0,8,0,0'
    [void]$shell.Panel.Children.Add($script:GpuList)
    Update-GpuCard
    $shell.Card
}
function Update-GpuCard {
    if (-not $script:GpuList) { return }
    $script:GpuList.Children.Clear()
    foreach ($c in @(Get-GpuChoices)) {
        $row = [Windows.Controls.DockPanel]::new()
        $row.Margin = '0,0,0,4'
        $remove = New-SmallButton $script:Window 'Remove'
        $remove.Padding = '10,2'
        $remove.Tag = $c.Path
        $remove.Add_Click({
                param($src, $e)
                try {
                    Set-GpuChoice -Exe $src.Tag -Remove
                    Update-AfterGpuChange
                    Set-Status "Windows picks the graphics card for $([IO.Path]::GetFileNameWithoutExtension($src.Tag)) again."
                }
                catch { Set-Status "Couldn't change it: $($_.Exception.Message)" }
            })
        [Windows.Controls.DockPanel]::SetDock($remove, 'Right')
        [void]$row.Children.Add($remove)
        $label = [Windows.Controls.TextBlock]::new()
        $which = @{ 0 = 'Windows decides'; 1 = 'power saving card'; 2 = 'fast card' }[$c.Preference]
        if (-not $which) { $which = 'Windows decides' }
        $label.Text = "$([IO.Path]::GetFileName($c.Path)): $which"
        $label.ToolTip = $c.Path
        $label.FontSize = 12
        $label.VerticalAlignment = 'Center'
        $label.TextTrimming = 'CharacterEllipsis'
        [void]$row.Children.Add($label)
        [void]$script:GpuList.Children.Add($row)
    }
}
# Shows the new list and lets Undo all see the new backup, without
# touching switches you haven't applied yet.
function Update-AfterGpuChange {
    $script:HasBackup = Test-Backup
    Update-GpuCard
    Update-Buttons
}
function Invoke-ChooseGpuGame {
    $dlg = [Microsoft.Win32.OpenFileDialog]::new()
    $dlg.Title = "Choose the game's .exe file"
    $dlg.Filter = 'Games and apps (*.exe)|*.exe'
    if (-not $dlg.ShowDialog($script:Window)) { return }
    try {
        Set-GpuChoice -Exe $dlg.FileName
        Update-AfterGpuChange
        Set-Status "$([IO.Path]::GetFileNameWithoutExtension($dlg.FileName)) will use the fast graphics card the next time it starts."
    }
    catch { Set-Status "Couldn't set it: $($_.Exception.Message)" }
}

function New-UpdateCard {
    param($Window)
    $shell = New-CardShell 'Updates' "Glow updates itself: a few minutes after you sign in, once a day, and when you open it, even if you never open this page. There's nothing to download. The old version is kept next to it as Glow.ps1.bak."
    $script:UpdateText = [Windows.Controls.TextBlock]::new()
    $script:UpdateText.FontSize = 12
    $script:UpdateText.TextWrapping = 'Wrap'
    $script:UpdateText.Margin = '0,0,0,8'
    [void]$shell.Panel.Children.Add($script:UpdateText)
    $buttons = [Windows.Controls.StackPanel]::new()
    $buttons.Orientation = 'Horizontal'
    $check = New-SmallButton $Window 'Check now'
    $check.Add_Click({ Start-UpdateCheck -Force })
    $script:UpdateToggle = New-SmallButton $Window 'Turn off automatic updates'
    $script:UpdateToggle.Add_Click({
            Set-AutoUpdate (-not (Get-UpdatePrefs).auto)
            Update-UpdateCard
        })
    [void]$buttons.Children.Add($check)
    [void]$buttons.Children.Add($script:UpdateToggle)
    [void]$shell.Panel.Children.Add($buttons)
    $shell.Card
}
function Update-UpdateCard {
    if (-not $script:UpdateText) { return }
    $p = Get-UpdatePrefs
    $script:UpdateToggle.Content = if ($p.auto) { 'Turn off automatic updates' } else { 'Turn on automatic updates' }
    $line = if ($script:UpdateTask) { 'Checking for a new version...' }
    elseif ($script:UpdateReady) { 'A new version is installed. Restart Glow to use it.' }
    elseif ($p.result -eq 'current') { "Up to date (checked $($p.lastCheck))." }
    elseif ($p.result -eq 'updated') { "Updated $($p.lastCheck)." }
    elseif ($p.result -eq 'failed') { "Couldn't check $($p.lastCheck): $($p.message)" }
    else { 'Not checked yet.' }
    if (-not $p.auto) { $line = "Automatic updates are off. $line" }
    $script:UpdateText.Text = "You have Glow $script:GlowVersion. $line"
    $script:UpdateText.Foreground = ConvertTo-Brush $(if ($script:UpdateReady) { '#5AC98A' } elseif ($p.result -eq 'failed') { '#F2A65A' } else { '#9A9AB0' })
    if ($script:UpdateRestart) { $script:UpdateRestart.Visibility = if ($script:UpdateReady) { 'Visible' } else { 'Collapsed' } }
}

# Downloads in the background; a timer picks up the result, so the window
# never waits for the network.
function Start-UpdateCheck([switch]$Force) {
    if ($script:UpdateTask) { return }
    $p = Get-UpdatePrefs
    if (-not $Force) {
        if (-not $p.auto) { return }
        # Not more than once an hour.
        $last = [datetime]::MinValue
        if ($p.lastCheck -and [datetime]::TryParse($p.lastCheck, [ref]$last) -and ((Get-Date) - $last).TotalMinutes -lt 60 -and $p.result -ne 'failed') { return }
    }
    try { $script:UpdateTask = Start-RemoteGlowDownload }
    catch { Save-UpdateCheck 'failed' $_.Exception.Message; Update-UpdateCard; return }
    Update-UpdateCard
    $script:UpdateTimer = [Windows.Threading.DispatcherTimer]::new()
    $script:UpdateTimer.Interval = [TimeSpan]::FromMilliseconds(400)
    $script:UpdateTimer.Add_Tick({ Complete-UpdateCheck })
    $script:UpdateTimer.Start()
}
function Complete-UpdateCheck {
    $task = $script:UpdateTask
    if (-not $task -or -not $task.IsCompleted) { return }
    $script:UpdateTimer.Stop()
    $script:UpdateTask = $null
    try {
        if ($task.IsFaulted) { throw $task.Exception.GetBaseException() }
        $result = Install-GlowUpdate $task.Result
        Save-UpdateCheck $result
        if ($result -eq 'updated') {
            $script:UpdateReady = $true
            if ((Get-PendingCount) -eq 0) {
                # Nothing waiting to be applied: switch to the new version by itself.
                Set-Status 'Updating Glow to the newest version...'
                $script:UpdateRestartTimer = [Windows.Threading.DispatcherTimer]::new()
                $script:UpdateRestartTimer.Interval = [TimeSpan]::FromSeconds(2)
                $script:UpdateRestartTimer.Add_Tick({ $script:UpdateRestartTimer.Stop(); if ((Get-PendingCount) -eq 0) { Restart-Glow } })
                $script:UpdateRestartTimer.Start()
            }
            else { Set-Status 'A new version of Glow is installed. Apply or undo your changes, then click Restart to update in the sidebar.' }
        }
    }
    catch { Save-UpdateCheck 'failed' $_.Exception.Message }
    Update-UpdateCard
}
function Restart-Glow {
    try {
        Start-Glow
        $script:Window.Close()
    }
    catch { Set-Status "Couldn't restart Glow: $($_.Exception.Message)" }
}

function New-GlassCard {
    param($Window)
    $text = if ($script:IsWin11) {
        "How see-through your taskbar is. Windows 11's taskbar can't do this with a setting, so Glow uses TranslucentTB, a small free app from the Microsoft Store that keeps the taskbar see-through. It runs in the background and uses very little."
    } else {
        'How see-through the clear glass taskbar is. Picking one switches on the clear glass taskbar and transparency effects straight away (the taskbar restarts for a moment).'
    }
    $shell = New-CardShell 'See-through taskbar' $text
    if ($script:IsWin11) {
        $script:TtbStatus = [Windows.Controls.TextBlock]::new()
        $script:TtbStatus.FontSize = 12
        $script:TtbStatus.TextWrapping = 'Wrap'
        $script:TtbStatus.Margin = '0,0,0,8'
        [void]$shell.Panel.Children.Add($script:TtbStatus)
        $script:TtbInstall = New-SmallButton $Window 'Install TranslucentTB (free)'
        $script:TtbInstall.HorizontalAlignment = 'Left'
        $script:TtbInstall.Margin = '0,0,0,10'
        $script:TtbInstall.Add_Click({ Invoke-InstallTranslucentTB })
        [void]$shell.Panel.Children.Add($script:TtbInstall)
    }
    $row = [Windows.Controls.WrapPanel]::new()
    $script:GlassButtons = @{}
    foreach ($g in $script:GlassStrengths) {
        $b = New-SmallButton $Window $g.Name
        $b.Tag = $g.Id
        $b.Add_Click({ param($src, $e) Invoke-GlassStrength $src.Tag })
        $script:GlassButtons[$g.Id] = $b
        [void]$row.Children.Add($b)
    }
    [void]$shell.Panel.Children.Add($row)
    $own = [Windows.Controls.CheckBox]::new()
    $own.Content = "Make Glow's own window frosted glass too (Windows 11, when transparency is on)"
    $own.Foreground = ConvertTo-Brush '#C8C8DA'
    $own.Margin = '0,12,0,0'
    $own.IsChecked = -not (Test-Path -LiteralPath (Get-GlassWindowOffPath))
    $own.Add_Click({
            param($src, $e)
            try {
                Set-GlassWindow ([bool]$src.IsChecked)
                Set-Status $(if ($src.IsChecked) { "Glow's window will be glass the next time you open it." } else { "Glow's window will be solid the next time you open it." })
            }
            catch { Set-Status "Couldn't save that: $($_.Exception.Message)" }
        })
    $script:GlassWindowBox = $own
    [void]$shell.Panel.Children.Add($own)
    Update-GlassCard
    $shell.Card
}

# Buttons that open the Windows Settings pages people look for most.
$script:SettingsLinks = @(
    @('Display', 'ms-settings:display'), @('Colors', 'ms-settings:colors'), @('Taskbar', 'ms-settings:taskbar'),
    @('Sound', 'ms-settings:sound'), @('Startup apps', 'ms-settings:startupapps'), @('Graphics', 'ms-settings:display-advancedgraphics'),
    @('Game Mode', 'ms-settings:gaming-gamemode'), @('Storage', 'ms-settings:storagesense'), @('Windows Update', 'ms-settings:windowsupdate')
)
# --- Tidy up cards ----------------------------------------------------------
# --- Use less card: a memory meter and one button ----------------------------
function New-UseLessCard {
    param($Window)
    $shell = New-CardShell 'Use less memory and CPU' "One click switches off what Windows keeps running in the background: Edge preloading, Widgets, Copilot, the telemetry service, background apps and game recording. Undo all, or Put it back, switches them on again. Click Run as admin first to include Widgets and the telemetry service."
    $script:MemoryBar = [Windows.Controls.ProgressBar]::new()
    $script:MemoryBar.Height = 8
    $script:MemoryBar.Maximum = 100
    $script:MemoryBar.Margin = '0,0,0,6'
    $script:MemoryBar.Foreground = $Window.FindResource('AccentGlow')
    $script:MemoryBar.Background = ConvertTo-Brush '#262636'
    $script:MemoryBar.BorderThickness = 0
    [void]$shell.Panel.Children.Add($script:MemoryBar)
    $script:MemoryText = [Windows.Controls.TextBlock]::new()
    $script:MemoryText.Foreground = ConvertTo-Brush '#C8C8DA'
    $script:MemoryText.TextWrapping = 'Wrap'
    $script:MemoryText.Margin = '0,0,0,10'
    [void]$shell.Panel.Children.Add($script:MemoryText)
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $script:UseLessButton = New-SmallButton $Window 'Use less'
    $script:UseLessButton.Add_Click({ Invoke-UseLess })
    $script:UseLessBackButton = New-SmallButton $Window 'Put it back'
    $script:UseLessBackButton.Add_Click({ Invoke-UseLessOff })
    [void]$row.Children.Add($script:UseLessButton)
    [void]$row.Children.Add($script:UseLessBackButton)
    [void]$shell.Panel.Children.Add($row)
    Update-MemoryMeter
    # The meter follows along while Glow is open; reading it costs almost nothing.
    $script:MemoryTimer = [Windows.Threading.DispatcherTimer]::new()
    $script:MemoryTimer.Interval = [TimeSpan]::FromSeconds(3)
    $script:MemoryTimer.Add_Tick({ if ($script:Window.IsVisible -and $script:Window.WindowState -ne 'Minimized') { Update-MemoryMeter } })
    $script:MemoryTimer.Start()
    $shell.Card
}
function Update-MemoryMeter {
    $now = Get-MemoryUse
    $state = Get-UseLessState
    $script:MemoryText.Text = Format-MemoryText -Now $now -State $state
    if ($now -and $now.TotalBytes) { $script:MemoryBar.Value = $now.UsedBytes / $now.TotalBytes * 100 }
    $script:UseLessBackButton.Visibility = if ($state) { 'Visible' } else { 'Collapsed' }
    $script:UseLessButton.Content = if ($state) { 'Use even less' } else { 'Use less' }
}
function Invoke-UseLess {
    try {
        $r = Enable-UseLess -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin
        if ($r.Result.Changed -and $r.Result.NeedsRestart) { Restart-Explorer }
        foreach ($row in $script:Rows) { $row.Tweak = Get-Tweak $row.Tweak.Id }
        Update-RowsKeepingChoices
        Update-MemoryMeter
        $msg = if ($r.Changed) { "Use less switched off $(@($r.Changed).Count) things running in the background. The meter shows what it saves; some of it only after a restart." } else { 'Everything Use less does is already done.' }
        if ($r.Result.Skipped) { $msg += ' Not available: ' + ($r.Result.Skipped -join ', ') }
        Set-Status $msg
    }
    catch { Set-Status "Couldn't use less: $($_.Exception.Message)" }
}
function Invoke-UseLessOff {
    try {
        $r = Disable-UseLess -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin
        if ($r.Changed -and $r.NeedsRestart) { Restart-Explorer }
        foreach ($row in $script:Rows) { $row.Tweak = Get-Tweak $row.Tweak.Id }
        Update-RowsKeepingChoices
        Update-MemoryMeter
        Set-Status 'Put back everything Use less switched off.'
    }
    catch { Set-Status "Couldn't put it back: $($_.Exception.Message)" }
}

# --- Pause Windows Update card -----------------------------------------------------
function New-PauseUpdatesCard {
    param($Window)
    $shell = New-CardShell 'Pause Windows Update' "Stops Windows downloading and installing updates for a while, so a big update can't slow a game down or restart the PC in the middle of one. Windows allows up to 5 weeks; after that it updates before it can be paused again. Needs Run as admin."
    $script:PauseText = [Windows.Controls.TextBlock]::new()
    $script:PauseText.Foreground = ConvertTo-Brush '#C8C8DA'
    $script:PauseText.Margin = '0,0,0,8'
    [void]$shell.Panel.Children.Add($script:PauseText)
    $row = [Windows.Controls.WrapPanel]::new()
    foreach ($w in 1, 2, 5) {
        $b = New-SmallButton $Window $(if ($w -eq 1) { '1 week' } else { "$w weeks" })
        $b.Tag = $w
        $b.Margin = '0,0,8,6'
        $b.Add_Click({ param($src, $e) Invoke-PauseUpdates ([int]$src.Tag) })
        [void]$row.Children.Add($b)
    }
    $resume = New-SmallButton $Window 'Resume updates'
    $resume.Margin = '0,0,8,6'
    $resume.Add_Click({ Invoke-PauseUpdates 0 })
    [void]$row.Children.Add($resume)
    [void]$shell.Panel.Children.Add($row)
    $script:PauseText.Text = Format-UpdatePause
    $shell.Card
}
function Invoke-PauseUpdates([int]$Weeks) {
    try {
        [void](Set-WindowsUpdatePause -Weeks $Weeks -IsAdmin $script:IsAdmin)
        $script:PauseText.Text = Format-UpdatePause
        Set-Status $script:PauseText.Text
    }
    catch { Set-Status $_.Exception.Message }
}

# --- Fix transparency card ---------------------------------------------------------
function New-FixGlassCard {
    param($Window)
    $shell = New-CardShell 'Transparency not working?' "Glow checks everything that can stop transparency and the see-through taskbar from showing on this PC, fixes what it can, and tells you plainly what's left."
    $script:FixGlassText = [Windows.Controls.TextBlock]::new()
    $script:FixGlassText.Foreground = ConvertTo-Brush '#C8C8DA'
    $script:FixGlassText.TextWrapping = 'Wrap'
    $script:FixGlassText.Margin = '0,0,0,10'
    $script:FixGlassText.Visibility = 'Collapsed'
    [void]$shell.Panel.Children.Add($script:FixGlassText)
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $fix = New-SmallButton $Window 'Check and fix'
    $fix.Add_Click({ Invoke-FixGlass })
    $copy = New-SmallButton $Window 'Copy report'
    $copy.Add_Click({
            if (-not $script:GlassReport) { Invoke-FixGlass }
            try { [Windows.Clipboard]::SetText($script:GlassReport); Set-Status 'Copied the report. Paste it to whoever is helping you.' }
            catch { Set-Status "Couldn't copy: $($_.Exception.Message)" }
        })
    $script:GlassReport = ''
    [void]$row.Children.Add($fix)
    [void]$row.Children.Add($copy)
    [void]$shell.Panel.Children.Add($row)
    $shell.Card
}
function Invoke-FixGlass {
    try {
        $problems = @(Get-GlassProblems (Get-GlassFacts))
        $done = @()
        if ($problems | Where-Object { $_.Fix -eq 'ttb-install' }) {
            # Installs in the background like the See-through taskbar button; the style follows.
            Invoke-InstallTranslucentTB
            $done += 'Installing TranslucentTB: Glow sets the style when it finishes.'
            $problems = @($problems | Where-Object { $_.Fix -ne 'ttb-install' })
        }
        $done += @(Repair-Glass -Problems $problems -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin)
        foreach ($row in $script:Rows) { $row.Tweak = Get-Tweak $row.Tweak.Id }
        Update-RowsKeepingChoices
        if ($script:TtbStatus) { Update-GlassCard }
        $facts = Get-GlassFacts
        $after = @(Get-GlassProblems $facts)
        $script:GlassReport = Format-GlassReport $facts $after
        $text = @()
        if ($done) { $text += 'Fixed: ' + ($done -join ' ') }
        foreach ($p in $after) {
            $text += $(if ($p.Level -eq 'good') { $p.Text } elseif ($p.Level -eq 'you') { "Still to do: $($p.Text)" } else { "Not fixed yet: $($p.Text)" })
        }
        $script:FixGlassText.Text = $text -join "`n`n"
        $script:FixGlassText.Visibility = 'Visible'
        Set-Status $(if ($done) { 'Checked transparency and fixed what Glow can. See the card for anything left.' } else { 'Checked transparency. See the card.' })
    }
    catch { Set-Status "Couldn't check transparency: $($_.Exception.Message)" }
}

# Home widgets: each tile maker returns one or more tiles; each updater
# runs every few seconds while Home is showing.
$script:WidgetTileMakers = @('New-NetworkTiles', 'New-NowPlayingTile', 'New-SoundTiles', 'New-MicTile', 'New-StatusTiles', 'New-FocusTile',
    'New-CalendarTiles', 'New-QuickActionsTile', 'New-GlowMemoryTile', 'New-DockTile', 'New-DeskTile', 'New-QuickSearchTile', 'New-LauncherTile')
$script:WidgetUpdaters = @('Update-NetworkTiles', 'Update-NowPlayingTile', 'Update-SoundTiles', 'Update-MicTile', 'Update-StatusTiles', 'Update-FocusTile',
    'Update-CalendarTiles', 'Update-QuickActionsTile', 'Update-GlowMemoryTile', 'Update-DockTile', 'Update-DeskTile', 'Update-QuickSearchTile', 'Update-LauncherTile')
# Widgets' own cards for the sections (each returns @{ Card; Group; Keywords }),
# and hooks run once the whole window is built (each gets the window).
$script:WidgetWords = @('Network', 'QuickActions', 'Mic', 'Dock', 'Status', 'Focus', 'GlowMemory', 'Bubbles', 'QuickSearch', 'HomeLayout',
    'Sound', 'NowPlaying', 'Calendar', 'Launcher')
$script:WidgetCardMakers = @($script:WidgetWords | ForEach-Object { "New-$($_)Cards" })
$script:WidgetWindowHooks = @($script:WidgetWords | ForEach-Object { "Register-$($_)Window" })

# --- Home: big tiles for what you use most --------------------------------------------
function Get-TileBrush([bool]$Hover) {
    if ($script:GlassUi) { ConvertTo-Brush $(if ($Hover) { '#21FFFFFF' } else { '#14FFFFFF' }) }
    else { ConvertTo-Brush $(if ($Hover) { '#1C1C26' } else { '#17171F' }) }
}
function New-TileShell([int]$Span = 1) {
    $tile = [Windows.Controls.Border]::new()
    $tile.Width = 150 * $Span + 12 * ($Span - 1)
    $tile.Height = 132
    $tile.Margin = '0,0,12,12'
    $tile.CornerRadius = 22
    $tile.Padding = '16,14'
    $tile.Background = Get-TileBrush $false
    $tile.BorderBrush = ConvertTo-Brush $(if ($script:GlassUi) { '#33FFFFFF' } else { '#262633' })
    $tile.BorderThickness = 1
    $tile.Add_MouseEnter({ param($src, $e) $src.Background = Get-TileBrush $true })
    $tile.Add_MouseLeave({ param($src, $e) $src.Background = Get-TileBrush $false })
    $tile
}
# A tile with a round icon, a title and a line under it. Click runs $OnClick
# with the tile; switch tiles light their icon up while on.
function New-Tile {
    param([string]$Glyph, [string]$Title, [string]$Sub, [scriptblock]$OnClick, [int]$Span = 1)
    $tile = New-TileShell $Span
    $tile.Cursor = 'Hand'
    $panel = [Windows.Controls.StackPanel]::new()
    $icon = [Windows.Controls.Border]::new()
    $icon.Width = 38
    $icon.Height = 38
    $icon.CornerRadius = 19
    $icon.HorizontalAlignment = 'Left'
    $icon.Background = ConvertTo-Brush '#26FFFFFF'
    $glyphText = [Windows.Controls.TextBlock]::new()
    $glyphText.Text = $Glyph
    $glyphText.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $glyphText.FontSize = 16
    $glyphText.Foreground = ConvertTo-Brush '#FFFFFF'
    $glyphText.HorizontalAlignment = 'Center'
    $glyphText.VerticalAlignment = 'Center'
    $icon.Child = $glyphText
    [void]$panel.Children.Add($icon)
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Title
    $t.FontSize = 14
    $t.FontWeight = 'SemiBold'
    $t.Margin = '0,14,0,2'
    $t.TextTrimming = 'CharacterEllipsis'
    [void]$panel.Children.Add($t)
    $subText = [Windows.Controls.TextBlock]::new()
    $subText.Text = $Sub
    $subText.FontSize = 12
    $subText.Foreground = ConvertTo-Brush '#9A9AB0'
    $subText.TextTrimming = 'CharacterEllipsis'
    [void]$panel.Children.Add($subText)
    $tile.Child = $panel
    $tile.Tag = [pscustomobject]@{ Icon = $icon; Title = $t; Sub = $subText; Click = $OnClick }
    $tile.Add_MouseLeftButtonUp({
            param($src, $e)
            try { & $src.Tag.Click $src } catch { Set-Status $_.Exception.Message }
        })
    $tile
}
function Set-TileOn($Tile, [bool]$On, [string]$Sub) {
    $Tile.Tag.Icon.Background = if ($On) { $script:Window.FindResource('AccentGlow') } else { ConvertTo-Brush '#26FFFFFF' }
    if ($Sub) { $Tile.Tag.Sub.Text = $Sub }
}
# Goes to a section and shows a card there.
function Show-Card([string]$Group, $Card) {
    if ($script:DesktopWidgetsMode) { try { Start-Glow } catch { }; return }
    $script:NavButtons[$Group].IsChecked = $true
    if ($Card) { Wait-Render; $Card.BringIntoView() }
}
function Wait-Render { try { $script:Window.Dispatcher.Invoke([action] { }, [Windows.Threading.DispatcherPriority]::Background) } catch { } }

# A switch tile for one option, applied straight away.
function New-OptionTile([string]$Id, [string]$Glyph, [string]$Title) {
    $tile = New-Tile $Glyph $Title '' {
        param($tile)
        $id = $tile.Tag.Id
        $want = -not (Get-TweakState (Get-Tweak $id))
        $r = Invoke-Changes -Desired @{ $id = $want } -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin -Source 'Home'
        if ($r.Skipped) { Set-Status "Not available: $($r.Skipped -join ', ')"; return }
        if ($r.Errors) { Set-Status ($r.Errors -join "`n"); return }
        if ($r.Changed) { Update-KeepFile }
        if ($r.NeedsRestart) { Restart-Explorer } elseif ($r.Changed) { Send-ColorChange }
        foreach ($row in $script:Rows) { $row.Tweak = Get-Tweak $row.Tweak.Id }
        Update-RowsKeepingChoices $id
        Update-HomeTiles
        Set-Status "$($tile.Tag.Title.Text) $(if ($want) { 'on' } else { 'off' })."
    }
    $tile.Tag | Add-Member -NotePropertyName Id -NotePropertyValue $Id
    $tile
}
function New-ClockTile {
    $tile = New-TileShell 2
    $panel = [Windows.Controls.StackPanel]::new()
    $panel.VerticalAlignment = 'Center'
    $script:ClockTime = [Windows.Controls.TextBlock]::new()
    $script:ClockTime.FontSize = 46
    $script:ClockTime.FontWeight = 'Light'
    $script:ClockTime.FontFamily = 'Segoe UI Variable Display, Segoe UI'
    $script:ClockDate = [Windows.Controls.TextBlock]::new()
    $script:ClockDate.FontSize = 13
    $script:ClockDate.Foreground = ConvertTo-Brush '#C8C8DA'
    [void]$panel.Children.Add($script:ClockTime)
    [void]$panel.Children.Add($script:ClockDate)
    $tile.Child = $panel
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $script:ClockTime; Sub = $script:ClockDate; Click = {} }
    $tile
}
function New-MemoryTile {
    $tile = New-Tile ([string][char]0xE950) 'Memory' '' { Show-Card 'Gaming' $script:UseLessCard } 2
    $track = [Windows.Controls.Border]::new()
    $track.Height = 14
    $track.CornerRadius = 7
    $track.Margin = '0,10,0,0'
    $track.Background = ConvertTo-Brush '#26FFFFFF'
    $script:MemoryTileFill = [Windows.Controls.Border]::new()
    $script:MemoryTileFill.CornerRadius = 7
    $script:MemoryTileFill.HorizontalAlignment = 'Left'
    $script:MemoryTileFill.Width = 0
    $script:MemoryTileFill.Background = ConvertTo-Brush '#F0F0F7'
    $track.Child = $script:MemoryTileFill
    [void]$tile.Child.Children.Add($track)
    $tile.Tag.Title.Margin = '0,8,0,2'
    $script:MemoryTile = $tile
    $tile
}
function Update-HomeTiles {
    if (-not $script:HomeTiles) { return }
    $now = Get-Date
    $script:ClockTime.Text = $now.ToString('t')
    $script:ClockDate.Text = $now.ToString('dddd d MMMM')
    foreach ($t in $script:HomeTiles) {
        if ($t -isnot [Windows.FrameworkElement] -or $null -eq $t.Tag -or -not $t.Tag.PSObject.Properties['Id']) { continue }
        $tw = Get-Tweak $t.Tag.Id
        if (-not $tw) { continue }
        $on = Get-TweakState $tw
        $why = Get-Availability $tw $script:IsWin11 $script:IsAdmin
        Set-TileOn $t $on $(if ($why) { $why } elseif ($on) { 'On' } else { 'Off' })
    }
    foreach ($updater in $script:WidgetUpdaters) {
        if (Get-Command $updater -ErrorAction SilentlyContinue) { try { & $updater } catch { Write-Verbose "$updater failed: $($_.Exception.Message)" } }
    }
    $useLess = [bool](Get-UseLessState)
    Set-TileOn $script:UseLessTile $useLess $(if ($useLess) { 'On: using less' } else { 'Off' })
    $m = Get-MemoryUse
    if ($m -and $m.TotalBytes) {
        $f = $m.UsedBytes / $m.TotalBytes
        $script:MemoryTile.Tag.Sub.Text = '{0} of {1} in use, {2} programs' -f (Format-Size $m.UsedBytes), (Format-Size $m.TotalBytes), $m.Processes
        $script:MemoryTileFill.Width = [Math]::Max(14, [Math]::Round(($script:MemoryTile.Width - 34) * $f))
    }
}
function New-HomeCard {
    $wrap = [Windows.Controls.WrapPanel]::new()
    $wrap.Margin = '0,0,0,4'
    $tiles = @(
        (New-ClockTile)
        (New-MemoryTile)
        (New-OptionTile 'dark-mode' ([string][char]0xE708) 'Dark mode')
        (New-OptionTile 'transparency' ([string][char]0xE727) 'Transparency')
    )
    $script:UseLessTile = New-Tile ([string][char]0xE945) 'Use less' '' {
        if (Get-UseLessState) { Invoke-UseLessOff } else { Invoke-UseLess }
        Update-HomeTiles
    }
    $tiles += $script:UseLessTile
    $tiles += New-OptionTile 'taskbar-autohide' ([string][char]0xE8A9) 'Hide taskbar'
    # Widgets add their tiles here (each is a function a widget section defines).
    foreach ($maker in $script:WidgetTileMakers) {
        if (Get-Command $maker -ErrorAction SilentlyContinue) {
            try { $tiles += @(& $maker) } catch { Write-Verbose "$maker failed: $($_.Exception.Message)" }
        }
    }
    $tiles += New-Tile ([string][char]0xE74D) 'Clean up' 'Find junk files' { Show-Card 'Handy' $script:CleanCard; Invoke-FindJunk }
    $tiles += New-Tile ([string][char]0xE895) 'Update apps' 'Newer versions' { Show-Card 'Handy' $script:AppUpdatesCard; Invoke-FindAppUpdates }
    $tiles += New-Tile ([string][char]0xE9D9) "What's busy" 'Memory and CPU' { Show-Card 'Gaming' $script:HogsCard; Invoke-ShowHogs }
    $tiles += New-Tile ([string][char]0xE9F5) 'FPS check-up' 'What slows games' { Show-Card 'Gaming' $script:CheckupCard; Invoke-Checkup }
    $tiles += New-Tile ([string][char]0xE72C) 'Restart taskbar' 'Fixes a stuck taskbar' {
        if (-not (Confirm-Glow 'Restart the taskbar now? Open File Explorer windows will close.' 'Restart the taskbar')) { return }
        Restart-Explorer
        Set-Status 'The taskbar restarted.'
    }
    $tiles += New-Tile ([string][char]0xE790) 'Looks' 'Sunset glass and more' { Show-Card 'Looks' $null }
    # Every tile gets a Tag with Icon, Title, Sub and Click, so code that looks tiles up by title works on all of them.
    $tiles = @($tiles | Where-Object { $_ -is [Windows.UIElement] })
    foreach ($t in $tiles) {
        if ($null -eq $t.Tag) { $t.Tag = [pscustomobject]@{ Icon = $null; Title = [Windows.Controls.TextBlock]::new(); Sub = [Windows.Controls.TextBlock]::new(); Click = {} } }
        elseif ($t.Tag -is [pscustomobject]) {
            foreach ($name in 'Icon', 'Title', 'Sub', 'Click') {
                if (-not $t.Tag.PSObject.Properties[$name]) { $t.Tag | Add-Member -NotePropertyName $name -NotePropertyValue $null }
            }
            # A tile without its own title or sub line gets a blank one that is not shown.
            foreach ($name in 'Title', 'Sub') { if ($null -eq $t.Tag.$name) { $t.Tag.$name = [Windows.Controls.TextBlock]::new() } }
        }
        [void]$wrap.Children.Add($t)
    }
    $script:HomeTiles = $tiles
    $timer = [Windows.Threading.DispatcherTimer]::new()
    $timer.Interval = [TimeSpan]::FromSeconds(5)
    $timer.Add_Tick({ if ($script:CurrentGroup -eq 'Home' -and $script:Window.IsVisible) { Update-HomeTiles } })
    $timer.Start()
    $script:HomeTimer = $timer
    Update-HomeTiles
    $wrap
}

# === Widget: volume and brightness (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# Volume and brightness: two tall slider tiles on Home, and -Volume / -Brightness
# on the command line. Volume talks to Windows' Core Audio, brightness to the
# laptop panel (WMI) or an outside monitor (DDC/CI). The native calls sit in
# Get-/Set-Sound* so tests can stand in for them.

$script:SoundSource = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
namespace GlowSound
{
    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
    public class MMDeviceEnumeratorCom { }

    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IMMDeviceEnumerator
    {
        int EnumAudioEndpoints(int dataFlow, int stateMask, out IntPtr devices);
        int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice device);
    }

    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IMMDevice
    {
        int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
    }

    [ComImport, Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IAudioEndpointVolume
    {
        int RegisterControlChangeNotify(IntPtr notify);
        int UnregisterControlChangeNotify(IntPtr notify);
        int GetChannelCount(out uint count);
        int SetMasterVolumeLevel(float level, ref Guid context);
        int SetMasterVolumeLevelScalar(float level, ref Guid context);
        int GetMasterVolumeLevel(out float level);
        int GetMasterVolumeLevelScalar(out float level);
        int SetChannelVolumeLevel(uint channel, float level, ref Guid context);
        int SetChannelVolumeLevelScalar(uint channel, float level, ref Guid context);
        int GetChannelVolumeLevel(uint channel, out float level);
        int GetChannelVolumeLevelScalar(uint channel, out float level);
        int SetMute([MarshalAs(UnmanagedType.Bool)] bool mute, ref Guid context);
        int GetMute([MarshalAs(UnmanagedType.Bool)] out bool mute);
    }

    public static class Volume
    {
        static IAudioEndpointVolume Open()
        {
            IMMDeviceEnumerator en = (IMMDeviceEnumerator)(new MMDeviceEnumeratorCom());
            IMMDevice dev;
            if (en.GetDefaultAudioEndpoint(0, 1, out dev) != 0 || dev == null) return null;
            Guid iid = typeof(IAudioEndpointVolume).GUID;
            object o;
            if (dev.Activate(ref iid, 23, IntPtr.Zero, out o) != 0) return null;
            return (IAudioEndpointVolume)o;
        }
        // Returns false when there is no sound device.
        public static bool Get(out float level, out bool muted)
        {
            level = 0; muted = false;
            try
            {
                IAudioEndpointVolume v = Open();
                if (v == null) return false;
                v.GetMasterVolumeLevelScalar(out level);
                v.GetMute(out muted);
                return true;
            }
            catch (Exception) { return false; }
        }
        public static bool SetLevel(float level)
        {
            try
            {
                IAudioEndpointVolume v = Open();
                if (v == null) return false;
                Guid ctx = Guid.Empty;
                return v.SetMasterVolumeLevelScalar(level, ref ctx) == 0;
            }
            catch (Exception) { return false; }
        }
        public static bool SetMute(bool mute)
        {
            try
            {
                IAudioEndpointVolume v = Open();
                if (v == null) return false;
                Guid ctx = Guid.Empty;
                return v.SetMute(mute, ref ctx) == 0;
            }
            catch (Exception) { return false; }
        }
    }

    // Outside monitors: brightness over the monitor cable (DDC/CI).
    public static class Ddc
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct PHYSICAL_MONITOR
        {
            public IntPtr hPhysicalMonitor;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)]
            public string szPhysicalMonitorDescription;
        }
        delegate bool MonitorEnumProc(IntPtr hMonitor, IntPtr hdc, IntPtr rect, IntPtr data);
        [DllImport("user32.dll")]
        static extern bool EnumDisplayMonitors(IntPtr hdc, IntPtr clip, MonitorEnumProc proc, IntPtr data);
        [DllImport("dxva2.dll")]
        static extern bool GetNumberOfPhysicalMonitorsFromHMONITOR(IntPtr h, out uint count);
        [DllImport("dxva2.dll")]
        static extern bool GetPhysicalMonitorsFromHMONITOR(IntPtr h, uint count, [Out] PHYSICAL_MONITOR[] monitors);
        [DllImport("dxva2.dll")]
        static extern bool GetMonitorBrightness(IntPtr h, out uint min, out uint cur, out uint max);
        [DllImport("dxva2.dll")]
        static extern bool SetMonitorBrightness(IntPtr h, uint value);
        [DllImport("dxva2.dll")]
        static extern bool DestroyPhysicalMonitors(uint count, PHYSICAL_MONITOR[] monitors);

        // Calls the action on every physical monitor handle.
        static void Each(Func<IntPtr, bool> act)
        {
            MonitorEnumProc proc = delegate(IntPtr h, IntPtr hdc, IntPtr rect, IntPtr data)
            {
                uint n;
                if (!GetNumberOfPhysicalMonitorsFromHMONITOR(h, out n) || n == 0) return true;
                PHYSICAL_MONITOR[] mons = new PHYSICAL_MONITOR[n];
                if (GetPhysicalMonitorsFromHMONITOR(h, n, mons))
                {
                    foreach (PHYSICAL_MONITOR m in mons) { act(m.hPhysicalMonitor); }
                    DestroyPhysicalMonitors(n, mons);
                }
                return true;
            };
            EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, proc, IntPtr.Zero);
            GC.KeepAlive(proc);
        }
        // Percent of the first monitor that answers, or -1.
        public static int Get()
        {
            int found = -1;
            try
            {
                Each(delegate(IntPtr h)
                {
                    if (found >= 0) return true;
                    uint min, cur, max;
                    if (GetMonitorBrightness(h, out min, out cur, out max) && max > min)
                        found = (int)Math.Round(100.0 * (cur - min) / (max - min));
                    return true;
                });
            }
            catch (Exception) { }
            return found;
        }
        public static bool Set(int percent)
        {
            bool any = false;
            try
            {
                Each(delegate(IntPtr h)
                {
                    uint min, cur, max;
                    if (GetMonitorBrightness(h, out min, out cur, out max) && max > min)
                    {
                        uint v = (uint)Math.Round(min + (max - min) * percent / 100.0);
                        if (SetMonitorBrightness(h, v)) any = true;
                    }
                    return true;
                });
            }
            catch (Exception) { }
            return any;
        }
    }
}
'@

# Compiles the sound code once and keeps the DLL, like Initialize-Native.
function Initialize-SoundNative {
    if ('GlowSound.Volume' -as [type]) { return $true }
    if ($PSVersionTable.PSVersion.Major -ge 6 -and -not $IsWindows) { return $false }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:SoundSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowSound-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:SoundSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowSound.Volume' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:SoundSource; return $true } catch { return $false }
    }
}

# --- Pure helpers (tested) ---------------------------------------------------------
# Where you pressed on a vertical slider (0 = top) to a level 0..100.
function Get-SoundLevelFromY([double]$Y, [double]$Height) {
    if ($Height -le 0) { return 0 }
    $v = [int][Math]::Round((1 - $Y / $Height) * 100)
    [Math]::Max(0, [Math]::Min(100, $v))
}
# A monitor's own scale (min..max) to 0..100 and back.
function ConvertFrom-SoundDdc([double]$Raw, [double]$Min, [double]$Max) {
    if ($Max -le $Min) { return 0 }
    [Math]::Max(0, [Math]::Min(100, [int][Math]::Round(100 * ($Raw - $Min) / ($Max - $Min))))
}
function ConvertTo-SoundDdc([int]$Percent, [double]$Min, [double]$Max) {
    [int][Math]::Round($Min + ($Max - $Min) * [Math]::Max(0, [Math]::Min(100, $Percent)) / 100)
}
# Reads what was typed after -Volume: a level, mute, unmute or status.
function ConvertFrom-SoundVolumeArg([string]$Text) {
    $t = "$Text".Trim().ToLowerInvariant().TrimEnd('%').Trim()
    if ($t -in @('mute', 'unmute', 'status')) { return @{ Kind = $t } }
    $n = 0
    if ([int]::TryParse($t, [ref]$n) -and $n -ge 0 -and $n -le 100) { return @{ Kind = 'set'; Level = $n } }
    $null
}
function ConvertFrom-SoundBrightnessArg([string]$Text) {
    $t = "$Text".Trim().ToLowerInvariant().TrimEnd('%').Trim()
    if ($t -eq 'status') { return @{ Kind = 'status' } }
    $n = 0
    if ([int]::TryParse($t, [ref]$n) -and $n -ge 0 -and $n -le 100) { return @{ Kind = 'set'; Level = $n } }
    $null
}
function Format-SoundVolume($State) {
    if ($State.Muted) { "Volume: muted ($($State.Level)%)" } else { "Volume: $($State.Level)%" }
}

# --- Native (stubbable) ------------------------------------------------------------
# Volume: @{ Level = 0..100; Muted = bool }, or $null without a sound device.
function Get-SoundVolume {
    if (-not (Initialize-SoundNative)) { return $null }
    $level = [single]0
    $muted = $false
    if (-not [GlowSound.Volume]::Get([ref]$level, [ref]$muted)) { return $null }
    @{ Level = [int][Math]::Round($level * 100); Muted = [bool]$muted }
}
function Set-SoundVolume([int]$Level) {
    if (-not (Initialize-SoundNative)) { return $false }
    [GlowSound.Volume]::SetLevel([single]([Math]::Max(0, [Math]::Min(100, $Level)) / 100))
}
function Set-SoundMute([bool]$Muted) {
    if (-not (Initialize-SoundNative)) { return $false }
    [GlowSound.Volume]::SetMute($Muted)
}
# Brightness: @{ Level = 0..100; Source = 'wmi'|'ddc' } or $null when the screen can't be changed.
function Get-SoundBrightness {
    try {
        $w = @(Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightness -ErrorAction Stop | Where-Object { $_.Active })
        if ($w.Count -gt 0) { return @{ Level = [int]$w[0].CurrentBrightness; Source = 'wmi' } }
    }
    catch { Write-Verbose "No panel brightness: $($_.Exception.Message)" }
    try {
        if (Initialize-SoundNative) {
            $d = [GlowSound.Ddc]::Get()
            if ($d -ge 0) { return @{ Level = [int]$d; Source = 'ddc' } }
        }
    }
    catch { Write-Verbose "No monitor brightness: $($_.Exception.Message)" }
    $null
}
function Set-SoundBrightness([int]$Level, [string]$Source = 'wmi') {
    $Level = [Math]::Max(0, [Math]::Min(100, $Level))
    if ($Source -eq 'wmi') {
        try {
            $m = Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightnessMethods -ErrorAction Stop | Select-Object -First 1
            if ($m) { [void](Invoke-CimMethod -InputObject $m -MethodName WmiSetBrightness -Arguments @{ Timeout = [uint32]1; Brightness = [byte]$Level } -ErrorAction Stop); return $true }
        }
        catch { Write-Verbose "WMI brightness failed: $($_.Exception.Message)" }
        return $false
    }
    try { if (Initialize-SoundNative) { return [bool][GlowSound.Ddc]::Set($Level) } } catch { }
    $false
}

# --- Command line ---------------------------------------------------------------------
function Invoke-SoundCommand {
    param([string]$Volume, [string]$Brightness)
    $failed = $false
    if ($Volume) {
        $p = ConvertFrom-SoundVolumeArg $Volume
        if (-not $p) { Write-Warning 'Use -Volume 0 to 100, mute, unmute or status.'; $failed = $true }
        else {
            $now = Get-SoundVolume
            if (-not $now) { Write-Host "No sound device found, so there's no volume to change."; $failed = $true }
            else {
                $ok = $true
                if ($p.Kind -eq 'set') {
                    $ok = [bool](Set-SoundVolume $p.Level)
                    if ($ok -and $now.Muted -and $p.Level -gt 0) { [void](Set-SoundMute $false) }
                }
                elseif ($p.Kind -eq 'mute') { $ok = [bool](Set-SoundMute $true) }
                elseif ($p.Kind -eq 'unmute') { $ok = [bool](Set-SoundMute $false) }
                if (-not $ok) { Write-Warning "Windows wouldn't change the volume."; $failed = $true }
                else {
                    $after = Get-SoundVolume
                    if ($after) { Write-Host (Format-SoundVolume $after) }
                }
            }
        }
    }
    if ($Brightness) {
        $p = ConvertFrom-SoundBrightnessArg $Brightness
        if (-not $p) { Write-Warning 'Use -Brightness 0 to 100 or status.'; $failed = $true }
        else {
            $now = Get-SoundBrightness
            if (-not $now) { Write-Host "Your screen doesn't let Windows change its brightness."; $failed = $true }
            else {
                $ok = $true
                if ($p.Kind -eq 'set') { $ok = [bool](Set-SoundBrightness $p.Level $now.Source) }
                if (-not $ok) { Write-Warning "Windows wouldn't change the brightness."; $failed = $true }
                else {
                    $after = Get-SoundBrightness
                    if (-not $after) { $after = $now }
                    Write-Host "Brightness: $($after.Level)%"
                }
            }
        }
    }
    if ($failed) { return 1 }
    0
}

# --- The tiles --------------------------------------------------------------------------
$script:SoundSliders = @{}
$script:SoundTrackHeight = 156

function New-SoundSlider([string]$Key, [string]$Title) {
    $tile = New-TileShell 1
    $tile.Height = 276
    $tile.Cursor = 'Hand'
    $panel = [Windows.Controls.StackPanel]::new()
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Title
    $t.FontSize = 14
    $t.FontWeight = 'SemiBold'
    [void]$panel.Children.Add($t)
    $pct = [Windows.Controls.TextBlock]::new()
    $pct.Text = '--'
    $pct.FontSize = 22
    $pct.FontWeight = 'Light'
    $pct.Margin = '0,0,0,10'
    [void]$panel.Children.Add($pct)
    $track = [Windows.Controls.Border]::new()
    $track.Height = $script:SoundTrackHeight
    $track.CornerRadius = 18
    $track.Background = ConvertTo-Brush '#26FFFFFF'
    $track.Tag = $Key
    $grid = [Windows.Controls.Grid]::new()
    $fill = [Windows.Controls.Border]::new()
    $fill.CornerRadius = 18
    $fill.VerticalAlignment = 'Bottom'
    $fill.Height = 0
    $fill.IsHitTestVisible = $false
    $fill.Background = ConvertTo-Brush '#F0F0F7'
    [void]$grid.Children.Add($fill)
    $note = [Windows.Controls.TextBlock]::new()
    $note.Text = "Your screen doesn't let Windows change this"
    $note.FontSize = 11
    $note.TextWrapping = 'Wrap'
    $note.TextAlignment = 'Center'
    $note.Margin = '8,0'
    $note.VerticalAlignment = 'Center'
    $note.Foreground = ConvertTo-Brush '#9A9AB0'
    $note.Visibility = 'Collapsed'
    $note.IsHitTestVisible = $false
    [void]$grid.Children.Add($note)
    $icon = [Windows.Controls.TextBlock]::new()
    $icon.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $icon.FontSize = 20
    $icon.Foreground = ConvertTo-Brush '#7C6CF2'
    $icon.HorizontalAlignment = 'Center'
    $icon.VerticalAlignment = 'Bottom'
    $icon.Margin = '0,0,0,12'
    $icon.Text = if ($Key -eq 'volume') { [string][char]0xE767 } else { [string][char]0xE706 }
    [void]$grid.Children.Add($icon)
    $track.Child = $grid
    [void]$panel.Children.Add($track)
    $tile.Child = $panel
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $t; Sub = $pct; Click = {} }
    $script:SoundSliders[$Key] = @{
        Key = $Key; Tile = $tile; Track = $track; Fill = $fill; Pct = $pct; Icon = $icon; Note = $note
        Level = 0; Muted = $false; Available = $true; Source = 'wmi'; Dragging = $false
        Last = [Diagnostics.Stopwatch]::StartNew(); Pending = $false
    }
    $track.Add_MouseLeftButtonDown({
            param($src, $e)
            try {
                $s = $script:SoundSliders[$src.Tag]
                if (-not $s.Available) { return }
                $s.Dragging = $true
                [void]$src.CaptureMouse()
                Set-SoundSliderLevel $s (Get-SoundLevelFromY $e.GetPosition($src).Y $src.Height) $false
            }
            catch { Set-Status $_.Exception.Message }
        })
    $track.Add_MouseMove({
            param($src, $e)
            try {
                $s = $script:SoundSliders[$src.Tag]
                if (-not $s.Dragging) { return }
                Set-SoundSliderLevel $s (Get-SoundLevelFromY $e.GetPosition($src).Y $src.Height) $false
            }
            catch { }
        })
    $track.Add_MouseLeftButtonUp({
            param($src, $e)
            try {
                $s = $script:SoundSliders[$src.Tag]
                if (-not $s.Dragging) { return }
                $s.Dragging = $false
                $src.ReleaseMouseCapture()
                Set-SoundSliderLevel $s (Get-SoundLevelFromY $e.GetPosition($src).Y $src.Height) $true
            }
            catch { Set-Status $_.Exception.Message }
        })
    $tile.Add_MouseWheel({
            param($src, $e)
            try {
                $s = $script:SoundSliders[$src.Child.Children[2].Tag]
                if (-not $s.Available) { return }
                $step = 5 * [Math]::Sign($e.Delta)
                Set-SoundSliderLevel $s ([Math]::Max(0, [Math]::Min(100, $s.Level + $step))) $true
                $e.Handled = $true
            }
            catch { Set-Status $_.Exception.Message }
        })
    if ($Key -eq 'volume') {
        # The speaker toggles mute; it must not start a drag.
        $icon.Cursor = 'Hand'
        $icon.Tag = 'volume'
        $icon.Add_MouseLeftButtonDown({
                param($src, $e)
                $e.Handled = $true
                try {
                    $s = $script:SoundSliders['volume']
                    if (-not $s.Available) { return }
                    $want = -not $s.Muted
                    if (-not (Set-SoundMute $want)) { Set-Status "Windows wouldn't change the volume."; return }
                    $s.Muted = $want
                    Show-SoundSlider $s
                }
                catch { Set-Status $_.Exception.Message }
            })
        $icon.Add_MouseLeftButtonUp({ param($src, $e) $e.Handled = $true })
    }
    $tile
}

# Redraws a slider from its level.
function Show-SoundSlider($S) {
    $S.Fill.Height = [Math]::Round($script:SoundTrackHeight * $S.Level / 100)
    $S.Pct.Text = if ($S.Available) { "$($S.Level)%" } else { '--' }
    if ($S.Key -eq 'volume') {
        $S.Icon.Text = if ($S.Muted -or $S.Level -eq 0) { [string][char]0xE74F } else { [string][char]0xE767 }
        if ($S.Muted -and $S.Available) { $S.Fill.Opacity = 0.45 } else { $S.Fill.Opacity = 1 }
    }
    $S.Note.Visibility = if ($S.Available) { 'Collapsed' } else { 'Visible' }
    $S.Fill.Visibility = if ($S.Available) { 'Visible' } else { 'Collapsed' }
    $S.Tile.Opacity = if ($S.Available) { 1 } else { 0.55 }
    $S.Tile.Cursor = if ($S.Available) { 'Hand' } else { 'Arrow' }
}

# Moves a slider and, if it isn't too soon after the last time, tells Windows.
function Set-SoundSliderLevel($S, [int]$Level, [bool]$Final) {
    $S.Level = $Level
    if ($S.Key -eq 'volume' -and $Level -gt 0) { $S.Muted = $false }
    Show-SoundSlider $S
    $gap = if ($S.Key -eq 'volume') { 60 } else { 250 }
    if (-not $Final -and $S.Last.ElapsedMilliseconds -lt $gap) { $S.Pending = $true; return }
    $S.Last.Restart()
    $S.Pending = $false
    if ($S.Key -eq 'volume') {
        $wasMuted = $false
        if (-not (Set-SoundVolume $Level)) { Set-Status "Windows wouldn't change the volume."; return }
        if ($Level -gt 0) { [void](Set-SoundMute $false) }
    }
    else {
        if (-not (Set-SoundBrightness $Level $S.Source)) { Set-Status "Windows wouldn't change the brightness." }
    }
}

function New-SoundTiles {
    @((New-SoundSlider 'volume' 'Volume'), (New-SoundSlider 'brightness' 'Brightness'))
}

# Reads both levels again (every few seconds), unless one is being dragged.
function Update-SoundTiles {
    if (-not $script:SoundSliders.ContainsKey('volume')) { return }
    $v = $script:SoundSliders['volume']
    if (-not $v.Dragging) {
        $now = Get-SoundVolume
        if ($now) { $v.Available = $true; $v.Level = [int]$now.Level; $v.Muted = [bool]$now.Muted } else { $v.Available = $false; $v.Level = 0 }
        Show-SoundSlider $v
        if (-not $now) { $v.Note.Text = 'No sound device found' }
    }
    $b = $script:SoundSliders['brightness']
    if (-not $b.Dragging) {
        $now = Get-SoundBrightness
        if ($now) { $b.Available = $true; $b.Level = [int]$now.Level; $b.Source = [string]$now.Source } else { $b.Available = $false; $b.Level = 0 }
        Show-SoundSlider $b
    }
}

# === End widget: volume and brightness =============================================
#
#
#
# === Widget: now playing (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# Media keys as a fallback when Windows won't tell us about the player.
$script:NowPlayingSource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowNowPlaying {
    public static class Keys {
        [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
        public static void Press(byte vk) {
            keybd_event(vk, 0, 0, UIntPtr.Zero);
            keybd_event(vk, 0, 2, UIntPtr.Zero);
        }
    }
}
'@
function Initialize-NowPlayingNative {
    if ('GlowNowPlaying.Keys' -as [type]) { return $true }
    if ($env:OS -ne 'Windows_NT') { return $false }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:NowPlayingSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowNowPlaying-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:NowPlayingSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowNowPlaying.Keys' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:NowPlayingSource; return $true } catch { return $false }
    }
}

# "Spotify.exe", "SpotifyAB.SpotifyMusic_zpdnekdrzrea0!Spotify" -> "Spotify".
function Get-NowPlayingAppName([string]$AppId) {
    if (-not $AppId) { return '' }
    $known = @(
        @('spotify', 'Spotify'), @('msedge', 'Edge'), @('chrome', 'Chrome'), @('firefox', 'Firefox'), @('brave', 'Brave'),
        @('opera', 'Opera'), @('vivaldi', 'Vivaldi'), @('zunemusic', 'Media Player'), @('media.player', 'Media Player'),
        @('zunevideo', 'Movies & TV'), @('itunes', 'iTunes'), @('vlc', 'VLC'), @('foobar', 'foobar2000'),
        @('musicbee', 'MusicBee'), @('tidal', 'TIDAL'), @('deezer', 'Deezer'), @('amazonmusic', 'Amazon Music'),
        @('applemusic', 'Apple Music'), @('groove', 'Groove Music'), @('youtube', 'YouTube'))
    $low = $AppId.ToLowerInvariant()
    foreach ($k in $known) { if ($low.Contains($k[0])) { return $k[1] } }
    $name = $AppId
    if ($name.Contains('!')) { $name = $name.Substring($name.LastIndexOf('!') + 1) }
    $name = $name -replace '\.exe$', ''
    if ($name.Contains('.')) { $name = $name.Substring($name.LastIndexOf('.') + 1) }
    if (-not $name) { return '' }
    $name.Substring(0, 1).ToUpperInvariant() + $name.Substring(1)
}
function Format-NowPlayingTime([double]$Seconds) {
    if ($Seconds -lt 0 -or [double]::IsNaN($Seconds) -or [double]::IsInfinity($Seconds)) { $Seconds = 0 }
    $s = [int][Math]::Floor($Seconds)
    if ($s -ge 3600) { return '{0}:{1:00}:{2:00}' -f [Math]::Floor($s / 3600), [Math]::Floor(($s % 3600) / 60), ($s % 60) }
    '{0}:{1:00}' -f [Math]::Floor($s / 60), ($s % 60)
}
function Get-NowPlayingProgress([double]$Position, [double]$Length) {
    if ($Length -le 0) { return 0.0 }
    [Math]::Max(0.0, [Math]::Min(1.0, $Position / $Length))
}
# What the status command says.
function Get-NowPlayingSummary($Now) {
    if (-not $Now -or -not $Now.Title) { return 'Nothing is playing.' }
    $text = $Now.Title
    if ($Now.Artist) { $text += " - $($Now.Artist)" }
    if ($Now.App) { $text += " ($($Now.App))" }
    $word = if ($Now.Status -eq 'Playing') { 'Playing' } else { 'Paused' }
    "${word}: $text"
}
# Turns a typed action into one we know, or $null.
function ConvertTo-NowPlayingAction([string]$Action) {
    $a = ([string]$Action).Trim().ToLowerInvariant() -replace '[\s_-]', ''
    switch ($a) {
        { $_ -in 'playpause', 'toggle' } { return 'playpause' }
        { $_ -in 'play', 'pause', 'next', 'previous', 'status' } { return $a }
        { $_ -in 'prev', 'back' } { return 'previous' }
        { $_ -in 'skip', 'forward' } { return 'next' }
    }
    $null
}

# Waits for a Windows async call (works from Windows PowerShell 5.1).
function Wait-NowPlayingAsync($Operation, [Type]$ResultType) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $method = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
    $task = $method.MakeGenericMethod($ResultType).Invoke($null, @($Operation))
    if (-not $task.Wait(1500)) { throw 'Windows took too long to answer.' }
    $task.Result
}
function Get-NowPlayingSession {
    $mgrType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
    $mgr = Wait-NowPlayingAsync ($mgrType::RequestAsync()) $mgrType
    if ($mgr) { $mgr.GetCurrentSession() }
}
function Get-NowPlayingArt($Props) {
    if (-not $Props.Thumbnail) { return $null }
    $key = "$($Props.Title)|$($Props.Artist)"
    if ($script:NowPlayingArtKey -eq $key) { return $script:NowPlayingArtImage }
    $script:NowPlayingArtKey = $key
    $script:NowPlayingArtImage = $null
    try {
        $rasType = [Windows.Storage.Streams.IRandomAccessStreamWithContentType, Windows.Storage.Streams, ContentType = WindowsRuntime]
        $ras = Wait-NowPlayingAsync ($Props.Thumbnail.OpenReadAsync()) $rasType
        $stream = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($ras)
        $mem = [IO.MemoryStream]::new()
        $stream.CopyTo($mem)
        $mem.Position = 0
        if ($mem.Length -gt 0) {
            $img = [Windows.Media.Imaging.BitmapImage]::new()
            $img.BeginInit()
            $img.CacheOption = 'OnLoad'
            $img.StreamSource = $mem
            $img.EndInit()
            $img.Freeze()
            $script:NowPlayingArtImage = $img
        }
    }
    catch { Write-Verbose "No cover art: $($_.Exception.Message)" }
    $script:NowPlayingArtImage
}
# What is playing now: @{Title;Artist;App;Status;PositionSeconds;LengthSeconds;Art}, or $null.
function Get-NowPlaying {
    if ($env:OS -ne 'Windows_NT') { return $null }
    try {
        $session = Get-NowPlayingSession
        if (-not $session) { return $null }
        $propType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties, Windows.Media.Control, ContentType = WindowsRuntime]
        $props = Wait-NowPlayingAsync ($session.TryGetMediaPropertiesAsync()) $propType
        $status = [string]$session.GetPlaybackInfo().PlaybackStatus
        $pos = 0.0
        $len = 0.0
        try {
            $tl = $session.GetTimelineProperties()
            $pos = $tl.Position.TotalSeconds
            $len = $tl.EndTime.TotalSeconds - $tl.StartTime.TotalSeconds
            if ($status -eq 'Playing') {
                $pos += [Math]::Max(0, ([DateTimeOffset]::Now - $tl.LastUpdatedTime).TotalSeconds)
            }
        }
        catch { }
        if ($len -gt 0 -and $pos -gt $len) { $pos = $len }
        @{
            Title = [string]$props.Title; Artist = [string]$props.Artist
            App = Get-NowPlayingAppName ([string]$session.SourceAppUserModelId)
            Status = $status; PositionSeconds = $pos; LengthSeconds = $len; Art = (Get-NowPlayingArt $props)
        }
    }
    catch { Write-Verbose "Now playing: $($_.Exception.Message)"; $null }
}
# Sends playpause/play/pause/next/previous to the player. Returns $true if sent.
function Send-NowPlayingAction([string]$Action) {
    if ($env:OS -ne 'Windows_NT') { return $false }
    try {
        $session = Get-NowPlayingSession
        if ($session) {
            $op = switch ($Action) {
                'playpause' { $session.TryTogglePlayPauseAsync() }
                'play' { $session.TryPlayAsync() }
                'pause' { $session.TryPauseAsync() }
                'next' { $session.TrySkipNextAsync() }
                'previous' { $session.TrySkipPreviousAsync() }
            }
            if ($op) { [void](Wait-NowPlayingAsync $op ([bool])); return $true }
        }
    }
    catch { Write-Verbose "Media session failed: $($_.Exception.Message)" }
    # No player Windows can talk to: press the keyboard media keys instead.
    try {
        if (-not (Initialize-NowPlayingNative)) { return $false }
        $vk = switch ($Action) { 'next' { 0xB0 } 'previous' { 0xB1 } default { 0xB3 } }
        [GlowNowPlaying.Keys]::Press([byte]$vk)
        return $true
    }
    catch { return $false }
}
function Invoke-MediaCommand([string]$Action) {
    $act = ConvertTo-NowPlayingAction $Action
    if (-not $act) {
        Write-Warning "Unknown media action '$Action'. Use playpause, play, pause, next, previous or status."
        return 1
    }
    if ($act -eq 'status') {
        Write-Host (Get-NowPlayingSummary (Get-NowPlaying))
        return 0
    }
    if (-not (Send-NowPlayingAction $act)) {
        Write-Warning "Couldn't send '$act' to the media player."
        return 1
    }
    Write-Host "Sent: $act."
    return 0
}

# --- The tile ---
function New-NowPlayingText([double]$Size, [string]$Color, [string]$Weight) {
    $t = [Windows.Controls.TextBlock]::new()
    $t.FontSize = $Size
    $t.TextTrimming = 'CharacterEllipsis'
    if ($Color) { $t.Foreground = ConvertTo-Brush $Color }
    if ($Weight) { $t.FontWeight = $Weight }
    $t
}
function New-NowPlayingButton([string]$Glyph, [double]$Size, [bool]$Solid, [string]$Action) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = $Size
    $b.Height = $Size
    $b.CornerRadius = $Size / 2
    $b.Margin = '8,0'
    $b.Cursor = 'Hand'
    $b.Background = if ($Solid) { ConvertTo-Brush '#F0F0F7' } else { ConvertTo-Brush '#00FFFFFF' }
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = $(if ($Solid) { 22 } else { 18 })
    $g.Foreground = if ($Solid) { ConvertTo-Brush '#1B1B26' } else { ConvertTo-Brush '#FFFFFF' }
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $b.Child = $g
    $b.Tag = $Action
    $b.Add_MouseLeftButtonUp({
            param($src, $e)
            $e.Handled = $true
            Invoke-NowPlayingButton ([string]$src.Tag)
        })
    $b
}
function Invoke-NowPlayingButton([string]$Action) {
    try {
        if (-not (Send-NowPlayingAction $Action)) { Set-Status "Couldn't reach the media player."; return }
        $ui = $script:NowPlayingUi
        # Show the change at once; the next check confirms it.
        if ($Action -eq 'playpause' -and $ui.State) {
            $ui.State.Status = $(if ($ui.State.Status -eq 'Playing') { 'Paused' } else { 'Playing' })
            Set-NowPlayingView $ui.State
        }
        $timer = [Windows.Threading.DispatcherTimer]::new()
        $timer.Interval = [TimeSpan]::FromMilliseconds(700)
        $timer.Add_Tick({ param($src, $e) $src.Stop(); try { Update-NowPlayingTile } catch { } })
        $timer.Start()
    }
    catch { Set-Status $_.Exception.Message }
}
function New-NowPlayingTile {
    $tile = New-TileShell 2
    $tile.Height = 276
    $ui = @{ State = $null; Fetched = [DateTime]::Now }
    $root = [Windows.Controls.StackPanel]::new()

    $top = [Windows.Controls.Grid]::new()
    $c1 = [Windows.Controls.ColumnDefinition]::new()
    $c1.Width = 110
    $c2 = [Windows.Controls.ColumnDefinition]::new()
    $c2.Width = '*'
    [void]$top.ColumnDefinitions.Add($c1)
    [void]$top.ColumnDefinitions.Add($c2)
    $artBox = [Windows.Controls.Border]::new()
    $artBox.Width = 110
    $artBox.Height = 110
    $artBox.CornerRadius = 14
    $artBox.Background = ConvertTo-Brush '#26FFFFFF'
    $artBox.ClipToBounds = $true
    $ui.ArtGlyph = [Windows.Controls.TextBlock]::new()
    $ui.ArtGlyph.Text = [string][char]0xE8D6
    $ui.ArtGlyph.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $ui.ArtGlyph.FontSize = 40
    $ui.ArtGlyph.Foreground = ConvertTo-Brush '#9A9AB0'
    $ui.ArtGlyph.HorizontalAlignment = 'Center'
    $ui.ArtGlyph.VerticalAlignment = 'Center'
    $ui.ArtImage = [Windows.Controls.Image]::new()
    $ui.ArtImage.Stretch = 'UniformToFill'
    $ui.ArtImage.Visibility = 'Collapsed'
    $artGrid = [Windows.Controls.Grid]::new()
    [void]$artGrid.Children.Add($ui.ArtGlyph)
    [void]$artGrid.Children.Add($ui.ArtImage)
    $artBox.Child = $artGrid
    [Windows.Controls.Grid]::SetColumn($artBox, 0)
    [void]$top.Children.Add($artBox)
    $texts = [Windows.Controls.StackPanel]::new()
    $texts.Margin = '12,2,0,0'
    $ui.Title = New-NowPlayingText 15 '' 'Bold'
    $ui.Title.TextWrapping = 'Wrap'
    $ui.Title.TextTrimming = 'None'
    $ui.Title.MaxHeight = 40
    $ui.Artist = New-NowPlayingText 13 '#9A9AB0' ''
    $ui.Artist.Margin = '0,2,0,0'
    $ui.App = New-NowPlayingText 11 '#7E7E96' ''
    $ui.App.Margin = '0,6,0,0'
    foreach ($x in @($ui.Title, $ui.Artist, $ui.App)) { [void]$texts.Children.Add($x) }
    [Windows.Controls.Grid]::SetColumn($texts, 1)
    [void]$top.Children.Add($texts)
    [void]$root.Children.Add($top)

    $ui.TrackWidth = $tile.Width - 34
    $track = [Windows.Controls.Border]::new()
    $track.Height = 6
    $track.CornerRadius = 3
    $track.Margin = '0,18,0,0'
    $track.Background = ConvertTo-Brush '#26FFFFFF'
    $ui.Fill = [Windows.Controls.Border]::new()
    $ui.Fill.CornerRadius = 3
    $ui.Fill.HorizontalAlignment = 'Left'
    $ui.Fill.Width = 0
    $ui.Fill.Background = ConvertTo-Brush '#F0F0F7'
    $track.Child = $ui.Fill
    [void]$root.Children.Add($track)

    $times = [Windows.Controls.Grid]::new()
    $times.Margin = '0,4,0,0'
    $ui.Elapsed = New-NowPlayingText 11 '#7E7E96' ''
    $ui.Total = New-NowPlayingText 11 '#7E7E96' ''
    $ui.Total.HorizontalAlignment = 'Right'
    [void]$times.Children.Add($ui.Elapsed)
    [void]$times.Children.Add($ui.Total)
    [void]$root.Children.Add($times)

    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $row.HorizontalAlignment = 'Center'
    $row.Margin = '0,8,0,0'
    [void]$row.Children.Add((New-NowPlayingButton ([string][char]0xE892) 40 $false 'previous'))
    $ui.PlayButton = New-NowPlayingButton ([string][char]0xE768) 54 $true 'playpause'
    [void]$row.Children.Add($ui.PlayButton)
    [void]$row.Children.Add((New-NowPlayingButton ([string][char]0xE893) 40 $false 'next'))
    [void]$root.Children.Add($row)

    $tile.Child = $root
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $ui.Title; Sub = $ui.Artist; Click = {} }
    $script:NowPlayingUi = $ui
    $script:NowPlayingTile = $tile
    Set-NowPlayingView $null
    # Moves the bar once a second without asking Windows anything.
    $timer = [Windows.Threading.DispatcherTimer]::new()
    $timer.Interval = [TimeSpan]::FromSeconds(1)
    $timer.Add_Tick({
            if ($script:CurrentGroup -eq 'Home' -and $script:Window.IsVisible) { try { Update-NowPlayingProgress } catch { } }
        })
    $timer.Start()
    $script:NowPlayingTimer = $timer
    $tile
}
# Shows what Get-NowPlaying returned (or $null for nothing).
function Set-NowPlayingView($Now) {
    $ui = $script:NowPlayingUi
    if (-not $ui) { return }
    $ui.State = $Now
    $ui.Fetched = [DateTime]::Now
    $has = [bool]($Now -and $Now.Title)
    if ($has) {
        $ui.Title.Text = $Now.Title
        $ui.Artist.Text = $Now.Artist
        $ui.App.Text = $Now.App
        $ui.PlayButton.Child.Text = $(if ($Now.Status -eq 'Playing') { [string][char]0xE769 } else { [string][char]0xE768 })
        if ($Now.Art) {
            $ui.ArtImage.Source = $Now.Art
            $ui.ArtImage.Visibility = 'Visible'
            $ui.ArtGlyph.Visibility = 'Collapsed'
        }
        else {
            $ui.ArtImage.Visibility = 'Collapsed'
            $ui.ArtGlyph.Visibility = 'Visible'
        }
    }
    else {
        $ui.Title.Text = 'Nothing playing'
        $ui.Artist.Text = 'Play something in Spotify, YouTube or any music app'
        $ui.Artist.TextWrapping = 'Wrap'
        $ui.Artist.TextTrimming = 'None'
        $ui.App.Text = ''
        $ui.PlayButton.Child.Text = [string][char]0xE768
        $ui.ArtImage.Visibility = 'Collapsed'
        $ui.ArtGlyph.Visibility = 'Visible'
    }
    if ($has) { $ui.Artist.TextWrapping = 'NoWrap'; $ui.Artist.TextTrimming = 'CharacterEllipsis' }
    Update-NowPlayingProgress
}
function Update-NowPlayingProgress {
    $ui = $script:NowPlayingUi
    if (-not $ui) { return }
    $n = $ui.State
    if (-not $n -or -not $n.Title) {
        $ui.Fill.Width = 0
        $ui.Elapsed.Text = ''
        $ui.Total.Text = ''
        return
    }
    $pos = [double]$n.PositionSeconds
    if ($n.Status -eq 'Playing') { $pos += ([DateTime]::Now - $ui.Fetched).TotalSeconds }
    $len = [double]$n.LengthSeconds
    if ($len -gt 0 -and $pos -gt $len) { $pos = $len }
    $ui.Fill.Width = [Math]::Round($ui.TrackWidth * (Get-NowPlayingProgress $pos $len))
    $ui.Elapsed.Text = Format-NowPlayingTime $pos
    $ui.Total.Text = $(if ($len -gt 0) { Format-NowPlayingTime $len } else { '' })
}
function Update-NowPlayingTile {
    if (-not $script:NowPlayingUi) { return }
    Set-NowPlayingView (Get-NowPlaying)
}
# === End widget: now playing =============================================
#
#
#
# === Widget: calendar and timer (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Two tiles for Home: a month calendar and a timer. The date and timer maths
# is plain PowerShell (testable anywhere); only the alarm touches Windows.
$script:CalendarMonth = $null      # first day of the month on show
$script:CalendarToday = $null      # the date "today" was last drawn for
$script:CalendarCells = @()
$script:CalendarAlarmTimer = $null
$script:CalendarNativeSource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowCalendar {
    [StructLayout(LayoutKind.Sequential)]
    public struct FLASHWINFO {
        public uint cbSize; public IntPtr hwnd; public uint dwFlags; public uint uCount; public uint dwTimeout;
    }
    public static class Win32 {
        [DllImport("user32.dll")] static extern bool FlashWindowEx(ref FLASHWINFO pwfi);
        // Flashes the taskbar button until the window is used (or 5 times).
        public static void Flash(IntPtr hwnd) {
            FLASHWINFO f = new FLASHWINFO();
            f.cbSize = (uint)Marshal.SizeOf(typeof(FLASHWINFO));
            f.hwnd = hwnd; f.dwFlags = 3 | 12; f.uCount = 5; f.dwTimeout = 0;
            FlashWindowEx(ref f);
        }
    }
}
'@

# --- Pure logic -------------------------------------------------------------------
# 42 days (6 weeks) for the month holding $Month, starting on weekday $FirstDay
# (0 = Sunday ... 6 = Saturday).
function Get-CalendarMonthGrid([datetime]$Month, [int]$FirstDay, [datetime]$Today) {
    $first = [datetime]::new($Month.Year, $Month.Month, 1)
    $back = ([int]$first.DayOfWeek - $FirstDay + 7) % 7
    $start = $first.AddDays(-$back)
    for ($i = 0; $i -lt 42; $i++) {
        $d = $start.AddDays($i)
        [pscustomobject]@{ Date = $d; InMonth = ($d.Month -eq $first.Month -and $d.Year -eq $first.Year); IsToday = ($d.Date -eq $Today.Date) }
    }
}
function Step-CalendarMonth([datetime]$Month, [int]$Months) {
    ([datetime]::new($Month.Year, $Month.Month, 1)).AddMonths($Months)
}
# The seven weekday numbers in column order.
function Get-CalendarWeekdayOrder([int]$FirstDay) {
    0..6 | ForEach-Object { ($FirstDay + $_) % 7 }
}
function Format-CalendarTime([double]$Seconds) {
    $s = [int][Math]::Ceiling([Math]::Max(0.0, $Seconds))
    if ($s -ge 3600) { '{0}:{1:00}:{2:00}' -f [int][Math]::Floor($s / 3600), [int][Math]::Floor(($s % 3600) / 60), ($s % 60) }
    else { '{0:00}:{1:00}' -f [int][Math]::Floor($s / 60), ($s % 60) }
}
# Timer state: Idle, Running, Paused or Done. End is when it rings.
function New-CalendarTimerState { @{ State = 'Idle'; Total = 0.0; End = $null; Left = 0.0 } }
function Start-CalendarTimerState($Timer, [double]$Minutes, [datetime]$Now) {
    $Timer.Total = $Minutes * 60
    $Timer.Left = $Timer.Total
    $Timer.End = $Now.AddSeconds($Timer.Total)
    $Timer.State = 'Running'
}
function Suspend-CalendarTimerState($Timer, [datetime]$Now) {
    if ($Timer.State -ne 'Running') { return }
    $Timer.Left = [Math]::Max(0.0, ($Timer.End - $Now).TotalSeconds)
    $Timer.State = 'Paused'
}
function Resume-CalendarTimerState($Timer, [datetime]$Now) {
    if ($Timer.State -ne 'Paused') { return }
    $Timer.End = $Now.AddSeconds($Timer.Left)
    $Timer.State = 'Running'
}
function Stop-CalendarTimerState($Timer) {
    $Timer.State = 'Idle'
    $Timer.Total = 0.0
    $Timer.Left = 0.0
    $Timer.End = $null
}
# Moves a running timer to Done when its time is up. Returns $true that one time.
function Step-CalendarTimerState($Timer, [datetime]$Now) {
    if ($Timer.State -eq 'Running' -and $Now -ge $Timer.End) {
        $Timer.State = 'Done'
        $Timer.Left = 0.0
        return $true
    }
    $false
}
function Get-CalendarTimerLeft($Timer, [datetime]$Now) {
    switch ($Timer.State) {
        'Running' { [Math]::Max(0.0, ($Timer.End - $Now).TotalSeconds) }
        'Paused' { [double]$Timer.Left }
        default { 0.0 }
    }
}
# How much of the timer has gone, 0 to 1.
function Get-CalendarTimerProgress($Timer, [datetime]$Now) {
    if ($Timer.State -eq 'Done') { return 1.0 }
    if ($Timer.State -eq 'Idle' -or $Timer.Total -le 0) { return 0.0 }
    [Math]::Min(1.0, [Math]::Max(0.0, 1.0 - (Get-CalendarTimerLeft $Timer $Now) / $Timer.Total))
}
function Get-CalendarDoneText($Timer) {
    $m = [Math]::Round($Timer.Total / 60, 1)
    "Your $m minute timer is done."
}

# --- Alarm (the only part that needs Windows) -------------------------------------
function Initialize-CalendarNative {
    if ('GlowCalendar.Win32' -as [type]) { return $true }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:CalendarNativeSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowCalendar-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:CalendarNativeSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowCalendar.Win32' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:CalendarNativeSource; return $true } catch { return $false }
    }
}
function Invoke-CalendarSoundOnce {
    $wav = Join-Path $env:SystemRoot 'Media\Alarm01.wav'
    if ($env:SystemRoot -and (Test-Path -LiteralPath $wav)) { ([Media.SoundPlayer]::new($wav)).Play() }
    else { [Media.SystemSounds]::Exclamation.Play() }
}
# Sound a few times and flash the taskbar button. Never throws.
function Invoke-CalendarAlarm([int]$Times = 3) {
    try { Invoke-CalendarSoundOnce } catch { }
    try {
        if ($script:Window -and (Initialize-CalendarNative)) {
            [GlowCalendar.Win32]::Flash([Windows.Interop.WindowInteropHelper]::new($script:Window).Handle)
        }
    }
    catch { }
    if ($Times -gt 1) {
        if ($script:CalendarAlarmTimer) { $script:CalendarAlarmTimer.Stop() }
        $t = [Windows.Threading.DispatcherTimer]::new()
        $t.Interval = [TimeSpan]::FromSeconds(3)
        $t.Tag = $Times - 1
        $t.Add_Tick({
                param($src, $e)
                try { Invoke-CalendarSoundOnce } catch { }
                $src.Tag = $src.Tag - 1
                if ($src.Tag -le 0) { $src.Stop() }
            })
        $t.Start()
        $script:CalendarAlarmTimer = $t
    }
}

# --- Tiles ------------------------------------------------------------------------
function New-CalendarRoundButton([string]$Glyph, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = 26
    $b.Height = 26
    $b.CornerRadius = 13
    $b.Margin = '4,0,0,0'
    $b.Cursor = 'Hand'
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 11
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $b.Child = $g
    $b.Tag = $OnClick
    $b.Add_MouseLeftButtonUp({ param($src, $e) try { & $src.Tag } catch { Set-Status $_.Exception.Message }; $e.Handled = $true })
    $b
}
function Update-CalendarMonthView {
    $fmt = [Globalization.CultureInfo]::CurrentCulture.DateTimeFormat
    $today = Get-Date
    $script:CalendarToday = $today.Date
    $script:CalendarHeader.Text = $script:CalendarMonth.ToString('MMMM yyyy', [Globalization.CultureInfo]::CurrentCulture)
    $grid = @(Get-CalendarMonthGrid $script:CalendarMonth ([int]$fmt.FirstDayOfWeek) $today)
    for ($i = 0; $i -lt 42; $i++) {
        $cell = $script:CalendarCells[$i]
        $g = $grid[$i]
        $cell.Text.Text = [string]$g.Date.Day
        if ($g.IsToday) {
            $cell.Border.Background = ConvertTo-Brush '#F0F0F7'
            $cell.Text.Foreground = ConvertTo-Brush '#14141C'
            $cell.Text.FontWeight = 'SemiBold'
        }
        else {
            $cell.Border.Background = [Windows.Media.Brushes]::Transparent
            $cell.Text.Foreground = if ($g.InMonth) { ConvertTo-Brush '#FFFFFF' } else { ConvertTo-Brush '#7E7E96' }
            $cell.Text.FontWeight = 'Normal'
        }
        $cell.Border.Tag = $g.Date
    }
}
function New-CalendarMonthTile {
    $tile = New-TileShell 2
    $tile.Height = 276
    $tile.Padding = '14,12'
    $fmt = [Globalization.CultureInfo]::CurrentCulture.DateTimeFormat
    $root = [Windows.Controls.StackPanel]::new()
    $head = [Windows.Controls.DockPanel]::new()
    $head.LastChildFill = $false
    $head.Margin = '2,0,0,6'
    $next = New-CalendarRoundButton ([string][char]0xE76C) { $script:CalendarMonth = Step-CalendarMonth $script:CalendarMonth 1; Update-CalendarMonthView }
    $prev = New-CalendarRoundButton ([string][char]0xE76B) { $script:CalendarMonth = Step-CalendarMonth $script:CalendarMonth -1; Update-CalendarMonthView }
    [Windows.Controls.DockPanel]::SetDock($next, 'Right')
    [Windows.Controls.DockPanel]::SetDock($prev, 'Right')
    [void]$head.Children.Add($next)
    [void]$head.Children.Add($prev)
    $script:CalendarHeader = [Windows.Controls.TextBlock]::new()
    $script:CalendarHeader.FontSize = 15
    $script:CalendarHeader.FontWeight = 'Bold'
    $script:CalendarHeader.VerticalAlignment = 'Center'
    $script:CalendarHeader.Cursor = 'Hand'
    $script:CalendarHeader.Add_MouseLeftButtonUp({ $script:CalendarMonth = [datetime]::new((Get-Date).Year, (Get-Date).Month, 1); Update-CalendarMonthView })
    [void]$head.Children.Add($script:CalendarHeader)
    [void]$root.Children.Add($head)
    $days = [Windows.Controls.Primitives.UniformGrid]::new()
    $days.Columns = 7
    $days.Rows = 1
    $days.Height = 16
    foreach ($dow in (Get-CalendarWeekdayOrder ([int]$fmt.FirstDayOfWeek))) {
        $d = [Windows.Controls.TextBlock]::new()
        $d.Text = $fmt.GetAbbreviatedDayName([DayOfWeek]$dow).Substring(0, 1).ToUpper()
        $d.FontSize = 11
        $d.HorizontalAlignment = 'Center'
        $d.Foreground = ConvertTo-Brush '#7E7E96'
        [void]$days.Children.Add($d)
    }
    [void]$root.Children.Add($days)
    $grid = [Windows.Controls.Primitives.UniformGrid]::new()
    $grid.Columns = 7
    $grid.Rows = 6
    $grid.Height = 186
    $grid.Margin = '0,4,0,0'
    $script:CalendarCells = @()
    for ($i = 0; $i -lt 42; $i++) {
        $b = [Windows.Controls.Border]::new()
        $b.Width = 28
        $b.Height = 28
        $b.CornerRadius = 14
        $t = [Windows.Controls.TextBlock]::new()
        $t.FontSize = 12
        $t.HorizontalAlignment = 'Center'
        $t.VerticalAlignment = 'Center'
        $b.Child = $t
        [void]$grid.Children.Add($b)
        $script:CalendarCells += [pscustomobject]@{ Border = $b; Text = $t }
    }
    [void]$root.Children.Add($grid)
    $tile.Child = $root
    $script:CalendarMonth = [datetime]::new((Get-Date).Year, (Get-Date).Month, 1)
    Update-CalendarMonthView
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $script:CalendarHeader; Sub = $null; Click = {} }
    $tile
}
function New-CalendarPill([string]$Text, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.CornerRadius = 14
    $b.Padding = '0,5'
    $b.Margin = '0,0,5,0'
    $b.Cursor = 'Hand'
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Text
    $t.FontSize = 12
    $t.HorizontalAlignment = 'Center'
    $b.Child = $t
    $b.Tag = $OnClick
    $b.Add_MouseLeftButtonUp({ param($src, $e) try { & $src.Tag } catch { Set-Status $_.Exception.Message }; $e.Handled = $true })
    $b
}
# Draws the timer from its state.
function Update-CalendarTimerView {
    $now = Get-Date
    $st = $script:CalendarTimer
    switch ($st.State) {
        'Idle' { $script:CalendarTimerText.Text = 'Pick a time'; $script:CalendarTimerText.FontSize = 26 }
        'Done' { $script:CalendarTimerText.Text = 'Done!'; $script:CalendarTimerText.FontSize = 40 }
        default { $script:CalendarTimerText.Text = Format-CalendarTime (Get-CalendarTimerLeft $st $now); $script:CalendarTimerText.FontSize = 40 }
    }
    $track = $script:CalendarTimerTrack.ActualWidth
    if ($track -le 0) { $track = 250 }
    $script:CalendarTimerFill.Width = [Math]::Round($track * (Get-CalendarTimerProgress $st $now))
    $busy = $st.State -in 'Running', 'Paused'
    $script:CalendarPauseButton.Visibility = if ($busy) { 'Visible' } else { 'Collapsed' }
    $script:CalendarPauseButton.Child.Text = if ($st.State -eq 'Paused') { 'Resume' } else { 'Pause' }
    $script:CalendarCancelButton.Visibility = if ($busy -or $st.State -eq 'Done') { 'Visible' } else { 'Collapsed' }
    $script:CalendarCancelButton.Child.Text = if ($st.State -eq 'Done') { 'Close' } else { 'Cancel' }
}
function Start-CalendarTimer([double]$Minutes) {
    if ($script:CalendarAlarmTimer) { $script:CalendarAlarmTimer.Stop() }
    Start-CalendarTimerState $script:CalendarTimer $Minutes (Get-Date)
    Update-CalendarTimerView
}
function Invoke-CalendarTimerTick {
    try {
        $st = $script:CalendarTimer
        if ($st.State -ne 'Running') { return }
        if (Step-CalendarTimerState $st (Get-Date)) {
            Invoke-CalendarAlarm 3
            Set-Status (Get-CalendarDoneText $st)
        }
        Update-CalendarTimerView
    }
    catch { Write-Verbose "Timer tick failed: $($_.Exception.Message)" }
}
function New-CalendarTimerTile {
    $tile = New-TileShell 2
    $tile.Height = 276
    $script:CalendarTimer = New-CalendarTimerState
    $root = [Windows.Controls.StackPanel]::new()
    $title = [Windows.Controls.StackPanel]::new()
    $title.Orientation = 'Horizontal'
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = [string][char]0xE916
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 16
    $g.VerticalAlignment = 'Center'
    $g.Margin = '0,0,8,0'
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = 'Timer'
    $t.FontSize = 14
    $t.FontWeight = 'SemiBold'
    [void]$title.Children.Add($g)
    [void]$title.Children.Add($t)
    [void]$root.Children.Add($title)
    $script:CalendarTimerText = [Windows.Controls.TextBlock]::new()
    $script:CalendarTimerText.FontFamily = 'Segoe UI Variable Display, Segoe UI'
    $script:CalendarTimerText.FontWeight = 'Light'
    $script:CalendarTimerText.Margin = '0,14,0,10'
    $script:CalendarTimerText.Height = 54
    [void]$root.Children.Add($script:CalendarTimerText)
    $script:CalendarTimerTrack = [Windows.Controls.Border]::new()
    $script:CalendarTimerTrack.Height = 6
    $script:CalendarTimerTrack.CornerRadius = 3
    $script:CalendarTimerTrack.Background = ConvertTo-Brush '#26FFFFFF'
    $script:CalendarTimerFill = [Windows.Controls.Border]::new()
    $script:CalendarTimerFill.CornerRadius = 3
    $script:CalendarTimerFill.HorizontalAlignment = 'Left'
    $script:CalendarTimerFill.Width = 0
    $script:CalendarTimerFill.Background = ConvertTo-Brush '#F0F0F7'
    $script:CalendarTimerTrack.Child = $script:CalendarTimerFill
    [void]$root.Children.Add($script:CalendarTimerTrack)
    $pills = [Windows.Controls.Primitives.UniformGrid]::new()
    $pills.Columns = 6
    $pills.Margin = '0,16,0,0'
    $script:CalendarPills = @()
    foreach ($m in 1, 5, 10, 15, 30, 60) {
        $p = New-CalendarPill ([string]$m) ([scriptblock]::Create("Start-CalendarTimer $m"))
        [void]$pills.Children.Add($p)
        $script:CalendarPills += $p
    }
    [void]$root.Children.Add($pills)
    $cap = [Windows.Controls.TextBlock]::new()
    $cap.Text = 'minutes'
    $cap.FontSize = 11
    $cap.Margin = '0,4,0,0'
    $cap.Foreground = ConvertTo-Brush '#7E7E96'
    [void]$root.Children.Add($cap)
    $row = [Windows.Controls.Primitives.UniformGrid]::new()
    $row.Columns = 2
    $row.Margin = '0,14,0,0'
    $script:CalendarPauseButton = New-CalendarPill 'Pause' {
        if ($script:CalendarTimer.State -eq 'Running') { Suspend-CalendarTimerState $script:CalendarTimer (Get-Date) }
        else { Resume-CalendarTimerState $script:CalendarTimer (Get-Date) }
        Update-CalendarTimerView
    }
    $script:CalendarCancelButton = New-CalendarPill 'Cancel' {
        if ($script:CalendarAlarmTimer) { $script:CalendarAlarmTimer.Stop() }
        Stop-CalendarTimerState $script:CalendarTimer
        Update-CalendarTimerView
    }
    [void]$row.Children.Add($script:CalendarPauseButton)
    [void]$row.Children.Add($script:CalendarCancelButton)
    [void]$root.Children.Add($row)
    $tile.Child = $root
    Update-CalendarTimerView
    # Runs on every page: the time comes from the stored end time, so it stays right.
    $timer = [Windows.Threading.DispatcherTimer]::new()
    $timer.Interval = [TimeSpan]::FromMilliseconds(250)
    $timer.Add_Tick({ Invoke-CalendarTimerTick })
    $timer.Start()
    $script:CalendarTickTimer = $timer
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $t; Sub = $null; Click = {} }
    $tile
}
function New-CalendarTiles {
    @((New-CalendarMonthTile), (New-CalendarTimerTile))
}
# Moves "today" on at midnight.
function Update-CalendarTiles {
    if (-not $script:CalendarHeader) { return }
    if ($script:CalendarToday -and $script:CalendarToday -ne (Get-Date).Date) {
        $wasCurrent = ($script:CalendarMonth.Year -eq $script:CalendarToday.Year -and $script:CalendarMonth.Month -eq $script:CalendarToday.Month)
        if ($wasCurrent) { $script:CalendarMonth = [datetime]::new((Get-Date).Year, (Get-Date).Month, 1) }
        Update-CalendarMonthView
    }
    Update-CalendarTimerView
}

# === End widget: calendar and timer =============================================
#
#
#
# === Widget: app launcher (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Apps and games you can open from the Home page: a search box above a grid of icons.
$script:LauncherApps = @()          # everything found, sorted by name
$script:LauncherScanTime = $null    # when we last looked
$script:LauncherIcons = @{}         # app id -> picture (or $false when it has none)
$script:LauncherLinks = $null       # Start menu shortcut name -> file, built on first use
$script:LauncherBox = $null
$script:LauncherGrid = $null
$script:LauncherShown = @()
$script:LauncherShownKey = ''

# Things in the Start menu that are not apps you would open.
function Test-LauncherJunk([string]$Name, [string]$Id) {
    if (-not $Name -or -not $Id) { return $true }
    if ($Id -match '^[a-z][a-z0-9+.-]*://') { return $true }   # a web link
    if ($Id -match '\.url$') { return $true }
    if ($Name -match '(?i)\b(uninstall|readme|read me|help|website|documentation|release notes|license)\b') { return $true }
    $false
}
# Start menu apps plus games, without junk or doubles. A game wins over an app with the same name.
function Merge-LauncherApps($StartApps, $Games) {
    $seen = @{}
    $out = [Collections.Generic.List[object]]::new()
    foreach ($g in @($Games)) {
        if (-not $g -or -not $g.Name) { continue }
        $key = ([string]$g.Name).ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $folder = ''
        if ($g.PSObject.Properties['Folder']) { $folder = [string]$g.Folder }
        $out.Add([pscustomobject]@{ Name = [string]$g.Name; Id = [string]$g.Launch; Kind = 'game'; Launch = [string]$g.Launch; Folder = $folder })
    }
    foreach ($a in @($StartApps)) {
        if (-not $a) { continue }
        $name = ([string]$a.Name).Trim()
        $id = [string]$a.AppID
        if (Test-LauncherJunk $name $id) { continue }
        $key = $name.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $out.Add([pscustomobject]@{ Name = $name; Id = $id; Kind = 'app'; Launch = ''; Folder = '' })
    }
    @($out | Sort-Object Name)
}
# 0 = name starts with it, 1 = a word starts with it, 2 = contains it, $null = no match.
function Get-LauncherRank([string]$Name, [string]$Query) {
    $n = $Name.ToLowerInvariant()
    $q = $Query.Trim().ToLowerInvariant()
    if (-not $q) { return 0 }
    if ($n.StartsWith($q)) { return 0 }
    if ($n -match ('(^|[^a-z0-9])' + [regex]::Escape($q))) { return 1 }
    if ($n.Contains($q)) { return 2 }
    $null
}
# Apps that match, best first. With no search: most used first, then A to Z.
function Select-LauncherApps($Apps, [string]$Query, $Counts, [int]$Max = 60) {
    if (-not $Counts) { $Counts = @{} }
    $rows = foreach ($a in @($Apps)) {
        $rank = Get-LauncherRank $a.Name $Query
        if ($null -eq $rank) { continue }
        $c = 0
        if ($Counts.ContainsKey($a.Id)) { $c = [int]$Counts[$a.Id] }
        [pscustomobject]@{ App = $a; Rank = $rank; Count = $c; Name = $a.Name }
    }
    @($rows | Sort-Object @{ Expression = 'Rank' }, @{ Expression = 'Count'; Descending = $true }, @{ Expression = 'Name' } |
            Select-Object -First $Max | ForEach-Object { $_.App })
}
function Get-LauncherCountsPath { Join-Path $script:DataDir 'launcher.json' }
# How often each app was opened. A missing or broken file means nobody has opened anything yet.
function Read-LauncherCounts {
    $counts = @{}
    try {
        $path = Get-LauncherCountsPath
        if (Test-Path -LiteralPath $path) {
            $data = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            foreach ($p in $data.PSObject.Properties) { $counts[[string]$p.Name] = [int]$p.Value }
        }
    }
    catch { $counts = @{} }
    $counts
}
function Add-LauncherCount([string]$Id) {
    try {
        $counts = Read-LauncherCounts
        $n = 0
        if ($counts.ContainsKey($Id)) { $n = $counts[$Id] }
        $counts[$Id] = $n + 1
        New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
        ConvertTo-Json -InputObject $counts | Set-Content -LiteralPath (Get-LauncherCountsPath) -Encoding UTF8
    }
    catch { }
}
# Looks at the Start menu and the games Glow knows. Slow (about a second), so use Get-LauncherAppList.
function Get-LauncherApps {
    $start = @()
    if (Get-Command Get-StartApps -ErrorAction SilentlyContinue) {
        try { $start = @(Get-StartApps) } catch { $start = @() }
    }
    $games = @()
    try { $games = @(Get-InstalledGames) } catch { $games = @() }
    Merge-LauncherApps $start $games
}
# The list, looked up at most every few minutes.
function Get-LauncherAppList([switch]$Force) {
    $stale = (-not $script:LauncherScanTime) -or (([datetime]::Now - $script:LauncherScanTime).TotalMinutes -gt 5)
    if ($Force -or $stale) {
        try { $script:LauncherApps = @(Get-LauncherApps) } catch { }
        $script:LauncherScanTime = [datetime]::Now
    }
    @($script:LauncherApps)
}
function Start-LauncherApp($App) {
    if ($App.Kind -eq 'game') { Start-Process $App.Launch }
    else { Start-Process -FilePath 'explorer.exe' -ArgumentList ('shell:AppsFolder\' + $App.Id) }
}
function Open-LauncherApp($App) {
    try {
        Start-LauncherApp $App
        Add-LauncherCount $App.Id
        Set-Status "Opening $($App.Name)..."
    }
    catch { Set-Status "Couldn't open $($App.Name): $($_.Exception.Message)" }
}
# The program file behind a Start menu shortcut with this name ('' when unknown).
function Get-LauncherIconFile($App) {
    if ($App.Kind -eq 'game') { if ($App.Folder) { return (Get-GameIcon $App.Folder) } else { return '' } }
    if ($null -eq $script:LauncherLinks) {
        $script:LauncherLinks = @{}
        $roots = @([Environment]::GetFolderPath('CommonPrograms'), [Environment]::GetFolderPath('Programs')) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
        foreach ($root in $roots) {
            foreach ($f in @(Get-ChildItem -LiteralPath $root -Filter '*.lnk' -Recurse -File -ErrorAction SilentlyContinue)) {
                $k = $f.BaseName.ToLowerInvariant()
                if (-not $script:LauncherLinks.ContainsKey($k)) { $script:LauncherLinks[$k] = $f.FullName }
            }
        }
    }
    $link = $script:LauncherLinks[$App.Name.ToLowerInvariant()]
    if (-not $link) { return '' }
    $target = [string](New-Object -ComObject WScript.Shell).CreateShortcut($link).TargetPath
    if ($target -and (Test-Path -LiteralPath $target)) { $target } else { '' }
}
function Get-LauncherIconImage($App) {
    if ($script:LauncherIcons.ContainsKey($App.Id)) { return $script:LauncherIcons[$App.Id] }
    $img = $false
    try {
        $file = Get-LauncherIconFile $App
        if ($file) {
            Add-Type -AssemblyName System.Drawing
            $icon = [Drawing.Icon]::ExtractAssociatedIcon($file)
            if ($icon) {
                $img = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($icon.Handle, [Windows.Int32Rect]::Empty,
                    [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
                $img.Freeze()
                $icon.Dispose()
            }
        }
    }
    catch { $img = $false }
    $script:LauncherIcons[$App.Id] = $img
    $img
}
function New-LauncherItem($App) {
    $item = [Windows.Controls.StackPanel]::new()
    $item.Width = 84
    $item.Margin = '0,0,0,8'
    $item.Cursor = 'Hand'
    $item.Background = [Windows.Media.Brushes]::Transparent
    $item.ToolTip = $App.Name
    $box = [Windows.Controls.Border]::new()
    $box.Width = 44
    $box.Height = 44
    $box.CornerRadius = 12
    $box.HorizontalAlignment = 'Center'
    $img = Get-LauncherIconImage $App
    if ($img) {
        $pic = [Windows.Controls.Image]::new()
        $pic.Source = $img
        $pic.Width = 28
        $pic.Height = 28
        $box.Background = ConvertTo-Brush '#26FFFFFF'
        $box.Child = $pic
    }
    else {
        $box.Background = $script:Window.FindResource('AccentGlow')
        $letter = [Windows.Controls.TextBlock]::new()
        $letter.Text = ([string]$App.Name).Substring(0, 1).ToUpperInvariant()
        $letter.FontSize = 20
        $letter.FontWeight = 'SemiBold'
        $letter.Foreground = ConvertTo-Brush '#FFFFFF'
        $letter.HorizontalAlignment = 'Center'
        $letter.VerticalAlignment = 'Center'
        $box.Child = $letter
    }
    [void]$item.Children.Add($box)
    $label = [Windows.Controls.TextBlock]::new()
    $label.Text = $App.Name
    $label.FontSize = 11
    $label.Margin = '0,5,0,0'
    $label.TextAlignment = 'Center'
    $label.TextTrimming = 'CharacterEllipsis'
    $label.Foreground = ConvertTo-Brush '#9A9AB0'
    [void]$item.Children.Add($label)
    $item.Tag = $App
    $item.Add_MouseLeftButtonUp({ param($src, $e) Open-LauncherApp $src.Tag })
    $item
}
# Fills the grid for what is typed in the box (only the first 60 matches).
function Update-LauncherGrid {
    if (-not $script:LauncherGrid) { return }
    $query = [string]$script:LauncherBox.Text
    $script:LauncherShown = @(Select-LauncherApps (Get-LauncherAppList) $query (Read-LauncherCounts))
    $key = $query + '|' + (($script:LauncherShown | ForEach-Object { $_.Id }) -join ';')
    if ($key -eq $script:LauncherShownKey) { return }
    $script:LauncherShownKey = $key
    $script:LauncherGrid.Children.Clear()
    foreach ($app in $script:LauncherShown) { [void]$script:LauncherGrid.Children.Add((New-LauncherItem $app)) }
    if (-not $script:LauncherShown.Count) {
        $none = [Windows.Controls.TextBlock]::new()
        $none.Text = if ($query) { "No app called '$query'." } else { 'No apps found.' }
        $none.Foreground = ConvertTo-Brush '#9A9AB0'
        $none.Margin = '4,8,0,0'
        [void]$script:LauncherGrid.Children.Add($none)
    }
}
function New-LauncherTile {
    $tile = New-TileShell 4
    $tile.Height = 300
    $tile.Padding = '16,14,10,6'
    $grid = [Windows.Controls.Grid]::new()
    [void]$grid.RowDefinitions.Add([Windows.Controls.RowDefinition]::new())
    $grid.RowDefinitions[0].Height = 'Auto'
    [void]$grid.RowDefinitions.Add([Windows.Controls.RowDefinition]::new())
    # The search box.
    $search = [Windows.Controls.Border]::new()
    $search.Height = 38
    $search.CornerRadius = 19
    $search.Margin = '0,0,6,10'
    $search.Background = ConvertTo-Brush '#26FFFFFF'
    $row = [Windows.Controls.DockPanel]::new()
    $glyph = [Windows.Controls.TextBlock]::new()
    $glyph.Text = [string][char]0xE721
    $glyph.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $glyph.FontSize = 14
    $glyph.Foreground = ConvertTo-Brush '#9A9AB0'
    $glyph.VerticalAlignment = 'Center'
    $glyph.Margin = '16,0,8,0'
    [Windows.Controls.DockPanel]::SetDock($glyph, 'Left')
    [void]$row.Children.Add($glyph)
    $box = [Windows.Controls.TextBox]::new()
    $box.BorderThickness = 0
    $box.Background = [Windows.Media.Brushes]::Transparent
    $box.Foreground = ConvertTo-Brush '#FFFFFF'
    $box.CaretBrush = ConvertTo-Brush '#FFFFFF'
    $box.FontSize = 14
    $box.VerticalContentAlignment = 'Center'
    $box.Margin = '0,0,12,0'
    $box.ToolTip = 'Search apps and games'
    [void]$row.Children.Add($box)
    $hint = [Windows.Controls.TextBlock]::new()
    $hint.Text = 'Search apps and games'
    $hint.FontSize = 14
    $hint.Foreground = ConvertTo-Brush '#7E7E96'
    $hint.IsHitTestVisible = $false
    $hint.VerticalAlignment = 'Center'
    $hint.Margin = '40,0,0,0'
    $search.Child = $row
    $hintHost = [Windows.Controls.Grid]::new()
    [void]$hintHost.Children.Add($search)
    [void]$hintHost.Children.Add($hint)
    [Windows.Controls.Grid]::SetRow($hintHost, 0)
    [void]$grid.Children.Add($hintHost)
    # The icons.
    $scroll = [Windows.Controls.ScrollViewer]::new()
    $scroll.VerticalScrollBarVisibility = 'Auto'
    $wrap = [Windows.Controls.WrapPanel]::new()
    $scroll.Content = $wrap
    [Windows.Controls.Grid]::SetRow($scroll, 1)
    [void]$grid.Children.Add($scroll)
    $tile.Child = $grid
    $script:LauncherBox = $box
    $script:LauncherGrid = $wrap
    $script:LauncherShownKey = ''
    $box.Tag = $hint
    $box.Add_TextChanged({
            param($src, $e)
            $src.Tag.Visibility = if ($src.Text) { 'Collapsed' } else { 'Visible' }
            try { Update-LauncherGrid } catch { Set-Status $_.Exception.Message }
        })
    $box.Add_PreviewKeyDown({
            param($src, $e)
            if ($e.Key -eq 'Return') {
                if ($script:LauncherShown.Count) { Open-LauncherApp $script:LauncherShown[0] }
                $e.Handled = $true
            }
            elseif ($e.Key -eq 'Escape') { $src.Text = ''; $e.Handled = $true }
        })
    # A mouse wheel over the grid scrolls it, not the page.
    $scroll.Add_PreviewMouseWheel({
            param($src, $e)
            $src.ScrollToVerticalOffset($src.VerticalOffset - $e.Delta / 3)
            $e.Handled = $true
        })
    $tile
}
# Cheap: only looks at the Start menu again every few minutes, and redraws only if something changed.
function Update-LauncherTile {
    if (-not $script:LauncherGrid) { return }
    if ($script:LauncherBox.IsKeyboardFocusWithin -and $script:LauncherBox.Text) { return }
    try { Update-LauncherGrid } catch { }
}
# -ListApps and -Launch on the command line.
function Invoke-LauncherCommand {
    param([switch]$List, [string]$Launch)
    $apps = @(Get-LauncherAppList -Force)
    if ($List) {
        foreach ($a in $apps) { Write-Host "$($a.Name)  ($($a.Kind))" }
        if (-not $apps.Count) { Write-Host 'No apps found.' }
    }
    if ($Launch) {
        $best = @(Select-LauncherApps $apps $Launch (Read-LauncherCounts) 1)
        if (-not $best.Count) { Write-Warning "No app called '$Launch'."; return 1 }
        try { Start-LauncherApp $best[0] }
        catch { Write-Warning "Couldn't open $($best[0].Name): $($_.Exception.Message)"; return 1 }
        Add-LauncherCount $best[0].Id
        Write-Host "Opening $($best[0].Name)."
    }
    0
}

# === End widget: app launcher =============================================
#
#
#
# --- Glow's own theme card -------------------------------------------------------------
function New-ThemeCard {
    param($Window)
    $shell = New-CardShell "Glow's theme" "How Glow itself looks. Sunset glass is warm amber glass over your own wallpaper; Night is the dark purple look. Glow opens again in the new theme. Your Windows look doesn't change: for that, pick the Sunset glass look above."
    $buttons = @()
    foreach ($th in $script:GlowThemes) {
        $b = New-SmallButton $Window $(if ($th.Id -eq $script:UiTheme) { "$($th.Name) (now)" } else { $th.Name })
        $b.Tag = $th.Id
        $b.IsEnabled = $th.Id -ne $script:UiTheme
        $b.Add_Click({
                param($src, $e)
                try { Set-GlowTheme ([string]$src.Tag); Restart-GlowExtrasForTheme; Restart-Glow }
                catch { Set-Status "Couldn't change the theme: $($_.Exception.Message)" }
            })
        $buttons += $b
    }
    [void]$shell.Panel.Children.Add((New-CardRow $buttons))
    $script:ThemeButtons = $buttons
    $shell.Card
}

# === Widget: network and bluetooth (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Wi-Fi, Bluetooth and Settings tiles for Home, and the -Bluetooth command.

# Reads the output of "netsh wlan show interfaces". Pure, so it can be tested
# anywhere. Returns Present (is there a Wi-Fi adapter), Connected, Ssid, Signal.
function ConvertFrom-NetworkNetsh([string]$Text) {
    $r = [pscustomobject]@{ Present = $false; Connected = $false; Ssid = ''; Signal = 0 }
    if (-not $Text -or $Text -match 'no wireless interface') { return $r }
    $r.Present = $true
    foreach ($line in ($Text -split "`r?`n")) {
        # "SSID" lines only; "BSSID" is the access point's address.
        if ($line -match '^\s*SSID\s*:\s*(.*?)\s*$') { $r.Ssid = $Matches[1] }
        elseif ($line -match '^\s*Signal\s*:\s*(\d+)\s*%') { $r.Signal = [int]$Matches[1] }
        elseif ($line -match '^\s*State\s*:\s*(.*?)\s*$') { $r.Connected = ($Matches[1] -eq 'connected') }
    }
    if (-not $r.Connected) { $r.Ssid = ''; $r.Signal = 0 }
    $r
}
function Get-NetworkWifi {
    try {
        if (-not (Get-Command netsh.exe -ErrorAction SilentlyContinue)) { return (ConvertFrom-NetworkNetsh '') }
        ConvertFrom-NetworkNetsh ((& netsh.exe wlan show interfaces 2>&1) | Out-String)
    } catch { ConvertFrom-NetworkNetsh '' }
}
# Is a cable (or any non Wi-Fi adapter) connected?
function Get-NetworkWired {
    try {
        $up = @(Get-NetAdapter -Physical -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' -and $_.PhysicalMediaType -notlike '*802.11*' -and $_.PhysicalMediaType -notlike '*Native 802*' -and $_.PhysicalMediaType -notlike '*Bluetooth*' })
        $up.Count -gt 0
    } catch { $false }
}
function Get-NetworkWinRtTask($Operation, [Type]$ResultType) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $asTask = @([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
            $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    $task = $asTask.MakeGenericMethod($ResultType).Invoke($null, @($Operation))
    if (-not $task.Wait(5000)) { throw 'Windows took too long to answer.' }
    $task.Result
}
function Get-NetworkBluetoothRadio {
    [void][Windows.Devices.Radios.Radio, Windows.System.Devices, ContentType = WindowsRuntime]
    $radios = Get-NetworkWinRtTask ([Windows.Devices.Radios.Radio]::GetRadiosAsync()) ([System.Collections.Generic.IReadOnlyList[Windows.Devices.Radios.Radio]])
    @($radios | Where-Object { [string]$_.Kind -eq 'Bluetooth' })[0]
}
# 'on', 'off' or 'none' (no Bluetooth on this PC).
function Get-NetworkBluetooth {
    try {
        if ($PSVersionTable.PSVersion.Major -ge 6 -and -not $IsWindows) { return 'none' }
        $radio = Get-NetworkBluetoothRadio
        if (-not $radio) { return 'none' }
        if ([string]$radio.State -eq 'On') { 'on' } else { 'off' }
    } catch { 'none' }
}
# Returns $true when it worked.
function Set-NetworkBluetooth([bool]$On) {
    try {
        $radio = Get-NetworkBluetoothRadio
        if (-not $radio) { return $false }
        $state = if ($On) { [Windows.Devices.Radios.RadioState]::On } else { [Windows.Devices.Radios.RadioState]::Off }
        $res = Get-NetworkWinRtTask ($radio.SetStateAsync($state)) ([Windows.Devices.Radios.RadioAccessStatus])
        [string]$res -eq 'Allowed'
    } catch { $false }
}

# What the Wi-Fi tile says: Lit, Title, Sub.
function Get-NetworkWifiText($Wifi, [bool]$Wired) {
    if ($Wifi.Connected) {
        $title = if ($Wifi.Ssid) { $Wifi.Ssid } else { 'Wi-Fi' }
        return @{ Lit = $true; Glyph = [string][char]0xE701; Title = $title; Sub = ('Wi-Fi - {0}%' -f $Wifi.Signal) }
    }
    if ($Wired) { return @{ Lit = $true; Glyph = [string][char]0xE839; Title = 'Ethernet'; Sub = 'Connected' } }
    @{ Lit = $false; Glyph = [string][char]0xE701; Title = 'Wi-Fi'; Sub = 'Not connected' }
}
function Get-NetworkBluetoothText([string]$State) {
    switch ($State) {
        'on' { @{ Lit = $true; Sub = 'On' } }
        'off' { @{ Lit = $false; Sub = 'Off' } }
        default { @{ Lit = $false; Sub = 'Not on this PC' } }
    }
}
function Open-NetworkSettings([string]$Uri, [string]$Fallback) {
    try { Start-Process $Uri } catch {
        if ($Fallback) { try { Start-Process $Fallback } catch { Set-Status "Couldn't open Windows settings: $($_.Exception.Message)" } }
        else { Set-Status "Couldn't open Windows settings: $($_.Exception.Message)" }
    }
}

function New-NetworkTiles {
    $script:NetworkWifiTile = New-Tile ([string][char]0xE701) 'Wi-Fi' 'Checking...' {
        Open-NetworkSettings 'ms-availablenetworks:' 'ms-settings:network-wifi'
    }
    $script:NetworkBluetoothTile = New-Tile ([string][char]0xE702) 'Bluetooth' 'Checking...' {
        param($tile)
        $now = Get-NetworkBluetooth
        if ($now -eq 'none' -or -not (Set-NetworkBluetooth ($now -ne 'on'))) {
            Open-NetworkSettings 'ms-settings:bluetooth' ''
        }
        Update-NetworkTiles
    }
    $settings = New-Tile ([string][char]0xE713) 'Settings' 'Windows settings' { Open-NetworkSettings 'ms-settings:' '' }
    $script:NetworkSettingsTile = $settings
    Update-NetworkTiles
    @($script:NetworkWifiTile, $script:NetworkBluetoothTile, $settings)
}
function Update-NetworkTiles {
    if (-not (Get-Variable NetworkWifiTile -Scope Script -ErrorAction SilentlyContinue) -or -not $script:NetworkWifiTile) { return }
    $w = Get-NetworkWifiText (Get-NetworkWifi) (Get-NetworkWired)
    $script:NetworkWifiTile.Tag.Icon.Child.Text = $w.Glyph
    $script:NetworkWifiTile.Tag.Title.Text = $w.Title
    Set-TileOn $script:NetworkWifiTile $w.Lit $w.Sub
    $b = Get-NetworkBluetoothText (Get-NetworkBluetooth)
    Set-TileOn $script:NetworkBluetoothTile $b.Lit $b.Sub
}

# -Bluetooth on|off|status: also says which Wi-Fi network is in use.
function Invoke-NetworkCommand([string]$Bluetooth) {
    try {
        $what = $Bluetooth.Trim().ToLower()
        if ($what -notin 'on', 'off', 'status') { Write-Warning "Say -Bluetooth on, off or status (not '$Bluetooth')."; return 1 }
        $code = 0
        if ($what -ne 'status') {
            if ((Get-NetworkBluetooth) -eq 'none') { Write-Warning 'There is no Bluetooth on this PC.'; $code = 1 }
            elseif (-not (Set-NetworkBluetooth ($what -eq 'on'))) { Write-Warning "Couldn't switch Bluetooth $what. Try it in Windows settings."; $code = 1 }
        }
        $wifi = Get-NetworkWifi
        if ($wifi.Connected) { Write-Host ('Wi-Fi: {0} ({1}%)' -f $(if ($wifi.Ssid) { $wifi.Ssid } else { 'connected' }), $wifi.Signal) }
        else { Write-Host 'Wi-Fi: not connected' }
        $bt = Get-NetworkBluetooth
        Write-Host ('Bluetooth: ' + $(if ($bt -eq 'none') { 'not on this PC' } else { $bt }))
        $code
    } catch { Write-Warning "Network: $($_.Exception.Message)"; 1 }
}

# === End widget: network and bluetooth =============================================
#
#
#
# === Widget: quick actions (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# The quick actions row on Home: screenshot, lock, sleep, restart, shut down.
# Every real OS call goes through Invoke-QuickActionsRun so tests can stub it.
$script:QuickActionsList = @(
    @{ Id = 'screenshot'; Label = 'Screenshot'; Glyph = 0xE722; Ask = $false }
    @{ Id = 'lock'; Label = 'Lock'; Glyph = 0xE72E; Ask = $false }
    @{ Id = 'sleep'; Label = 'Sleep'; Glyph = 0xE708; Ask = $true }
    @{ Id = 'restart'; Label = 'Restart'; Glyph = 0xE777; Ask = $true }
    @{ Id = 'shutdown'; Label = 'Shut down'; Glyph = 0xE7E8; Ask = $true }
)

# Turns what a person typed into an action id, or $null.
function ConvertTo-QuickActionsId([string]$Text) {
    $t = ($Text -replace '[\s_-]+', '').ToLowerInvariant()
    if (@('screenshot', 'lock', 'sleep', 'restart', 'shutdown') -contains $t) { return $t }
    $null
}

function Initialize-QuickActionsNative {
    if ('GlowQuickActions.Power' -as [type]) { return $true }
    try {
        Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
namespace GlowQuickActions {
    public static class Power {
        [DllImport("powrprof.dll", SetLastError = true)]
        public static extern bool SetSuspendState(bool hibernate, bool force, bool disableWakeEvent);
    }
}
'@
        return $true
    }
    catch { return $false }
}

# The one place that really does something to the PC.
function Invoke-QuickActionsRun([string]$Action) {
    switch ($Action) {
        'screenshot' {
            try { Start-Process 'ms-screenclip:' -ErrorAction Stop }
            catch { Start-Process 'SnippingTool.exe' -ArgumentList '/clip' }
        }
        'lock' { Start-Process 'rundll32.exe' -ArgumentList 'user32.dll,LockWorkStation' }
        'sleep' {
            if (-not (Initialize-QuickActionsNative)) { throw 'Sleep is not available on this PC.' }
            [void][GlowQuickActions.Power]::SetSuspendState($false, $false, $false)
        }
        'restart' { Start-Process 'shutdown.exe' -ArgumentList '/r /t 0' -WindowStyle Hidden }
        'shutdown' { Start-Process 'shutdown.exe' -ArgumentList '/s /t 0' -WindowStyle Hidden }
        default { throw "Unknown action: $Action" }
    }
}

# Does one action. $Confirm asks first for sleep, restart and shut down.
# Returns $true when it ran.
function Invoke-PowerAction {
    param([string]$Action, [bool]$Confirm = $true)
    $id = ConvertTo-QuickActionsId $Action
    if (-not $id) { throw "Unknown action: $Action" }
    $def = @($script:QuickActionsList | Where-Object { $_.Id -eq $id })[0]
    if ($Confirm -and $def.Ask) {
        $what = @{ sleep = 'Put the PC to sleep'; restart = 'Restart the PC'; shutdown = 'Shut down the PC' }[$id]
        $text = "$what now?"
        $pending = 0
        try { $pending = [int](Get-PendingCount) } catch { $pending = 0 }
        if ($pending -gt 0) { $text += " You have Glow changes you haven't applied yet." }
        if (-not (Confirm-Glow $text $def.Label)) { return $false }
    }
    Invoke-QuickActionsRun $id
    $true
}

function Invoke-PowerCommand {
    param([string]$Action)
    $id = ConvertTo-QuickActionsId $Action
    if (-not $id) {
        Write-Warning "Don't know '$Action'. Use one of: screenshot, lock, sleep, restart, shutdown."
        return 1
    }
    try { [void](Invoke-PowerAction -Action $id -Confirm $false) }
    catch { Write-Warning $_.Exception.Message; return 1 }
    Write-Host "Done: $id."
    return 0
}

function New-QuickActionsTile {
    $tile = New-TileShell 4
    $tile.Height = 104
    $tile.Padding = '16,10'
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $row.HorizontalAlignment = 'Center'
    $buttons = @()
    foreach ($def in $script:QuickActionsList) {
        $cell = [Windows.Controls.StackPanel]::new()
        $cell.Width = 100
        $cell.Cursor = 'Hand'
        $circle = [Windows.Controls.Border]::new()
        $circle.Width = 48
        $circle.Height = 48
        $circle.CornerRadius = 24
        $circle.Background = ConvertTo-Brush '#26FFFFFF'
        $g = [Windows.Controls.TextBlock]::new()
        $g.Text = [string][char]$def.Glyph
        $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
        $g.FontSize = 18
        $g.Foreground = ConvertTo-Brush '#FFFFFF'
        $g.HorizontalAlignment = 'Center'
        $g.VerticalAlignment = 'Center'
        $circle.Child = $g
        $lab = [Windows.Controls.TextBlock]::new()
        $lab.Text = $def.Label
        $lab.FontSize = 11
        $lab.Margin = '0,4,0,0'
        $lab.HorizontalAlignment = 'Center'
        $lab.Foreground = ConvertTo-Brush '#9A9AB0'
        [void]$cell.Children.Add($circle)
        [void]$cell.Children.Add($lab)
        $cell.Tag = [pscustomobject]@{ Id = $def.Id; Circle = $circle }
        $cell.Add_MouseEnter({ param($s, $e) $s.Tag.Circle.Background = ConvertTo-Brush '#40FFFFFF' })
        $cell.Add_MouseLeave({ param($s, $e) $s.Tag.Circle.Background = ConvertTo-Brush '#26FFFFFF' })
        $cell.Add_MouseLeftButtonUp({
                param($s, $e)
                try {
                    $ran = Invoke-PowerAction -Action $s.Tag.Id
                    if ($ran -and $s.Tag.Id -eq 'screenshot') { Set-Status 'Pick an area to copy, or press Esc.' }
                }
                catch { Set-Status $_.Exception.Message }
            })
        [void]$row.Children.Add($cell)
        $buttons += $cell
    }
    $tile.Child = $row
    $title = [Windows.Controls.TextBlock]::new()
    $title.Text = 'Quick actions'
    $tile.Tag = [pscustomobject]@{ Title = $title; Buttons = $buttons }
    $tile
}

# === End widget: quick actions =============================================
#
#
#
# === Widget: microphone (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# Native code for the microphone: the default capture device's volume and mute
# (Core Audio), and bringing a window to the front. Compiled on first use.
$script:MicNativeSource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowMic {
    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMicEnumerator {
        int EnumAudioEndpoints(int dataFlow, int stateMask, out IntPtr devices);
        int GetDefaultAudioEndpoint(int dataFlow, int role, out IMicDevice device);
    }
    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMicDevice {
        int Activate(ref Guid iid, int context, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
        int OpenPropertyStore(int access, out IMicPropertyStore store);
    }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMicPropertyStore {
        int GetCount(out int count);
        int GetAt(int index, out PropKey key);
        int GetValue(ref PropKey key, out PropVar value);
    }
    [StructLayout(LayoutKind.Sequential)]
    struct PropKey { public Guid fmtid; public int pid; }
    [StructLayout(LayoutKind.Sequential)]
    struct PropVar { public ushort vt; public ushort r1; public ushort r2; public ushort r3; public IntPtr p; public IntPtr p2; }
    [ComImport, Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMicVolume {
        int RegisterControlChangeNotify(IntPtr notify);
        int UnregisterControlChangeNotify(IntPtr notify);
        int GetChannelCount(out int count);
        int SetMasterVolumeLevel(float level, ref Guid ctx);
        int SetMasterVolumeLevelScalar(float level, ref Guid ctx);
        int GetMasterVolumeLevel(out float level);
        int GetMasterVolumeLevelScalar(out float level);
        int SetChannelVolumeLevel(int channel, float level, ref Guid ctx);
        int SetChannelVolumeLevelScalar(int channel, float level, ref Guid ctx);
        int GetChannelVolumeLevel(int channel, out float level);
        int GetChannelVolumeLevelScalar(int channel, out float level);
        int SetMute([MarshalAs(UnmanagedType.Bool)] bool mute, ref Guid ctx);
        int GetMute([MarshalAs(UnmanagedType.Bool)] out bool mute);
    }
    public static class Mic {
        [DllImport("ole32.dll")] static extern int PropVariantClear(ref PropVar v);
        static IMicDevice Device() {
            Type t = Type.GetTypeFromCLSID(new Guid("BCDE0395-E52F-467C-8E3D-C4579291692E"));
            IMicEnumerator e = (IMicEnumerator)Activator.CreateInstance(t);
            IMicDevice d;
            if (e.GetDefaultAudioEndpoint(1, 2, out d) != 0 || d == null) {
                if (e.GetDefaultAudioEndpoint(1, 0, out d) != 0) return null;
            }
            return d;
        }
        static IMicVolume Volume(IMicDevice d) {
            Guid iid = new Guid("5CDF2C82-841E-4546-9722-0CF74078229A");
            object o;
            if (d.Activate(ref iid, 23, IntPtr.Zero, out o) != 0) return null;
            return (IMicVolume)o;
        }
        static string FriendlyName(IMicDevice d) {
            try {
                IMicPropertyStore s;
                if (d.OpenPropertyStore(0, out s) != 0) return "";
                PropKey k = new PropKey();
                k.fmtid = new Guid("A45C254E-DF1C-4EFD-8020-67D146A850E0");
                k.pid = 14;
                PropVar v;
                if (s.GetValue(ref k, out v) != 0) return "";
                string name = v.vt == 31 ? Marshal.PtrToStringUni(v.p) : "";
                PropVariantClear(ref v);
                return name ?? "";
            } catch { return ""; }
        }
        // Returns null when there is no microphone, else { name, muted (0/1), level (0-100) }.
        public static string[] Read() {
            IMicDevice d = Device();
            if (d == null) return null;
            IMicVolume v = Volume(d);
            if (v == null) return null;
            bool muted; float level;
            v.GetMute(out muted);
            v.GetMasterVolumeLevelScalar(out level);
            return new string[] { FriendlyName(d), muted ? "1" : "0", ((int)Math.Round(level * 100)).ToString() };
        }
        public static bool SetMute(bool mute) {
            IMicDevice d = Device(); if (d == null) return false;
            IMicVolume v = Volume(d); if (v == null) return false;
            Guid g = Guid.Empty;
            return v.SetMute(mute, ref g) == 0;
        }
        public static bool SetLevel(int percent) {
            IMicDevice d = Device(); if (d == null) return false;
            IMicVolume v = Volume(d); if (v == null) return false;
            Guid g = Guid.Empty;
            return v.SetMasterVolumeLevelScalar(Math.Max(0, Math.Min(100, percent)) / 100f, ref g) == 0;
        }
    }
    public static class Win {
        [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
        [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
        public static void Front(IntPtr h) { ShowWindow(h, 9); SetForegroundWindow(h); }
    }
}
'@

function Initialize-MicNative {
    if ('GlowMic.Mic' -as [type]) { return $true }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:MicNativeSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowMic-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:MicNativeSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowMic.Mic' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:MicNativeSource; return $true } catch { return $false }
    }
}

# The default microphone: @{ Present; Name; Muted; Level 0-100 }.
function Get-MicState {
    $none = @{ Present = $false; Name = ''; Muted = $false; Level = 0 }
    try {
        if (-not (Initialize-MicNative)) { return $none }
        $r = [GlowMic.Mic]::Read()
        if (-not $r) { return $none }
        $level = 0
        [void][int]::TryParse([string]$r[2], [ref]$level)
        return @{ Present = $true; Name = [string]$r[0]; Muted = ([string]$r[1] -eq '1'); Level = $level }
    }
    catch { return $none }
}
function Set-MicMute([bool]$Muted) {
    try { return ((Initialize-MicNative) -and [GlowMic.Mic]::SetMute($Muted)) } catch { return $false }
}
function Set-MicLevel([int]$Level) {
    try { return ((Initialize-MicNative) -and [GlowMic.Mic]::SetLevel([Math]::Max(0, [Math]::Min(100, $Level)))) } catch { return $false }
}

# Chat and meeting apps worth a shortcut: process names to the name people know.
$script:MicCallApps = @(
    @{ Name = 'Discord'; Processes = @('Discord') }
    @{ Name = 'Teams'; Processes = @('ms-teams', 'Teams') }
    @{ Name = 'Zoom'; Processes = @('Zoom') }
    @{ Name = 'Slack'; Processes = @('slack') }
)
# Picks the first known call app among the running process names, or $null.
function Select-MicCallApp([string[]]$ProcessNames) {
    foreach ($app in $script:MicCallApps) {
        foreach ($p in $app.Processes) {
            if (@($ProcessNames) -contains $p) { return $app.Name }
        }
    }
    $null
}
function Get-MicCallApp {
    try { Select-MicCallApp @(Get-Process -ErrorAction Stop | ForEach-Object { $_.ProcessName }) } catch { $null }
}
# Brings the call app's main window to the front. Returns $true if it found one.
function Show-MicCallApp([string]$App) {
    try {
        $names = @($script:MicCallApps | Where-Object { $_.Name -eq $App } | ForEach-Object { $_.Processes })
        $p = @(Get-Process -ErrorAction Stop | Where-Object { $names -contains $_.ProcessName -and $_.MainWindowHandle -ne [IntPtr]::Zero }) | Select-Object -First 1
        if (-not $p -or -not (Initialize-MicNative)) { return $false }
        [GlowMic.Win]::Front($p.MainWindowHandle)
        return $true
    }
    catch { return $false }
}

# Reads what -Mic asked for: mute, unmute, toggle, status or a level 0 to 100.
function ConvertTo-MicRequest([string]$Text) {
    $t = ([string]$Text).Trim().TrimEnd('%').ToLowerInvariant()
    if ($t -in 'mute', 'unmute', 'toggle', 'status') { return @{ Kind = $t } }
    $n = 0
    if ([int]::TryParse($t, [ref]$n) -and $n -ge 0 -and $n -le 100) { return @{ Kind = 'level'; Level = $n } }
    $null
}
function Format-MicStatus($State) {
    if (-not $State.Present) { return 'No microphone found.' }
    if ($State.Muted) { return 'Microphone: muted' }
    'Microphone: {0}% (on)' -f $State.Level
}

function Invoke-MicCommand {
    param([string]$Mic)
    $req = ConvertTo-MicRequest $Mic
    if (-not $req) { Write-Warning 'Use -Mic mute, unmute, toggle, status or a number from 0 to 100.'; return 1 }
    $state = Get-MicState
    if (-not $state.Present) { Write-Host (Format-MicStatus $state); return 1 }
    $ok = $true
    switch ($req.Kind) {
        'mute' { $ok = Set-MicMute $true }
        'unmute' { $ok = Set-MicMute $false }
        'toggle' { $ok = Set-MicMute (-not $state.Muted) }
        'level' { $ok = Set-MicLevel $req.Level }
    }
    if (-not $ok) { Write-Warning 'Could not change the microphone.'; return 1 }
    if ($req.Kind -ne 'status') { $state = Get-MicState }
    Write-Host (Format-MicStatus $state)
    return 0
}

# --- The tile ---------------------------------------------------------------
function New-MicButton([string]$Glyph, [string]$Text) {
    $b = [Windows.Controls.Border]::new()
    $b.Height = 56
    $b.CornerRadius = 18
    $b.Cursor = 'Hand'
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $sp = [Windows.Controls.StackPanel]::new()
    $sp.VerticalAlignment = 'Center'
    $sp.HorizontalAlignment = 'Center'
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 16
    $g.HorizontalAlignment = 'Center'
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Text
    $t.FontSize = 12
    $t.FontWeight = 'SemiBold'
    $t.HorizontalAlignment = 'Center'
    $t.Margin = '0,3,0,0'
    [void]$sp.Children.Add($g)
    [void]$sp.Children.Add($t)
    $b.Child = $sp
    $b.Tag = [pscustomobject]@{ Glyph = $g; Text = $t }
    $b
}

function Set-MicLevelFill([int]$Level) {
    if (-not $script:MicTile) { return }
    $script:MicSliderLevel = $Level
    $script:MicPercent.Text = "$Level%"
    $w = [Math]::Max(0, $script:MicTrack.ActualWidth)
    $script:MicFill.Width = [Math]::Round($w * $Level / 100)
}

function New-MicTile {
    $tile = New-TileShell 2
    $tile.Height = 276
    $tile.Padding = '16,14'
    $grid = [Windows.Controls.Grid]::new()
    foreach ($h in 'Auto', '*', 'Auto') {
        $row = [Windows.Controls.RowDefinition]::new()
        $row.Height = $h
        [void]$grid.RowDefinitions.Add($row)
    }
    # Top: which app, or the microphone's name.
    $head = [Windows.Controls.StackPanel]::new()
    $script:MicTitle = [Windows.Controls.TextBlock]::new()
    $script:MicTitle.FontSize = 15
    $script:MicTitle.FontWeight = 'SemiBold'
    $script:MicTitle.TextTrimming = 'CharacterEllipsis'
    $script:MicSub = [Windows.Controls.TextBlock]::new()
    $script:MicSub.FontSize = 12
    $script:MicSub.Foreground = ConvertTo-Brush '#9A9AB0'
    $script:MicSub.TextTrimming = 'CharacterEllipsis'
    [void]$head.Children.Add($script:MicTitle)
    [void]$head.Children.Add($script:MicSub)
    [Windows.Controls.Grid]::SetRow($head, 0)
    [void]$grid.Children.Add($head)
    # Middle: big buttons.
    $buttons = [Windows.Controls.Grid]::new()
    $buttons.VerticalAlignment = 'Center'
    foreach ($i in 1..2) {
        $col = [Windows.Controls.ColumnDefinition]::new()
        $col.Width = '*'
        [void]$buttons.ColumnDefinitions.Add($col)
    }
    $script:MicMuteButton = New-MicButton ([string][char]0xE720) 'Mute mic'
    $script:MicBackButton = New-MicButton ([string][char]0xE717) 'Back to call'
    $script:MicBackButton.Margin = '6,0,0,0'
    $script:MicBackButton.Visibility = 'Collapsed'
    [Windows.Controls.Grid]::SetColumn($script:MicMuteButton, 0)
    [Windows.Controls.Grid]::SetColumn($script:MicBackButton, 1)
    [void]$buttons.Children.Add($script:MicMuteButton)
    [void]$buttons.Children.Add($script:MicBackButton)
    [Windows.Controls.Grid]::SetRow($buttons, 1)
    [void]$grid.Children.Add($buttons)
    # Bottom: the slider and its caption.
    $bottom = [Windows.Controls.StackPanel]::new()
    $script:MicTrack = [Windows.Controls.Border]::new()
    $script:MicTrack.Height = 22
    $script:MicTrack.CornerRadius = 11
    $script:MicTrack.Background = ConvertTo-Brush '#26FFFFFF'
    $script:MicTrack.Cursor = 'Hand'
    $over = [Windows.Controls.Grid]::new()
    $script:MicFill = [Windows.Controls.Border]::new()
    $script:MicFill.CornerRadius = 11
    $script:MicFill.HorizontalAlignment = 'Left'
    $script:MicFill.Width = 0
    $script:MicFill.Background = ConvertTo-Brush '#F0F0F7'
    [void]$over.Children.Add($script:MicFill)
    $icon = [Windows.Controls.TextBlock]::new()
    $icon.Text = [string][char]0xE720
    $icon.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $icon.FontSize = 12
    $icon.Margin = '8,0,0,0'
    $icon.VerticalAlignment = 'Center'
    $icon.HorizontalAlignment = 'Left'
    $icon.Foreground = ConvertTo-Brush '#7E7E96'
    $icon.IsHitTestVisible = $false
    [void]$over.Children.Add($icon)
    $script:MicPercent = [Windows.Controls.TextBlock]::new()
    $script:MicPercent.FontSize = 11
    $script:MicPercent.FontWeight = 'SemiBold'
    $script:MicPercent.Margin = '0,0,10,0'
    $script:MicPercent.VerticalAlignment = 'Center'
    $script:MicPercent.HorizontalAlignment = 'Right'
    $script:MicPercent.Foreground = ConvertTo-Brush '#7E7E96'
    $script:MicPercent.IsHitTestVisible = $false
    [void]$over.Children.Add($script:MicPercent)
    $script:MicTrack.Child = $over
    $cap = [Windows.Controls.TextBlock]::new()
    $cap.Text = 'Microphone volume'
    $cap.FontSize = 11
    $cap.Margin = '2,6,0,0'
    $cap.Foreground = ConvertTo-Brush '#9A9AB0'
    [void]$bottom.Children.Add($script:MicTrack)
    [void]$bottom.Children.Add($cap)
    [Windows.Controls.Grid]::SetRow($bottom, 2)
    [void]$grid.Children.Add($bottom)
    $tile.Child = $grid
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $script:MicTitle; Sub = $script:MicSub; Click = {} }
    $script:MicTile = $tile
    $script:MicSliderLevel = 0
    $script:MicDragging = $false
    $script:MicApp = $null
    $script:MicPresent = $false
    $script:MicMuted = $false

    # Setting the level from a mouse position or the wheel.
    $track.Add_MouseLeftButtonDown({ param($s, $e) $script:DockDiscordDragging = $true; [void]$s.CaptureMouse(); Set-DockDiscordLevelFromMouse $e })
    $track.Add_MouseMove({ param($s, $e) if ($script:DockDiscordDragging) { Set-DockDiscordLevelFromMouse $e } })
    $track.Add_MouseLeftButtonUp({
            param($src, $e)
            try {
                $s = $script:SoundSliders[$src.Tag]
                if (-not $s.Dragging) { return }
                $s.Dragging = $false
                $src.ReleaseMouseCapture()
                Set-SoundSliderLevel $s (Get-SoundLevelFromY $e.GetPosition($src).Y $src.Height) $true
            }
            catch { Set-Status $_.Exception.Message }
        })
    $tile.Add_MouseWheel({
            param($src, $e)
            try {
                $s = $script:SoundSliders[$src.Child.Children[2].Tag]
                if (-not $s.Available) { return }
                $step = 5 * [Math]::Sign($e.Delta)
                Set-SoundSliderLevel $s ([Math]::Max(0, [Math]::Min(100, $s.Level + $step))) $true
                $e.Handled = $true
            }
            catch { Set-Status $_.Exception.Message }
        })
    if ($Key -eq 'volume') {
        # The speaker toggles mute; it must not start a drag.
        $icon.Cursor = 'Hand'
        $icon.Tag = 'volume'
        $icon.Add_MouseLeftButtonDown({
                param($src, $e)
                $e.Handled = $true
                try {
                    $s = $script:SoundSliders['volume']
                    if (-not $s.Available) { return }
                    $want = -not $s.Muted
                    if (-not (Set-SoundMute $want)) { Set-Status "Windows wouldn't change the volume."; return }
                    $s.Muted = $want
                    Show-SoundSlider $s
                }
                catch { Set-Status $_.Exception.Message }
            })
        $icon.Add_MouseLeftButtonUp({ param($src, $e) $e.Handled = $true })
    }
    $tile
}

# Redraws a slider from its level.
function Show-SoundSlider($S) {
    $S.Fill.Height = [Math]::Round($script:SoundTrackHeight * $S.Level / 100)
    $S.Pct.Text = if ($S.Available) { "$($S.Level)%" } else { '--' }
    if ($S.Key -eq 'volume') {
        $S.Icon.Text = if ($S.Muted -or $S.Level -eq 0) { [string][char]0xE74F } else { [string][char]0xE767 }
        if ($S.Muted -and $S.Available) { $S.Fill.Opacity = 0.45 } else { $S.Fill.Opacity = 1 }
    }
    $S.Note.Visibility = if ($S.Available) { 'Collapsed' } else { 'Visible' }
    $S.Fill.Visibility = if ($S.Available) { 'Visible' } else { 'Collapsed' }
    $S.Tile.Opacity = if ($S.Available) { 1 } else { 0.55 }
    $S.Tile.Cursor = if ($S.Available) { 'Hand' } else { 'Arrow' }
}

# Moves a slider and, if it isn't too soon after the last time, tells Windows.
function Set-SoundSliderLevel($S, [int]$Level, [bool]$Final) {
    $S.Level = $Level
    if ($S.Key -eq 'volume' -and $Level -gt 0) { $S.Muted = $false }
    Show-SoundSlider $S
    $gap = if ($S.Key -eq 'volume') { 60 } else { 250 }
    if (-not $Final -and $S.Last.ElapsedMilliseconds -lt $gap) { $S.Pending = $true; return }
    $S.Last.Restart()
    $S.Pending = $false
    if ($S.Key -eq 'volume') {
        $wasMuted = $false
        if (-not (Set-SoundVolume $Level)) { Set-Status "Windows wouldn't change the volume."; return }
        if ($Level -gt 0) { [void](Set-SoundMute $false) }
    }
    else {
        if (-not (Set-SoundBrightness $Level $S.Source)) { Set-Status "Windows wouldn't change the brightness." }
    }
}

function New-SoundTiles {
    @((New-SoundSlider 'volume' 'Volume'), (New-SoundSlider 'brightness' 'Brightness'))
}

# Reads both levels again (every few seconds), unless one is being dragged.
function Update-SoundTiles {
    if (-not $script:SoundSliders.ContainsKey('volume')) { return }
    $v = $script:SoundSliders['volume']
    if (-not $v.Dragging) {
        $now = Get-SoundVolume
        if ($now) { $v.Available = $true; $v.Level = [int]$now.Level; $v.Muted = [bool]$now.Muted } else { $v.Available = $false; $v.Level = 0 }
        Show-SoundSlider $v
        if (-not $now) { $v.Note.Text = 'No sound device found' }
    }
    $b = $script:SoundSliders['brightness']
    if (-not $b.Dragging) {
        $now = Get-SoundBrightness
        if ($now) { $b.Available = $true; $b.Level = [int]$now.Level; $b.Source = [string]$now.Source } else { $b.Available = $false; $b.Level = 0 }
        Show-SoundSlider $b
    }
}

# === End widget: volume and brightness =============================================
#
#
#
# === Widget: now playing (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# Media keys as a fallback when Windows won't tell us about the player.
$script:NowPlayingSource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowNowPlaying {
    public static class Keys {
        [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
        public static void Press(byte vk) {
            keybd_event(vk, 0, 0, UIntPtr.Zero);
            keybd_event(vk, 0, 2, UIntPtr.Zero);
        }
    }
}
'@
function Initialize-NowPlayingNative {
    if ('GlowNowPlaying.Keys' -as [type]) { return $true }
    if ($env:OS -ne 'Windows_NT') { return $false }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:NowPlayingSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowNowPlaying-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:NowPlayingSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowNowPlaying.Keys' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:NowPlayingSource; return $true } catch { return $false }
    }
}

# "Spotify.exe", "SpotifyAB.SpotifyMusic_zpdnekdrzrea0!Spotify" -> "Spotify".
function Get-NowPlayingAppName([string]$AppId) {
    if (-not $AppId) { return '' }
    $known = @(
        @('spotify', 'Spotify'), @('msedge', 'Edge'), @('chrome', 'Chrome'), @('firefox', 'Firefox'), @('brave', 'Brave'),
        @('opera', 'Opera'), @('vivaldi', 'Vivaldi'), @('zunemusic', 'Media Player'), @('media.player', 'Media Player'),
        @('zunevideo', 'Movies & TV'), @('itunes', 'iTunes'), @('vlc', 'VLC'), @('foobar', 'foobar2000'),
        @('musicbee', 'MusicBee'), @('tidal', 'TIDAL'), @('deezer', 'Deezer'), @('amazonmusic', 'Amazon Music'),
        @('applemusic', 'Apple Music'), @('groove', 'Groove Music'), @('youtube', 'YouTube'))
    $low = $AppId.ToLowerInvariant()
    foreach ($k in $known) { if ($low.Contains($k[0])) { return $k[1] } }
    $name = $AppId
    if ($name.Contains('!')) { $name = $name.Substring($name.LastIndexOf('!') + 1) }
    $name = $name -replace '\.exe$', ''
    if ($name.Contains('.')) { $name = $name.Substring($name.LastIndexOf('.') + 1) }
    if (-not $name) { return '' }
    $name.Substring(0, 1).ToUpperInvariant() + $name.Substring(1)
}
function Format-NowPlayingTime([double]$Seconds) {
    if ($Seconds -lt 0 -or [double]::IsNaN($Seconds) -or [double]::IsInfinity($Seconds)) { $Seconds = 0 }
    $s = [int][Math]::Floor($Seconds)
    if ($s -ge 3600) { return '{0}:{1:00}:{2:00}' -f [Math]::Floor($s / 3600), [Math]::Floor(($s % 3600) / 60), ($s % 60) }
    '{0}:{1:00}' -f [Math]::Floor($s / 60), ($s % 60)
}
function Get-NowPlayingProgress([double]$Position, [double]$Length) {
    if ($Length -le 0) { return 0.0 }
    [Math]::Max(0.0, [Math]::Min(1.0, $Position / $Length))
}
# What the status command says.
function Get-NowPlayingSummary($Now) {
    if (-not $Now -or -not $Now.Title) { return 'Nothing is playing.' }
    $text = $Now.Title
    if ($Now.Artist) { $text += " - $($Now.Artist)" }
    if ($Now.App) { $text += " ($($Now.App))" }
    $word = if ($Now.Status -eq 'Playing') { 'Playing' } else { 'Paused' }
    "${word}: $text"
}
# Turns a typed action into one we know, or $null.
function ConvertTo-NowPlayingAction([string]$Action) {
    $a = ([string]$Action).Trim().ToLowerInvariant() -replace '[\s_-]', ''
    switch ($a) {
        { $_ -in 'playpause', 'toggle' } { return 'playpause' }
        { $_ -in 'play', 'pause', 'next', 'previous', 'status' } { return $a }
        { $_ -in 'prev', 'back' } { return 'previous' }
        { $_ -in 'skip', 'forward' } { return 'next' }
    }
    $null
}

# Waits for a Windows async call (works from Windows PowerShell 5.1).
function Wait-NowPlayingAsync($Operation, [Type]$ResultType) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $method = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
    $task = $method.MakeGenericMethod($ResultType).Invoke($null, @($Operation))
    if (-not $task.Wait(1500)) { throw 'Windows took too long to answer.' }
    $task.Result
}
function Get-NowPlayingSession {
    $mgrType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
    $mgr = Wait-NowPlayingAsync ($mgrType::RequestAsync()) $mgrType
    if ($mgr) { $mgr.GetCurrentSession() }
}
function Get-NowPlayingArt($Props) {
    if (-not $Props.Thumbnail) { return $null }
    $key = "$($Props.Title)|$($Props.Artist)"
    if ($script:NowPlayingArtKey -eq $key) { return $script:NowPlayingArtImage }
    $script:NowPlayingArtKey = $key
    $script:NowPlayingArtImage = $null
    try {
        $rasType = [Windows.Storage.Streams.IRandomAccessStreamWithContentType, Windows.Storage.Streams, ContentType = WindowsRuntime]
        $ras = Wait-NowPlayingAsync ($Props.Thumbnail.OpenReadAsync()) $rasType
        $stream = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($ras)
        $mem = [IO.MemoryStream]::new()
        $stream.CopyTo($mem)
        $mem.Position = 0
        if ($mem.Length -gt 0) {
            $img = [Windows.Media.Imaging.BitmapImage]::new()
            $img.BeginInit()
            $img.CacheOption = 'OnLoad'
            $img.StreamSource = $mem
            $img.EndInit()
            $img.Freeze()
            $script:NowPlayingArtImage = $img
        }
    }
    catch { Write-Verbose "No cover art: $($_.Exception.Message)" }
    $script:NowPlayingArtImage
}
# What is playing now: @{Title;Artist;App;Status;PositionSeconds;LengthSeconds;Art}, or $null.
function Get-NowPlaying {
    if ($env:OS -ne 'Windows_NT') { return $null }
    try {
        $session = Get-NowPlayingSession
        if (-not $session) { return $null }
        $propType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties, Windows.Media.Control, ContentType = WindowsRuntime]
        $props = Wait-NowPlayingAsync ($session.TryGetMediaPropertiesAsync()) $propType
        $status = [string]$session.GetPlaybackInfo().PlaybackStatus
        $pos = 0.0
        $len = 0.0
        try {
            $tl = $session.GetTimelineProperties()
            $pos = $tl.Position.TotalSeconds
            $len = $tl.EndTime.TotalSeconds - $tl.StartTime.TotalSeconds
            if ($status -eq 'Playing') {
                $pos += [Math]::Max(0, ([DateTimeOffset]::Now - $tl.LastUpdatedTime).TotalSeconds)
            }
        }
        catch { }
        if ($len -gt 0 -and $pos -gt $len) { $pos = $len }
        @{
            Title = [string]$props.Title; Artist = [string]$props.Artist
            App = Get-NowPlayingAppName ([string]$session.SourceAppUserModelId)
            Status = $status; PositionSeconds = $pos; LengthSeconds = $len; Art = (Get-NowPlayingArt $props)
        }
    }
    catch { Write-Verbose "Now playing: $($_.Exception.Message)"; $null }
}
# Sends playpause/play/pause/next/previous to the player. Returns $true if sent.
function Send-NowPlayingAction([string]$Action) {
    if ($env:OS -ne 'Windows_NT') { return $false }
    try {
        $session = Get-NowPlayingSession
        if ($session) {
            $op = switch ($Action) {
                'playpause' { $session.TryTogglePlayPauseAsync() }
                'play' { $session.TryPlayAsync() }
                'pause' { $session.TryPauseAsync() }
                'next' { $session.TrySkipNextAsync() }
                'previous' { $session.TrySkipPreviousAsync() }
            }
            if ($op) { [void](Wait-NowPlayingAsync $op ([bool])); return $true }
        }
    }
    catch { Write-Verbose "Media session failed: $($_.Exception.Message)" }
    # No player Windows can talk to: press the keyboard media keys instead.
    try {
        if (-not (Initialize-NowPlayingNative)) { return $false }
        $vk = switch ($Action) { 'next' { 0xB0 } 'previous' { 0xB1 } default { 0xB3 } }
        [GlowNowPlaying.Keys]::Press([byte]$vk)
        return $true
    }
    catch { return $false }
}
function Invoke-MediaCommand([string]$Action) {
    $act = ConvertTo-NowPlayingAction $Action
    if (-not $act) {
        Write-Warning "Unknown media action '$Action'. Use playpause, play, pause, next, previous or status."
        return 1
    }
    if ($act -eq 'status') {
        Write-Host (Get-NowPlayingSummary (Get-NowPlaying))
        return 0
    }
    if (-not (Send-NowPlayingAction $act)) {
        Write-Warning "Couldn't send '$act' to the media player."
        return 1
    }
    Write-Host "Sent: $act."
    return 0
}

# --- The tile ---
function New-NowPlayingText([double]$Size, [string]$Color, [string]$Weight) {
    $t = [Windows.Controls.TextBlock]::new()
    $t.FontSize = $Size
    $t.TextTrimming = 'CharacterEllipsis'
    if ($Color) { $t.Foreground = ConvertTo-Brush $Color }
    if ($Weight) { $t.FontWeight = $Weight }
    $t
}
function New-NowPlayingButton([string]$Glyph, [double]$Size, [bool]$Solid, [string]$Action) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = $Size
    $b.Height = $Size
    $b.CornerRadius = $Size / 2
    $b.Margin = '8,0'
    $b.Cursor = 'Hand'
    $b.Background = if ($Solid) { ConvertTo-Brush '#F0F0F7' } else { ConvertTo-Brush '#00FFFFFF' }
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = $(if ($Solid) { 22 } else { 18 })
    $g.Foreground = if ($Solid) { ConvertTo-Brush '#1B1B26' } else { ConvertTo-Brush '#FFFFFF' }
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $b.Child = $g
    $b.Tag = $Action
    $b.Add_MouseLeftButtonUp({
            param($src, $e)
            $e.Handled = $true
            Invoke-NowPlayingButton ([string]$src.Tag)
        })
    $b
}
function Invoke-NowPlayingButton([string]$Action) {
    try {
        if (-not (Send-NowPlayingAction $Action)) { Set-Status "Couldn't reach the media player."; return }
        $ui = $script:NowPlayingUi
        # Show the change at once; the next check confirms it.
        if ($Action -eq 'playpause' -and $ui.State) {
            $ui.State.Status = $(if ($ui.State.Status -eq 'Playing') { 'Paused' } else { 'Playing' })
            Set-NowPlayingView $ui.State
        }
        $timer = [Windows.Threading.DispatcherTimer]::new()
        $timer.Interval = [TimeSpan]::FromMilliseconds(700)
        $timer.Add_Tick({ param($src, $e) $src.Stop(); try { Update-NowPlayingTile } catch { } })
        $timer.Start()
    }
    catch { Set-Status $_.Exception.Message }
}
function New-NowPlayingTile {
    $tile = New-TileShell 2
    $tile.Height = 276
    $ui = @{ State = $null; Fetched = [DateTime]::Now }
    $root = [Windows.Controls.StackPanel]::new()

    $top = [Windows.Controls.Grid]::new()
    $c1 = [Windows.Controls.ColumnDefinition]::new()
    $c1.Width = 110
    $c2 = [Windows.Controls.ColumnDefinition]::new()
    $c2.Width = '*'
    [void]$top.ColumnDefinitions.Add($c1)
    [void]$top.ColumnDefinitions.Add($c2)
    $artBox = [Windows.Controls.Border]::new()
    $artBox.Width = 110
    $artBox.Height = 110
    $artBox.CornerRadius = 14
    $artBox.Background = ConvertTo-Brush '#26FFFFFF'
    $artBox.ClipToBounds = $true
    $ui.ArtGlyph = [Windows.Controls.TextBlock]::new()
    $ui.ArtGlyph.Text = [string][char]0xE8D6
    $ui.ArtGlyph.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $ui.ArtGlyph.FontSize = 40
    $ui.ArtGlyph.Foreground = ConvertTo-Brush '#9A9AB0'
    $ui.ArtGlyph.HorizontalAlignment = 'Center'
    $ui.ArtGlyph.VerticalAlignment = 'Center'
    $ui.ArtImage = [Windows.Controls.Image]::new()
    $ui.ArtImage.Stretch = 'UniformToFill'
    $ui.ArtImage.Visibility = 'Collapsed'
    $artGrid = [Windows.Controls.Grid]::new()
    [void]$artGrid.Children.Add($ui.ArtGlyph)
    [void]$artGrid.Children.Add($ui.ArtImage)
    $artBox.Child = $artGrid
    [Windows.Controls.Grid]::SetColumn($artBox, 0)
    [void]$top.Children.Add($artBox)
    $texts = [Windows.Controls.StackPanel]::new()
    $texts.Margin = '12,2,0,0'
    $ui.Title = New-NowPlayingText 15 '' 'Bold'
    $ui.Title.TextWrapping = 'Wrap'
    $ui.Title.TextTrimming = 'None'
    $ui.Title.MaxHeight = 40
    $ui.Artist = New-NowPlayingText 13 '#9A9AB0' ''
    $ui.Artist.Margin = '0,2,0,0'
    $ui.App = New-NowPlayingText 11 '#7E7E96' ''
    $ui.App.Margin = '0,6,0,0'
    foreach ($x in @($ui.Title, $ui.Artist, $ui.App)) { [void]$texts.Children.Add($x) }
    [Windows.Controls.Grid]::SetColumn($texts, 1)
    [void]$top.Children.Add($texts)
    [void]$root.Children.Add($top)

    $ui.TrackWidth = $tile.Width - 34
    $track = [Windows.Controls.Border]::new()
    $track.Height = 6
    $track.CornerRadius = 3
    $track.Margin = '0,18,0,0'
    $track.Background = ConvertTo-Brush '#26FFFFFF'
    $ui.Fill = [Windows.Controls.Border]::new()
    $ui.Fill.CornerRadius = 3
    $ui.Fill.HorizontalAlignment = 'Left'
    $ui.Fill.Width = 0
    $ui.Fill.Background = ConvertTo-Brush '#F0F0F7'
    $track.Child = $ui.Fill
    [void]$root.Children.Add($track)

    $times = [Windows.Controls.Grid]::new()
    $times.Margin = '0,4,0,0'
    $ui.Elapsed = New-NowPlayingText 11 '#7E7E96' ''
    $ui.Total = New-NowPlayingText 11 '#7E7E96' ''
    $ui.Total.HorizontalAlignment = 'Right'
    [void]$times.Children.Add($ui.Elapsed)
    [void]$times.Children.Add($ui.Total)
    [void]$root.Children.Add($times)

    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $row.HorizontalAlignment = 'Center'
    $row.Margin = '0,8,0,0'
    [void]$row.Children.Add((New-NowPlayingButton ([string][char]0xE892) 40 $false 'previous'))
    $ui.PlayButton = New-NowPlayingButton ([string][char]0xE768) 54 $true 'playpause'
    [void]$row.Children.Add($ui.PlayButton)
    [void]$row.Children.Add((New-NowPlayingButton ([string][char]0xE893) 40 $false 'next'))
    [void]$root.Children.Add($row)

    $tile.Child = $root
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $ui.Title; Sub = $ui.Artist; Click = {} }
    $script:NowPlayingUi = $ui
    $script:NowPlayingTile = $tile
    Set-NowPlayingView $null
    # Moves the bar once a second without asking Windows anything.
    $timer = [Windows.Threading.DispatcherTimer]::new()
    $timer.Interval = [TimeSpan]::FromSeconds(1)
    $timer.Add_Tick({
            if ($script:CurrentGroup -eq 'Home' -and $script:Window.IsVisible) { try { Update-NowPlayingProgress } catch { } }
        })
    $timer.Start()
    $script:NowPlayingTimer = $timer
    $tile
}
# Shows what Get-NowPlaying returned (or $null for nothing).
function Set-NowPlayingView($Now) {
    $ui = $script:NowPlayingUi
    if (-not $ui) { return }
    $ui.State = $Now
    $ui.Fetched = [DateTime]::Now
    $has = [bool]($Now -and $Now.Title)
    if ($has) {
        $ui.Title.Text = $Now.Title
        $ui.Artist.Text = $Now.Artist
        $ui.App.Text = $Now.App
        $ui.PlayButton.Child.Text = $(if ($Now.Status -eq 'Playing') { [string][char]0xE769 } else { [string][char]0xE768 })
        if ($Now.Art) {
            $ui.ArtImage.Source = $Now.Art
            $ui.ArtImage.Visibility = 'Visible'
            $ui.ArtGlyph.Visibility = 'Collapsed'
        }
        else {
            $ui.ArtImage.Visibility = 'Collapsed'
            $ui.ArtGlyph.Visibility = 'Visible'
        }
    }
    else {
        $ui.Title.Text = 'Nothing playing'
        $ui.Artist.Text = 'Play something in Spotify, YouTube or any music app'
        $ui.Artist.TextWrapping = 'Wrap'
        $ui.Artist.TextTrimming = 'None'
        $ui.App.Text = ''
        $ui.PlayButton.Child.Text = [string][char]0xE768
        $ui.ArtImage.Visibility = 'Collapsed'
        $ui.ArtGlyph.Visibility = 'Visible'
    }
    if ($has) { $ui.Artist.TextWrapping = 'NoWrap'; $ui.Artist.TextTrimming = 'CharacterEllipsis' }
    Update-NowPlayingProgress
}
function Update-NowPlayingProgress {
    $ui = $script:NowPlayingUi
    if (-not $ui) { return }
    $n = $ui.State
    if (-not $n -or -not $n.Title) {
        $ui.Fill.Width = 0
        $ui.Elapsed.Text = ''
        $ui.Total.Text = ''
        return
    }
    $pos = [double]$n.PositionSeconds
    if ($n.Status -eq 'Playing') { $pos += ([DateTime]::Now - $ui.Fetched).TotalSeconds }
    $len = [double]$n.LengthSeconds
    if ($len -gt 0 -and $pos -gt $len) { $pos = $len }
    $ui.Fill.Width = [Math]::Round($ui.TrackWidth * (Get-NowPlayingProgress $pos $len))
    $ui.Elapsed.Text = Format-NowPlayingTime $pos
    $ui.Total.Text = $(if ($len -gt 0) { Format-NowPlayingTime $len } else { '' })
}
function Update-NowPlayingTile {
    if (-not $script:NowPlayingUi) { return }
    Set-NowPlayingView (Get-NowPlaying)
}
# === End widget: now playing =============================================
#
#
#
# === Widget: calendar and timer (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Two tiles for Home: a month calendar and a timer. The date and timer maths
# is plain PowerShell (testable anywhere); only the alarm touches Windows.
$script:CalendarMonth = $null      # first day of the month on show
$script:CalendarToday = $null      # the date "today" was last drawn for
$script:CalendarCells = @()
$script:CalendarAlarmTimer = $null
$script:CalendarNativeSource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowCalendar {
    [StructLayout(LayoutKind.Sequential)]
    public struct FLASHWINFO {
        public uint cbSize; public IntPtr hwnd; public uint dwFlags; public uint uCount; public uint dwTimeout;
    }
    public static class Win32 {
        [DllImport("user32.dll")] static extern bool FlashWindowEx(ref FLASHWINFO pwfi);
        // Flashes the taskbar button until the window is used (or 5 times).
        public static void Flash(IntPtr hwnd) {
            FLASHWINFO f = new FLASHWINFO();
            f.cbSize = (uint)Marshal.SizeOf(typeof(FLASHWINFO));
            f.hwnd = hwnd; f.dwFlags = 3 | 12; f.uCount = 5; f.dwTimeout = 0;
            FlashWindowEx(ref f);
        }
    }
}
'@

# --- Pure logic -------------------------------------------------------------------
# 42 days (6 weeks) for the month holding $Month, starting on weekday $FirstDay
# (0 = Sunday ... 6 = Saturday).
function Get-CalendarMonthGrid([datetime]$Month, [int]$FirstDay, [datetime]$Today) {
    $first = [datetime]::new($Month.Year, $Month.Month, 1)
    $back = ([int]$first.DayOfWeek - $FirstDay + 7) % 7
    $start = $first.AddDays(-$back)
    for ($i = 0; $i -lt 42; $i++) {
        $d = $start.AddDays($i)
        [pscustomobject]@{ Date = $d; InMonth = ($d.Month -eq $first.Month -and $d.Year -eq $first.Year); IsToday = ($d.Date -eq $Today.Date) }
    }
}
function Step-CalendarMonth([datetime]$Month, [int]$Months) {
    ([datetime]::new($Month.Year, $Month.Month, 1)).AddMonths($Months)
}
# The seven weekday numbers in column order.
function Get-CalendarWeekdayOrder([int]$FirstDay) {
    0..6 | ForEach-Object { ($FirstDay + $_) % 7 }
}
function Format-CalendarTime([double]$Seconds) {
    $s = [int][Math]::Ceiling([Math]::Max(0.0, $Seconds))
    if ($s -ge 3600) { '{0}:{1:00}:{2:00}' -f [int][Math]::Floor($s / 3600), [int][Math]::Floor(($s % 3600) / 60), ($s % 60) }
    else { '{0:00}:{1:00}' -f [int][Math]::Floor($s / 60), ($s % 60) }
}
# Timer state: Idle, Running, Paused or Done. End is when it rings.
function New-CalendarTimerState { @{ State = 'Idle'; Total = 0.0; End = $null; Left = 0.0 } }
function Start-CalendarTimerState($Timer, [double]$Minutes, [datetime]$Now) {
    $Timer.Total = $Minutes * 60
    $Timer.Left = $Timer.Total
    $Timer.End = $Now.AddSeconds($Timer.Total)
    $Timer.State = 'Running'
}
function Suspend-CalendarTimerState($Timer, [datetime]$Now) {
    if ($Timer.State -ne 'Running') { return }
    $Timer.Left = [Math]::Max(0.0, ($Timer.End - $Now).TotalSeconds)
    $Timer.State = 'Paused'
}
function Resume-CalendarTimerState($Timer, [datetime]$Now) {
    if ($Timer.State -ne 'Paused') { return }
    $Timer.End = $Now.AddSeconds($Timer.Left)
    $Timer.State = 'Running'
}
function Stop-CalendarTimerState($Timer) {
    $Timer.State = 'Idle'
    $Timer.Total = 0.0
    $Timer.Left = 0.0
    $Timer.End = $null
}
# Moves a running timer to Done when its time is up. Returns $true that one time.
function Step-CalendarTimerState($Timer, [datetime]$Now) {
    if ($Timer.State -eq 'Running' -and $Now -ge $Timer.End) {
        $Timer.State = 'Done'
        $Timer.Left = 0.0
        return $true
    }
    $false
}
function Get-CalendarTimerLeft($Timer, [datetime]$Now) {
    switch ($Timer.State) {
        'Running' { [Math]::Max(0.0, ($Timer.End - $Now).TotalSeconds) }
        'Paused' { [double]$Timer.Left }
        default { 0.0 }
    }
}
# How much of the timer has gone, 0 to 1.
function Get-CalendarTimerProgress($Timer, [datetime]$Now) {
    if ($Timer.State -eq 'Done') { return 1.0 }
    if ($Timer.State -eq 'Idle' -or $Timer.Total -le 0) { return 0.0 }
    [Math]::Min(1.0, [Math]::Max(0.0, 1.0 - (Get-CalendarTimerLeft $Timer $Now) / $Timer.Total))
}
function Get-CalendarDoneText($Timer) {
    $m = [Math]::Round($Timer.Total / 60, 1)
    "Your $m minute timer is done."
}

# --- Alarm (the only part that needs Windows) -------------------------------------
function Initialize-CalendarNative {
    if ('GlowCalendar.Win32' -as [type]) { return $true }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:CalendarNativeSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowCalendar-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:CalendarNativeSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowCalendar.Win32' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:CalendarNativeSource; return $true } catch { return $false }
    }
}
function Invoke-CalendarSoundOnce {
    $wav = Join-Path $env:SystemRoot 'Media\Alarm01.wav'
    if ($env:SystemRoot -and (Test-Path -LiteralPath $wav)) { ([Media.SoundPlayer]::new($wav)).Play() }
    else { [Media.SystemSounds]::Exclamation.Play() }
}
# Sound a few times and flash the taskbar button. Never throws.
function Invoke-CalendarAlarm([int]$Times = 3) {
    try { Invoke-CalendarSoundOnce } catch { }
    try {
        if ($script:Window -and (Initialize-CalendarNative)) {
            [GlowCalendar.Win32]::Flash([Windows.Interop.WindowInteropHelper]::new($script:Window).Handle)
        }
    }
    catch { }
    if ($Times -gt 1) {
        if ($script:CalendarAlarmTimer) { $script:CalendarAlarmTimer.Stop() }
        $t = [Windows.Threading.DispatcherTimer]::new()
        $t.Interval = [TimeSpan]::FromSeconds(3)
        $t.Tag = $Times - 1
        $t.Add_Tick({
                param($src, $e)
                try { Invoke-CalendarSoundOnce } catch { }
                $src.Tag = $src.Tag - 1
                if ($src.Tag -le 0) { $src.Stop() }
            })
        $t.Start()
        $script:CalendarAlarmTimer = $t
    }
}

# --- Tiles ------------------------------------------------------------------------
function New-CalendarRoundButton([string]$Glyph, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = 26
    $b.Height = 26
    $b.CornerRadius = 13
    $b.Margin = '4,0,0,0'
    $b.Cursor = 'Hand'
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 11
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $b.Child = $g
    $b.Tag = $OnClick
    $b.Add_MouseLeftButtonUp({ param($src, $e) try { & $src.Tag } catch { Set-Status $_.Exception.Message }; $e.Handled = $true })
    $b
}
function Update-CalendarMonthView {
    $fmt = [Globalization.CultureInfo]::CurrentCulture.DateTimeFormat
    $today = Get-Date
    $script:CalendarToday = $today.Date
    $script:CalendarHeader.Text = $script:CalendarMonth.ToString('MMMM yyyy', [Globalization.CultureInfo]::CurrentCulture)
    $grid = @(Get-CalendarMonthGrid $script:CalendarMonth ([int]$fmt.FirstDayOfWeek) $today)
    for ($i = 0; $i -lt 42; $i++) {
        $cell = $script:CalendarCells[$i]
        $g = $grid[$i]
        $cell.Text.Text = [string]$g.Date.Day
        if ($g.IsToday) {
            $cell.Border.Background = ConvertTo-Brush '#F0F0F7'
            $cell.Text.Foreground = ConvertTo-Brush '#14141C'
            $cell.Text.FontWeight = 'SemiBold'
        }
        else {
            $cell.Border.Background = [Windows.Media.Brushes]::Transparent
            $cell.Text.Foreground = if ($g.InMonth) { ConvertTo-Brush '#FFFFFF' } else { ConvertTo-Brush '#7E7E96' }
            $cell.Text.FontWeight = 'Normal'
        }
        $cell.Border.Tag = $g.Date
    }
}
function New-CalendarMonthTile {
    $tile = New-TileShell 2
    $tile.Height = 276
    $tile.Padding = '14,12'
    $fmt = [Globalization.CultureInfo]::CurrentCulture.DateTimeFormat
    $root = [Windows.Controls.StackPanel]::new()
    $head = [Windows.Controls.DockPanel]::new()
    $head.LastChildFill = $false
    $head.Margin = '2,0,0,6'
    $next = New-CalendarRoundButton ([string][char]0xE76C) { $script:CalendarMonth = Step-CalendarMonth $script:CalendarMonth 1; Update-CalendarMonthView }
    $prev = New-CalendarRoundButton ([string][char]0xE76B) { $script:CalendarMonth = Step-CalendarMonth $script:CalendarMonth -1; Update-CalendarMonthView }
    [Windows.Controls.DockPanel]::SetDock($next, 'Right')
    [Windows.Controls.DockPanel]::SetDock($prev, 'Right')
    [void]$head.Children.Add($next)
    [void]$head.Children.Add($prev)
    $script:CalendarHeader = [Windows.Controls.TextBlock]::new()
    $script:CalendarHeader.FontSize = 15
    $script:CalendarHeader.FontWeight = 'Bold'
    $script:CalendarHeader.VerticalAlignment = 'Center'
    $script:CalendarHeader.Cursor = 'Hand'
    $script:CalendarHeader.Add_MouseLeftButtonUp({ $script:CalendarMonth = [datetime]::new((Get-Date).Year, (Get-Date).Month, 1); Update-CalendarMonthView })
    [void]$head.Children.Add($script:CalendarHeader)
    [void]$root.Children.Add($head)
    $days = [Windows.Controls.Primitives.UniformGrid]::new()
    $days.Columns = 7
    $days.Rows = 1
    $days.Height = 16
    foreach ($dow in (Get-CalendarWeekdayOrder ([int]$fmt.FirstDayOfWeek))) {
        $d = [Windows.Controls.TextBlock]::new()
        $d.Text = $fmt.GetAbbreviatedDayName([DayOfWeek]$dow).Substring(0, 1).ToUpper()
        $d.FontSize = 11
        $d.HorizontalAlignment = 'Center'
        $d.Foreground = ConvertTo-Brush '#7E7E96'
        [void]$days.Children.Add($d)
    }
    [void]$root.Children.Add($days)
    $grid = [Windows.Controls.Primitives.UniformGrid]::new()
    $grid.Columns = 7
    $grid.Rows = 6
    $grid.Height = 186
    $grid.Margin = '0,4,0,0'
    $script:CalendarCells = @()
    for ($i = 0; $i -lt 42; $i++) {
        $b = [Windows.Controls.Border]::new()
        $b.Width = 28
        $b.Height = 28
        $b.CornerRadius = 14
        $t = [Windows.Controls.TextBlock]::new()
        $t.FontSize = 12
        $t.HorizontalAlignment = 'Center'
        $t.VerticalAlignment = 'Center'
        $b.Child = $t
        [void]$grid.Children.Add($b)
        $script:CalendarCells += [pscustomobject]@{ Border = $b; Text = $t }
    }
    [void]$root.Children.Add($grid)
    $tile.Child = $root
    $script:CalendarMonth = [datetime]::new((Get-Date).Year, (Get-Date).Month, 1)
    Update-CalendarMonthView
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $script:CalendarHeader; Sub = $null; Click = {} }
    $tile
}
function New-CalendarPill([string]$Text, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.CornerRadius = 14
    $b.Padding = '0,5'
    $b.Margin = '0,0,5,0'
    $b.Cursor = 'Hand'
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Text
    $t.FontSize = 12
    $t.HorizontalAlignment = 'Center'
    $b.Child = $t
    $b.Tag = $OnClick
    $b.Add_MouseLeftButtonUp({ param($src, $e) try { & $src.Tag } catch { Set-Status $_.Exception.Message }; $e.Handled = $true })
    $b
}
# Draws the timer from its state.
function Update-CalendarTimerView {
    $now = Get-Date
    $st = $script:CalendarTimer
    switch ($st.State) {
        'Idle' { $script:CalendarTimerText.Text = 'Pick a time'; $script:CalendarTimerText.FontSize = 26 }
        'Done' { $script:CalendarTimerText.Text = 'Done!'; $script:CalendarTimerText.FontSize = 40 }
        default { $script:CalendarTimerText.Text = Format-CalendarTime (Get-CalendarTimerLeft $st $now); $script:CalendarTimerText.FontSize = 40 }
    }
    $track = $script:CalendarTimerTrack.ActualWidth
    if ($track -le 0) { $track = 250 }
    $script:CalendarTimerFill.Width = [Math]::Round($track * (Get-CalendarTimerProgress $st $now))
    $busy = $st.State -in 'Running', 'Paused'
    $script:CalendarPauseButton.Visibility = if ($busy) { 'Visible' } else { 'Collapsed' }
    $script:CalendarPauseButton.Child.Text = if ($st.State -eq 'Paused') { 'Resume' } else { 'Pause' }
    $script:CalendarCancelButton.Visibility = if ($busy -or $st.State -eq 'Done') { 'Visible' } else { 'Collapsed' }
    $script:CalendarCancelButton.Child.Text = if ($st.State -eq 'Done') { 'Close' } else { 'Cancel' }
}
function Start-CalendarTimer([double]$Minutes) {
    if ($script:CalendarAlarmTimer) { $script:CalendarAlarmTimer.Stop() }
    Start-CalendarTimerState $script:CalendarTimer $Minutes (Get-Date)
    Update-CalendarTimerView
}
function Invoke-CalendarTimerTick {
    try {
        $st = $script:CalendarTimer
        if ($st.State -ne 'Running') { return }
        if (Step-CalendarTimerState $st (Get-Date)) {
            Invoke-CalendarAlarm 3
            Set-Status (Get-CalendarDoneText $st)
        }
        Update-CalendarTimerView
    }
    catch { Write-Verbose "Timer tick failed: $($_.Exception.Message)" }
}
function New-CalendarTimerTile {
    $tile = New-TileShell 2
    $tile.Height = 276
    $script:CalendarTimer = New-CalendarTimerState
    $root = [Windows.Controls.StackPanel]::new()
    $title = [Windows.Controls.StackPanel]::new()
    $title.Orientation = 'Horizontal'
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = [string][char]0xE916
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 16
    $g.VerticalAlignment = 'Center'
    $g.Margin = '0,0,8,0'
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = 'Timer'
    $t.FontSize = 14
    $t.FontWeight = 'SemiBold'
    [void]$title.Children.Add($g)
    [void]$title.Children.Add($t)
    [void]$root.Children.Add($title)
    $script:CalendarTimerText = [Windows.Controls.TextBlock]::new()
    $script:CalendarTimerText.FontFamily = 'Segoe UI Variable Display, Segoe UI'
    $script:CalendarTimerText.FontWeight = 'Light'
    $script:CalendarTimerText.Margin = '0,14,0,10'
    $script:CalendarTimerText.Height = 54
    [void]$root.Children.Add($script:CalendarTimerText)
    $script:CalendarTimerTrack = [Windows.Controls.Border]::new()
    $script:CalendarTimerTrack.Height = 6
    $script:CalendarTimerTrack.CornerRadius = 3
    $script:CalendarTimerTrack.Background = ConvertTo-Brush '#26FFFFFF'
    $script:CalendarTimerFill = [Windows.Controls.Border]::new()
    $script:CalendarTimerFill.CornerRadius = 3
    $script:CalendarTimerFill.HorizontalAlignment = 'Left'
    $script:CalendarTimerFill.Width = 0
    $script:CalendarTimerFill.Background = ConvertTo-Brush '#F0F0F7'
    $script:CalendarTimerTrack.Child = $script:CalendarTimerFill
    [void]$root.Children.Add($script:CalendarTimerTrack)
    $pills = [Windows.Controls.Primitives.UniformGrid]::new()
    $pills.Columns = 6
    $pills.Margin = '0,16,0,0'
    $script:CalendarPills = @()
    foreach ($m in 1, 5, 10, 15, 30, 60) {
        $p = New-CalendarPill ([string]$m) ([scriptblock]::Create("Start-CalendarTimer $m"))
        [void]$pills.Children.Add($p)
        $script:CalendarPills += $p
    }
    [void]$root.Children.Add($pills)
    $cap = [Windows.Controls.TextBlock]::new()
    $cap.Text = 'minutes'
    $cap.FontSize = 11
    $cap.Margin = '0,4,0,0'
    $cap.Foreground = ConvertTo-Brush '#7E7E96'
    [void]$root.Children.Add($cap)
    $row = [Windows.Controls.Primitives.UniformGrid]::new()
    $row.Columns = 2
    $row.Margin = '0,14,0,0'
    $script:CalendarPauseButton = New-CalendarPill 'Pause' {
        if ($script:CalendarTimer.State -eq 'Running') { Suspend-CalendarTimerState $script:CalendarTimer (Get-Date) }
        else { Resume-CalendarTimerState $script:CalendarTimer (Get-Date) }
        Update-CalendarTimerView
    }
    $script:CalendarCancelButton = New-CalendarPill 'Cancel' {
        if ($script:CalendarAlarmTimer) { $script:CalendarAlarmTimer.Stop() }
        Stop-CalendarTimerState $script:CalendarTimer
        Update-CalendarTimerView
    }
    [void]$row.Children.Add($script:CalendarPauseButton)
    [void]$row.Children.Add($script:CalendarCancelButton)
    [void]$root.Children.Add($row)
    $tile.Child = $root
    Update-CalendarTimerView
    # Runs on every page: the time comes from the stored end time, so it stays right.
    $timer = [Windows.Threading.DispatcherTimer]::new()
    $timer.Interval = [TimeSpan]::FromMilliseconds(250)
    $timer.Add_Tick({ Invoke-CalendarTimerTick })
    $timer.Start()
    $script:CalendarTickTimer = $timer
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $t; Sub = $null; Click = {} }
    $tile
}
function New-CalendarTiles {
    @((New-CalendarMonthTile), (New-CalendarTimerTile))
}
# Moves "today" on at midnight.
function Update-CalendarTiles {
    if (-not $script:CalendarHeader) { return }
    if ($script:CalendarToday -and $script:CalendarToday -ne (Get-Date).Date) {
        $wasCurrent = ($script:CalendarMonth.Year -eq $script:CalendarToday.Year -and $script:CalendarMonth.Month -eq $script:CalendarToday.Month)
        if ($wasCurrent) { $script:CalendarMonth = [datetime]::new((Get-Date).Year, (Get-Date).Month, 1) }
        Update-CalendarMonthView
    }
    Update-CalendarTimerView
}

# === End widget: calendar and timer =============================================
#
#
#
# === Widget: app launcher (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Apps and games you can open from the Home page: a search box above a grid of icons.
$script:LauncherApps = @()          # everything found, sorted by name
$script:LauncherScanTime = $null    # when we last looked
$script:LauncherIcons = @{}         # app id -> picture (or $false when it has none)
$script:LauncherLinks = $null       # Start menu shortcut name -> file, built on first use
$script:LauncherBox = $null
$script:LauncherGrid = $null
$script:LauncherShown = @()
$script:LauncherShownKey = ''

# Things in the Start menu that are not apps you would open.
function Test-LauncherJunk([string]$Name, [string]$Id) {
    if (-not $Name -or -not $Id) { return $true }
    if ($Id -match '^[a-z][a-z0-9+.-]*://') { return $true }   # a web link
    if ($Id -match '\.url$') { return $true }
    if ($Name -match '(?i)\b(uninstall|readme|read me|help|website|documentation|release notes|license)\b') { return $true }
    $false
}
# Start menu apps plus games, without junk or doubles. A game wins over an app with the same name.
function Merge-LauncherApps($StartApps, $Games) {
    $seen = @{}
    $out = [Collections.Generic.List[object]]::new()
    foreach ($g in @($Games)) {
        if (-not $g -or -not $g.Name) { continue }
        $key = ([string]$g.Name).ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $folder = ''
        if ($g.PSObject.Properties['Folder']) { $folder = [string]$g.Folder }
        $out.Add([pscustomobject]@{ Name = [string]$g.Name; Id = [string]$g.Launch; Kind = 'game'; Launch = [string]$g.Launch; Folder = $folder })
    }
    foreach ($a in @($StartApps)) {
        if (-not $a) { continue }
        $name = ([string]$a.Name).Trim()
        $id = [string]$a.AppID
        if (Test-LauncherJunk $name $id) { continue }
        $key = $name.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $out.Add([pscustomobject]@{ Name = $name; Id = $id; Kind = 'app'; Launch = ''; Folder = '' })
    }
    @($out | Sort-Object Name)
}
# 0 = name starts with it, 1 = a word starts with it, 2 = contains it, $null = no match.
function Get-LauncherRank([string]$Name, [string]$Query) {
    $n = $Name.ToLowerInvariant()
    $q = $Query.Trim().ToLowerInvariant()
    if (-not $q) { return 0 }
    if ($n.StartsWith($q)) { return 0 }
    if ($n -match ('(^|[^a-z0-9])' + [regex]::Escape($q))) { return 1 }
    if ($n.Contains($q)) { return 2 }
    $null
}
# Apps that match, best first. With no search: most used first, then A to Z.
function Select-LauncherApps($Apps, [string]$Query, $Counts, [int]$Max = 60) {
    if (-not $Counts) { $Counts = @{} }
    $rows = foreach ($a in @($Apps)) {
        $rank = Get-LauncherRank $a.Name $Query
        if ($null -eq $rank) { continue }
        $c = 0
        if ($Counts.ContainsKey($a.Id)) { $c = [int]$Counts[$a.Id] }
        [pscustomobject]@{ App = $a; Rank = $rank; Count = $c; Name = $a.Name }
    }
    @($rows | Sort-Object @{ Expression = 'Rank' }, @{ Expression = 'Count'; Descending = $true }, @{ Expression = 'Name' } |
            Select-Object -First $Max | ForEach-Object { $_.App })
}
function Get-LauncherCountsPath { Join-Path $script:DataDir 'launcher.json' }
# How often each app was opened. A missing or broken file means nobody has opened anything yet.
function Read-LauncherCounts {
    $counts = @{}
    try {
        $path = Get-LauncherCountsPath
        if (Test-Path -LiteralPath $path) {
            $data = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            foreach ($p in $data.PSObject.Properties) { $counts[[string]$p.Name] = [int]$p.Value }
        }
    }
    catch { $counts = @{} }
    $counts
}
function Add-LauncherCount([string]$Id) {
    try {
        $counts = Read-LauncherCounts
        $n = 0
        if ($counts.ContainsKey($Id)) { $n = $counts[$Id] }
        $counts[$Id] = $n + 1
        New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
        ConvertTo-Json -InputObject $counts | Set-Content -LiteralPath (Get-LauncherCountsPath) -Encoding UTF8
    }
    catch { }
}
# Looks at the Start menu and the games Glow knows. Slow (about a second), so use Get-LauncherAppList.
function Get-LauncherApps {
    $start = @()
    if (Get-Command Get-StartApps -ErrorAction SilentlyContinue) {
        try { $start = @(Get-StartApps) } catch { $start = @() }
    }
    $games = @()
    try { $games = @(Get-InstalledGames) } catch { $games = @() }
    Merge-LauncherApps $start $games
}
# The list, looked up at most every few minutes.
function Get-LauncherAppList([switch]$Force) {
    $stale = (-not $script:LauncherScanTime) -or (([datetime]::Now - $script:LauncherScanTime).TotalMinutes -gt 5)
    if ($Force -or $stale) {
        try { $script:LauncherApps = @(Get-LauncherApps) } catch { }
        $script:LauncherScanTime = [datetime]::Now
    }
    @($script:LauncherApps)
}
function Start-LauncherApp($App) {
    if ($App.Kind -eq 'game') { Start-Process $App.Launch }
    else { Start-Process -FilePath 'explorer.exe' -ArgumentList ('shell:AppsFolder\' + $App.Id) }
}
function Open-LauncherApp($App) {
    try {
        Start-LauncherApp $App
        Add-LauncherCount $App.Id
        Set-Status "Opening $($App.Name)..."
    }
    catch { Set-Status "Couldn't open $($App.Name): $($_.Exception.Message)" }
}
# The program file behind a Start menu shortcut with this name ('' when unknown).
function Get-LauncherIconFile($App) {
    if ($App.Kind -eq 'game') { if ($App.Folder) { return (Get-GameIcon $App.Folder) } else { return '' } }
    if ($null -eq $script:LauncherLinks) {
        $script:LauncherLinks = @{}
        $roots = @([Environment]::GetFolderPath('CommonPrograms'), [Environment]::GetFolderPath('Programs')) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
        foreach ($root in $roots) {
            foreach ($f in @(Get-ChildItem -LiteralPath $root -Filter '*.lnk' -Recurse -File -ErrorAction SilentlyContinue)) {
                $k = $f.BaseName.ToLowerInvariant()
                if (-not $script:LauncherLinks.ContainsKey($k)) { $script:LauncherLinks[$k] = $f.FullName }
            }
        }
    }
    $link = $script:LauncherLinks[$App.Name.ToLowerInvariant()]
    if (-not $link) { return '' }
    $target = [string](New-Object -ComObject WScript.Shell).CreateShortcut($link).TargetPath
    if ($target -and (Test-Path -LiteralPath $target)) { $target } else { '' }
}
function Get-LauncherIconImage($App) {
    if ($script:LauncherIcons.ContainsKey($App.Id)) { return $script:LauncherIcons[$App.Id] }
    $img = $false
    try {
        $file = Get-LauncherIconFile $App
        if ($file) {
            Add-Type -AssemblyName System.Drawing
            $icon = [Drawing.Icon]::ExtractAssociatedIcon($file)
            if ($icon) {
                $img = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($icon.Handle, [Windows.Int32Rect]::Empty,
                    [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
                $img.Freeze()
                $icon.Dispose()
            }
        }
    }
    catch { $img = $false }
    $script:LauncherIcons[$App.Id] = $img
    $img
}
function New-LauncherItem($App) {
    $item = [Windows.Controls.StackPanel]::new()
    $item.Width = 84
    $item.Margin = '0,0,0,8'
    $item.Cursor = 'Hand'
    $item.Background = [Windows.Media.Brushes]::Transparent
    $item.ToolTip = $App.Name
    $box = [Windows.Controls.Border]::new()
    $box.Width = 44
    $box.Height = 44
    $box.CornerRadius = 12
    $box.HorizontalAlignment = 'Center'
    $img = Get-LauncherIconImage $App
    if ($img) {
        $pic = [Windows.Controls.Image]::new()
        $pic.Source = $img
        $pic.Width = 28
        $pic.Height = 28
        $box.Background = ConvertTo-Brush '#26FFFFFF'
        $box.Child = $pic
    }
    else {
        $box.Background = $script:Window.FindResource('AccentGlow')
        $letter = [Windows.Controls.TextBlock]::new()
        $letter.Text = ([string]$App.Name).Substring(0, 1).ToUpperInvariant()
        $letter.FontSize = 20
        $letter.FontWeight = 'SemiBold'
        $letter.Foreground = ConvertTo-Brush '#FFFFFF'
        $letter.HorizontalAlignment = 'Center'
        $letter.VerticalAlignment = 'Center'
        $box.Child = $letter
    }
    [void]$item.Children.Add($box)
    $label = [Windows.Controls.TextBlock]::new()
    $label.Text = $App.Name
    $label.FontSize = 11
    $label.Margin = '0,5,0,0'
    $label.TextAlignment = 'Center'
    $label.TextTrimming = 'CharacterEllipsis'
    $label.Foreground = ConvertTo-Brush '#9A9AB0'
    [void]$item.Children.Add($label)
    $item.Tag = $App
    $item.Add_MouseLeftButtonUp({ param($src, $e) Open-LauncherApp $src.Tag })
    $item
}
# Fills the grid for what is typed in the box (only the first 60 matches).
function Update-LauncherGrid {
    if (-not $script:LauncherGrid) { return }
    $query = [string]$script:LauncherBox.Text
    $script:LauncherShown = @(Select-LauncherApps (Get-LauncherAppList) $query (Read-LauncherCounts))
    $key = $query + '|' + (($script:LauncherShown | ForEach-Object { $_.Id }) -join ';')
    if ($key -eq $script:LauncherShownKey) { return }
    $script:LauncherShownKey = $key
    $script:LauncherGrid.Children.Clear()
    foreach ($app in $script:LauncherShown) { [void]$script:LauncherGrid.Children.Add((New-LauncherItem $app)) }
    if (-not $script:LauncherShown.Count) {
        $none = [Windows.Controls.TextBlock]::new()
        $none.Text = if ($query) { "No app called '$query'." } else { 'No apps found.' }
        $none.Foreground = ConvertTo-Brush '#9A9AB0'
        $none.Margin = '4,8,0,0'
        [void]$script:LauncherGrid.Children.Add($none)
    }
}
function New-LauncherTile {
    $tile = New-TileShell 4
    $tile.Height = 300
    $tile.Padding = '16,14,10,6'
    $grid = [Windows.Controls.Grid]::new()
    [void]$grid.RowDefinitions.Add([Windows.Controls.RowDefinition]::new())
    $grid.RowDefinitions[0].Height = 'Auto'
    [void]$grid.RowDefinitions.Add([Windows.Controls.RowDefinition]::new())
    # The search box.
    $search = [Windows.Controls.Border]::new()
    $search.Height = 38
    $search.CornerRadius = 19
    $search.Margin = '0,0,6,10'
    $search.Background = ConvertTo-Brush '#26FFFFFF'
    $row = [Windows.Controls.DockPanel]::new()
    $glyph = [Windows.Controls.TextBlock]::new()
    $glyph.Text = [string][char]0xE721
    $glyph.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $glyph.FontSize = 14
    $glyph.Foreground = ConvertTo-Brush '#9A9AB0'
    $glyph.VerticalAlignment = 'Center'
    $glyph.Margin = '16,0,8,0'
    [Windows.Controls.DockPanel]::SetDock($glyph, 'Left')
    [void]$row.Children.Add($glyph)
    $box = [Windows.Controls.TextBox]::new()
    $box.BorderThickness = 0
    $box.Background = [Windows.Media.Brushes]::Transparent
    $box.Foreground = ConvertTo-Brush '#FFFFFF'
    $box.CaretBrush = ConvertTo-Brush '#FFFFFF'
    $box.FontSize = 14
    $box.VerticalContentAlignment = 'Center'
    $box.Margin = '0,0,12,0'
    $box.ToolTip = 'Search apps and games'
    [void]$row.Children.Add($box)
    $hint = [Windows.Controls.TextBlock]::new()
    $hint.Text = 'Search apps and games'
    $hint.FontSize = 14
    $hint.Foreground = ConvertTo-Brush '#7E7E96'
    $hint.IsHitTestVisible = $false
    $hint.VerticalAlignment = 'Center'
    $hint.Margin = '40,0,0,0'
    $search.Child = $row
    $hintHost = [Windows.Controls.Grid]::new()
    [void]$hintHost.Children.Add($search)
    [void]$hintHost.Children.Add($hint)
    [Windows.Controls.Grid]::SetRow($hintHost, 0)
    [void]$grid.Children.Add($hintHost)
    # The icons.
    $scroll = [Windows.Controls.ScrollViewer]::new()
    $scroll.VerticalScrollBarVisibility = 'Auto'
    $wrap = [Windows.Controls.WrapPanel]::new()
    $scroll.Content = $wrap
    [Windows.Controls.Grid]::SetRow($scroll, 1)
    [void]$grid.Children.Add($scroll)
    $tile.Child = $grid
    $script:LauncherBox = $box
    $script:LauncherGrid = $wrap
    $script:LauncherShownKey = ''
    $box.Tag = $hint
    $box.Add_TextChanged({
            param($src, $e)
            $src.Tag.Visibility = if ($src.Text) { 'Collapsed' } else { 'Visible' }
            try { Update-LauncherGrid } catch { Set-Status $_.Exception.Message }
        })
    $box.Add_PreviewKeyDown({
            param($src, $e)
            if ($e.Key -eq 'Return') {
                if ($script:LauncherShown.Count) { Open-LauncherApp $script:LauncherShown[0] }
                $e.Handled = $true
            }
            elseif ($e.Key -eq 'Escape') { $src.Text = ''; $e.Handled = $true }
        })
    # A mouse wheel over the grid scrolls it, not the page.
    $scroll.Add_PreviewMouseWheel({
            param($src, $e)
            $src.ScrollToVerticalOffset($src.VerticalOffset - $e.Delta / 3)
            $e.Handled = $true
        })
    $tile
}
# Cheap: only looks at the Start menu again every few minutes, and redraws only if something changed.
function Update-LauncherTile {
    if (-not $script:LauncherGrid) { return }
    if ($script:LauncherBox.IsKeyboardFocusWithin -and $script:LauncherBox.Text) { return }
    try { Update-LauncherGrid } catch { }
}
# -ListApps and -Launch on the command line.
function Invoke-LauncherCommand {
    param([switch]$List, [string]$Launch)
    $apps = @(Get-LauncherAppList -Force)
    if ($List) {
        foreach ($a in $apps) { Write-Host "$($a.Name)  ($($a.Kind))" }
        if (-not $apps.Count) { Write-Host 'No apps found.' }
    }
    if ($Launch) {
        $best = @(Select-LauncherApps $apps $Launch (Read-LauncherCounts) 1)
        if (-not $best.Count) { Write-Warning "No app called '$Launch'."; return 1 }
        try { Start-LauncherApp $best[0] }
        catch { Write-Warning "Couldn't open $($best[0].Name): $($_.Exception.Message)"; return 1 }
        Add-LauncherCount $best[0].Id
        Write-Host "Opening $($best[0].Name)."
    }
    0
}

# === End widget: app launcher =============================================
#
#
#
# --- Glow's own theme card -------------------------------------------------------------
function New-ThemeCard {
    param($Window)
    $shell = New-CardShell "Glow's theme" "How Glow itself looks. Sunset glass is warm amber glass over your own wallpaper; Night is the dark purple look. Glow opens again in the new theme. Your Windows look doesn't change: for that, pick the Sunset glass look above."
    $buttons = @()
    foreach ($th in $script:GlowThemes) {
        $b = New-SmallButton $Window $(if ($th.Id -eq $script:UiTheme) { "$($th.Name) (now)" } else { $th.Name })
        $b.Tag = $th.Id
        $b.IsEnabled = $th.Id -ne $script:UiTheme
        $b.Add_Click({
                param($src, $e)
                try { Set-GlowTheme ([string]$src.Tag); Restart-GlowExtrasForTheme; Restart-Glow }
                catch { Set-Status "Couldn't change the theme: $($_.Exception.Message)" }
            })
        $buttons += $b
    }
    [void]$shell.Panel.Children.Add((New-CardRow $buttons))
    $script:ThemeButtons = $buttons
    $shell.Card
}

# === Widget: network and bluetooth (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Wi-Fi, Bluetooth and Settings tiles for Home, and the -Bluetooth command.

# Reads the output of "netsh wlan show interfaces". Pure, so it can be tested
# anywhere. Returns Present (is there a Wi-Fi adapter), Connected, Ssid, Signal.
function ConvertFrom-NetworkNetsh([string]$Text) {
    $r = [pscustomobject]@{ Present = $false; Connected = $false; Ssid = ''; Signal = 0 }
    if (-not $Text -or $Text -match 'no wireless interface') { return $r }
    $r.Present = $true
    foreach ($line in ($Text -split "`r?`n")) {
        # "SSID" lines only; "BSSID" is the access point's address.
        if ($line -match '^\s*SSID\s*:\s*(.*?)\s*$') { $r.Ssid = $Matches[1] }
        elseif ($line -match '^\s*Signal\s*:\s*(\d+)\s*%') { $r.Signal = [int]$Matches[1] }
        elseif ($line -match '^\s*State\s*:\s*(.*?)\s*$') { $r.Connected = ($Matches[1] -eq 'connected') }
    }
    if (-not $r.Connected) { $r.Ssid = ''; $r.Signal = 0 }
    $r
}
function Get-NetworkWifi {
    try {
        if (-not (Get-Command netsh.exe -ErrorAction SilentlyContinue)) { return (ConvertFrom-NetworkNetsh '') }
        ConvertFrom-NetworkNetsh ((& netsh.exe wlan show interfaces 2>&1) | Out-String)
    } catch { ConvertFrom-NetworkNetsh '' }
}
# Is a cable (or any non Wi-Fi adapter) connected?
function Get-NetworkWired {
    try {
        $up = @(Get-NetAdapter -Physical -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' -and $_.PhysicalMediaType -notlike '*802.11*' -and $_.PhysicalMediaType -notlike '*Native 802*' -and $_.PhysicalMediaType -notlike '*Bluetooth*' })
        $up.Count -gt 0
    } catch { $false }
}
function Get-NetworkWinRtTask($Operation, [Type]$ResultType) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $asTask = @([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
            $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    $task = $asTask.MakeGenericMethod($ResultType).Invoke($null, @($Operation))
    if (-not $task.Wait(5000)) { throw 'Windows took too long to answer.' }
    $task.Result
}
function Get-NetworkBluetoothRadio {
    [void][Windows.Devices.Radios.Radio, Windows.System.Devices, ContentType = WindowsRuntime]
    $radios = Get-NetworkWinRtTask ([Windows.Devices.Radios.Radio]::GetRadiosAsync()) ([System.Collections.Generic.IReadOnlyList[Windows.Devices.Radios.Radio]])
    @($radios | Where-Object { [string]$_.Kind -eq 'Bluetooth' })[0]
}
# 'on', 'off' or 'none' (no Bluetooth on this PC).
function Get-NetworkBluetooth {
    try {
        if ($PSVersionTable.PSVersion.Major -ge 6 -and -not $IsWindows) { return 'none' }
        $radio = Get-NetworkBluetoothRadio
        if (-not $radio) { return 'none' }
        if ([string]$radio.State -eq 'On') { 'on' } else { 'off' }
    } catch { 'none' }
}
# Returns $true when it worked.
function Set-NetworkBluetooth([bool]$On) {
    try {
        $radio = Get-NetworkBluetoothRadio
        if (-not $radio) { return $false }
        $state = if ($On) { [Windows.Devices.Radios.RadioState]::On } else { [Windows.Devices.Radios.RadioState]::Off }
        $res = Get-NetworkWinRtTask ($radio.SetStateAsync($state)) ([Windows.Devices.Radios.RadioAccessStatus])
        [string]$res -eq 'Allowed'
    } catch { $false }
}

# What the Wi-Fi tile says: Lit, Title, Sub.
function Get-NetworkWifiText($Wifi, [bool]$Wired) {
    if ($Wifi.Connected) {
        $title = if ($Wifi.Ssid) { $Wifi.Ssid } else { 'Wi-Fi' }
        return @{ Lit = $true; Glyph = [string][char]0xE701; Title = $title; Sub = ('Wi-Fi - {0}%' -f $Wifi.Signal) }
    }
    if ($Wired) { return @{ Lit = $true; Glyph = [string][char]0xE839; Title = 'Ethernet'; Sub = 'Connected' } }
    @{ Lit = $false; Glyph = [string][char]0xE701; Title = 'Wi-Fi'; Sub = 'Not connected' }
}
function Get-NetworkBluetoothText([string]$State) {
    switch ($State) {
        'on' { @{ Lit = $true; Sub = 'On' } }
        'off' { @{ Lit = $false; Sub = 'Off' } }
        default { @{ Lit = $false; Sub = 'Not on this PC' } }
    }
}
function Open-NetworkSettings([string]$Uri, [string]$Fallback) {
    try { Start-Process $Uri } catch {
        if ($Fallback) { try { Start-Process $Fallback } catch { Set-Status "Couldn't open Windows settings: $($_.Exception.Message)" } }
        else { Set-Status "Couldn't open Windows settings: $($_.Exception.Message)" }
    }
}

function New-NetworkTiles {
    $script:NetworkWifiTile = New-Tile ([string][char]0xE701) 'Wi-Fi' 'Checking...' {
        Open-NetworkSettings 'ms-availablenetworks:' 'ms-settings:network-wifi'
    }
    $script:NetworkBluetoothTile = New-Tile ([string][char]0xE702) 'Bluetooth' 'Checking...' {
        param($tile)
        $now = Get-NetworkBluetooth
        if ($now -eq 'none' -or -not (Set-NetworkBluetooth ($now -ne 'on'))) {
            Open-NetworkSettings 'ms-settings:bluetooth' ''
        }
        Update-NetworkTiles
    }
    $settings = New-Tile ([string][char]0xE713) 'Settings' 'Windows settings' { Open-NetworkSettings 'ms-settings:' '' }
    $script:NetworkSettingsTile = $settings
    Update-NetworkTiles
    @($script:NetworkWifiTile, $script:NetworkBluetoothTile, $settings)
}
function Update-NetworkTiles {
    if (-not (Get-Variable NetworkWifiTile -Scope Script -ErrorAction SilentlyContinue) -or -not $script:NetworkWifiTile) { return }
    $w = Get-NetworkWifiText (Get-NetworkWifi) (Get-NetworkWired)
    $script:NetworkWifiTile.Tag.Icon.Child.Text = $w.Glyph
    $script:NetworkWifiTile.Tag.Title.Text = $w.Title
    Set-TileOn $script:NetworkWifiTile $w.Lit $w.Sub
    $b = Get-NetworkBluetoothText (Get-NetworkBluetooth)
    Set-TileOn $script:NetworkBluetoothTile $b.Lit $b.Sub
}

# -Bluetooth on|off|status: also says which Wi-Fi network is in use.
function Invoke-NetworkCommand([string]$Bluetooth) {
    try {
        $what = $Bluetooth.Trim().ToLower()
        if ($what -notin 'on', 'off', 'status') { Write-Warning "Say -Bluetooth on, off or status (not '$Bluetooth')."; return 1 }
        $code = 0
        if ($what -ne 'status') {
            if ((Get-NetworkBluetooth) -eq 'none') { Write-Warning 'There is no Bluetooth on this PC.'; $code = 1 }
            elseif (-not (Set-NetworkBluetooth ($what -eq 'on'))) { Write-Warning "Couldn't switch Bluetooth $what. Try it in Windows settings."; $code = 1 }
        }
        $wifi = Get-NetworkWifi
        if ($wifi.Connected) { Write-Host ('Wi-Fi: {0} ({1}%)' -f $(if ($wifi.Ssid) { $wifi.Ssid } else { 'connected' }), $wifi.Signal) }
        else { Write-Host 'Wi-Fi: not connected' }
        $bt = Get-NetworkBluetooth
        Write-Host ('Bluetooth: ' + $(if ($bt -eq 'none') { 'not on this PC' } else { $bt }))
        $code
    } catch { Write-Warning "Network: $($_.Exception.Message)"; 1 }
}

# === End widget: network and bluetooth =============================================
#
#
#
# === Widget: quick actions (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# The quick actions row on Home: screenshot, lock, sleep, restart, shut down.
# Every real OS call goes through Invoke-QuickActionsRun so tests can stub it.
$script:QuickActionsList = @(
    @{ Id = 'screenshot'; Label = 'Screenshot'; Glyph = 0xE722; Ask = $false }
    @{ Id = 'lock'; Label = 'Lock'; Glyph = 0xE72E; Ask = $false }
    @{ Id = 'sleep'; Label = 'Sleep'; Glyph = 0xE708; Ask = $true }
    @{ Id = 'restart'; Label = 'Restart'; Glyph = 0xE777; Ask = $true }
    @{ Id = 'shutdown'; Label = 'Shut down'; Glyph = 0xE7E8; Ask = $true }
)

# Turns what a person typed into an action id, or $null.
function ConvertTo-QuickActionsId([string]$Text) {
    $t = ($Text -replace '[\s_-]+', '').ToLowerInvariant()
    if (@('screenshot', 'lock', 'sleep', 'restart', 'shutdown') -contains $t) { return $t }
    $null
}

function Initialize-QuickActionsNative {
    if ('GlowQuickActions.Power' -as [type]) { return $true }
    try {
        Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
namespace GlowQuickActions {
    public static class Power {
        [DllImport("powrprof.dll", SetLastError = true)]
        public static extern bool SetSuspendState(bool hibernate, bool force, bool disableWakeEvent);
    }
}
'@
        return $true
    }
    catch { return $false }
}

# The one place that really does something to the PC.
function Invoke-QuickActionsRun([string]$Action) {
    switch ($Action) {
        'screenshot' {
            try { Start-Process 'ms-screenclip:' -ErrorAction Stop }
            catch { Start-Process 'SnippingTool.exe' -ArgumentList '/clip' }
        }
        'lock' { Start-Process 'rundll32.exe' -ArgumentList 'user32.dll,LockWorkStation' }
        'sleep' {
            if (-not (Initialize-QuickActionsNative)) { throw 'Sleep is not available on this PC.' }
            [void][GlowQuickActions.Power]::SetSuspendState($false, $false, $false)
        }
        'restart' { Start-Process 'shutdown.exe' -ArgumentList '/r /t 0' -WindowStyle Hidden }
        'shutdown' { Start-Process 'shutdown.exe' -ArgumentList '/s /t 0' -WindowStyle Hidden }
        default { throw "Unknown action: $Action" }
    }
}

# Does one action. $Confirm asks first for sleep, restart and shut down.
# Returns $true when it ran.
function Invoke-PowerAction {
    param([string]$Action, [bool]$Confirm = $true)
    $id = ConvertTo-QuickActionsId $Action
    if (-not $id) { throw "Unknown action: $Action" }
    $def = @($script:QuickActionsList | Where-Object { $_.Id -eq $id })[0]
    if ($Confirm -and $def.Ask) {
        $what = @{ sleep = 'Put the PC to sleep'; restart = 'Restart the PC'; shutdown = 'Shut down the PC' }[$id]
        $text = "$what now?"
        $pending = 0
        try { $pending = [int](Get-PendingCount) } catch { $pending = 0 }
        if ($pending -gt 0) { $text += " You have Glow changes you haven't applied yet." }
        if (-not (Confirm-Glow $text $def.Label)) { return $false }
    }
    Invoke-QuickActionsRun $id
    $true
}

function Invoke-PowerCommand {
    param([string]$Action)
    $id = ConvertTo-QuickActionsId $Action
    if (-not $id) {
        Write-Warning "Don't know '$Action'. Use one of: screenshot, lock, sleep, restart, shutdown."
        return 1
    }
    try { [void](Invoke-PowerAction -Action $id -Confirm $false) }
    catch { Write-Warning $_.Exception.Message; return 1 }
    Write-Host "Done: $id."
    return 0
}

function New-QuickActionsTile {
    $tile = New-TileShell 4
    $tile.Height = 104
    $tile.Padding = '16,10'
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $row.HorizontalAlignment = 'Center'
    $buttons = @()
    foreach ($def in $script:QuickActionsList) {
        $cell = [Windows.Controls.StackPanel]::new()
        $cell.Width = 100
        $cell.Cursor = 'Hand'
        $circle = [Windows.Controls.Border]::new()
        $circle.Width = 48
        $circle.Height = 48
        $circle.CornerRadius = 24
        $circle.Background = ConvertTo-Brush '#26FFFFFF'
        $g = [Windows.Controls.TextBlock]::new()
        $g.Text = [string][char]$def.Glyph
        $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
        $g.FontSize = 18
        $g.Foreground = ConvertTo-Brush '#FFFFFF'
        $g.HorizontalAlignment = 'Center'
        $g.VerticalAlignment = 'Center'
        $circle.Child = $g
        $lab = [Windows.Controls.TextBlock]::new()
        $lab.Text = $def.Label
        $lab.FontSize = 11
        $lab.Margin = '0,4,0,0'
        $lab.HorizontalAlignment = 'Center'
        $lab.Foreground = ConvertTo-Brush '#9A9AB0'
        [void]$cell.Children.Add($circle)
        [void]$cell.Children.Add($lab)
        $cell.Tag = [pscustomobject]@{ Id = $def.Id; Circle = $circle }
        $cell.Add_MouseEnter({ param($s, $e) $s.Tag.Circle.Background = ConvertTo-Brush '#40FFFFFF' })
        $cell.Add_MouseLeave({ param($s, $e) $s.Tag.Circle.Background = ConvertTo-Brush '#26FFFFFF' })
        $cell.Add_MouseLeftButtonUp({
                param($s, $e)
                try {
                    $ran = Invoke-PowerAction -Action $s.Tag.Id
                    if ($ran -and $s.Tag.Id -eq 'screenshot') { Set-Status 'Pick an area to copy, or press Esc.' }
                }
                catch { Set-Status $_.Exception.Message }
            })
        [void]$row.Children.Add($cell)
        $buttons += $cell
    }
    $tile.Child = $row
    $title = [Windows.Controls.TextBlock]::new()
    $title.Text = 'Quick actions'
    $tile.Tag = [pscustomobject]@{ Title = $title; Buttons = $buttons }
    $tile
}

# === End widget: quick actions =============================================
#
#
#
# === Widget: microphone (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# Native code for the microphone: the default capture device's volume and mute
# (Core Audio), and bringing a window to the front. Compiled on first use.
$script:MicNativeSource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowMic {
    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMicEnumerator {
        int EnumAudioEndpoints(int dataFlow, int stateMask, out IntPtr devices);
        int GetDefaultAudioEndpoint(int dataFlow, int role, out IMicDevice device);
    }
    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMicDevice {
        int Activate(ref Guid iid, int context, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
        int OpenPropertyStore(int access, out IMicPropertyStore store);
    }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMicPropertyStore {
        int GetCount(out int count);
        int GetAt(int index, out PropKey key);
        int GetValue(ref PropKey key, out PropVar value);
    }
    [StructLayout(LayoutKind.Sequential)]
    struct PropKey { public Guid fmtid; public int pid; }
    [StructLayout(LayoutKind.Sequential)]
    struct PropVar { public ushort vt; public ushort r1; public ushort r2; public ushort r3; public IntPtr p; public IntPtr p2; }
    [ComImport, Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMicVolume {
        int RegisterControlChangeNotify(IntPtr notify);
        int UnregisterControlChangeNotify(IntPtr notify);
        int GetChannelCount(out int count);
        int SetMasterVolumeLevel(float level, ref Guid ctx);
        int SetMasterVolumeLevelScalar(float level, ref Guid ctx);
        int GetMasterVolumeLevel(out float level);
        int GetMasterVolumeLevelScalar(out float level);
        int SetChannelVolumeLevel(int channel, float level, ref Guid ctx);
        int SetChannelVolumeLevelScalar(int channel, float level, ref Guid ctx);
        int GetChannelVolumeLevel(int channel, out float level);
        int GetChannelVolumeLevelScalar(int channel, out float level);
        int SetMute([MarshalAs(UnmanagedType.Bool)] bool mute, ref Guid ctx);
        int GetMute([MarshalAs(UnmanagedType.Bool)] out bool mute);
    }
    public static class Mic {
        [DllImport("ole32.dll")] static extern int PropVariantClear(ref PropVar v);
        static IMicDevice Device() {
            Type t = Type.GetTypeFromCLSID(new Guid("BCDE0395-E52F-467C-8E3D-C4579291692E"));
            IMicEnumerator e = (IMicEnumerator)Activator.CreateInstance(t);
            IMicDevice d;
            if (e.GetDefaultAudioEndpoint(1, 2, out d) != 0 || d == null) {
                if (e.GetDefaultAudioEndpoint(1, 0, out d) != 0) return null;
            }
            return d;
        }
        static IMicVolume Volume(IMicDevice d) {
            Guid iid = new Guid("5CDF2C82-841E-4546-9722-0CF74078229A");
            object o;
            if (d.Activate(ref iid, 23, IntPtr.Zero, out o) != 0) return null;
            return (IMicVolume)o;
        }
        static string FriendlyName(IMicDevice d) {
            try {
                IMicPropertyStore s;
                if (d.OpenPropertyStore(0, out s) != 0) return "";
                PropKey k = new PropKey();
                k.fmtid = new Guid("A45C254E-DF1C-4EFD-8020-67D146A850E0");
                k.pid = 14;
                PropVar v;
                if (s.GetValue(ref k, out v) != 0) return "";
                string name = v.vt == 31 ? Marshal.PtrToStringUni(v.p) : "";
                PropVariantClear(ref v);
                return name ?? "";
            } catch { return ""; }
        }
        // Returns null when there is no microphone, else { name, muted (0/1), level (0-100) }.
        public static string[] Read() {
            IMicDevice d = Device();
            if (d == null) return null;
            IMicVolume v = Volume(d);
            if (v == null) return null;
            bool muted; float level;
            v.GetMute(out muted);
            v.GetMasterVolumeLevelScalar(out level);
            return new string[] { FriendlyName(d), muted ? "1" : "0", ((int)Math.Round(level * 100)).ToString() };
        }
        public static bool SetMute(bool mute) {
            IMicDevice d = Device(); if (d == null) return false;
            IMicVolume v = Volume(d); if (v == null) return false;
            Guid g = Guid.Empty;
            return v.SetMute(mute, ref g) == 0;
        }
        public static bool SetLevel(int percent) {
            IMicDevice d = Device(); if (d == null) return false;
            IMicVolume v = Volume(d); if (v == null) return false;
            Guid g = Guid.Empty;
            return v.SetMasterVolumeLevelScalar(Math.Max(0, Math.Min(100, percent)) / 100f, ref g) == 0;
        }
    }
    public static class Win {
        [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
        [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
        public static void Front(IntPtr h) { ShowWindow(h, 9); SetForegroundWindow(h); }
    }
}
'@

function Initialize-MicNative {
    if ('GlowMic.Mic' -as [type]) { return $true }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:MicNativeSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowMic-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:MicNativeSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowMic.Mic' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:MicNativeSource; return $true } catch { return $false }
    }
}

# The default microphone: @{ Present; Name; Muted; Level 0-100 }.
function Get-MicState {
    $none = @{ Present = $false; Name = ''; Muted = $false; Level = 0 }
    try {
        if (-not (Initialize-MicNative)) { return $none }
        $r = [GlowMic.Mic]::Read()
        if (-not $r) { return $none }
        $level = 0
        [void][int]::TryParse([string]$r[2], [ref]$level)
        return @{ Present = $true; Name = [string]$r[0]; Muted = ([string]$r[1] -eq '1'); Level = $level }
    }
    catch { return $none }
}
function Set-MicMute([bool]$Muted) {
    try { return ((Initialize-MicNative) -and [GlowMic.Mic]::SetMute($Muted)) } catch { return $false }
}
function Set-MicLevel([int]$Level) {
    try { return ((Initialize-MicNative) -and [GlowMic.Mic]::SetLevel([Math]::Max(0, [Math]::Min(100, $Level)))) } catch { return $false }
}

# Chat and meeting apps worth a shortcut: process names to the name people know.
$script:MicCallApps = @(
    @{ Name = 'Discord'; Processes = @('Discord') }
    @{ Name = 'Teams'; Processes = @('ms-teams', 'Teams') }
    @{ Name = 'Zoom'; Processes = @('Zoom') }
    @{ Name = 'Slack'; Processes = @('slack') }
)
# Picks the first known call app among the running process names, or $null.
function Select-MicCallApp([string[]]$ProcessNames) {
    foreach ($app in $script:MicCallApps) {
        foreach ($p in $app.Processes) {
            if (@($ProcessNames) -contains $p) { return $app.Name }
        }
    }
    $null
}
function Get-MicCallApp {
    try { Select-MicCallApp @(Get-Process -ErrorAction Stop | ForEach-Object { $_.ProcessName }) } catch { $null }
}
# Brings the call app's main window to the front. Returns $true if it found one.
function Show-MicCallApp([string]$App) {
    try {
        $names = @($script:MicCallApps | Where-Object { $_.Name -eq $App } | ForEach-Object { $_.Processes })
        $p = @(Get-Process -ErrorAction Stop | Where-Object { $names -contains $_.ProcessName -and $_.MainWindowHandle -ne [IntPtr]::Zero }) | Select-Object -First 1
        if (-not $p -or -not (Initialize-MicNative)) { return $false }
        [GlowMic.Win]::Front($p.MainWindowHandle)
        return $true
    }
    catch { return $false }
}

# Reads what -Mic asked for: mute, unmute, toggle, status or a level 0 to 100.
function ConvertTo-MicRequest([string]$Text) {
    $t = ([string]$Text).Trim().TrimEnd('%').ToLowerInvariant()
    if ($t -in 'mute', 'unmute', 'toggle', 'status') { return @{ Kind = $t } }
    $n = 0
    if ([int]::TryParse($t, [ref]$n) -and $n -ge 0 -and $n -le 100) { return @{ Kind = 'level'; Level = $n } }
    $null
}
function Format-MicStatus($State) {
    if (-not $State.Present) { return 'No microphone found.' }
    if ($State.Muted) { return 'Microphone: muted' }
    'Microphone: {0}% (on)' -f $State.Level
}

function Invoke-MicCommand {
    param([string]$Mic)
    $req = ConvertTo-MicRequest $Mic
    if (-not $req) { Write-Warning 'Use -Mic mute, unmute, toggle, status or a number from 0 to 100.'; return 1 }
    $state = Get-MicState
    if (-not $state.Present) { Write-Host (Format-MicStatus $state); return 1 }
    $ok = $true
    switch ($req.Kind) {
        'mute' { $ok = Set-MicMute $true }
        'unmute' { $ok = Set-MicMute $false }
        'toggle' { $ok = Set-MicMute (-not $state.Muted) }
        'level' { $ok = Set-MicLevel $req.Level }
    }
    if (-not $ok) { Write-Warning 'Could not change the microphone.'; return 1 }
    if ($req.Kind -ne 'status') { $state = Get-MicState }
    Write-Host (Format-MicStatus $state)
    return 0
}

# --- The tile ---------------------------------------------------------------
function New-MicButton([string]$Glyph, [string]$Text) {
    $b = [Windows.Controls.Border]::new()
    $b.Height = 56
    $b.CornerRadius = 18
    $b.Cursor = 'Hand'
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $sp = [Windows.Controls.StackPanel]::new()
    $sp.VerticalAlignment = 'Center'
    $sp.HorizontalAlignment = 'Center'
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 16
    $g.HorizontalAlignment = 'Center'
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Text
    $t.FontSize = 12
    $t.FontWeight = 'SemiBold'
    $t.HorizontalAlignment = 'Center'
    $t.Margin = '0,3,0,0'
    [void]$sp.Children.Add($g)
    [void]$sp.Children.Add($t)
    $b.Child = $sp
    $b.Tag = [pscustomobject]@{ Glyph = $g; Text = $t }
    $b
}

function Set-MicLevelFill([int]$Level) {
    if (-not $script:MicTile) { return }
    $script:MicSliderLevel = $Level
    $script:MicPercent.Text = "$Level%"
    $w = [Math]::Max(0, $script:MicTrack.ActualWidth)
    $script:MicFill.Width = [Math]::Round($w * $Level / 100)
}

function New-MicTile {
    $tile = New-TileShell 2
    $tile.Height = 276
    $tile.Padding = '16,14'
    $grid = [Windows.Controls.Grid]::new()
    foreach ($h in 'Auto', '*', 'Auto') {
        $row = [Windows.Controls.RowDefinition]::new()
        $row.Height = $h
        [void]$grid.RowDefinitions.Add($row)
    }
    # Top: which app, or the microphone's name.
    $head = [Windows.Controls.StackPanel]::new()
    $script:MicTitle = [Windows.Controls.TextBlock]::new()
    $script:MicTitle.FontSize = 15
    $script:MicTitle.FontWeight = 'SemiBold'
    $script:MicTitle.TextTrimming = 'CharacterEllipsis'
    $script:MicSub = [Windows.Controls.TextBlock]::new()
    $script:MicSub.FontSize = 12
    $script:MicSub.Foreground = ConvertTo-Brush '#9A9AB0'
    $script:MicSub.TextTrimming = 'CharacterEllipsis'
    [void]$head.Children.Add($script:MicTitle)
    [void]$head.Children.Add($script:MicSub)
    [Windows.Controls.Grid]::SetRow($head, 0)
    [void]$grid.Children.Add($head)
    # Middle: big buttons.
    $buttons = [Windows.Controls.Grid]::new()
    $buttons.VerticalAlignment = 'Center'
    foreach ($i in 1..2) {
        $col = [Windows.Controls.ColumnDefinition]::new()
        $col.Width = '*'
        [void]$buttons.ColumnDefinitions.Add($col)
    }
    $script:MicMuteButton = New-MicButton ([string][char]0xE720) 'Mute mic'
    $script:MicBackButton = New-MicButton ([string][char]0xE717) 'Back to call'
    $script:MicBackButton.Margin = '6,0,0,0'
    $script:MicBackButton.Visibility = 'Collapsed'
    [Windows.Controls.Grid]::SetColumn($script:MicMuteButton, 0)
    [Windows.Controls.Grid]::SetColumn($script:MicBackButton, 1)
    [void]$buttons.Children.Add($script:MicMuteButton)
    [void]$buttons.Children.Add($script:MicBackButton)
    [Windows.Controls.Grid]::SetRow($buttons, 1)
    [void]$grid.Children.Add($buttons)
    # Bottom: the slider and its caption.
    $bottom = [Windows.Controls.StackPanel]::new()
    $script:MicTrack = [Windows.Controls.Border]::new()
    $script:MicTrack.Height = 22
    $script:MicTrack.CornerRadius = 11
    $script:MicTrack.Background = ConvertTo-Brush '#26FFFFFF'
    $script:MicTrack.Cursor = 'Hand'
    $over = [Windows.Controls.Grid]::new()
    $script:MicFill = [Windows.Controls.Border]::new()
    $script:MicFill.CornerRadius = 11
    $script:MicFill.HorizontalAlignment = 'Left'
    $script:MicFill.Width = 0
    $script:MicFill.Background = ConvertTo-Brush '#F0F0F7'
    [void]$over.Children.Add($script:MicFill)
    $icon = [Windows.Controls.TextBlock]::new()
    $icon.Text = [string][char]0xE720
    $icon.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $icon.FontSize = 12
    $icon.Margin = '8,0,0,0'
    $icon.VerticalAlignment = 'Center'
    $icon.HorizontalAlignment = 'Left'
    $icon.Foreground = ConvertTo-Brush '#7E7E96'
    $icon.IsHitTestVisible = $false
    [void]$over.Children.Add($icon)
    $script:MicPercent = [Windows.Controls.TextBlock]::new()
    $script:MicPercent.FontSize = 11
    $script:MicPercent.FontWeight = 'SemiBold'
    $script:MicPercent.Margin = '0,0,10,0'
    $script:MicPercent.VerticalAlignment = 'Center'
    $script:MicPercent.HorizontalAlignment = 'Right'
    $script:MicPercent.Foreground = ConvertTo-Brush '#7E7E96'
    $script:MicPercent.IsHitTestVisible = $false
    [void]$over.Children.Add($script:MicPercent)
    $script:MicTrack.Child = $over
    $cap = [Windows.Controls.TextBlock]::new()
    $cap.Text = 'Microphone volume'
    $cap.FontSize = 11
    $cap.Margin = '2,6,0,0'
    $cap.Foreground = ConvertTo-Brush '#9A9AB0'
    [void]$bottom.Children.Add($script:MicTrack)
    [void]$bottom.Children.Add($cap)
    [Windows.Controls.Grid]::SetRow($bottom, 2)
    [void]$grid.Children.Add($bottom)
    $tile.Child = $grid
    $tile.Tag = [pscustomobject]@{ Icon = $null; Title = $script:MicTitle; Sub = $script:MicSub; Click = {} }
    $script:MicTile = $tile
    $script:MicSliderLevel = 0
    $script:MicDragging = $false
    $script:MicApp = $null
    $script:MicPresent = $false
    $script:MicMuted = $false

    # Setting the level from a mouse position or the wheel.
    $setFromMouse = {
        param($e)
        if (-not $script:MicPresent) { return }
        $w = $script:MicTrack.ActualWidth
        if ($w -le 0) { return }
        $x = $e.GetPosition($script:MicTrack).X
        $level = [int][Math]::Round([Math]::Max(0, [Math]::Min(1, $x / $w)) * 100)
        Set-MicLevelFill $level
        if (-not (Set-MicLevel $level)) { Set-Status 'Could not change the microphone volume.' }
    }
    $script:MicTrack.Add_MouseLeftButtonDown({
            param($src, $e)
            $script:MicDragging = $true
            [void]$src.CaptureMouse()
            & $setFromMouse $e
            $e.Handled = $true
        }.GetNewClosure())
    $script:MicTrack.Add_MouseMove({
            param($src, $e)
            if ($script:MicDragging) { & $setFromMouse $e }
        }.GetNewClosure())
    $script:MicTrack.Add_MouseLeftButtonUp({
            param($src, $e)
            $script:MicDragging = $false
            $src.ReleaseMouseCapture()
        })
    $script:MicTrack.Add_MouseWheel({
            param($src, $e)
            if (-not $script:MicPresent) { return }
            $level = [Math]::Max(0, [Math]::Min(100, $script:MicSliderLevel + $(if ($e.Delta -gt 0) { 5 } else { -5 })))
            Set-MicLevelFill $level
            [void](Set-MicLevel $level)
            $e.Handled = $true
        })
    $script:MicTrack.Add_SizeChanged({ Set-MicLevelFill $script:MicSliderLevel })
    $script:MicMuteButton.Add_MouseLeftButtonUp({
            try {
                if (-not $script:MicPresent) { Set-Status 'No microphone found.'; return }
                $want = -not $script:MicMuted
                if (-not (Set-MicMute $want)) { Set-Status 'Could not change the microphone.'; return }
                Update-MicTile
                Set-Status $(if ($want) { 'Microphone muted.' } else { 'Microphone on.' })
            }
            catch { Set-Status $_.Exception.Message }
        })
    $script:MicBackButton.Add_MouseLeftButtonUp({
            try {
                if (-not $script:MicApp) { return }
                if (-not (Show-MicCallApp $script:MicApp)) { Set-Status "Could not find the $($script:MicApp) window." }
            }
            catch { Set-Status $_.Exception.Message }
        })
    Update-MicTile
    $tile
}

function Update-MicTile {
    if (-not $script:MicTile) { return }
    if ($script:MicDragging) { return }
    $s = Get-MicState
    $app = Get-MicCallApp
    $script:MicPresent = [bool]$s.Present
    $script:MicMuted = [bool]$s.Muted
    $script:MicApp = $app
    if ($app) {
        $script:MicTitle.Text = "$app is open"
        $script:MicSub.Text = if ($s.Present) { $s.Name } else { 'No microphone found' }
    }
    else {
        $script:MicTitle.Text = 'Microphone'
        $script:MicSub.Text = if ($s.Present) { $s.Name } else { 'No microphone found' }
    }
    $script:MicBackButton.Visibility = if ($app) { 'Visible' } else { 'Collapsed' }
    if ($app) {
        $script:MicBackButton.Tag.Text.Text = "Back to $app"
        $script:MicMuteButton.Margin = '0,0,6,0'
    }
    else { $script:MicMuteButton.Margin = '0' }
    $script:MicMuteButton.Tag.Text.Text = if ($s.Muted) { 'Unmute mic' } else { 'Mute mic' }
    $script:MicMuteButton.Background = ConvertTo-Brush '#26FFFFFF'
    if ($s.Present -and $s.Muted) { try { $script:MicMuteButton.Background = $script:Window.FindResource('AccentGlow') } catch { } }
    $dim = if ($s.Present) { 1.0 } else { 0.4 }
    $script:MicMuteButton.Opacity = $dim
    $script:MicTrack.Opacity = $dim
    Set-MicLevelFill $(if ($s.Present) { [int]$s.Level } else { 0 })
}

# === End widget: microphone =============================================
#
#
#
# === Widget: glass dock (Home) ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# The glass dock: a floating glass bar with your favourite apps, along the
# bottom of the screen. It runs as its own hidden Glow process
# (-Dock start); Glow's Home tile and Looks card switch it on and off.
# On uninstall remove: the Run value 'Glow glass dock' (HKCU ...\Run), the
# process started with '-Dock start' (signal the 'Glow.Dock.Quit' event) and
# the file dock.json in Glow's data folder.
$script:DockRunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$script:DockRunName = 'Glow glass dock'
$script:DockUi = $null
$script:DockTile = $null
$script:DockPinPanel = $null
$script:DockQuit = $null
$script:DockTick = 0
$script:DockIconCache = @{}
$script:DockAppList = @()

function Get-DockPath { Join-Path $script:DataDir 'dock.json' }

# What dock.json holds: @{ On; Pins } where Pins is $null until the user (or
# the first start) has decided on the pins.
function Read-DockSettings {
    $result = @{ On = $false; Pins = $null }
    $path = Get-DockPath
    if (-not (Test-Path -LiteralPath $path)) { return $result }
    try {
        $j = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
        if ($j.PSObject.Properties['on']) { $result.On = [bool]$j.on }
        if ($j.PSObject.Properties['pins'] -and $null -ne $j.pins) {
            $result.Pins = @(@($j.pins) | Where-Object { $_ -and $_.PSObject.Properties['name'] } | ForEach-Object {
                    @{
                        Name  = [string]$_.name
                        AppId = $(if ($_.PSObject.Properties['appId']) { [string]$_.appId } else { '' })
                        Exe   = $(if ($_.PSObject.Properties['exe']) { [string]$_.exe } else { '' })
                    }
                })
        }
    }
    catch { }
    $result
}

function Save-DockSettings([bool]$On, $Pins) {
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    $data = [ordered]@{ on = $On }
    # No pins key until they're decided, so the defaults can still be found.
    if ($null -ne $Pins) {
        $data.pins = @(@($Pins) | Where-Object { $_ } | ForEach-Object { [ordered]@{ name = $_.Name; appId = $_.AppId; exe = $_.Exe } })
    }
    ConvertTo-Json -InputObject $data -Depth 4 | Set-Content -LiteralPath (Get-DockPath) -Encoding UTF8
}

# The Start menu's apps: @{ Name; AppId } sorted by name. Nothing when
# Windows can't list them.
function Get-DockStartApps {
    try {
        @(Get-StartApps | Where-Object { $_.Name -and $_.AppID } |
                ForEach-Object { @{ Name = [string]$_.Name; AppId = [string]$_.AppID } } |
                Sort-Object { $_.Name })
    }
    catch { @() }
}

# The pins a new dock starts with: File Explorer, a browser, Discord, Spotify
# and Steam, when they're installed. Exe is the process name, used to show
# the white "running" dot.
function Get-DockDefaultPins($Apps) {
    $Apps = @($Apps | Where-Object { $_ })
    $wanted = @(
        @{ Match = @('File Explorer'); Exe = 'explorer' }
        @{ Match = @('Microsoft Edge', 'Google Chrome', 'Firefox', 'Opera'); Exe = '' }
        @{ Match = @('Discord'); Exe = 'Discord' }
        @{ Match = @('Spotify'); Exe = 'Spotify' }
        @{ Match = @('Steam'); Exe = 'steam' }
    )
    $exeOf = @{ 'Microsoft Edge' = 'msedge'; 'Google Chrome' = 'chrome'; 'Firefox' = 'firefox'; 'Opera' = 'opera' }
    $pins = @()
    foreach ($w in $wanted) {
        foreach ($name in $w.Match) {
            $app = $Apps | Where-Object { $_.Name -eq $name } | Select-Object -First 1
            if (-not $app -and $name -eq 'File Explorer') { $app = @{ Name = 'File Explorer'; AppId = 'Microsoft.Windows.Explorer' } }
            if ($app) {
                $exe = if ($w.Exe) { $w.Exe } else { $exeOf[$name] }
                $pins += @{ Name = $app.Name; AppId = $app.AppId; Exe = $exe }
                break
            }
        }
    }
    $pins
}

function Get-DockPins {
    $saved = (Read-DockSettings).Pins
    if ($null -ne $saved) { return @($saved) }
    @(Get-DockDefaultPins (Get-DockStartApps))
}

# Where the dock window goes: centred along the bottom of the work area
# (the screen without the taskbar), $Gap above it. $Pad is the window's
# transparent margin that holds the shadow.
function Get-DockPosition {
    param($WorkArea, [double]$Width, [double]$Height, [double]$Gap = 8, [double]$Pad = 0)
    @{
        Left = [Math]::Round($WorkArea.X + ($WorkArea.Width - $Width) / 2)
        Top  = [Math]::Round($WorkArea.Y + $WorkArea.Height - $Height + $Pad - $Gap)
    }
}

# Which pins have a window open: name -> $true. $Processes have Name and
# MainWindowTitle (what Get-Process gives for programs with a window).
function Get-DockRunningMap($Pins, $Processes) {
    $map = @{}
    $procs = @($Processes)
    foreach ($pin in @($Pins)) {
        $plain = ($pin.Name -replace '\s', '')
        $found = $false
        foreach ($p in $procs) {
            if (($pin.Exe -and $p.Name -eq $pin.Exe) -or (-not $pin.Exe -and $p.Name -eq $plain)) { $found = $true; break }
        }
        $map[$pin.Name] = $found
    }
    $map
}

# Programs with a window, as @{ Name; Id; MainWindowTitle }. Behind a
# function so tests and the smoke test can stand in.
function Get-DockRunning {
    try {
        @(Get-Process | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } |
                ForEach-Object { @{ Name = $_.ProcessName; Id = $_.Id; MainWindowTitle = $_.MainWindowTitle } })
    }
    catch { @() }
}

# The program and arguments that open a pin.
function Get-DockLaunch($Pin) {
    @{ File = 'explorer.exe'; Arguments = "shell:AppsFolder\$($Pin.AppId)" }
}

function Show-DockWindowOf([int]$ProcessId) {
    if (-not ('GlowDock.Win' -as [type])) {
        Add-Type -Namespace GlowDock -Name Win -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int cmd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsIconic(System.IntPtr h);
'@
    }
    $h = (Get-Process -Id $ProcessId -ErrorAction Stop).MainWindowHandle
    if ([GlowDock.Win]::IsIconic($h)) { [void][GlowDock.Win]::ShowWindow($h, 9) }
    [void][GlowDock.Win]::SetForegroundWindow($h)
}

# Click on a pin: bring its window forward when it's open, else start it.
function Start-DockApp {
    param($Pin, $Running)
    $proc = $null
    if ($Pin.Exe) { $proc = @($Running) | Where-Object { $_.Name -eq $Pin.Exe } | Select-Object -First 1 }
    if ($proc) {
        try { Show-DockWindowOf ([int]$proc.Id); return } catch { }
    }
    $l = Get-DockLaunch $Pin
    Start-Process -FilePath $l.File -ArgumentList $l.Arguments
}

function Test-DockRunning {
    try {
        $m = $null
        if ([Threading.Mutex]::TryOpenExisting('Glow.Dock', [ref]$m)) { $m.Dispose(); return $true }
    }
    catch { }
    $false
}

function Set-DockAtSignIn([bool]$On) {
    if ($On) {
        $launch = Get-GlowLaunch '-Dock start'
        Set-RegValue $script:DockRunKey $script:DockRunName ("`"$($launch.File)`" $($launch.Arguments)") 'String'
    }
    else { Remove-RegValue $script:DockRunKey $script:DockRunName '' }
}

function Start-DockProcess {
    $launch = Get-GlowLaunch '-Dock start'
    Start-Process -FilePath $launch.File -ArgumentList $launch.Arguments -WindowStyle Hidden
}

# Asks the dock to close (it checks a named event every second) and, if it
# is still there after a few seconds, stops the process.
function Stop-DockProcess {
    try {
        $quit = [Threading.EventWaitHandle]::OpenExisting('Glow.Dock.Quit')
        [void]$quit.Set()
        $quit.Dispose()
    }
    catch { }
    for ($i = 0; $i -lt 6 -and (Test-DockRunning); $i++) { Start-Sleep -Milliseconds 500 }
    if (Test-DockRunning) {
        try {
            Get-CimInstance Win32_Process |
                Where-Object { $_.CommandLine -like '*-Dock start*' -and $_.ProcessId -ne $PID } |
                ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        }
        catch { }
    }
}

# Switches the dock on or off for good: remembers it, sets or removes the
# start at sign-in, and starts or closes it now.
function Set-DockOn([bool]$On) {
    $pins = (Read-DockSettings).Pins
    if ($On -and $null -eq $pins) { $pins = @(Get-DockPins) }
    Save-DockSettings $On $pins
    if ($On) {
        Set-DockAtSignIn $true
        if (-not (Test-DockRunning)) { Start-DockProcess }
    }
    else {
        Set-DockAtSignIn $false
        Stop-DockProcess
    }
}

function Get-DockStatusText {
    $on = (Read-DockSettings).On
    $running = Test-DockRunning
    "The glass dock is $(if ($on) { 'on' } else { 'off' }) ($(if ($running) { 'running' } else { 'not running' }))."
}

function Invoke-DockCommand {
    param([string]$Action)
    switch ($Action) {
        'on' { Set-DockOn $true; Write-Host 'The glass dock is on. It starts when you sign in.' }
        'off' { Set-DockOn $false; Write-Host 'The glass dock is off.' }
        'status' { Write-Host (Get-DockStatusText) }
        'start' { return (Invoke-DockRun) }
        default { Write-Warning 'Use -Dock on, off, start or status.'; return 1 }
    }
    return 0
}

# --- The dock window -------------------------------------------------------------

# The app's own icon from its Start menu shortcut, or $null (then the dock
# shows the first letter).
function Get-DockIcon($Pin) {
    if ($script:DockIconCache.ContainsKey($Pin.Name)) { return $script:DockIconCache[$Pin.Name] }
    $source = $null
    try {
        Add-Type -AssemblyName System.Drawing
        $target = ''
        if ($Pin.Exe -eq 'explorer') { $target = Join-Path $env:SystemRoot 'explorer.exe' }
        else {
            $folders = @([Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('CommonPrograms'))
            foreach ($f in $folders) {
                if (-not $f -or -not (Test-Path -LiteralPath $f)) { continue }
                $lnk = Get-ChildItem -LiteralPath $f -Filter "$($Pin.Name).lnk" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
                if ($lnk) {
                    $target = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk.FullName).TargetPath
                    break
                }
            }
        }
        if ($target -and (Test-Path -LiteralPath $target)) {
            $icon = [Drawing.Icon]::ExtractAssociatedIcon($target)
            $source = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($icon.Handle, [Windows.Int32Rect]::Empty,
                [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
            $source.Freeze()
        }
    }
    catch { $source = $null }
    $script:DockIconCache[$Pin.Name] = $source
    $source
}

function New-DockGlyphButton([string]$Glyph, [string]$Tip) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = 40
    $b.Height = 40
    $b.CornerRadius = 12
    $b.Margin = '2,0'
    $b.Background = [Windows.Media.Brushes]::Transparent
    $b.Cursor = 'Hand'
    $b.ToolTip = $Tip
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Glyph
    $t.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $t.FontSize = 18
    $t.Foreground = ConvertTo-Brush '#FFFFFF'
    $t.HorizontalAlignment = 'Center'
    $t.VerticalAlignment = 'Center'
    $b.Child = $t
    $b.Add_MouseEnter({ param($s, $e) $s.Background = ConvertTo-Brush '#26FFFFFF' })
    $b.Add_MouseLeave({ param($s, $e) $s.Background = [Windows.Media.Brushes]::Transparent })
    $b
}

function Set-DockIconScale($Cell, [double]$To) {
    $transform = $Cell.Children[0].RenderTransform
    foreach ($prop in @([Windows.Media.ScaleTransform]::ScaleXProperty, [Windows.Media.ScaleTransform]::ScaleYProperty)) {
        $a = [Windows.Media.Animation.DoubleAnimation]::new($To, [TimeSpan]::FromMilliseconds(120))
        $transform.BeginAnimation($prop, $a)
    }
}

function New-DockPinButton($Pin) {
    $cell = [Windows.Controls.Grid]::new()
    $cell.Width = 52
    $cell.Height = 56
    $cell.Cursor = 'Hand'
    $cell.Background = [Windows.Media.Brushes]::Transparent
    $cell.ToolTip = $Pin.Name
    $cell.Tag = $Pin
    $holder = [Windows.Controls.Grid]::new()
    $holder.Width = 44
    $holder.Height = 44
    $holder.VerticalAlignment = 'Top'
    $holder.Margin = '0,3,0,0'
    $holder.RenderTransformOrigin = [Windows.Point]::new(0.5, 0.5)
    $holder.RenderTransform = [Windows.Media.ScaleTransform]::new(1, 1)
    $icon = Get-DockIcon $Pin
    if ($icon) {
        $img = [Windows.Controls.Image]::new()
        $img.Source = $icon
        $img.Stretch = 'Uniform'
        $img.Width = 40
        $img.Height = 40
        [void]$holder.Children.Add($img)
    }
    else {
        $circle = [Windows.Controls.Border]::new()
        $circle.CornerRadius = 22
        $circle.Background = ConvertTo-Brush '#26FFFFFF'
        $letter = [Windows.Controls.TextBlock]::new()
        $letter.Text = $Pin.Name.Substring(0, 1).ToUpper()
        $letter.FontSize = 20
        $letter.FontWeight = 'SemiBold'
        $letter.Foreground = ConvertTo-Brush '#FFFFFF'
        $letter.HorizontalAlignment = 'Center'
        $letter.VerticalAlignment = 'Center'
        $circle.Child = $letter
        [void]$holder.Children.Add($circle)
    }
    [void]$cell.Children.Add($holder)
    $dot = [Windows.Shapes.Ellipse]::new()
    $dot.Width = 5
    $dot.Height = 5
    $dot.Fill = ConvertTo-Brush '#FFFFFF'
    $dot.VerticalAlignment = 'Bottom'
    $dot.HorizontalAlignment = 'Center'
    $dot.Margin = '0,0,0,1'
    $dot.Visibility = 'Hidden'
    $dot.Name = 'RunningDot'
    [void]$cell.Children.Add($dot)
    $cell.Add_MouseEnter({ param($s, $e) Set-DockIconScale $s 1.15 })
    $cell.Add_MouseLeave({ param($s, $e) Set-DockIconScale $s 1 })
    $cell.Add_MouseLeftButtonUp({
            param($s, $e)
            try {
                $running = Get-DockRunning
                $panel = Get-DockPinPanel $s.Tag.Name
                $isOn = $panel -and (Get-DockRunningMap @($s.Tag) $running)[$s.Tag.Name]
                if ($isOn -and (Show-DockPanel $panel $s)) { return }
                Start-DockApp $s.Tag $running
            }
            catch { }
        })
    $menu = [Windows.Controls.ContextMenu]::new()
    $remove = [Windows.Controls.MenuItem]::new()
    $remove.Header = 'Remove from dock'
    $remove.Tag = $Pin
    $remove.Add_Click({
            param($s, $e)
            try { Remove-DockPin $s.Tag.Name } catch { }
        })
    [void]$menu.Items.Add($remove)
    $cell.ContextMenu = $menu
    $cell
}

# Builds the dock window (not shown yet). Returns the window; $script:DockUi
# holds the parts the timers update.
function New-DockWindow {
    $w = [Windows.Window]::new()
    $w.WindowStyle = 'None'
    $w.AllowsTransparency = $true
    $w.Background = [Windows.Media.Brushes]::Transparent
    $w.Topmost = $true
    $w.ShowInTaskbar = $false
    $w.ShowActivated = $false
    $w.ResizeMode = 'NoResize'
    $w.SizeToContent = 'WidthAndHeight'
    $w.Title = 'Glow dock'
    $w.FontFamily = 'Segoe UI Variable Text, Segoe UI'
    $w.Foreground = ConvertTo-Brush '#FFFFFF'

    $outer = [Windows.Controls.Grid]::new()
    $outer.Margin = 16
    $bar = [Windows.Controls.Border]::new()
    $bar.CornerRadius = 24
    $bar.Padding = '10,6'
    $bar.Background = Get-DeskGlassBrush
    $bar.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $bar.BorderThickness = 1
    $shadow = [Windows.Media.Effects.DropShadowEffect]::new()
    $shadow.BlurRadius = 24
    $shadow.ShadowDepth = 4
    $shadow.Opacity = 0.4
    $shadow.Color = [Windows.Media.Colors]::Black
    $bar.Effect = $shadow
    [void]$outer.Children.Add($bar)
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $bar.Child = $row

    $apps = New-DockGlyphButton ([string][char]0xE8A9) 'Apps'
    $apps.Add_MouseLeftButtonUp({ param($s, $e) try { if (-not (Show-DockPanel 'apps' $s)) { Start-Glow } } catch { } })
    $appsMenu = [Windows.Controls.ContextMenu]::new()
    $openGlow = [Windows.Controls.MenuItem]::new()
    $openGlow.Header = 'Open Glow'
    $openGlow.Add_Click({ try { Start-Glow } catch { } })
    [void]$appsMenu.Items.Add($openGlow)
    $apps.ContextMenu = $appsMenu
    [void]$row.Children.Add($apps)
    $pinPanel = [Windows.Controls.StackPanel]::new()
    $pinPanel.Orientation = 'Horizontal'
    $pinPanel.Margin = '4,0,0,0'
    [void]$row.Children.Add($pinPanel)
    $sep = [Windows.Controls.Border]::new()
    $sep.Width = 1
    $sep.Height = 30
    $sep.Margin = '8,0'
    $sep.Background = ConvertTo-Brush '#33FFFFFF'
    [void]$row.Children.Add($sep)
    $wifi = New-DockGlyphButton ([string][char]0xE701) 'Wi-Fi'
    $wifi.Add_MouseLeftButtonUp({ param($s, $e) try { if (-not (Show-DockPanel 'control' $s)) { Start-Process 'ms-availablenetworks:' } } catch { } })
    [void]$row.Children.Add($wifi)
    $vol = New-DockGlyphButton ([string][char]0xE767) 'Sound'
    $vol.Add_MouseLeftButtonUp({ param($s, $e) try { if (-not (Show-DockPanel 'control' $s)) { Start-Process 'ms-settings:sound' } } catch { } })
    [void]$row.Children.Add($vol)
    $clock = [Windows.Controls.StackPanel]::new()
    $clock.Margin = '10,0,6,0'
    $clock.VerticalAlignment = 'Center'
    $timeText = [Windows.Controls.TextBlock]::new()
    $timeText.FontSize = 13
    $timeText.FontWeight = 'SemiBold'
    $timeText.HorizontalAlignment = 'Right'
    $dateText = [Windows.Controls.TextBlock]::new()
    $dateText.FontSize = 11
    $dateText.Foreground = ConvertTo-Brush '#9A9AB0'
    $dateText.HorizontalAlignment = 'Right'
    [void]$clock.Children.Add($timeText)
    [void]$clock.Children.Add($dateText)
    $clock.Background = [Windows.Media.Brushes]::Transparent
    $clock.Cursor = 'Hand'
    $clock.Add_MouseLeftButtonUp({ param($s, $e) try { [void](Show-DockPanel 'calendar' $s) } catch { } })
    [void]$row.Children.Add($clock)
    $w.Content = $outer

    $script:DockUi = [pscustomobject]@{
        Window = $w; PinPanel = $pinPanel; Time = $timeText; Date = $dateText
        Pins = @(); Running = @(); Stamp = $null
    }
    $w.Add_SizeChanged({ param($s, $e) Set-DockWindowPosition })
    Update-DockWindow -Pins @(Get-DockPins)
    Update-DockClock
    $w
}

function Set-DockWindowPosition {
    $ui = $script:DockUi
    if (-not $ui -or $ui.Window.ActualWidth -le 0) { return }
    $wa = [Windows.SystemParameters]::WorkArea
    $pos = Get-DockPosition -WorkArea @{ X = $wa.Left; Y = $wa.Top; Width = $wa.Width; Height = $wa.Height } `
        -Width $ui.Window.ActualWidth -Height $ui.Window.ActualHeight -Gap 8 -Pad 16
    $ui.Window.Left = $pos.Left
    $ui.Window.Top = $pos.Top
}

# Fills the pin icons (when $Pins is given) and the running dots.
function Update-DockWindow {
    param($Pins)
    $ui = $script:DockUi
    if (-not $ui) { return }
    if ($PSBoundParameters.ContainsKey('Pins')) {
        $ui.Pins = @($Pins)
        $ui.PinPanel.Children.Clear()
        foreach ($pin in $ui.Pins) { [void]$ui.PinPanel.Children.Add((New-DockPinButton $pin)) }
    }
    $ui.Running = @(Get-DockRunning)
    $map = Get-DockRunningMap $ui.Pins $ui.Running
    foreach ($cell in $ui.PinPanel.Children) {
        $on = $map.ContainsKey($cell.Tag.Name) -and $map[$cell.Tag.Name]
        foreach ($c in $cell.Children) { if ($c.Name -eq 'RunningDot') { $c.Visibility = $(if ($on) { 'Visible' } else { 'Hidden' }) } }
    }
}

function Update-DockClock {
    $ui = $script:DockUi
    if (-not $ui) { return }
    $now = Get-Date
    $ui.Time.Text = $now.ToString('t')
    $ui.Date.Text = $now.ToString('d')
}

function Remove-DockPin([string]$Name) {
    $s = Read-DockSettings
    $pins = @(Get-DockPins | Where-Object { $_.Name -ne $Name })
    Save-DockSettings $s.On $pins
    if ($script:DockUi) { Update-DockWindow -Pins $pins }
}

function Add-DockPin($App) {
    $s = Read-DockSettings
    $pins = @(Get-DockPins)
    if ($pins | Where-Object { $_.Name -eq $App.Name }) { return $false }
    $pins += @{ Name = $App.Name; AppId = $App.AppId; Exe = '' }
    Save-DockSettings $s.On $pins
    $true
}

# Runs the dock until it is told to quit. One at a time (named mutex).
function Invoke-DockRun {
    if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
        Start-Glow '-Dock start'
        return 0
    }
    $created = $false
    $mutex = New-Object Threading.Mutex($true, 'Glow.Dock', [ref]$created)
    if (-not $created) { Write-Host 'The glass dock is already running.'; $mutex.Dispose(); return 0 }
    try {
        Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
        $script:DockQuit = New-Object Threading.EventWaitHandle($false, [Threading.EventResetMode]::ManualReset, 'Glow.Dock.Quit')
        [void]$script:DockQuit.Reset()
        $script:UiTheme = Get-GlowTheme
        $script:DesktopWidgetsMode = $true
        $script:GlassUi = $true
        $script:CurrentGroup = 'Home'
        $script:IsWin11 = (Get-WindowsBuild) -ge 22000
        $script:IsAdmin = Test-IsAdmin
        $w = New-DockWindow
        $w.Show()
        try { if (Get-Command Restore-DockLyrics -ErrorAction SilentlyContinue) { Restore-DockLyrics } } catch { }
        $script:DockTick = 0
        $timer = [Windows.Threading.DispatcherTimer]::new()
        $timer.Interval = [TimeSpan]::FromSeconds(1)
        $timer.Add_Tick({
                if ($script:DockQuit.WaitOne(0)) {
                    $script:DockUi.Window.Close()
                    [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()
                    return
                }
                $script:DockTick++
                Update-DockPanel
                # Stay light: give memory back now and then while no panel is open.
                if ($script:DockTick % 60 -eq 0 -and -not $script:DockPanelOpen) { try { [void](Optimize-GlowMemory) } catch { } }
                # A change made in Glow (add or remove an app) shows up here.
                $stamp = ''
                if (Test-Path -LiteralPath (Get-DockPath)) { $stamp = [string](Get-Item -LiteralPath (Get-DockPath)).LastWriteTimeUtc.Ticks }
                if ($stamp -ne [string]$script:DockUi.Stamp) {
                    $script:DockUi.Stamp = $stamp
                    Update-DockWindow -Pins @(Get-DockPins)
                }
                elseif ($script:DockTick % 5 -eq 0) { Update-DockWindow }
                if ($script:DockTick % 15 -eq 0) { Update-DockClock }
            })
        $timer.Start()
        [Windows.Threading.Dispatcher]::Run()
        $timer.Stop()
    }
    catch { Write-Warning "The glass dock stopped: $($_.Exception.Message)"; return 1 }
    finally {
        try { $mutex.ReleaseMutex() } catch { }
        $mutex.Dispose()
    }
    return 0
}

# --- Home tile and card ----------------------------------------------------------

function New-DockTile {
    $script:DockTile = New-Tile ([string][char]0xE8A9) 'Glass dock' 'Off' {
        param($tile)
        $on = -not (Read-DockSettings).On
        try { Set-DockOn $on } catch { Set-Status "Couldn't switch the dock: $($_.Exception.Message)" }
        Update-DockTile
    }
    Update-DockTile
    $script:DockTile
}

function Update-DockTile {
    if (-not $script:DockTile) { return }
    $on = (Read-DockSettings).On
    Set-TileOn $script:DockTile $on $(if ($on) { 'On' } else { 'Off' })
}

function Update-DockCardList {
    $panel = $script:DockPinPanel
    if (-not $panel) { return }
    $panel.Children.Clear()
    $pins = @(Get-DockPins)
    if (-not $pins.Count) {
        $none = [Windows.Controls.TextBlock]::new()
        $none.Text = 'No apps pinned yet.'
        $none.Foreground = ConvertTo-Brush '#9A9AB0'
        [void]$panel.Children.Add($none)
    }
    foreach ($pin in $pins) {
        $line = [Windows.Controls.DockPanel]::new()
        $line.Margin = '0,2'
        $rm = New-SmallButton $script:Window 'Remove'
        $rm.Margin = '0'
        $rm.Tag = $pin.Name
        $rm.Add_Click({
                param($s, $e)
                try { Remove-DockPin $s.Tag; Update-DockCardList } catch { Set-Status $_.Exception.Message }
            })
        [Windows.Controls.DockPanel]::SetDock($rm, 'Right')
        [void]$line.Children.Add($rm)
        $name = [Windows.Controls.TextBlock]::new()
        $name.Text = $pin.Name
        $name.VerticalAlignment = 'Center'
        [void]$line.Children.Add($name)
        [void]$panel.Children.Add($line)
    }
}

function New-DockCards {
    $shell = New-CardShell 'Glass dock' 'A floating glass bar along the bottom of your screen with your favourite apps, Wi-Fi, sound and the time. Tip: switch on Hide taskbar on Home to use it instead of the taskbar.'
    $btn = New-SmallButton $script:Window 'Switch on'
    $btn.HorizontalAlignment = 'Left'
    $btn.Margin = '0,0,0,10'
    $btn.Add_Click({
            param($s, $e)
            try {
                $on = -not (Read-DockSettings).On
                Set-DockOn $on
                $s.Content = $(if ($on) { 'Switch off' } else { 'Switch on' })
                Set-Status $(if ($on) { 'The glass dock is on.' } else { 'The glass dock is off.' })
                Update-DockTile
            }
            catch { Set-Status "Couldn't switch the dock: $($_.Exception.Message)" }
        })
    if ((Read-DockSettings).On) { $btn.Content = 'Switch off' }
    [void]$shell.Panel.Children.Add($btn)
    $script:DockPinPanel = [Windows.Controls.StackPanel]::new()
    [void]$shell.Panel.Children.Add($script:DockPinPanel)
    Update-DockCardList
    $add = [Windows.Controls.DockPanel]::new()
    $add.Margin = '0,10,0,0'
    $addButton = New-SmallButton $script:Window 'Add'
    $addButton.Margin = '8,0,0,0'
    [Windows.Controls.DockPanel]::SetDock($addButton, 'Right')
    [void]$add.Children.Add($addButton)
    $combo = [Windows.Controls.ComboBox]::new()
    $combo.ToolTip = 'Add an app'
    [void]$combo.Items.Add('Add an app...')
    $combo.SelectedIndex = 0
    $combo.Tag = $false
    # The app list takes a moment, so it's loaded when the list is first opened.
    $combo.Add_DropDownOpened({
            param($s, $e)
            if ($s.Tag) { return }
            $s.Tag = $true
            $script:DockAppList = @(Get-DockStartApps)
            $s.Items.Clear()
            foreach ($a in $script:DockAppList) { [void]$s.Items.Add($a.Name) }
        })
    [void]$add.Children.Add($combo)
    $addButton.Add_Click({
            try {
                $pick = [string]$combo.SelectedItem
                $app = @($script:DockAppList) | Where-Object { $_.Name -eq $pick } | Select-Object -First 1
                if (-not $app) { Set-Status 'Pick an app in the list first.'; return }
                if (Add-DockPin $app) { Set-Status "Added $($app.Name) to the dock." } else { Set-Status "$($app.Name) is already on the dock." }
                Update-DockCardList
            }
            catch { Set-Status "Couldn't add the app: $($_.Exception.Message)" }
        }.GetNewClosure())
    [void]$shell.Panel.Children.Add($add)
    @{ Card = $shell.Card; Group = 'Looks'; Keywords = 'glass dock floating bar apps taskbar launcher' }
}

# === End widget: glass dock =============================================
#
#
#
# === Widget: desktop widgets ===========================================
# A glass control centre that floats on the desktop, like the one in the
# Sunset glass video: clock, Wi-Fi and Bluetooth, now playing, volume and
# brightness, calendar and timer, and quick actions. It runs as its own hidden
# Glow process ('-Widgets start') and reuses the Home tiles. It sits on the
# desktop under your windows unless you pick Keep on top (right-click it).
$script:DeskRunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$script:DeskRunName = 'Glow desktop widgets'
$script:DesktopWidgetsMode = $false
$script:DeskUi = $null
$script:DeskTile = $null
# The Home tiles the desktop widgets show, in order (four columns).
$script:DeskTileMakers = @('New-ClockTile', 'New-NetworkTiles', 'New-NowPlayingTile', 'New-SoundTiles', 'New-CalendarTiles', 'New-QuickActionsTile')

function Get-DeskPath { Join-Path $script:DataDir 'widgets.json' }

# { On; Left; Top; OnTop }; Left and Top are $null until you move it.
function Read-DeskSettings {
    $s = @{ On = $false; Left = $null; Top = $null; OnTop = $false }
    try {
        $p = Get-DeskPath
        if (Test-Path -LiteralPath $p) {
            $j = Get-Content -LiteralPath $p -Raw | ConvertFrom-Json
            foreach ($k in 'On', 'OnTop') { if ($j.PSObject.Properties[$k]) { $s[$k] = [bool]$j.$k } }
            foreach ($k in 'Left', 'Top') { if ($j.PSObject.Properties[$k] -and $null -ne $j.$k) { $s[$k] = [double]$j.$k } }
        }
    }
    catch { }
    $s
}

function Save-DeskSettings($Settings) {
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    $o = [ordered]@{ On = [bool]$Settings.On; Left = $Settings.Left; Top = $Settings.Top; OnTop = [bool]$Settings.OnTop }
    Set-Content -LiteralPath (Get-DeskPath) -Value ($o | ConvertTo-Json) -Encoding UTF8
}

# Where the widgets go: where you left them (kept on screen), or the top
# right of the screen.
function Get-DeskPosition {
    param($WorkArea, [double]$Width, [double]$Height, $Left = $null, $Top = $null)
    $maxL = $WorkArea.X + $WorkArea.Width - $Width
    $maxT = $WorkArea.Y + $WorkArea.Height - $Height
    if ($null -eq $Left -or $null -eq $Top) {
        $Left = $maxL - 16
        $Top = $WorkArea.Y + 16
    }
    @{
        Left = [Math]::Max([double]$WorkArea.X, [Math]::Min([double]$Left, [double]$maxL))
        Top  = [Math]::Max([double]$WorkArea.Y, [Math]::Min([double]$Top, [double]$maxT))
    }
}

# The glass the dock and the desktop widgets are made of: warm amber in
# Sunset glass, dark in Night.
function Get-DeskGlassBrush {
    if ($script:UiTheme -eq 'sunset') {
        $b = [Windows.Media.LinearGradientBrush]::new()
        $b.StartPoint = '0,0'
        $b.EndPoint = '0,1'
        $b.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString('#B3A8521F'), 0))
        $b.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString('#A6602410'), 0.55))
        $b.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString('#9E3A1208'), 1))
        $b.Freeze()
        return $b
    }
    ConvertTo-Brush '#B30E0E15'
}

function Test-DeskRunning {
    try {
        $m = $null
        if ([Threading.Mutex]::TryOpenExisting('Glow.Widgets', [ref]$m)) { $m.Dispose(); return $true }
    }
    catch { }
    $false
}

function Set-DeskAtSignIn([bool]$On) {
    if ($On) {
        $launch = Get-GlowLaunch '-Widgets start'
        Set-RegValue $script:DeskRunKey $script:DeskRunName ("`"$($launch.File)`" $($launch.Arguments)") 'String'
    }
    else { Remove-RegValue $script:DeskRunKey $script:DeskRunName '' }
}

function Start-DeskProcess {
    $launch = Get-GlowLaunch '-Widgets start'
    Start-Process -FilePath $launch.File -ArgumentList $launch.Arguments -WindowStyle Hidden
}

function Stop-DeskProcess {
    try {
        $quit = [Threading.EventWaitHandle]::OpenExisting('Glow.Widgets.Quit')
        [void]$quit.Set()
        $quit.Dispose()
    }
    catch { }
    for ($i = 0; $i -lt 6 -and (Test-DeskRunning); $i++) { Start-Sleep -Milliseconds 500 }
    if (Test-DeskRunning) {
        try {
            Get-CimInstance Win32_Process |
                Where-Object { $_.CommandLine -like '*-Widgets start*' -and $_.ProcessId -ne $PID } |
                ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        }
        catch { }
    }
}

function Set-DeskOn([bool]$On) {
    $s = Read-DeskSettings
    $s.On = $On
    Save-DeskSettings $s
    if ($On) {
        Set-DeskAtSignIn $true
        if (-not (Test-DeskRunning)) { Start-DeskProcess }
    }
    else {
        Set-DeskAtSignIn $false
        Stop-DeskProcess
    }
}

function Get-DeskStatusText {
    $s = Read-DeskSettings
    "Desktop widgets are $(if ($s.On) { 'on' } else { 'off' }) ($(if (Test-DeskRunning) { 'running' } else { 'not running' }))$(if ($s.OnTop) { ', kept on top' })."
}

function Invoke-DeskCommand {
    param([string]$Action)
    switch ($Action) {
        'on' { Set-DeskOn $true; Write-Host 'Desktop widgets are on. They start when you sign in.' }
        'off' { Set-DeskOn $false; Write-Host 'Desktop widgets are off.' }
        'status' { Write-Host (Get-DeskStatusText) }
        'start' { return (Invoke-DeskRun) }
        default { Write-Warning 'Use -Widgets on, off, start or status.'; return 1 }
    }
    return 0
}

# After a theme change, the dock and the widgets start again in the new look.
function Restart-GlowExtrasForTheme {
    try { if ((Read-DockSettings).On -and (Test-DockRunning)) { Stop-DockProcess; Start-DockProcess } } catch { }
    try { if ((Read-DeskSettings).On -and (Test-DeskRunning)) { Stop-DeskProcess; Start-DeskProcess } } catch { }
}

function Initialize-DeskNative {
    if ('GlowDesk.Win32' -as [type]) { return $true }
    try {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace GlowDesk {
    public static class Win32 {
        [DllImport("user32.dll")]
        static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
        // Under every other window, without moving, sizing or activating it.
        public static void ToBottom(IntPtr hWnd) { SetWindowPos(hWnd, new IntPtr(1), 0, 0, 0, 0, 0x0013); }
    }
}
'@ -ErrorAction Stop
        return $true
    }
    catch { return $false }
}

function Set-DeskToBottom {
    $ui = $script:DeskUi
    if (-not $ui -or $ui.Window.Topmost) { return }
    try {
        if (Initialize-DeskNative) { [GlowDesk.Win32]::ToBottom([Windows.Interop.WindowInteropHelper]::new($ui.Window).Handle) }
    }
    catch { }
}

function New-DeskHeaderButton([string]$Glyph, [string]$Tip, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = 30
    $b.Height = 30
    $b.CornerRadius = 15
    $b.Margin = '4,0,0,0'
    $b.Cursor = 'Hand'
    $b.ToolTip = $Tip
    $b.Background = ConvertTo-Brush '#1AFFFFFF'
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Glyph
    $t.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $t.FontSize = 12
    $t.HorizontalAlignment = 'Center'
    $t.VerticalAlignment = 'Center'
    $b.Child = $t
    $b.Tag = $OnClick
    $b.Add_MouseEnter({ param($s, $e) $s.Background = ConvertTo-Brush '#33FFFFFF' })
    $b.Add_MouseLeave({ param($s, $e) $s.Background = ConvertTo-Brush '#1AFFFFFF' })
    $b.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag } catch { Set-Status $_.Exception.Message } })
    $b
}

function Set-DeskOnTop([bool]$On) {
    $s = Read-DeskSettings
    $s.OnTop = $On
    Save-DeskSettings $s
    $ui = $script:DeskUi
    if (-not $ui) { return }
    $ui.Window.Topmost = $On
    $ui.PinItem.IsChecked = $On
    if (-not $On) { Set-DeskToBottom }
}

function Save-DeskPosition {
    $ui = $script:DeskUi
    if (-not $ui) { return }
    $s = Read-DeskSettings
    $s.Left = [Math]::Round($ui.Window.Left)
    $s.Top = [Math]::Round($ui.Window.Top)
    Save-DeskSettings $s
}

function Set-DeskWindowPosition {
    $ui = $script:DeskUi
    if (-not $ui -or $ui.Window.ActualWidth -le 0) { return }
    $wa = [Windows.SystemParameters]::WorkArea
    $s = Read-DeskSettings
    $pos = Get-DeskPosition -WorkArea @{ X = $wa.Left; Y = $wa.Top; Width = $wa.Width; Height = $wa.Height } `
        -Width $ui.Window.ActualWidth -Height $ui.Window.ActualHeight -Left $s.Left -Top $s.Top
    $ui.Window.Left = $pos.Left
    $ui.Window.Top = $pos.Top
}

# The widgets window. Uses the Home tile makers, so it replaces their
# script variables: build it only in its own process (or a test).
function New-DeskWindow {
    $settings = Read-DeskSettings
    $w = [Windows.Window]::new()
    $w.WindowStyle = 'None'
    $w.AllowsTransparency = $true
    $w.Background = [Windows.Media.Brushes]::Transparent
    $w.Topmost = [bool]$settings.OnTop
    $w.ShowInTaskbar = $false
    $w.ShowActivated = $false
    $w.ResizeMode = 'NoResize'
    $w.SizeToContent = 'WidthAndHeight'
    $w.Title = 'Glow widgets'
    $w.FontFamily = 'Segoe UI Variable Text, Segoe UI'
    $w.Foreground = ConvertTo-Brush '#F0F0F7'
    $glow = [Windows.Media.LinearGradientBrush]::new()
    $glow.StartPoint = '0,0'
    $glow.EndPoint = '1,1'
    $glow.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString((Get-ThemeColor '#8B7BFF')), 0))
    $glow.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString((Get-ThemeColor '#D06CF0')), 1))
    $w.Resources.Add('AccentGlow', $glow)
    # Tiles light up through the window's AccentGlow, so they need it while they are made.
    if ($script:DesktopWidgetsMode) { $script:Window = $w }

    $outer = [Windows.Controls.Grid]::new()
    $outer.Margin = 16
    $panel = [Windows.Controls.Border]::new()
    $panel.CornerRadius = 30
    $panel.Padding = '16,12,4,4'
    $panel.Background = Get-DeskGlassBrush
    $panel.BorderBrush = ConvertTo-Brush '#40FFFFFF'
    $panel.BorderThickness = 1
    $shadow = [Windows.Media.Effects.DropShadowEffect]::new()
    $shadow.BlurRadius = 30
    $shadow.ShadowDepth = 6
    $shadow.Opacity = 0.45
    $shadow.Color = [Windows.Media.Colors]::Black
    $panel.Effect = $shadow
    [void]$outer.Children.Add($panel)
    $stack = [Windows.Controls.StackPanel]::new()
    $panel.Child = $stack

    # Header: drag it to move the widgets.
    $head = [Windows.Controls.DockPanel]::new()
    $head.Margin = '2,0,12,10'
    $head.Background = [Windows.Media.Brushes]::Transparent
    $head.Cursor = 'SizeAll'
    $buttons = [Windows.Controls.StackPanel]::new()
    $buttons.Orientation = 'Horizontal'
    [Windows.Controls.DockPanel]::SetDock($buttons, 'Right')
    [void]$buttons.Children.Add((New-DeskHeaderButton ([string][char]0xE8A7) 'Open Glow' { Start-Glow }))
    [void]$buttons.Children.Add((New-DeskHeaderButton ([string][char]0xE711) 'Hide until you sign in again' { [void]$script:DeskQuitNow.Set() }))
    [void]$head.Children.Add($buttons)
    $titles = [Windows.Controls.StackPanel]::new()
    $titles.Orientation = 'Horizontal'
    $name = [Windows.Controls.TextBlock]::new()
    $name.Text = 'Glow'
    $name.FontSize = 15
    $name.FontWeight = 'SemiBold'
    $name.VerticalAlignment = 'Center'
    [void]$titles.Children.Add($name)
    $script:StatusText = [Windows.Controls.TextBlock]::new()
    $script:StatusText.FontSize = 12
    $script:StatusText.Margin = '12,0,0,0'
    $script:StatusText.VerticalAlignment = 'Center'
    $script:StatusText.Foreground = ConvertTo-Brush '#C8C8DA'
    $script:StatusText.TextTrimming = 'CharacterEllipsis'
    $script:StatusText.MaxWidth = 440
    [void]$titles.Children.Add($script:StatusText)
    [void]$head.Children.Add($titles)
    $head.Add_MouseLeftButtonDown({
            param($s, $e)
            try { $script:DeskUi.Window.DragMove(); Save-DeskPosition } catch { }
        })
    [void]$stack.Children.Add($head)

    $wrap = [Windows.Controls.WrapPanel]::new()
    $wrap.Width = 4 * 150 + 4 * 12
    $tiles = @()
    $updaters = @()
    foreach ($maker in $script:DeskTileMakers) {
        if (-not (Get-Command $maker -ErrorAction SilentlyContinue)) { continue }
        try {
            $made = @(& $maker)
            if ($maker -eq 'New-NetworkTiles') { $made = @($made | Where-Object { -not [object]::ReferenceEquals($_, $script:NetworkSettingsTile) }) }
            $tiles += $made
            $u = $maker -replace '^New-', 'Update-'
            if ($maker -ne 'New-ClockTile' -and (Get-Command $u -ErrorAction SilentlyContinue)) { $updaters += $u }
        }
        catch { Write-Verbose "$maker failed: $($_.Exception.Message)" }
    }
    foreach ($t in $tiles) { if ($t -is [Windows.FrameworkElement]) { $t.VerticalAlignment = 'Top'; [void]$wrap.Children.Add($t) } }
    $scroll = [Windows.Controls.ScrollViewer]::new()
    $scroll.VerticalScrollBarVisibility = 'Auto'
    # Room for the widgets' own margin and, when it is on, the glass dock.
    $dockRoom = 0
    try { if ((Read-DockSettings).On) { $dockRoom = 96 } } catch { }
    $scroll.MaxHeight = [Math]::Max(300, [Windows.SystemParameters]::WorkArea.Height - 110 - $dockRoom)
    $scroll.Content = $wrap
    [void]$stack.Children.Add($scroll)
    $w.Content = $outer

    $menu = [Windows.Controls.ContextMenu]::new()
    $pin = [Windows.Controls.MenuItem]::new()
    $pin.Header = 'Keep on top'
    $pin.IsCheckable = $true
    $pin.IsChecked = [bool]$settings.OnTop
    $pin.Add_Click({ param($s, $e) Set-DeskOnTop ([bool]$s.IsChecked) })
    [void]$menu.Items.Add($pin)
    $open = [Windows.Controls.MenuItem]::new()
    $open.Header = 'Open Glow'
    $open.Add_Click({ try { Start-Glow } catch { } })
    [void]$menu.Items.Add($open)
    $off = [Windows.Controls.MenuItem]::new()
    $off.Header = 'Turn desktop widgets off'
    $off.Add_Click({ try { $s = Read-DeskSettings; $s.On = $false; Save-DeskSettings $s; Set-DeskAtSignIn $false } catch { }; [void]$script:DeskQuitNow.Set() })
    [void]$menu.Items.Add($off)
    $head.ContextMenu = $menu

    $script:DeskUi = [pscustomobject]@{ Window = $w; Wrap = $wrap; Updaters = $updaters; PinItem = $pin; Panel = $panel }
    $w.Add_SizeChanged({ param($s, $e) Set-DeskWindowPosition })
    $w.Add_Activated({ param($s, $e) Set-DeskToBottom })
    Update-DeskWindow
    $w
}

function Update-DeskWindow {
    $ui = $script:DeskUi
    if (-not $ui) { return }
    if ($script:ClockTime) {
        $now = Get-Date
        $script:ClockTime.Text = $now.ToString('t')
        $script:ClockDate.Text = $now.ToString('dddd d MMMM')
    }
    foreach ($u in $ui.Updaters) { try { & $u } catch { Write-Verbose "$u failed: $($_.Exception.Message)" } }
}

# Runs the widgets until they are told to quit. One at a time (named mutex).
function Invoke-DeskRun {
    if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
        Start-Glow '-Widgets start'
        return 0
    }
    $created = $false
    $mutex = New-Object Threading.Mutex($true, 'Glow.Widgets', [ref]$created)
    if (-not $created) { Write-Host 'Desktop widgets are already running.'; $mutex.Dispose(); return 0 }
    try {
        Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
        $script:DesktopWidgetsMode = $true
        $script:UiTheme = Get-GlowTheme
        $script:GlassUi = $true
        $script:CurrentGroup = 'Home'
        $script:IsWin11 = (Get-WindowsBuild) -ge 22000
        $script:IsAdmin = Test-IsAdmin
        $script:DeskQuit = New-Object Threading.EventWaitHandle($false, [Threading.EventResetMode]::ManualReset, 'Glow.Widgets.Quit')
        [void]$script:DeskQuit.Reset()
        $script:DeskQuitNow = New-Object Threading.ManualResetEvent($false)
        $w = New-DeskWindow
        $script:Window = $w
        $w.Show()
        Set-DeskToBottom
        $script:DeskTick = 0
        $timer = [Windows.Threading.DispatcherTimer]::new()
        $timer.Interval = [TimeSpan]::FromSeconds(1)
        $timer.Add_Tick({
                if ($script:DeskQuit.WaitOne(0) -or $script:DeskQuitNow.WaitOne(0)) {
                    $script:DeskUi.Window.Close()
                    [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()
                    return
                }
                $script:DeskTick++
                if ($script:DeskTick % 5 -eq 0) { Update-DeskWindow }
                elseif ($script:ClockTime) { $script:ClockTime.Text = (Get-Date).ToString('t') }
            })
        $timer.Start()
        [Windows.Threading.Dispatcher]::Run()
        $timer.Stop()
    }
    catch { Write-Warning "Desktop widgets stopped: $($_.Exception.Message)"; return 1 }
    finally {
        try { $mutex.ReleaseMutex() } catch { }
        $mutex.Dispose()
    }
    return 0
}

# --- Home tile -------------------------------------------------------------------

function New-DeskTile {
    $script:DeskTile = New-Tile ([string][char]0xE7F4) 'Desktop widgets' 'Off' {
        param($tile)
        $on = -not (Read-DeskSettings).On
        try {
            Set-DeskOn $on
            Set-Status $(if ($on) { 'Desktop widgets are on. Right-click their top bar to keep them on top.' } else { 'Desktop widgets are off.' })
        }
        catch { Set-Status "Couldn't switch the widgets: $($_.Exception.Message)" }
        Update-DeskTile
    }
    $script:DeskTile
}

function Update-DeskTile {
    if (-not $script:DeskTile) { return }
    $on = [bool](Read-DeskSettings).On
    Set-TileOn $script:DeskTile $on $(if ($on) { 'On your desktop' } else { 'Off' })
}
# === End widget: desktop widgets =======================================
#
#
#
# === Dock panels: host =================================================
# Glass Dock 2.0: the dock is the app. Its buttons open glass panels that
# pop up above it: apps, control centre, music, calendar, Discord, phone.
# Each panel lives in its own section below and registers itself with
# Register-DockPanel. The panel window is made once and reused; it hides
# when you click anywhere else, press Esc, or click the same button again.
$script:DockPanels = [ordered]@{}
$script:DockPanelHost = $null
$script:DockPanelOpen = ''
$script:DockPanelKeepOpen = $false
$script:DockPanelHiddenAt = [datetime]::MinValue
$script:DockPanelLastName = ''
# A pinned app whose name contains a key opens that panel (while the app is
# running) instead of just bringing the app forward.
$script:DockPinPanels = [ordered]@{ 'discord' = 'discord'; 'spotify' = 'music' }

# Maker: a function that returns the panel's content (a FrameworkElement),
# made fresh each time the panel opens. Updater (optional): called once a
# second while the panel is open.
function Register-DockPanel([string]$Name, [string]$Maker, [string]$Updater = '') {
    $script:DockPanels[$Name] = @{ Maker = $Maker; Updater = $Updater }
}

function Test-DockPanel([string]$Name) {
    $Name -and $script:DockPanels.Contains($Name) -and (Get-Command $script:DockPanels[$Name].Maker -ErrorAction SilentlyContinue)
}

# The panel for a pinned app, or '' when it has none.
function Get-DockPinPanel([string]$PinName) {
    $n = "$PinName".ToLowerInvariant()
    foreach ($k in $script:DockPinPanels.Keys) { if ($n -like "*$k*") { return $script:DockPinPanels[$k] } }
    ''
}

# Where a panel goes: centred over the dock button that opened it, just above
# the dock, and always on screen.
function Get-DockPanelPosition {
    param($WorkArea, [double]$AnchorX, [double]$DockTop, [double]$Width, [double]$Height, [double]$Gap = 4)
    $left = $AnchorX - $Width / 2
    $left = [Math]::Max([double]$WorkArea.X, [Math]::Min($left, $WorkArea.X + $WorkArea.Width - $Width))
    $top = $DockTop - $Gap - $Height
    $top = [Math]::Max([double]$WorkArea.Y, [Math]::Min($top, $WorkArea.Y + $WorkArea.Height - $Height))
    @{ Left = $left; Top = $top }
}

# The accent gradient tiles and buttons light up with.
function New-GlowAccentBrush {
    $glow = [Windows.Media.LinearGradientBrush]::new()
    $glow.StartPoint = '0,0'
    $glow.EndPoint = '1,1'
    $glow.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString((Get-ThemeColor '#8B7BFF')), 0))
    $glow.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString((Get-ThemeColor '#D06CF0')), 1))
    $glow
}

function New-DockPanelHost {
    $w = [Windows.Window]::new()
    $w.WindowStyle = 'None'
    $w.AllowsTransparency = $true
    $w.Background = [Windows.Media.Brushes]::Transparent
    $w.Topmost = $true
    $w.ShowInTaskbar = $false
    $w.ResizeMode = 'NoResize'
    $w.SizeToContent = 'WidthAndHeight'
    $w.Title = 'Glow panel'
    $w.FontFamily = 'Segoe UI Variable Text, Segoe UI'
    $w.Foreground = ConvertTo-Brush '#F0F0F7'
    $w.Resources.Add('AccentGlow', (New-GlowAccentBrush))
    $outer = [Windows.Controls.Grid]::new()
    $outer.Margin = 16
    $card = [Windows.Controls.Border]::new()
    $card.CornerRadius = 28
    $card.Padding = 16
    $card.Background = Get-DeskGlassBrush
    $card.BorderBrush = ConvertTo-Brush '#40FFFFFF'
    $card.BorderThickness = 1
    $shadow = [Windows.Media.Effects.DropShadowEffect]::new()
    $shadow.BlurRadius = 30
    $shadow.ShadowDepth = 6
    $shadow.Opacity = 0.45
    $shadow.Color = [Windows.Media.Colors]::Black
    $card.Effect = $shadow
    [void]$outer.Children.Add($card)
    $stack = [Windows.Controls.StackPanel]::new()
    $card.Child = $stack
    $body = [Windows.Controls.Border]::new()
    [void]$stack.Children.Add($body)
    $status = [Windows.Controls.TextBlock]::new()
    $status.FontSize = 12
    $status.Margin = '4,10,4,0'
    $status.Foreground = ConvertTo-Brush '#C8C8DA'
    $status.TextWrapping = 'Wrap'
    $status.MaxWidth = 420
    $status.Visibility = 'Collapsed'
    [void]$stack.Children.Add($status)
    $w.Content = $outer
    $w.Add_Deactivated({ param($s, $e) if (-not $script:DockPanelKeepOpen) { Hide-DockPanel } })
    $w.Add_PreviewKeyDown({ param($s, $e) if ($e.Key -eq 'Escape') { Hide-DockPanel } })
    $w.Add_SizeChanged({ param($s, $e) Set-DockPanelPosition })
    $script:DockPanelHost = [pscustomobject]@{ Window = $w; Body = $body; Status = $status; Card = $card; AnchorX = $null }
    $script:DockPanelHost
}

function Set-DockPanelPosition {
    $h = $script:DockPanelHost
    if (-not $h -or $h.Window.ActualWidth -le 0) { return }
    $wa = [Windows.SystemParameters]::WorkArea
    $anchor = $h.AnchorX
    $dockTop = $wa.Top + $wa.Height
    if ($script:DockUi -and $script:DockUi.Window.IsVisible) {
        $dockTop = $script:DockUi.Window.Top + 16
        if ($null -eq $anchor) { $anchor = $script:DockUi.Window.Left + $script:DockUi.Window.ActualWidth / 2 }
    }
    if ($null -eq $anchor) { $anchor = $wa.Left + $wa.Width / 2 }
    $pos = Get-DockPanelPosition -WorkArea @{ X = $wa.Left; Y = $wa.Top; Width = $wa.Width; Height = $wa.Height } `
        -AnchorX $anchor -DockTop $dockTop -Width $h.Window.ActualWidth -Height $h.Window.ActualHeight
    $h.Window.Left = $pos.Left
    $h.Window.Top = $pos.Top
}

# Opens a panel (or closes it, if it is the one already open). $From is the
# dock button that opened it, so the panel sits over it.
function Show-DockPanel {
    param([string]$Name, $From = $null)
    if (-not (Test-DockPanel $Name)) { return $false }
    $h = $script:DockPanelHost
    if ($h -and $h.Window.IsVisible -and $script:DockPanelOpen -eq $Name) { Hide-DockPanel; return $true }
    # Clicking the button of the open panel first closes it (the panel loses
    # focus); that click should not open it again.
    if ($script:DockPanelLastName -eq $Name -and ([datetime]::UtcNow - $script:DockPanelHiddenAt).TotalMilliseconds -lt 350) { return $true }
    if (-not $h) { $h = New-DockPanelHost }
    # In the dock's own process, tiles light up through this window and
    # Set-Status writes into the panel. (In Glow's window the panel borrows
    # Glow's.)
    if ($script:DesktopWidgetsMode) {
        $script:Window = $h.Window
        $script:StatusText = $h.Status
    }
    $h.AnchorX = $null
    if ($From -and $script:DockUi -and $script:DockUi.Window.IsVisible) {
        try {
            $p = $From.TranslatePoint([Windows.Point]::new($From.ActualWidth / 2, 0), $script:DockUi.Window)
            $h.AnchorX = $script:DockUi.Window.Left + $p.X
        }
        catch { }
    }
    $h.Status.Text = ''
    $h.Status.Visibility = 'Collapsed'
    $content = $null
    try { $content = & $script:DockPanels[$Name].Maker }
    catch {
        $t = [Windows.Controls.TextBlock]::new()
        $t.Text = "This panel couldn't open: $($_.Exception.Message)"
        $t.TextWrapping = 'Wrap'
        $t.MaxWidth = 320
        $content = $t
    }
    $h.Body.Child = $content
    $script:DockPanelOpen = $Name
    $h.Window.Show()
    [void]$h.Window.Activate()
    Set-DockPanelPosition
    $true
}

function Hide-DockPanel {
    $h = $script:DockPanelHost
    if ($script:DockPanelOpen) { $script:DockPanelLastName = $script:DockPanelOpen; $script:DockPanelHiddenAt = [datetime]::UtcNow }
    $script:DockPanelOpen = ''
    if (-not $h) { return }
    if ($h.Window.IsVisible) { $h.Window.Hide() }
    $h.Body.Child = $null
}

# Once a second from the dock: the open panel's updater, and the status line.
function Update-DockPanel {
    $h = $script:DockPanelHost
    if (-not $h -or -not $script:DockPanelOpen -or -not $h.Window.IsVisible) { return }
    $u = $script:DockPanels[$script:DockPanelOpen].Updater
    if ($u -and (Get-Command $u -ErrorAction SilentlyContinue)) { try { & $u } catch { Write-Verbose "$u failed: $($_.Exception.Message)" } }
    $h.Status.Visibility = $(if ($h.Status.Text) { 'Visible' } else { 'Collapsed' })
}

# --- Shared bits for panels (use these so every panel looks the same) ------------

# A rounded glass block, like the tiles in the video.
function New-DockPanelBlock {
    param([double]$Width = 0, [double]$Height = 0, [string]$Padding = '14,12')
    $b = [Windows.Controls.Border]::new()
    if ($Width) { $b.Width = $Width }
    if ($Height) { $b.Height = $Height }
    $b.CornerRadius = 20
    $b.Padding = $Padding
    $b.Margin = '0,0,10,10'
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $b.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $b.BorderThickness = 1
    $b
}

# A round glass button with an icon and a small label under it; $OnClick gets
# the button.
function New-DockPanelButton {
    param([string]$Glyph, [string]$Label, [scriptblock]$OnClick, [double]$Size = 52)
    $cell = [Windows.Controls.StackPanel]::new()
    $cell.Margin = '0,0,10,8'
    $cell.Cursor = 'Hand'
    $cell.Background = [Windows.Media.Brushes]::Transparent
    $circle = [Windows.Controls.Border]::new()
    $circle.Width = $Size
    $circle.Height = $Size
    $circle.CornerRadius = $Size / 2
    $circle.Background = ConvertTo-Brush '#26FFFFFF'
    $circle.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $circle.BorderThickness = 1
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 18
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $circle.Child = $g
    [void]$cell.Children.Add($circle)
    if ($Label) {
        $t = [Windows.Controls.TextBlock]::new()
        $t.Text = $Label
        $t.FontSize = 11
        $t.Margin = '0,5,0,0'
        $t.HorizontalAlignment = 'Center'
        $t.Foreground = ConvertTo-Brush '#E6E6F0'
        [void]$cell.Children.Add($t)
    }
    $cell.Tag = @{ Click = $OnClick; Circle = $circle; Glyph = $g }
    $cell.Add_MouseEnter({ param($s, $e) $s.Tag.Circle.Background = ConvertTo-Brush '#40FFFFFF' })
    $cell.Add_MouseLeave({ param($s, $e) $s.Tag.Circle.Background = ConvertTo-Brush '#26FFFFFF' })
    $cell.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag.Click $s } catch { Set-Status $_.Exception.Message } })
    $cell
}

# Small grey heading, like MUSIQUE in the video.
function New-DockPanelHeading([string]$Text) {
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Text.ToUpperInvariant()
    $t.FontSize = 11
    $t.FontWeight = 'SemiBold'
    $t.Margin = '4,0,0,10'
    $t.Foreground = ConvertTo-Brush '#C8C8DA'
    $t
}
# === End dock panels: host =============================================
#
#
#
# === Dock panel: apps ==================================================
# Code for this panel goes between this line and its End line.
$script:DockAppsList = $null
$script:DockAppsBox = $null
$script:DockAppsGrid = $null
$script:DockAppsShown = @()
$script:DockAppsCols = 4

# A name that fits under an icon: cut with '..' when too long.
function Get-DockAppsShort([string]$Name, [int]$Max = 12) {
    $n = "$Name".Trim()
    if ($Max -lt 3) { $Max = 3 }
    if ($n.Length -le $Max) { return $n }
    $n.Substring(0, $Max - 2).TrimEnd() + '..'
}
# How many grid rows hold this many apps.
function Get-DockAppsRows([int]$Count, [int]$Cols = 4) {
    if ($Count -le 0 -or $Cols -le 0) { return 0 }
    [int][Math]::Ceiling($Count / [double]$Cols)
}
# Apps that show for a search: best first; with no search, most used first.
function Get-DockAppsMatches($Apps, [string]$Query, $Counts, [int]$Max = 48) {
    @(Select-LauncherApps $Apps $Query $Counts $Max)
}
function Get-DockAppsAll {
    if ($null -eq $script:DockAppsList) {
        try { $script:DockAppsList = @(Get-LauncherApps) } catch { $script:DockAppsList = @() }
    }
    @($script:DockAppsList)
}
function Open-DockAppsApp($App) {
    try {
        Start-LauncherApp $App
        Add-LauncherCount $App.Id
        Hide-DockPanel
    }
    catch { Set-Status "Couldn't open $($App.Name): $($_.Exception.Message)" }
}
function New-DockAppsTile($App) {
    $cell = [Windows.Controls.StackPanel]::new()
    $cell.Width = 86
    $cell.Margin = '0,0,0,10'
    $cell.Cursor = 'Hand'
    $cell.Background = [Windows.Media.Brushes]::Transparent
    $cell.ToolTip = $App.Name
    $box = [Windows.Controls.Border]::new()
    $box.Width = 48
    $box.Height = 48
    $box.HorizontalAlignment = 'Center'
    $img = $false
    try { $img = Get-LauncherIconImage $App } catch { $img = $false }
    if ($img) {
        $pic = [Windows.Controls.Image]::new()
        $pic.Source = $img
        $pic.Width = 40
        $pic.Height = 40
        $pic.HorizontalAlignment = 'Center'
        $pic.VerticalAlignment = 'Center'
        $box.Child = $pic
    }
    else {
        $box.CornerRadius = 24
        $box.Background = ConvertTo-Brush '#26FFFFFF'
        $box.BorderBrush = ConvertTo-Brush '#33FFFFFF'
        $box.BorderThickness = 1
        $l = [Windows.Controls.TextBlock]::new()
        $l.Text = ("$($App.Name)" + '?').Substring(0, 1).ToUpperInvariant()
        $l.FontSize = 20
        $l.HorizontalAlignment = 'Center'
        $l.VerticalAlignment = 'Center'
        $box.Child = $l
    }
    [void]$cell.Children.Add($box)
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = Get-DockAppsShort $App.Name 12
    $t.FontSize = 11
    $t.Margin = '0,5,0,0'
    $t.HorizontalAlignment = 'Center'
    $t.Foreground = ConvertTo-Brush '#E6E6F0'
    [void]$cell.Children.Add($t)
    $cell.Tag = $App
    $cell.Add_MouseEnter({ param($s, $e) $s.Background = ConvertTo-Brush '#1AFFFFFF' })
    $cell.Add_MouseLeave({ param($s, $e) $s.Background = [Windows.Media.Brushes]::Transparent })
    $cell.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; Open-DockAppsApp $s.Tag })
    $cell
}
function Update-DockAppsGrid {
    if (-not $script:DockAppsGrid) { return }
    $q = ''
    if ($script:DockAppsBox) { $q = [string]$script:DockAppsBox.Text }
    $script:DockAppsGrid.Children.Clear()
    try {
        $script:DockAppsShown = @(Get-DockAppsMatches (Get-DockAppsAll) $q (Read-LauncherCounts))
        foreach ($a in $script:DockAppsShown) { [void]$script:DockAppsGrid.Children.Add((New-DockAppsTile $a)) }
        $script:DockAppsGrid.Rows = Get-DockAppsRows $script:DockAppsShown.Count $script:DockAppsCols
    }
    catch { Set-Status "Couldn't list apps: $($_.Exception.Message)" }
}
function New-DockAppsRound([string]$Glyph, [string]$Tip, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = 34
    $b.Height = 34
    $b.CornerRadius = 17
    $b.Margin = '8,0,0,0'
    $b.Cursor = 'Hand'
    $b.ToolTip = $Tip
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $b.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $b.BorderThickness = 1
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 15
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $b.Child = $g
    $b.Tag = $OnClick
    $b.Add_MouseEnter({ param($s, $e) $s.Background = ConvertTo-Brush '#40FFFFFF' })
    $b.Add_MouseLeave({ param($s, $e) $s.Background = ConvertTo-Brush '#26FFFFFF' })
    $b.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag $s } catch { Set-Status $_.Exception.Message } })
    $b
}
function Invoke-DockAppsPower([string]$Action) {
    try {
        Hide-DockPanel
        [void](Invoke-PowerAction -Action $Action)
    }
    catch { Set-Status $_.Exception.Message }
}
function Show-DockAppsPowerMenu($Anchor) {
    $menu = [Windows.Controls.ContextMenu]::new()
    $menu.PlacementTarget = $Anchor
    $menu.Placement = 'Top'
    foreach ($it in @(@('Lock', 'lock'), @('Sleep', 'sleep'), @('Restart', 'restart'), @('Shut down', 'shutdown'))) {
        $mi = [Windows.Controls.MenuItem]::new()
        $mi.Header = $it[0]
        $mi.Tag = $it[1]
        $mi.Add_Click({ param($s, $e) Invoke-DockAppsPower ([string]$s.Tag) })
        [void]$menu.Items.Add($mi)
    }
    $menu.IsOpen = $true
}
function New-DockAppsPanel {
    $root = [Windows.Controls.StackPanel]::new()
    $root.Width = 348
    # search box
    $sb = [Windows.Controls.Border]::new()
    $sb.CornerRadius = 18
    $sb.Height = 36
    $sb.Margin = '0,0,0,12'
    $sb.Background = ConvertTo-Brush '#26FFFFFF'
    $sb.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $sb.BorderThickness = 1
    $dock = [Windows.Controls.DockPanel]::new()
    $gl = [Windows.Controls.TextBlock]::new()
    $gl.Text = [string][char]0xE721
    $gl.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $gl.FontSize = 14
    $gl.Margin = '14,0,8,0'
    $gl.VerticalAlignment = 'Center'
    $gl.Foreground = ConvertTo-Brush '#C8C8DA'
    [Windows.Controls.DockPanel]::SetDock($gl, 'Left')
    [void]$dock.Children.Add($gl)
    $hint = [Windows.Controls.TextBlock]::new()
    $hint.Text = 'Search apps'
    $hint.IsHitTestVisible = $false
    $hint.Foreground = ConvertTo-Brush '#9A9AB0'
    $hint.VerticalAlignment = 'Center'
    $hint.Margin = '0,0,0,0'
    $tb = [Windows.Controls.TextBox]::new()
    $tb.Background = [Windows.Media.Brushes]::Transparent
    $tb.BorderThickness = 0
    $tb.Foreground = ConvertTo-Brush '#F0F0F7'
    $tb.CaretBrush = ConvertTo-Brush '#F0F0F7'
    $tb.VerticalContentAlignment = 'Center'
    $tb.Margin = '0,0,10,0'
    $tbHost = [Windows.Controls.Grid]::new()
    [void]$tbHost.Children.Add($tb)
    [void]$tbHost.Children.Add($hint)
    [void]$dock.Children.Add($tbHost)
    $sb.Child = $dock
    [void]$root.Children.Add($sb)
    $script:DockAppsBox = $tb
    $tb.Tag = $hint
    $tb.Add_TextChanged({ param($s, $e) $s.Tag.Visibility = $(if ($s.Text) { 'Collapsed' } else { 'Visible' }); Update-DockAppsGrid })
    $tb.Add_KeyDown({
            param($s, $e)
            if ($e.Key -eq 'Return') {
                $e.Handled = $true
                if ($script:DockAppsShown.Count -gt 0) { Open-DockAppsApp $script:DockAppsShown[0] }
            }
            elseif ($e.Key -eq 'Escape' -and $s.Text) { $e.Handled = $true; $s.Text = '' }
        })
    # grid
    $grid = [Windows.Controls.Primitives.UniformGrid]::new()
    $grid.Columns = $script:DockAppsCols
    $grid.VerticalAlignment = 'Top'
    $script:DockAppsGrid = $grid
    $sv = [Windows.Controls.ScrollViewer]::new()
    $sv.Height = 300
    $sv.VerticalScrollBarVisibility = 'Auto'
    $sv.Content = $grid
    [void]$root.Children.Add($sv)
    Update-DockAppsGrid
    # bottom bar
    $bar = [Windows.Controls.DockPanel]::new()
    $bar.Margin = '0,10,0,0'
    $right = [Windows.Controls.StackPanel]::new()
    $right.Orientation = 'Horizontal'
    [Windows.Controls.DockPanel]::SetDock($right, 'Right')
    [void]$right.Children.Add((New-DockAppsRound ([string][char]0xE701) 'Wi-Fi and sound' { Show-DockPanel 'control' | Out-Null }))
    [void]$right.Children.Add((New-DockAppsRound ([string][char]0xE713) 'Glow settings' { Hide-DockPanel; Start-Glow }))
    [void]$right.Children.Add((New-DockAppsRound ([string][char]0xE7E8) 'Power' { param($s) Show-DockAppsPowerMenu $s }))
    [void]$bar.Children.Add($right)
    $phone = [Windows.Controls.Border]::new()
    $phone.CornerRadius = 17
    $phone.Height = 34
    $phone.HorizontalAlignment = 'Left'
    $phone.Cursor = 'Hand'
    $phone.Background = ConvertTo-Brush '#26FFFFFF'
    $phone.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $phone.BorderThickness = 1
    $ps = [Windows.Controls.StackPanel]::new()
    $ps.Orientation = 'Horizontal'
    $ps.Margin = '14,0,16,0'
    $pg = [Windows.Controls.TextBlock]::new()
    $pg.Text = [string][char]0xE8EA
    $pg.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $pg.FontSize = 15
    $pg.VerticalAlignment = 'Center'
    $pg.Margin = '0,0,8,0'
    $pt = [Windows.Controls.TextBlock]::new()
    $pt.Text = 'Link a phone'
    $pt.FontSize = 12
    $pt.VerticalAlignment = 'Center'
    [void]$ps.Children.Add($pg)
    [void]$ps.Children.Add($pt)
    $phone.Child = $ps
    $phone.Add_MouseEnter({ param($s, $e) $s.Background = ConvertTo-Brush '#40FFFFFF' })
    $phone.Add_MouseLeave({ param($s, $e) $s.Background = ConvertTo-Brush '#26FFFFFF' })
    $phone.Add_MouseLeftButtonUp({
            param($s, $e)
            $e.Handled = $true
            if (Test-DockPanel 'phone') { [void](Show-DockPanel 'phone') } else { Set-Status 'Linking a phone is not ready yet.' }
        })
    [void]$bar.Children.Add($phone)
    [void]$root.Children.Add($bar)
    $tb.Dispatcher.BeginInvoke([Action] { try { [void]$script:DockAppsBox.Focus() } catch { } }, [Windows.Threading.DispatcherPriority]::Input) | Out-Null
    $root
}
Register-DockPanel 'apps' 'New-DockAppsPanel'
# === End dock panel: apps ==============================================
#
#
#
# === Dock panel: control centre ========================================
# The control centre: Wi-Fi, now playing, brightness and volume sliders,
# quick buttons, a timer and the power buttons.
$script:DockControl = $null
$script:DockControlTimer = New-CalendarTimerState
$script:DockControlTicker = $null
$script:DockControlTick = 0

# --- Pure helpers (tested) -------------------------------------------------------
function Get-DockControlLevel([double]$Y, [double]$Height) { Get-SoundLevelFromY $Y $Height }
# Speaker glyph: muted, or by level.
function Get-DockControlVolumeGlyph([int]$Level, [bool]$Muted) {
    if ($Muted -or $Level -le 0) { return [string][char]0xE74F }
    [string][char]0xE767
}
function Get-DockControlLevelText([string]$Name, [int]$Level, [bool]$Muted = $false) {
    if ($Muted) { return "$Name muted" }
    "$Name $Level%"
}
# What the timer block says: Running, Title, Sub, Big.
function Get-DockControlTimerText($Timer, [datetime]$Now) {
    if ($Timer.State -eq 'Running') {
        $mins = [int][Math]::Round($Timer.Total / 60)
        return @{ Running = $true; Title = 'Timer'; Sub = "$mins minute timer"; Big = (Format-CalendarTime (Get-CalendarTimerLeft $Timer $Now)) }
    }
    @{ Running = $false; Title = 'Timer'; Sub = 'Pick a time (minutes)'; Big = '' }
}
# What the mini player says: Title, Artist, Playing.
function Get-DockControlPlayingText($Now) {
    if (-not $Now -or -not "$($Now.Title)") { return @{ Title = 'Nothing playing'; Artist = ''; Playing = $false } }
    @{ Title = [string]$Now.Title; Artist = [string]$Now.Artist; Playing = ([string]$Now.Status -eq 'Playing') }
}

# --- Timer that outlives the panel -----------------------------------------------
function Update-DockControlTimerView {
    $c = $script:DockControl
    if (-not $c -or -not $c.ContainsKey('TimerBig')) { return }
    try {
        $t = Get-DockControlTimerText $script:DockControlTimer ([datetime]::Now)
        $c.TimerSub.Text = $t.Sub
        $c.TimerBig.Text = $t.Big
        $c.TimerBig.Visibility = $(if ($t.Running) { 'Visible' } else { 'Collapsed' })
        $c.TimerCancel.Visibility = $(if ($t.Running) { 'Visible' } else { 'Collapsed' })
        $c.TimerChips.Visibility = $(if ($t.Running) { 'Collapsed' } else { 'Visible' })
    }
    catch { Write-Verbose "Timer view: $($_.Exception.Message)" }
}
function Stop-DockControlTicker {
    if ($script:DockControlTicker) { $script:DockControlTicker.Stop() }
}
function Step-DockControlTimer {
    try {
        $mins = [int][Math]::Round($script:DockControlTimer.Total / 60)
        if (Step-CalendarTimerState $script:DockControlTimer ([datetime]::Now)) {
            Stop-DockControlTicker
            Stop-CalendarTimerState $script:DockControlTimer
            Invoke-CalendarAlarm
            try { Set-Status "Your $mins minute timer is done." } catch { }
        }
        Update-DockControlTimerView
    }
    catch { Write-Verbose "Timer step: $($_.Exception.Message)" }
}
function Start-DockControlTimer([double]$Minutes) {
    Start-CalendarTimerState $script:DockControlTimer $Minutes ([datetime]::Now)
    if (-not $script:DockControlTicker) {
        $t = [Windows.Threading.DispatcherTimer]::new()
        $t.Interval = [TimeSpan]::FromSeconds(1)
        $t.Add_Tick({ Step-DockControlTimer })
        $script:DockControlTicker = $t
    }
    $script:DockControlTicker.Start()
    Update-DockControlTimerView
}
function Stop-DockControlTimer {
    Stop-DockControlTicker
    Stop-CalendarTimerState $script:DockControlTimer
    Update-DockControlTimerView
}

# --- Look helpers ----------------------------------------------------------------
function New-DockControlGlyph([string]$Glyph, [double]$Size = 18) {
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = $Size
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $g
}
function New-DockControlText([string]$Text, [double]$Size = 12, [bool]$Bold = $false, [string]$Color = '') {
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Text
    $t.FontSize = $Size
    $t.TextTrimming = 'CharacterEllipsis'
    if ($Bold) { $t.FontWeight = 'SemiBold' }
    if ($Color) { $t.Foreground = ConvertTo-Brush $Color }
    $t
}
function Get-DockControlLitBrush {
    try { return $script:Window.FindResource('AccentGlow') } catch { New-GlowAccentBrush }
}
# A round or square clickable cell with a glyph. Tag.Click runs on click.
function New-DockControlRound([string]$Glyph, [double]$Size, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = $Size
    $b.Height = $Size
    $b.CornerRadius = $Size / 2
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $b.Cursor = 'Hand'
    $b.Child = (New-DockControlGlyph $Glyph ($Size * 0.45))
    $b.Tag = @{ Click = $OnClick }
    $b.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag.Click $s } catch { Set-Status $_.Exception.Message } })
    $b
}
function New-DockControlChip([string]$Text, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.CornerRadius = 14
    $b.Padding = '11,5'
    $b.Margin = '0,0,6,6'
    $b.Background = ConvertTo-Brush '#26FFFFFF'
    $b.Cursor = 'Hand'
    $b.Child = (New-DockControlText $Text 12 $true)
    $b.Tag = @{ Click = $OnClick }
    $b.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag.Click $s } catch { Set-Status $_.Exception.Message } })
    $b
}
function Set-DockControlLit($Border, [bool]$Lit) {
    if ($Lit) { $Border.Background = Get-DockControlLitBrush } else { $Border.Background = ConvertTo-Brush '#26FFFFFF' }
}

# --- Sliders ---------------------------------------------------------------------
function Set-DockControlSliderLevel($S, [int]$Level, [bool]$Final) {
    $Level = [Math]::Max(0, [Math]::Min(100, $Level))
    $S.Level = $Level
    $S.Fill.Height = [Math]::Round($S.Track.Height * $Level / 100)
    $S.Icon.Foreground = ConvertTo-Brush $(if ($Level -gt 12) { '#2A2A3A' } else { '#F0F0F7' })
    if ($S.Key -eq 'volume') { $S.Icon.Text = Get-DockControlVolumeGlyph $Level ([bool]$S.Muted) }
    $S.Track.ToolTip = Get-DockControlLevelText $S.Name $Level ([bool]$S.Muted)
    $gap = $(if ($S.Key -eq 'volume') { 60 } else { 250 })
    if (-not $Final -and $S.Last.ElapsedMilliseconds -lt $gap) { return }
    $S.Last.Restart()
    if ($S.Key -eq 'volume') {
        if ($S.Muted -and $Level -gt 0) { [void](Set-SoundMute $false); $S.Muted = $false }
        [void](Set-SoundVolume $Level)
    }
    else { [void](Set-SoundBrightness $Level $S.Source) }
}
function New-DockControlSlider([string]$Key, [string]$Name, [string]$Glyph) {
    $track = [Windows.Controls.Border]::new()
    $track.Width = 64
    $track.Height = 150
    $track.CornerRadius = 22
    $track.Margin = '0,0,10,10'
    $track.ClipToBounds = $true
    $track.Background = ConvertTo-Brush '#26FFFFFF'
    $track.Cursor = 'Hand'
    $grid = [Windows.Controls.Grid]::new()
    $fill = [Windows.Controls.Border]::new()
    $fill.VerticalAlignment = 'Bottom'
    $fill.Height = 0
    $fill.IsHitTestVisible = $false
    $fill.Background = ConvertTo-Brush '#F0F0F7'
    [void]$grid.Children.Add($fill)
    $icon = New-DockControlGlyph $Glyph 20
    $icon.VerticalAlignment = 'Bottom'
    $icon.Margin = '0,0,0,14'
    $icon.IsHitTestVisible = $false
    [void]$grid.Children.Add($icon)
    $track.Child = $grid
    $s = @{ Key = $Key; Name = $Name; Track = $track; Fill = $fill; Icon = $icon; Level = 0; Muted = $false; Available = $false
        Source = 'wmi'; Dragging = $false; Last = [Diagnostics.Stopwatch]::StartNew() }
    $track.Tag = $s
    $track.Opacity = 0.45
    $track.ToolTip = 'Not available on this PC'
    $track.Add_MouseLeftButtonDown({
            param($src, $e)
            try {
                $s = $src.Tag
                if (-not $s.Available) { return }
                $s.Dragging = $true
                [void]$src.CaptureMouse()
                Set-DockControlSliderLevel $s (Get-DockControlLevel $e.GetPosition($src).Y $src.Height) $false
            }
            catch { Set-Status $_.Exception.Message }
        })
    $track.Add_MouseMove({
            param($src, $e)
            try {
                $s = $src.Tag
                if ($s.Dragging) { Set-DockControlSliderLevel $s (Get-DockControlLevel $e.GetPosition($src).Y $src.Height) $false }
            }
            catch { }
        })
    $track.Add_MouseLeftButtonUp({
            param($src, $e)
            try {
                $s = $src.Tag
                if (-not $s.Dragging) { return }
                $s.Dragging = $false
                $src.ReleaseMouseCapture()
                Set-DockControlSliderLevel $s (Get-DockControlLevel $e.GetPosition($src).Y $src.Height) $true
            }
            catch { Set-Status $_.Exception.Message }
        })
    $track.Add_MouseWheel({
            param($src, $e)
            try {
                $s = $src.Tag
                if (-not $s.Available) { return }
                Set-DockControlSliderLevel $s ($s.Level + 5 * [Math]::Sign($e.Delta)) $true
                $e.Handled = $true
            }
            catch { Set-Status $_.Exception.Message }
        })
    $s
}
function Set-DockControlSliderState($S, $State) {
    if ($State) {
        $S.Available = $true
        $S.Track.Opacity = 1
        if ($S.Key -eq 'volume') { $S.Muted = [bool]$State.Muted }
        else { $S.Source = [string]$State.Source }
        if (-not $S.Dragging) { Set-DockControlSliderLevel $S ([int]$State.Level) $false }
        $S.Last.Restart()
    }
    else {
        $S.Available = $false
        $S.Track.Opacity = 0.45
        $S.Track.ToolTip = 'Not available on this PC'
    }
}

# --- Refreshing ------------------------------------------------------------------
function Update-DockControlNetwork {
    $c = $script:DockControl
    $wired = $false
    $wifi = Get-NetworkWifi
    if (-not $wifi.Connected) { $wired = [bool](Get-NetworkWired) }
    $t = Get-NetworkWifiText $wifi $wired
    $c.WifiTitle.Text = $t.Title
    $c.WifiSub.Text = $t.Sub
    $c.WifiGlyph.Text = $t.Glyph
    Set-DockControlLit $c.WifiCircle $t.Lit
    $bt = [string](Get-NetworkBluetooth)
    $c.BtState = $bt
    Set-DockControlLit $c.BtBlock ($bt -eq 'on')
}
function Update-DockControlPlaying {
    $c = $script:DockControl
    $now = Get-NowPlaying
    $t = Get-DockControlPlayingText $now
    $c.PlayTitle.Text = $t.Title
    $c.PlayArtist.Text = $t.Artist
    $c.PlayArtist.Visibility = $(if ($t.Artist) { 'Visible' } else { 'Collapsed' })
    $c.PlayPause.Child.Text = $(if ($t.Playing) { [string][char]0xE769 } else { [string][char]0xE768 })
    $c.ArtBox.Child = $null
    $art = $null
    if ($now -and $now.ContainsKey('Art')) { $art = $now.Art }
    if ($art) {
        $img = [Windows.Controls.Image]::new()
        $img.Source = $art
        $img.Stretch = 'UniformToFill'
        $c.ArtBox.Child = $img
        $c.ArtBox.Background = [Windows.Media.Brushes]::Transparent
    }
    else {
        $c.ArtBox.Background = ConvertTo-Brush '#E0A040'
        $c.ArtBox.Child = (New-DockControlGlyph ([string][char]0xE8D6) 16)
    }
}
function Update-DockControlLevels {
    $c = $script:DockControl
    if (-not $c.Volume.Dragging) {
        $v = Get-SoundVolume
        Set-DockControlSliderState $c.Volume $v
        $muted = [bool]($v -and $v.Muted)
        Set-DockControlLit $c.MuteBlock $muted
        $c.MuteLabel.Text = $(if ($muted) { 'Muted' } else { 'Mute' })
    }
    if (-not $c.Brightness.Dragging) { Set-DockControlSliderState $c.Brightness (Get-SoundBrightness) }
}

function Update-DockControlPanel {
    $c = $script:DockControl
    if (-not $c) { return }
    $script:DockControlTick++
    try { Update-DockControlTimerView } catch { }
    try { Update-DockControlLevels } catch { Write-Verbose "Levels: $($_.Exception.Message)" }
    if ($script:DockControlTick % 5 -eq 0) { try { Update-DockControlNetwork } catch { Write-Verbose "Network: $($_.Exception.Message)" } }
    if ($script:DockControlTick % 2 -eq 0) { try { Update-DockControlPlaying } catch { Write-Verbose "Playing: $($_.Exception.Message)" } }
}

# --- The panel -------------------------------------------------------------------
function New-DockControlSquare([string]$Glyph, [string]$Label, [scriptblock]$OnClick) {
    $b = New-DockPanelBlock -Width 94 -Height 70 -Padding '6'
    $b.Cursor = 'Hand'
    $sp = [Windows.Controls.StackPanel]::new()
    $sp.VerticalAlignment = 'Center'
    $g = New-DockControlGlyph $Glyph 20
    $l = New-DockControlText $Label 11
    $l.HorizontalAlignment = 'Center'
    $l.Margin = '0,4,0,0'
    [void]$sp.Children.Add($g)
    [void]$sp.Children.Add($l)
    $b.Child = $sp
    $b.Tag = @{ Click = $OnClick; Label = $l; Glyph = $g }
    $b.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag.Click $s } catch { Set-Status $_.Exception.Message } })
    $b
}

function New-DockControlPanel {
    $c = @{ BtState = 'none' }
    $root = [Windows.Controls.StackPanel]::new()
    $root.Width = 360

    # Row 1: Wi-Fi and the mini player.
    $row1 = [Windows.Controls.StackPanel]::new()
    $row1.Orientation = 'Horizontal'
    $wifi = New-DockPanelBlock -Width 170 -Height 112
    $wifi.Cursor = 'Hand'
    $ws = [Windows.Controls.StackPanel]::new()
    $c.WifiCircle = [Windows.Controls.Border]::new()
    $c.WifiCircle.Width = 40
    $c.WifiCircle.Height = 40
    $c.WifiCircle.CornerRadius = 20
    $c.WifiCircle.HorizontalAlignment = 'Left'
    $c.WifiCircle.Background = ConvertTo-Brush '#26FFFFFF'
    $c.WifiGlyph = New-DockControlGlyph ([string][char]0xE701) 18
    $c.WifiCircle.Child = $c.WifiGlyph
    $c.WifiTitle = New-DockControlText 'Wi-Fi' 14 $true
    $c.WifiTitle.Margin = '0,10,0,0'
    $c.WifiSub = New-DockControlText 'Checking...' 11 $false '#C8C8DA'
    foreach ($e in @($c.WifiCircle, $c.WifiTitle, $c.WifiSub)) { [void]$ws.Children.Add($e) }
    $wifi.Child = $ws
    $wifi.Add_MouseLeftButtonUp({ param($s, $e) try { Open-NetworkSettings 'ms-availablenetworks:' 'ms-settings:network-wifi' } catch { Set-Status $_.Exception.Message } })
    [void]$row1.Children.Add($wifi)

    $play = New-DockPanelBlock -Width 170 -Height 112 -Padding '12,10'
    $ps = [Windows.Controls.StackPanel]::new()
    $head = [Windows.Controls.StackPanel]::new()
    $head.Orientation = 'Horizontal'
    $c.ArtBox = [Windows.Controls.Border]::new()
    $c.ArtBox.Width = 36
    $c.ArtBox.Height = 36
    $c.ArtBox.CornerRadius = 8
    $c.ArtBox.ClipToBounds = $true
    $c.ArtBox.Background = ConvertTo-Brush '#E0A040'
    $c.ArtBox.Child = (New-DockControlGlyph ([string][char]0xE8D6) 16)
    [void]$head.Children.Add($c.ArtBox)
    $tx = [Windows.Controls.StackPanel]::new()
    $tx.Margin = '8,0,0,0'
    $tx.Width = 100
    $c.PlayTitle = New-DockControlText 'Nothing playing' 12 $true
    $c.PlayArtist = New-DockControlText '' 11 $false '#C8C8DA'
    $c.PlayArtist.Visibility = 'Collapsed'
    [void]$tx.Children.Add($c.PlayTitle)
    [void]$tx.Children.Add($c.PlayArtist)
    [void]$head.Children.Add($tx)
    [void]$ps.Children.Add($head)
    $btns = [Windows.Controls.StackPanel]::new()
    $btns.Orientation = 'Horizontal'
    $btns.HorizontalAlignment = 'Center'
    $btns.Margin = '0,12,0,0'
    $prev = New-DockControlRound ([string][char]0xE892) 30 { [void](Send-NowPlayingAction 'previous') }
    $c.PlayPause = New-DockControlRound ([string][char]0xE768) 30 { [void](Send-NowPlayingAction 'playpause') }
    $next = New-DockControlRound ([string][char]0xE893) 30 { [void](Send-NowPlayingAction 'next') }
    foreach ($b in @($prev, $c.PlayPause, $next)) { $b.Margin = '4,0'; [void]$btns.Children.Add($b) }
    [void]$ps.Children.Add($btns)
    $play.Child = $ps
    [void]$row1.Children.Add($play)
    [void]$root.Children.Add($row1)

    # Row 2: sliders and quick buttons.
    $row2 = [Windows.Controls.StackPanel]::new()
    $row2.Orientation = 'Horizontal'
    $c.Brightness = New-DockControlSlider 'brightness' 'Brightness' ([string][char]0xE706)
    $c.Volume = New-DockControlSlider 'volume' 'Volume' ([string][char]0xE767)
    [void]$row2.Children.Add($c.Brightness.Track)
    [void]$row2.Children.Add($c.Volume.Track)
    $grid = [Windows.Controls.StackPanel]::new()
    $r1 = [Windows.Controls.StackPanel]::new()
    $r1.Orientation = 'Horizontal'
    $r2 = [Windows.Controls.StackPanel]::new()
    $r2.Orientation = 'Horizontal'
    $cap = New-DockControlSquare ([string][char]0xE722) 'Capture' { Hide-DockPanel; [void](Invoke-PowerAction 'screenshot') }
    $mute = New-DockControlSquare ([string][char]0xE74F) 'Mute' {
        $v = Get-SoundVolume
        $to = -not ($v -and $v.Muted)
        [void](Set-SoundMute $to)
        $script:DockControl.Volume.Muted = $to
        Set-DockControlLit $script:DockControl.MuteBlock $to
        $script:DockControl.MuteLabel.Text = $(if ($to) { 'Muted' } else { 'Mute' })
        $script:DockControl.Volume.Icon.Text = Get-DockControlVolumeGlyph ([int]$script:DockControl.Volume.Level) $to
    }
    $bt = New-DockControlSquare ([string][char]0xE702) 'Bluetooth' {
        $st = [string](Get-NetworkBluetooth)
        if ($st -eq 'none') { Open-NetworkSettings 'ms-settings:bluetooth' ''; return }
        $on = ($st -ne 'on')
        if (-not (Set-NetworkBluetooth $on)) { Set-Status "Couldn't change Bluetooth."; return }
        $script:DockControl.BtState = $(if ($on) { 'on' } else { 'off' })
        Set-DockControlLit $script:DockControl.BtBlock $on
    }
    $set = New-DockControlSquare ([string][char]0xE713) 'Settings' { Hide-DockPanel; Start-Glow }
    $c.MuteBlock = $mute
    $c.MuteLabel = $mute.Tag.Label
    $c.BtBlock = $bt
    foreach ($b in @($cap, $mute)) { [void]$r1.Children.Add($b) }
    foreach ($b in @($bt, $set)) { [void]$r2.Children.Add($b) }
    [void]$grid.Children.Add($r1)
    [void]$grid.Children.Add($r2)
    [void]$row2.Children.Add($grid)
    [void]$root.Children.Add($row2)

    # Row 3: timer.
    $tb = New-DockPanelBlock -Width 350 -Padding '14,12'
    $ts = [Windows.Controls.StackPanel]::new()
    $th = [Windows.Controls.StackPanel]::new()
    $th.Orientation = 'Horizontal'
    $circ = [Windows.Controls.Border]::new()
    $circ.Width = 36
    $circ.Height = 36
    $circ.CornerRadius = 18
    $circ.Background = ConvertTo-Brush '#E0A040'
    $circ.Child = (New-DockControlGlyph ([string][char]0xE916) 16)
    [void]$th.Children.Add($circ)
    $tt = [Windows.Controls.StackPanel]::new()
    $tt.Margin = '10,0,0,0'
    $tt.VerticalAlignment = 'Center'
    [void]$tt.Children.Add((New-DockControlText 'Timer' 14 $true))
    $c.TimerSub = New-DockControlText 'Pick a time (minutes)' 11 $false '#C8C8DA'
    [void]$tt.Children.Add($c.TimerSub)
    [void]$th.Children.Add($tt)
    [void]$ts.Children.Add($th)
    $c.TimerChips = [Windows.Controls.WrapPanel]::new()
    $c.TimerChips.Margin = '0,10,0,0'
    foreach ($m in 1, 5, 10, 15, 30, 60) {
        $chip = New-DockControlChip "$m" { param($s) Start-DockControlTimer ([double]$s.Tag.Minutes) }
        $chip.Tag.Minutes = $m
        [void]$c.TimerChips.Children.Add($chip)
    }
    [void]$ts.Children.Add($c.TimerChips)
    $c.TimerBig = New-DockControlText '' 30 $false
    $c.TimerBig.Margin = '0,8,0,0'
    $c.TimerBig.Visibility = 'Collapsed'
    [void]$ts.Children.Add($c.TimerBig)
    $c.TimerCancel = New-DockControlChip 'Cancel' { Stop-DockControlTimer }
    $c.TimerCancel.HorizontalAlignment = 'Left'
    $c.TimerCancel.Margin = '0,6,0,0'
    $c.TimerCancel.Visibility = 'Collapsed'
    [void]$ts.Children.Add($c.TimerCancel)
    $tb.Child = $ts
    [void]$root.Children.Add($tb)

    # Row 4: power.
    $row4 = [Windows.Controls.StackPanel]::new()
    $row4.Orientation = 'Horizontal'
    $row4.HorizontalAlignment = 'Center'
    foreach ($p in @(@(0xE72E, 'Lock', 'lock'), @(0xE708, 'Sleep', 'sleep'), @(0xE777, 'Restart', 'restart'), @(0xE7E8, 'Shut down', 'shutdown'))) {
        $btn = New-DockPanelButton ([string][char]$p[0]) $p[1] { param($s) Hide-DockPanel; [void](Invoke-PowerAction $s.Tag.Action) } -Size 48
        $btn.Tag.Action = $p[2]
        $btn.Margin = '8,0,8,0'
        [void]$row4.Children.Add($btn)
    }
    [void]$root.Children.Add($row4)

    $script:DockControl = $c
    $script:DockControlTick = 0
    try { Update-DockControlLevels } catch { }
    try { Update-DockControlNetwork } catch { }
    try { Update-DockControlPlaying } catch { }
    Update-DockControlTimerView
    $root
}
Register-DockPanel 'control' 'New-DockControlPanel' 'Update-DockControlPanel'
# === End dock panel: control centre ====================================
#
#
#
# === Dock panel: music =================================================
$script:DockMusicIcons = 'Segoe Fluent Icons, Segoe MDL2 Assets'
$script:DockMusicState = $null
$script:DockMusicUi = $null
$script:DockMusicVolStamp = [Diagnostics.Stopwatch]::StartNew()

# Pure helpers ----------------------------------------------------------
# Where the song is now: the position at the last read plus the time since, while playing.
function Get-DockMusicPosition([double]$Position, [double]$Length, [bool]$Playing, [double]$Elapsed) {
    $p = $Position
    if ($Playing -and $Elapsed -gt 0) { $p += $Elapsed }
    if ($p -lt 0) { $p = 0 }
    if ($Length -gt 0 -and $p -gt $Length) { $p = $Length }
    $p
}
# The three lines next to the art.
function Get-DockMusicTexts($Now) {
    if (-not $Now -or -not $Now.ContainsKey('Title') -or -not $Now.Title) {
        return @{ Empty = $true; Title = 'Nothing playing'; Artist = 'Play something in Spotify, YouTube or any music app'; Album = '' }
    }
    $album = ''
    if ($Now.ContainsKey('Album') -and $Now.Album) { $album = [string]$Now.Album }
    $artist = ''
    if ($Now.ContainsKey('Artist') -and $Now.Artist) { $artist = [string]$Now.Artist }
    @{ Empty = $false; Title = [string]$Now.Title; Artist = $artist; Album = $album }
}
function Get-DockMusicPlayGlyph([bool]$Playing) { if ($Playing) { [string][char]0xE769 } else { [string][char]0xE768 } }
function Get-DockMusicNowKey($Now) {
    if (-not $Now -or -not $Now.ContainsKey('Title')) { return '' }
    $a = ''
    if ($Now.ContainsKey('Artist')) { $a = [string]$Now.Artist }
    "$($Now.Title)|$a"
}

# UI -------------------------------------------------------------------
function New-DockMusicIconText([string]$Glyph, [double]$Size, [string]$Color) {
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = $script:DockMusicIcons
    $g.FontSize = $Size
    $g.Foreground = ConvertTo-Brush $Color
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $g
}
function New-DockMusicRoundButton([string]$Glyph, [double]$Size, [double]$GlyphSize, [bool]$Bright, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = $Size
    $b.Height = $Size
    $b.CornerRadius = $Size / 2
    $b.Cursor = 'Hand'
    $b.Margin = '8,0'
    if ($Bright) {
        $b.Background = ConvertTo-Brush '#F0F0F7'
        $b.Child = New-DockMusicIconText $Glyph $GlyphSize '#202030'
    }
    else {
        $b.Background = [Windows.Media.Brushes]::Transparent
        $b.Child = New-DockMusicIconText $Glyph $GlyphSize '#F0F0F7'
    }
    $b.Tag = $OnClick
    $b.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag } catch { Set-Status $_.Exception.Message } })
    $b
}
# A white bar with a rounded track. Returns @{ Root; Fill } ; set the fill with Set-DockMusicBar.
function New-DockMusicBar([double]$Height) {
    $track = [Windows.Controls.Border]::new()
    $track.Height = $Height
    $track.CornerRadius = $Height / 2
    $track.Background = ConvertTo-Brush '#33FFFFFF'
    $track.VerticalAlignment = 'Center'
    $fill = [Windows.Controls.Border]::new()
    $fill.Height = $Height
    $fill.CornerRadius = $Height / 2
    $fill.Background = ConvertTo-Brush '#F0F0F7'
    $fill.HorizontalAlignment = 'Left'
    $fill.Width = 0
    $grid = [Windows.Controls.Grid]::new()
    $grid.Height = 22
    $grid.Background = [Windows.Media.Brushes]::Transparent
    [void]$grid.Children.Add($track)
    [void]$grid.Children.Add($fill)
    $fill.VerticalAlignment = 'Center'
    @{ Root = $grid; Fill = $fill }
}
function Set-DockMusicBar($Bar, [double]$Fraction) {
    $w = $Bar.Root.ActualWidth
    if ($w -le 0) { $w = 200 }
    $Bar.Fill.Width = [Math]::Max(0, [Math]::Min(1, $Fraction)) * $w
}

function Set-DockMusicArt($Image) {
    $ui = $script:DockMusicUi
    if ($Image) {
        $brush = [Windows.Media.ImageBrush]::new($Image)
        $brush.Stretch = 'UniformToFill'
        $ui.Art.Background = $brush
        $ui.ArtGlyph.Visibility = 'Collapsed'
    }
    else {
        $g = [Windows.Media.LinearGradientBrush]::new()
        $g.StartPoint = [Windows.Point]::new(0, 0)
        $g.EndPoint = [Windows.Point]::new(1, 1)
        $g.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString('#F2B35A'), 0))
        $g.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString('#C2562E'), 1))
        $ui.Art.Background = $g
        $ui.ArtGlyph.Visibility = 'Visible'
    }
}

function Set-DockMusicVolume([int]$Level, [bool]$Force) {
    $ui = $script:DockMusicUi
    if (-not $ui) { return }
    $Level = [Math]::Max(0, [Math]::Min(100, $Level))
    Set-DockMusicBar $ui.Vol ($Level / 100.0)
    if ($Force -or $script:DockMusicVolStamp.ElapsedMilliseconds -ge 60) {
        $script:DockMusicVolStamp.Restart()
        try { [void](Set-SoundVolume $Level) } catch { Set-Status $_.Exception.Message }
    }
}
function Get-DockMusicVolFromMouse($Sender, $E) {
    $w = $Sender.ActualWidth
    if ($w -le 0) { return 0 }
    [int][Math]::Round(100 * $E.GetPosition($Sender).X / $w)
}

# Reads the player (or takes $Now in tests) and draws the panel.
function Update-DockMusicPanel($NowOverride = $null, [bool]$UseOverride = $false) {
    $ui = $script:DockMusicUi
    if (-not $ui) { return }
    try {
        $now = $NowOverride
        if (-not $UseOverride) { $now = Get-NowPlaying }
        $texts = Get-DockMusicTexts $now
        $ui.Title.Text = $texts.Title
        $ui.Artist.Text = $texts.Artist
        $ui.Album.Text = $texts.Album
        $ui.Album.Visibility = if ($texts.Album) { 'Visible' } else { 'Collapsed' }
        $ui.Controls.Opacity = if ($texts.Empty) { 0.4 } else { 1.0 }
        $ui.Controls.IsHitTestVisible = -not $texts.Empty
        $key = Get-DockMusicNowKey $now
        if ($texts.Empty) {
            $script:DockMusicState = $null
            if ($ui.ArtKey -ne '') { $ui.ArtKey = ''; Set-DockMusicArt $null }
            $ui.PlayGlyph.Text = Get-DockMusicPlayGlyph $false
            $ui.Elapsed.Text = '0:00'
            $ui.Total.Text = '0:00'
            Set-DockMusicBar $ui.Bar 0
        }
        else {
            $playing = ($now.ContainsKey('Status') -and $now.Status -eq 'Playing')
            $pos = 0.0; $len = 0.0
            if ($now.ContainsKey('PositionSeconds')) { $pos = [double]$now.PositionSeconds }
            if ($now.ContainsKey('LengthSeconds')) { $len = [double]$now.LengthSeconds }
            $script:DockMusicState = @{ Pos = $pos; Len = $len; At = [DateTime]::UtcNow; Playing = $playing }
            if ($ui.ArtKey -ne $key) {
                $ui.ArtKey = $key
                $art = $null
                if ($now.ContainsKey('Art')) { $art = $now.Art }
                Set-DockMusicArt $art
            }
            $ui.PlayGlyph.Text = Get-DockMusicPlayGlyph $playing
            $ui.App = if ($now.ContainsKey('App')) { [string]$now.App } else { '' }
            $ui.Elapsed.Text = Format-NowPlayingTime $pos
            $ui.Total.Text = Format-NowPlayingTime $len
            Set-DockMusicBar $ui.Bar (Get-NowPlayingProgress $pos $len)
        }
        if (Get-Command Test-DockLyricsOn -ErrorAction SilentlyContinue) {
            $on = [bool](Test-DockLyricsOn)
            $ui.LyricsPill.Background = ConvertTo-Brush $(if ($on) { '#55FFFFFF' } else { '#26FFFFFF' })
        }
    }
    catch { Set-Status $_.Exception.Message }
    Step-DockMusicClock
}
# Moves the bar between reads (the player is only asked once a second).
function Step-DockMusicClock {
    $ui = $script:DockMusicUi
    $st = $script:DockMusicState
    if (-not $ui -or -not $st) { return }
    $p = Get-DockMusicPosition $st.Pos $st.Len $st.Playing ([DateTime]::UtcNow - $st.At).TotalSeconds
    $ui.Elapsed.Text = Format-NowPlayingTime $p
    Set-DockMusicBar $ui.Bar (Get-NowPlayingProgress $p $st.Len)
}

function Invoke-DockMusicAction([string]$Action) {
    try {
        if (-not (Send-NowPlayingAction $Action)) { Set-Status 'No player answered.'; return }
        $st = $script:DockMusicState
        if ($Action -eq 'playpause' -and $st) {
            $p = Get-DockMusicPosition $st.Pos $st.Len $st.Playing ([DateTime]::UtcNow - $st.At).TotalSeconds
            $st.Pos = $p; $st.At = [DateTime]::UtcNow; $st.Playing = -not $st.Playing
            $script:DockMusicUi.PlayGlyph.Text = Get-DockMusicPlayGlyph $st.Playing
        }
    }
    catch { Set-Status $_.Exception.Message }
}
function Open-DockMusicPlayer {
    try {
        $app = ''
        if ($script:DockMusicUi) { $app = [string]$script:DockMusicUi.App }
        if (-not $app) { return }
        $p = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like "*$app*" -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
        if ($p) { Show-DockWindowOf $p.Id }
    }
    catch { Set-Status $_.Exception.Message }
}
function Switch-DockMusicLyrics {
    try {
        if (-not (Get-Command Show-DockLyrics -ErrorAction SilentlyContinue)) { Set-Status 'Lyrics are not available.'; return }
        $on = $false
        if (Get-Command Test-DockLyricsOn -ErrorAction SilentlyContinue) { $on = [bool](Test-DockLyricsOn) }
        if ($on -and (Get-Command Hide-DockLyrics -ErrorAction SilentlyContinue)) { Hide-DockLyrics } else { Show-DockLyrics }
        Update-DockMusicPanel $null $true
    }
    catch { Set-Status $_.Exception.Message }
}

function New-DockMusicPanel {
    $root = [Windows.Controls.StackPanel]::new()
    $root.Width = 348

    # Heading with the "..." button.
    $head = [Windows.Controls.DockPanel]::new()
    $more = [Windows.Controls.TextBlock]::new()
    $more.Text = '...'
    $more.FontSize = 18
    $more.FontWeight = 'Bold'
    $more.Cursor = 'Hand'
    $more.Margin = '0,-6,6,0'
    $more.Foreground = ConvertTo-Brush '#C8C8DA'
    $more.ToolTip = 'Open the player'
    $more.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; Open-DockMusicPlayer })
    [Windows.Controls.DockPanel]::SetDock($more, 'Right')
    [void]$head.Children.Add($more)
    [void]$head.Children.Add((New-DockPanelHeading 'Music'))
    [void]$root.Children.Add($head)

    # Art and text.
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $row.Margin = '0,0,0,14'
    $art = [Windows.Controls.Border]::new()
    $art.Width = 130
    $art.Height = 130
    $art.CornerRadius = 18
    $art.Margin = '0,0,14,0'
    $artGlyph = New-DockMusicIconText ([string][char]0xE8D6) 48 '#F0F0F7'
    $art.Child = $artGlyph
    [void]$row.Children.Add($art)
    $col = [Windows.Controls.StackPanel]::new()
    $col.Width = 204
    $col.VerticalAlignment = 'Center'
    $title = [Windows.Controls.TextBlock]::new()
    $title.FontSize = 18
    $title.FontWeight = 'Bold'
    $title.TextWrapping = 'Wrap'
    $title.MaxHeight = 70
    $title.TextTrimming = 'CharacterEllipsis'
    $title.Foreground = ConvertTo-Brush '#F0F0F7'
    $artist = [Windows.Controls.TextBlock]::new()
    $artist.FontSize = 14
    $artist.TextWrapping = 'Wrap'
    $artist.Margin = '0,4,0,0'
    $artist.Foreground = ConvertTo-Brush '#E6E6F0'
    $album = [Windows.Controls.TextBlock]::new()
    $album.FontSize = 12
    $album.Margin = '0,2,0,0'
    $album.TextTrimming = 'CharacterEllipsis'
    $album.Foreground = ConvertTo-Brush '#9A9AB0'
    foreach ($c in @($title, $artist, $album)) { [void]$col.Children.Add($c) }
    [void]$row.Children.Add($col)
    [void]$root.Children.Add($row)

    # Controls.
    $controls = [Windows.Controls.StackPanel]::new()
    $controls.Orientation = 'Horizontal'
    $controls.HorizontalAlignment = 'Center'
    $controls.Margin = '0,0,0,10'
    [void]$controls.Children.Add((New-DockMusicRoundButton ([string][char]0xE892) 44 20 $false { Invoke-DockMusicAction 'previous' }))
    $play = New-DockMusicRoundButton (Get-DockMusicPlayGlyph $false) 56 24 $true { Invoke-DockMusicAction 'playpause' }
    [void]$controls.Children.Add($play)
    [void]$controls.Children.Add((New-DockMusicRoundButton ([string][char]0xE893) 44 20 $false { Invoke-DockMusicAction 'next' }))
    [void]$root.Children.Add($controls)

    # Progress.
    $prog = [Windows.Controls.Grid]::new()
    $prog.Margin = '0,0,0,12'
    foreach ($w in @('Auto', '*', 'Auto')) {
        $cd = [Windows.Controls.ColumnDefinition]::new()
        $cd.Width = $w
        $prog.ColumnDefinitions.Add($cd)
    }
    $bar = New-DockMusicBar 6
    $elapsed = [Windows.Controls.TextBlock]::new()
    $elapsed.FontSize = 11
    $elapsed.Text = '0:00'
    $elapsed.Margin = '0,0,8,0'
    $elapsed.VerticalAlignment = 'Center'
    $elapsed.Foreground = ConvertTo-Brush '#C8C8DA'
    $total = [Windows.Controls.TextBlock]::new()
    $total.FontSize = 11
    $total.Text = '0:00'
    $total.Margin = '8,0,0,0'
    $total.VerticalAlignment = 'Center'
    $total.Foreground = ConvertTo-Brush '#C8C8DA'
    [Windows.Controls.Grid]::SetColumn($bar.Root, 1)
    [Windows.Controls.Grid]::SetColumn($total, 2)
    foreach ($c in @($elapsed, $bar.Root, $total)) { [void]$prog.Children.Add($c) }
    [void]$root.Children.Add($prog)

    # Volume.
    $vrow = [Windows.Controls.Grid]::new()
    $vrow.Margin = '0,0,0,14'
    foreach ($w in @('Auto', '*')) {
        $cd = [Windows.Controls.ColumnDefinition]::new()
        $cd.Width = $w
        $vrow.ColumnDefinitions.Add($cd)
    }
    $spk = New-DockMusicIconText ([string][char]0xE767) 16 '#C8C8DA'
    $spk.Margin = '0,0,10,0'
    $vol = New-DockMusicBar 8
    [Windows.Controls.Grid]::SetColumn($vol.Root, 1)
    [void]$vrow.Children.Add($spk)
    [void]$vrow.Children.Add($vol.Root)
    $vol.Root.Cursor = 'Hand'
    $vol.Root.Add_MouseLeftButtonDown({ param($s, $e) try { [void]$s.CaptureMouse(); Set-DockMusicVolume (Get-DockMusicVolFromMouse $s $e) $true } catch { Set-Status $_.Exception.Message } })
    $vol.Root.Add_MouseMove({ param($s, $e) try { if ($s.IsMouseCaptured) { Set-DockMusicVolume (Get-DockMusicVolFromMouse $s $e) $false } } catch { Set-Status $_.Exception.Message } })
    $vol.Root.Add_MouseLeftButtonUp({ param($s, $e) try { if ($s.IsMouseCaptured) { Set-DockMusicVolume (Get-DockMusicVolFromMouse $s $e) $true; $s.ReleaseMouseCapture() } } catch { Set-Status $_.Exception.Message } })
    $vol.Root.Add_MouseWheel({ param($s, $e)
        try {
            $cur = Get-SoundVolume
            if ($cur) { $step = if ($e.Delta -gt 0) { 4 } else { -4 }; Set-DockMusicVolume ($cur.Level + $step) $false }
            $e.Handled = $true
        }
        catch { Set-Status $_.Exception.Message } })
    [void]$root.Children.Add($vrow)

    # Lyrics pill.
    $pill = [Windows.Controls.Border]::new()
    $pill.CornerRadius = 18
    $pill.Padding = '16,8'
    $pill.HorizontalAlignment = 'Left'
    $pill.Cursor = 'Hand'
    $pill.Background = ConvertTo-Brush '#26FFFFFF'
    $pill.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $pill.BorderThickness = 1
    $ps = [Windows.Controls.StackPanel]::new()
    $ps.Orientation = 'Horizontal'
    $pg = New-DockMusicIconText ([string][char]0xE8D2) 14 '#F0F0F7'
    $pg.Margin = '0,0,8,0'
    $pt = [Windows.Controls.TextBlock]::new()
    $pt.Text = 'Lyrics'
    $pt.FontSize = 13
    $pt.Foreground = ConvertTo-Brush '#F0F0F7'
    [void]$ps.Children.Add($pg)
    [void]$ps.Children.Add($pt)
    $pill.Child = $ps
    $pill.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; Switch-DockMusicLyrics })
    [void]$root.Children.Add($pill)

    $script:DockMusicUi = @{
        Root = $root; Art = $art; ArtGlyph = $artGlyph; ArtKey = '~'; Title = $title; Artist = $artist; Album = $album
        Controls = $controls; PlayGlyph = $play.Child; Bar = $bar; Elapsed = $elapsed; Total = $total
        Vol = $vol; LyricsPill = $pill; App = ''
    }
    Set-DockMusicArt $null
    $root.Add_Loaded({ param($s, $e) Update-DockMusicPanel; try { $v = Get-SoundVolume; if ($v) { Set-DockMusicBar $script:DockMusicUi.Vol ($v.Level / 100.0) } } catch { } })
    Update-DockMusicPanel
    try { $v = Get-SoundVolume; if ($v) { Set-DockMusicBar $vol ($v.Level / 100.0) } } catch { }
    $root
}
Register-DockPanel 'music' 'New-DockMusicPanel' 'Update-DockMusicPanel'
# === End dock panel: music =============================================
#
#
#
# === Dock panel: lyrics ================================================
# Code for this panel goes between this line and its End line.
# Live lyrics: a big click-through overlay (date, clock, current lyric line) above the dock.
# Turned on from the music panel (Show-DockLyrics); the choice is remembered in lyrics.json.
# The dock start code should call Restore-DockLyrics once.
$script:DockLyricsOn = $false
$script:DockLyricsWin = $null
$script:DockLyricsTimer = $null
$script:DockLyricsUi = $null
$script:DockLyricsKey = ''
$script:DockLyricsLines = @()
$script:DockLyricsState = 'idle'      # idle | loading | ready | none
$script:DockLyricsFetch = $null       # @{ Ps; Handle; Key }
$script:DockLyricsCache = @{}
$script:DockLyricsBase = $null        # @{ Position; At; Playing; Length }
$script:DockLyricsLastRead = [DateTime]::MinValue
$script:DockLyricsHideAt = $null
$script:DockLyricsShownLine = [int]-2

# LRC text -> sorted list of @{ Time = seconds; Text }. Tags like [ar:x] are ignored.
function ConvertFrom-DockLyricsLrc([string]$Text) {
    $out = New-Object System.Collections.ArrayList
    if ([string]::IsNullOrEmpty($Text)) { return }
    $stamp = '^\s*\[(\d+):(\d{1,2})(?:[.:](\d{1,3}))?\]'
    foreach ($raw in ($Text -split "\r?\n")) {
        $line = $raw
        $times = New-Object System.Collections.ArrayList
        while ($true) {
            $m = [regex]::Match($line, $stamp)
            if (-not $m.Success) { break }
            $t = [double]$m.Groups[1].Value * 60 + [double]$m.Groups[2].Value
            if ($m.Groups[3].Success) {
                $f = $m.Groups[3].Value
                $t += [double]$f / [Math]::Pow(10, $f.Length)
            }
            [void]$times.Add($t)
            $line = $line.Substring($m.Length)
        }
        if ($times.Count -eq 0) { continue }
        $txt = $line.Trim()
        foreach ($t in $times) { [void]$out.Add(@{ Time = [double]$t; Text = $txt }) }
    }
    $sorted = @($out | Sort-Object { $_.Time })
    $sorted
}

# Index of the line being sung at $Position seconds, -1 before the first line.
function Get-DockLyricsLine($Lines, [double]$Position) {
    $idx = -1
    $arr = @($Lines)
    for ($i = 0; $i -lt $arr.Count; $i++) {
        if ($arr[$i].Time -le $Position) { $idx = $i } else { break }
    }
    $idx
}

# Position now, from the last reported position and when it was read.
function Get-DockLyricsPosition([double]$Position, [DateTime]$ReadAt, [DateTime]$Now, [bool]$Playing, [double]$Length = 0) {
    $p = $Position
    if ($Playing) { $p += [Math]::Max(0, ($Now - $ReadAt).TotalSeconds) }
    if ($Length -gt 0 -and $p -gt $Length) { $p = $Length }
    [Math]::Max(0, $p)
}

# New base when Windows reports a position: keep ours unless it jumped (seek) or play/pause changed.
function Get-DockLyricsRebase($Base, [double]$Reported, [bool]$Playing, [double]$Length, [DateTime]$Now) {
    if ($Base) {
        $expected = Get-DockLyricsPosition $Base.Position $Base.At $Now $Base.Playing $Base.Length
        if ($Base.Playing -eq $Playing -and [Math]::Abs($expected - $Reported) -le 1.5) {
            return @{ Position = $Base.Position; At = $Base.At; Playing = $Playing; Length = $Length }
        }
    }
    @{ Position = $Reported; At = $Now; Playing = $Playing; Length = $Length }
}

function Get-DockLyricsUrl([string]$Artist, [string]$Title, [string]$Album, [double]$Duration) {
    $u = 'https://lrclib.net/api/get?artist_name=' + [uri]::EscapeDataString($Artist) + '&track_name=' + [uri]::EscapeDataString($Title)
    if ($Album) { $u += '&album_name=' + [uri]::EscapeDataString($Album) }
    if ($Duration -gt 0) { $u += '&duration=' + [int][Math]::Round($Duration) }
    $u
}

function Get-DockLyricsCacheName([string]$Artist, [string]$Title) {
    $sha = [Security.Cryptography.SHA1]::Create()
    try { $h = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes(("$Artist|$Title").ToLowerInvariant())) } finally { $sha.Dispose() }
    (($h | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 24) + '.json'
}

# One HTTP GET. Returns @{ Code; Body }; Code 0 means the network failed. Also run inside a background runspace.
function Invoke-DockLyricsHttp([string]$Url) {
    try {
        $wc = New-Object Net.WebClient
        $wc.Headers['User-Agent'] = 'Glow-dock-lyrics'
        $wc.Encoding = [Text.Encoding]::UTF8
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 } catch { }
        $body = $wc.DownloadString($Url)
        @{ Code = 200; Body = $body }
    }
    catch {
        $code = 0
        try { if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode } } catch { }
        @{ Code = $code; Body = '' }
    }
}

# Turns an HTTP answer into @{ Status = 'ok'|'none'|'error'; Synced; Plain }.
function ConvertFrom-DockLyricsResponse($Http) {
    if ($Http.Code -eq 404) { return @{ Status = 'none'; Synced = ''; Plain = '' } }
    if ($Http.Code -ne 200) { return @{ Status = 'error'; Synced = ''; Plain = '' } }
    try {
        $j = $Http.Body | ConvertFrom-Json
        $s = ''; $p = ''
        if ($j.PSObject.Properties['syncedLyrics'] -and $j.syncedLyrics) { $s = [string]$j.syncedLyrics }
        if ($j.PSObject.Properties['plainLyrics'] -and $j.plainLyrics) { $p = [string]$j.plainLyrics }
        if (-not $s -and -not $p) { return @{ Status = 'none'; Synced = ''; Plain = '' } }
        @{ Status = 'ok'; Synced = $s; Plain = $p }
    }
    catch { @{ Status = 'error'; Synced = ''; Plain = '' } }
}

# Synchronous fetch (used by tests and the Real check).
function Get-DockLyricsFetch([string]$Artist, [string]$Title, [string]$Album, [double]$Duration) {
    ConvertFrom-DockLyricsResponse (Invoke-DockLyricsHttp (Get-DockLyricsUrl $Artist $Title $Album $Duration))
}

function Read-DockLyricsCache([string]$Artist, [string]$Title) {
    try {
        $f = Join-Path (Join-Path $script:DataDir 'lyrics-cache') (Get-DockLyricsCacheName $Artist $Title)
        if (Test-Path -LiteralPath $f) { return (Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json) }
    } catch { }
    $null
}

function Write-DockLyricsCache([string]$Artist, [string]$Title, $Result) {
    try {
        $dir = Join-Path $script:DataDir 'lyrics-cache'
        if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
        $o = @{ Status = $Result.Status; Synced = $Result.Synced; Plain = $Result.Plain }
        Set-Content -LiteralPath (Join-Path $dir (Get-DockLyricsCacheName $Artist $Title)) -Value ($o | ConvertTo-Json) -Encoding UTF8
    } catch { }
}

function Test-DockLyricsOn { [bool]$script:DockLyricsOn }

function Save-DockLyricsChoice([bool]$On) {
    try {
        if (-not (Test-Path -LiteralPath $script:DataDir)) { [void](New-Item -ItemType Directory -Path $script:DataDir -Force) }
        Set-Content -LiteralPath (Join-Path $script:DataDir 'lyrics.json') -Value (@{ on = $On } | ConvertTo-Json) -Encoding UTF8
    } catch { }
}

function Get-DockLyricsChoice {
    try {
        $f = Join-Path $script:DataDir 'lyrics.json'
        if (Test-Path -LiteralPath $f) {
            $j = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($j.PSObject.Properties['on']) { return [bool]$j.on }
        }
    } catch { }
    $false
}

# Called once from the dock start: brings the overlay back if it was on.
function Restore-DockLyrics {
    try { if (Get-DockLyricsChoice) { [void](Show-DockLyrics) } } catch { }
}

# Click-through, no-activate, tool window styles on the overlay.
function Set-DockLyricsClickThrough($Window) {
    try {
        if ($env:OS -ne 'Windows_NT') { return }
        if (-not ('GlowDockLyrics.Native' -as [type])) {
            Add-Type -Namespace GlowDockLyrics -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll", EntryPoint = "GetWindowLong")] public static extern int GetWindowLong(System.IntPtr h, int i);
[System.Runtime.InteropServices.DllImport("user32.dll", EntryPoint = "SetWindowLong")] public static extern int SetWindowLong(System.IntPtr h, int i, int v);
public static void ClickThrough(System.IntPtr h) {
    int s = GetWindowLong(h, -20);
    SetWindowLong(h, -20, s | 0x20 | 0x80000 | 0x80 | 0x08000000);
}
'@
        }
        $h = (New-Object System.Windows.Interop.WindowInteropHelper $Window).Handle
        if ($h -ne [IntPtr]::Zero) { [GlowDockLyrics.Native]::ClickThrough($h) }
    }
    catch { Write-Verbose "Lyrics click-through: $($_.Exception.Message)" }
}

function New-DockLyricsWindow {
    $w = New-Object Windows.Window
    $w.WindowStyle = 'None'; $w.AllowsTransparency = $true; $w.Background = [Windows.Media.Brushes]::Transparent
    $w.ShowInTaskbar = $false; $w.Topmost = $true; $w.ShowActivated = $false; $w.ResizeMode = 'NoResize'
    $area = [Windows.SystemParameters]::WorkArea
    $w.Width = [Math]::Max(600, $area.Width * 0.8)
    $w.Height = [Math]::Max(300, $area.Height / 2 - 90)
    $w.Left = $area.Left + ($area.Width - $w.Width) / 2
    $w.Top = $area.Top + $area.Height / 2
    $shadow = { $e = New-Object Windows.Media.Effects.DropShadowEffect; $e.BlurRadius = 14; $e.ShadowDepth = 2; $e.Opacity = 0.75; $e.Color = [Windows.Media.Colors]::Black; $e }
    $mk = {
        param([double]$Size, [string]$Weight, $Brush)
        $t = New-Object Windows.Controls.TextBlock
        $t.FontSize = $Size; $t.FontWeight = [Windows.FontWeights]::$Weight; $t.Foreground = $Brush
        $t.TextAlignment = 'Center'; $t.TextWrapping = 'Wrap'; $t.HorizontalAlignment = 'Center'
        $t.Effect = (& $shadow)
        $t
    }
    $stack = New-Object Windows.Controls.StackPanel
    $stack.VerticalAlignment = 'Center'; $stack.HorizontalAlignment = 'Center'
    $white = [Windows.Media.Brushes]::White
    $dim = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromArgb(150, 255, 255, 255))
    $warm = $null
    try { $warm = $script:Window.FindResource('AccentGlow') } catch { }
    if (-not $warm) {
        $warm = New-Object Windows.Media.LinearGradientBrush
        $warm.StartPoint = New-Object Windows.Point 0, 0; $warm.EndPoint = New-Object Windows.Point 1, 1
        $warm.GradientStops.Add((New-Object Windows.Media.GradientStop ([Windows.Media.Color]::FromRgb(255, 214, 128)), 0))
        $warm.GradientStops.Add((New-Object Windows.Media.GradientStop ([Windows.Media.Color]::FromRgb(255, 140, 60)), 1))
    }
    $date = & $mk 18 'Normal' $dim
    $clock = & $mk 72 'Light' $warm
    $line = & $mk 44 'Bold' $white
    $line.MaxWidth = $w.Width * 0.875; $line.Margin = '0,14,0,0'
    $next = & $mk 22 'Normal' $dim
    $next.MaxWidth = $w.Width * 0.7; $next.Margin = '0,10,0,0'
    foreach ($c in @($date, $clock, $line, $next)) { [void]$stack.Children.Add($c) }
    $w.Content = $stack
    $script:DockLyricsUi = @{ Date = $date; Clock = $clock; Line = $line; Next = $next }
    $w
}

function Get-DockLyricsText {
    $ui = $script:DockLyricsUi
    @{ Line = [string]$ui.Line.Text; Next = [string]$ui.Next.Text }
}

# Starts a lookup for the current song without blocking the UI.
function Start-DockLyricsLookup([string]$Artist, [string]$Title, [string]$Album, [double]$Length) {
    $key = "$Artist|$Title"
    $script:DockLyricsLines = @(); $script:DockLyricsHideAt = $null
    if ($script:DockLyricsCache.ContainsKey($key)) { Set-DockLyricsResult $script:DockLyricsCache[$key]; return }
    $disk = Read-DockLyricsCache $Artist $Title
    if ($disk) {
        $r = @{ Status = [string]$disk.Status; Synced = [string]$disk.Synced; Plain = [string]$disk.Plain }
        $script:DockLyricsCache[$key] = $r; Set-DockLyricsResult $r; return
    }
    $script:DockLyricsState = 'loading'
    try {
        $url = Get-DockLyricsUrl $Artist $Title $Album $Length
        $ps = [PowerShell]::Create()
        [void]$ps.AddScript("function Invoke-DockLyricsHttp { $((Get-Command Invoke-DockLyricsHttp).Definition) }; Invoke-DockLyricsHttp '$($url.Replace("'", "''"))'")
        $script:DockLyricsFetch = @{ Ps = $ps; Handle = $ps.BeginInvoke(); Key = $key; Artist = $Artist; Title = $Title }
    }
    catch { $script:DockLyricsState = 'none'; $script:DockLyricsHideAt = [DateTime]::Now.AddSeconds(4) }
}

function Set-DockLyricsResult($R) {
    if ($R.Status -eq 'ok' -and $R.Synced) {
        $script:DockLyricsLines = @(ConvertFrom-DockLyricsLrc $R.Synced)
    }
    if (@($script:DockLyricsLines).Count -gt 0) { $script:DockLyricsState = 'ready' }
    else { $script:DockLyricsState = 'none'; $script:DockLyricsHideAt = [DateTime]::Now.AddSeconds(4) }
}

function Update-DockLyricsFetch {
    $f = $script:DockLyricsFetch
    if (-not $f -or -not $f.Handle.IsCompleted) { return }
    $script:DockLyricsFetch = $null
    try {
        $res = $f.Ps.EndInvoke($f.Handle)
        $f.Ps.Dispose()
        $http = @{ Code = 0; Body = '' }
        if ($res -and @($res).Count -gt 0) { $http = @($res)[0] }
        $r = ConvertFrom-DockLyricsResponse $http
        if ($r.Status -ne 'error') { $script:DockLyricsCache[$f.Key] = $r; Write-DockLyricsCache $f.Artist $f.Title $r }
        if ($f.Key -eq $script:DockLyricsKey) { Set-DockLyricsResult $r }
    }
    catch { if ($f.Key -eq $script:DockLyricsKey) { Set-DockLyricsResult @{ Status = 'error'; Synced = ''; Plain = '' } } }
}

# One timer tick: clock, song change, position, text.
function Update-DockLyrics {
    if (-not $script:DockLyricsOn -or -not $script:DockLyricsUi) { return }
    $ui = $script:DockLyricsUi
    $now = [DateTime]::Now
    $ui.Date.Text = $now.ToString('ddd d MMM', [Globalization.CultureInfo]::InvariantCulture)
    $ui.Clock.Text = $now.ToString('HH:mm', [Globalization.CultureInfo]::InvariantCulture)
    if (($now - $script:DockLyricsLastRead).TotalSeconds -ge 1) {
        $script:DockLyricsLastRead = $now
        $np = $null
        try { $np = Get-NowPlaying } catch { }
        if ($np -and $np.Title) {
            $key = "$($np.Artist)|$($np.Title)"
            $playing = ([string]$np.Status -eq 'Playing')
            $len = 0.0; if ($np.ContainsKey('LengthSeconds')) { $len = [double]$np.LengthSeconds }
            $pos = 0.0; if ($np.ContainsKey('PositionSeconds')) { $pos = [double]$np.PositionSeconds }
            $album = ''; if ($np.ContainsKey('Album')) { $album = [string]$np.Album }
            if ($key -ne $script:DockLyricsKey) {
                $script:DockLyricsKey = $key
                $script:DockLyricsBase = $null; $script:DockLyricsShownLine = -2
                Start-DockLyricsLookup ([string]$np.Artist) ([string]$np.Title) $album $len
            }
            $script:DockLyricsBase = Get-DockLyricsRebase $script:DockLyricsBase $pos $playing $len $now
        }
        else {
            $script:DockLyricsKey = ''; $script:DockLyricsBase = $null; $script:DockLyricsLines = @(); $script:DockLyricsState = 'idle'
        }
    }
    Update-DockLyricsFetch
    $lines = @($script:DockLyricsLines)
    $cur = ''; $nxt = ''
    $small = $false
    if ($script:DockLyricsState -eq 'ready' -and $script:DockLyricsBase) {
        $b = $script:DockLyricsBase
        $pos = Get-DockLyricsPosition $b.Position $b.At $now $b.Playing $b.Length
        $i = Get-DockLyricsLine $lines $pos
        if ($i -ge 0) { $cur = [string]$lines[$i].Text }
        if ($i + 1 -lt $lines.Count) { $nxt = [string]$lines[$i + 1].Text }
        $script:DockLyricsShownLine = $i
    }
    elseif ($script:DockLyricsState -eq 'none') { $cur = 'No lyrics for this song'; $small = $true }
    $ui.Line.Text = $cur; $ui.Next.Text = $nxt
    $ui.Line.FontSize = $(if ($small) { 20 } else { 44 })
    $ui.Line.FontWeight = $(if ($small) { [Windows.FontWeights]::Normal } else { [Windows.FontWeights]::Bold })
    $w = $script:DockLyricsWin
    if ($w) {
        if ($script:DockLyricsState -eq 'none' -and $script:DockLyricsHideAt -and $now -ge $script:DockLyricsHideAt) {
            if ($w.IsVisible) { $w.Hide() }
        }
        elseif (-not $w.IsVisible -and ($script:DockLyricsState -ne 'none')) { try { $w.Show() } catch { } }
    }
}

function Show-DockLyrics {
    try {
        if ($script:DockLyricsOn -and $script:DockLyricsWin) { return $true }
        if (-not $script:DockLyricsWin) { $script:DockLyricsWin = New-DockLyricsWindow }
        $script:DockLyricsOn = $true
        $script:DockLyricsKey = ''; $script:DockLyricsLastRead = [DateTime]::MinValue; $script:DockLyricsState = 'idle'
        $script:DockLyricsWin.Show()
        Set-DockLyricsClickThrough $script:DockLyricsWin
        if (-not $script:DockLyricsTimer) {
            $t = New-Object Windows.Threading.DispatcherTimer
            $t.Interval = [TimeSpan]::FromMilliseconds(250)
            $t.Add_Tick({ try { Update-DockLyrics } catch { Write-Verbose "Lyrics: $($_.Exception.Message)" } })
            $script:DockLyricsTimer = $t
        }
        $script:DockLyricsTimer.Start()
        Update-DockLyrics
        Save-DockLyricsChoice $true
        $true
    }
    catch { Write-Verbose "Show-DockLyrics: $($_.Exception.Message)"; $script:DockLyricsOn = $false; $false }
}

function Hide-DockLyrics {
    try {
        $script:DockLyricsOn = $false
        if ($script:DockLyricsTimer) { $script:DockLyricsTimer.Stop() }
        if ($script:DockLyricsWin) { $script:DockLyricsWin.Hide() }
        $f = $script:DockLyricsFetch; $script:DockLyricsFetch = $null
        if ($f) { try { $f.Ps.Dispose() } catch { } }
        Save-DockLyricsChoice $false
    }
    catch { }
}
# === End dock panel: lyrics ============================================
#
#
#
# === Dock panel: calendar ==============================================
# Opened by clicking the dock's clock: big clock, full date, month calendar.
$script:DockCalendarMonth = $null
$script:DockCalendarDay = $null
$script:DockCalendarClock = $null
$script:DockCalendarSeconds = $null
$script:DockCalendarDate = $null
$script:DockCalendarTitle = $null
$script:DockCalendarWeek = $null
$script:DockCalendarCells = @()

# Clock text in the culture's short time pattern: Main is "20:15" or
# "8:15 PM", Seconds is "07".
function Get-DockCalendarTimeParts([datetime]$Now, $Culture = $null) {
    if (-not $Culture) { $Culture = [Globalization.CultureInfo]::CurrentCulture }
    $p = $Culture.DateTimeFormat.ShortTimePattern
    if (-not $p) { $p = 'HH:mm' }
    @{ Main = $Now.ToString($p, $Culture); Seconds = $Now.ToString('ss', $Culture) }
}
function Get-DockCalendarMonthTitle([datetime]$Month, $Culture = $null) {
    if (-not $Culture) { $Culture = [Globalization.CultureInfo]::CurrentCulture }
    $Month.ToString('MMMM yyyy', $Culture)
}
function Get-DockCalendarFullDate([datetime]$Date, $Culture = $null) {
    if (-not $Culture) { $Culture = [Globalization.CultureInfo]::CurrentCulture }
    $Date.ToString('dddd d MMMM yyyy', $Culture)
}
# "Week 50 - 19 days left this year", with the culture's week rule.
function Get-DockCalendarWeekLine([datetime]$Date, $Culture = $null) {
    if (-not $Culture) { $Culture = [Globalization.CultureInfo]::CurrentCulture }
    $f = $Culture.DateTimeFormat
    $week = $Culture.Calendar.GetWeekOfYear($Date, $f.CalendarWeekRule, $f.FirstDayOfWeek)
    $left = ([datetime]::new($Date.Year, 12, 31) - $Date.Date).Days
    $days = if ($left -eq 1) { '1 day' } else { "$left days" }
    "Week $week - $days left this year"
}

function New-DockCalendarRound([string]$Glyph, [scriptblock]$OnClick) {
    $c = [Windows.Controls.Border]::new()
    $c.Width = 28; $c.Height = 28; $c.CornerRadius = 14
    $c.Margin = '4,0,0,0'
    $c.Cursor = 'Hand'
    $c.Background = ConvertTo-Brush '#26FFFFFF'
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 12
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $c.Child = $g
    $c.Tag = $OnClick
    $c.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag } catch { Set-Status $_.Exception.Message } })
    $c
}

function New-DockCalendarPanel {
    $script:DockCalendarMonth = [datetime]::Now.Date.AddDays(1 - [datetime]::Now.Day)
    $script:DockCalendarDay = [datetime]::Now.Date
    $root = [Windows.Controls.StackPanel]::new()
    $root.Width = 300
    $script:DockCalendarClock = [Windows.Controls.TextBlock]::new()
    $script:DockCalendarClock.FontFamily = 'Segoe UI Light, Segoe UI'
    $script:DockCalendarClock.FontSize = 52
    $script:DockCalendarClock.FontWeight = 'Light'
    $script:DockCalendarSeconds = [Windows.Controls.TextBlock]::new()
    $script:DockCalendarSeconds.FontSize = 18
    $script:DockCalendarSeconds.Margin = '6,0,0,10'
    $script:DockCalendarSeconds.VerticalAlignment = 'Bottom'
    $script:DockCalendarSeconds.Foreground = ConvertTo-Brush '#9A9AB0'
    $clockRow = [Windows.Controls.StackPanel]::new()
    $clockRow.Orientation = 'Horizontal'
    $clockRow.Margin = '4,0,0,0'
    [void]$clockRow.Children.Add($script:DockCalendarClock)
    [void]$clockRow.Children.Add($script:DockCalendarSeconds)
    [void]$root.Children.Add($clockRow)
    $script:DockCalendarDate = [Windows.Controls.TextBlock]::new()
    $script:DockCalendarDate.FontSize = 15
    $script:DockCalendarDate.Margin = '6,0,0,12'
    $script:DockCalendarDate.Foreground = ConvertTo-Brush '#C8C8DA'
    [void]$root.Children.Add($script:DockCalendarDate)

    $block = New-DockPanelBlock -Width 290 -Padding '12,10'
    $inner = [Windows.Controls.StackPanel]::new()
    $head = [Windows.Controls.DockPanel]::new()
    $head.Margin = '0,0,0,8'
    $next = New-DockCalendarRound ([string][char]0xE76C) { Step-DockCalendar 1 }
    $prev = New-DockCalendarRound ([string][char]0xE76B) { Step-DockCalendar -1 }
    [Windows.Controls.DockPanel]::SetDock($next, 'Right')
    [Windows.Controls.DockPanel]::SetDock($prev, 'Right')
    [void]$head.Children.Add($next)
    [void]$head.Children.Add($prev)
    $script:DockCalendarTitle = [Windows.Controls.TextBlock]::new()
    $script:DockCalendarTitle.FontSize = 16
    $script:DockCalendarTitle.FontWeight = 'Bold'
    $script:DockCalendarTitle.VerticalAlignment = 'Center'
    $script:DockCalendarTitle.Cursor = 'Hand'
    $script:DockCalendarTitle.Background = [Windows.Media.Brushes]::Transparent
    $script:DockCalendarTitle.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; Step-DockCalendar 0 })
    [void]$head.Children.Add($script:DockCalendarTitle)
    [void]$inner.Children.Add($head)

    $fmt = [Globalization.CultureInfo]::CurrentCulture.DateTimeFormat
    $names = [Windows.Controls.Primitives.UniformGrid]::new()
    $names.Columns = 7; $names.Rows = 1; $names.Height = 20
    foreach ($dow in (Get-CalendarWeekdayOrder ([int]$fmt.FirstDayOfWeek))) {
        $d = [Windows.Controls.TextBlock]::new()
        $d.Text = $fmt.GetAbbreviatedDayName([DayOfWeek]$dow).Substring(0, 1).ToUpper()
        $d.FontSize = 11
        $d.HorizontalAlignment = 'Center'
        $d.Foreground = ConvertTo-Brush '#9A9AB0'
        [void]$names.Children.Add($d)
    }
    [void]$inner.Children.Add($names)

    $grid = [Windows.Controls.Primitives.UniformGrid]::new()
    $grid.Columns = 7; $grid.Rows = 6
    $cells = @()
    for ($i = 0; $i -lt 42; $i++) {
        $c = [Windows.Controls.Border]::new()
        $c.Width = 32; $c.Height = 32; $c.CornerRadius = 16
        $t = [Windows.Controls.TextBlock]::new()
        $t.FontSize = 13
        $t.HorizontalAlignment = 'Center'
        $t.VerticalAlignment = 'Center'
        $c.Child = $t
        [void]$grid.Children.Add($c)
        $cells += $c
    }
    $script:DockCalendarCells = $cells
    [void]$inner.Children.Add($grid)
    $script:DockCalendarWeek = [Windows.Controls.TextBlock]::new()
    $script:DockCalendarWeek.FontSize = 11
    $script:DockCalendarWeek.Margin = '4,8,0,0'
    $script:DockCalendarWeek.Foreground = ConvertTo-Brush '#9A9AB0'
    [void]$inner.Children.Add($script:DockCalendarWeek)
    $block.Child = $inner
    [void]$root.Children.Add($block)
    Update-DockCalendarClock
    Update-DockCalendarGrid
    $root
}

# Months = 0 goes back to this month.
function Step-DockCalendar([int]$Months) {
    if ($Months -eq 0) { $script:DockCalendarMonth = [datetime]::Now.Date.AddDays(1 - [datetime]::Now.Day) }
    else { $script:DockCalendarMonth = Step-CalendarMonth $script:DockCalendarMonth $Months }
    Update-DockCalendarGrid
}

function Update-DockCalendarClock {
    $now = [datetime]::Now
    $p = Get-DockCalendarTimeParts $now
    $script:DockCalendarClock.Text = $p.Main
    $script:DockCalendarSeconds.Text = $p.Seconds
    $script:DockCalendarDate.Text = Get-DockCalendarFullDate $now
    $script:DockCalendarWeek.Text = Get-DockCalendarWeekLine $now
}

function Update-DockCalendarGrid {
    $fmt = [Globalization.CultureInfo]::CurrentCulture.DateTimeFormat
    $today = [datetime]::Now
    $script:DockCalendarDay = $today.Date
    $script:DockCalendarTitle.Text = Get-DockCalendarMonthTitle $script:DockCalendarMonth
    $grid = @(Get-CalendarMonthGrid $script:DockCalendarMonth ([int]$fmt.FirstDayOfWeek) $today)
    for ($i = 0; $i -lt 42; $i++) {
        $c = $script:DockCalendarCells[$i]
        $g = $grid[$i]
        $t = $c.Child
        $t.Text = [string]$g.Date.Day
        if ($g.IsToday) {
            $c.Background = ConvertTo-Brush '#F0F0F7'
            $c.Tag = 'today'
            $t.Foreground = ConvertTo-Brush '#1A1A24'
            $t.FontWeight = 'Bold'
        }
        else {
            $c.Background = [Windows.Media.Brushes]::Transparent
            $c.Tag = $null
            $t.FontWeight = 'Normal'
            $t.Foreground = if ($g.InMonth) { ConvertTo-Brush '#F0F0F7' } else { ConvertTo-Brush '#6A6A80' }
        }
    }
}

function Update-DockCalendarPanel {
    try {
        if (-not $script:DockCalendarClock) { return }
        Update-DockCalendarClock
        if ([datetime]::Now.Date -ne $script:DockCalendarDay) { Update-DockCalendarGrid }
    }
    catch { Set-Status $_.Exception.Message }
}

Register-DockPanel 'calendar' 'New-DockCalendarPanel' 'Update-DockCalendarPanel'
# === End dock panel: calendar ==========================================
#
#
#
# === Dock panel: discord ===============================================
# Discord has no public call API, so "in a call" means Discord is using the
# microphone right now (Windows keeps that per app in the registry).
$script:DockDiscordMicKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone\NonPackaged'
$script:DockDiscordTimer = $null
$script:DockDiscordMuteButton = $null
$script:DockDiscordState = $null
$script:DockDiscordHeader = $null
$script:DockDiscordDot = $null
$script:DockDiscordSub = $null
$script:DockDiscordFill = $null
$script:DockDiscordTrack = $null
$script:DockDiscordPercent = $null
$script:DockDiscordDragging = $false

# Mic-use entries of Discord: objects with Path, Start, Stop (FILETIME numbers).
function Get-DockDiscordMicEntries {
    $out = @()
    try {
        foreach ($k in @(Get-ChildItem -Path $script:DockDiscordMicKey -ErrorAction Stop)) {
            if ($k.PSChildName -notlike '*discord*') { continue }
            $p = Get-ItemProperty -Path $k.PSPath -ErrorAction Stop
            $start = 0L; $stop = 0L
            if ($p.PSObject.Properties['LastUsedTimeStart']) { $start = [long]$p.LastUsedTimeStart }
            if ($p.PSObject.Properties['LastUsedTimeStop']) { $stop = [long]$p.LastUsedTimeStop }
            $out += [pscustomobject]@{ Path = ($k.PSChildName -replace '#', '\'); Start = $start; Stop = $stop }
        }
    }
    catch { }
    $out
}

# Pure: @{ InCall; Start } from entries. In use now = it started and has not stopped.
function Test-DockDiscordInCall($Entries) {
    $best = 0L
    foreach ($e in @($Entries)) {
        if (-not $e) { continue }
        if ("$($e.Path)" -notlike '*discord*') { continue }
        if ([long]$e.Start -gt 0 -and [long]$e.Stop -eq 0 -and [long]$e.Start -gt $best) { $best = [long]$e.Start }
    }
    @{ InCall = ($best -gt 0); Start = $best }
}

# Pure: "12:34", or "1:02:03" once it passes an hour.
function Format-DockDiscordTimer([double]$Seconds) {
    $s = [int][Math]::Max(0.0, [Math]::Floor($Seconds))
    $h = [int][Math]::Floor($s / 3600)
    $m = [int][Math]::Floor(($s % 3600) / 60)
    $r = $s % 60
    if ($h -gt 0) { return ('{0}:{1:00}:{2:00}' -f $h, $m, $r) }
    '{0:00}:{1:00}' -f $m, $r
}

# Pure: the call time from a FILETIME start and the current FILETIME.
function Get-DockDiscordCallTime([long]$Start, [long]$NowFileTime) {
    Format-DockDiscordTimer (($NowFileTime - $Start) / 1e7)
}

# Pure: what the mute button shows.
function Get-DockDiscordMuteLook([bool]$Muted) {
    if ($Muted) { return @{ Glyph = [string][char]0xF781; Label = 'Mic muted'; Fill = '#E5484D' } }
    @{ Glyph = [string][char]0xE720; Label = 'Mute mic'; Fill = '#33FFFFFF' }
}

# Pure: slider position to a level 0..100.
function Get-DockDiscordLevelFromX([double]$X, [double]$Width) {
    if ($Width -le 0) { return 0 }
    [int][Math]::Round([Math]::Max(0.0, [Math]::Min(1.0, $X / $Width)) * 100)
}

# Pure: header lines from the facts. Returns @{ Running; InCall; Text }.
function Get-DockDiscordHeaderText([bool]$Running, [bool]$InCall, [string]$CallTime) {
    if (-not $Running) { return 'Not running' }
    if ($InCall) { return $CallTime }
    'Open, not in a call'
}

function Get-DockDiscordProcess {
    try { @(Get-Process -Name 'Discord' -ErrorAction Stop | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }) | Select-Object -First 1 } catch { $null }
}
function Test-DockDiscordRunning {
    try { [bool]@(Get-Process -Name 'Discord' -ErrorAction Stop).Count } catch { $false }
}

function Set-DockDiscordMuteLook([bool]$Muted) {
    if (-not $script:DockDiscordMuteButton) { return }
    $look = Get-DockDiscordMuteLook $Muted
    $b = $script:DockDiscordMuteButton
    $b.Tag.Glyph.Text = $look.Glyph
    $b.Tag.Label.Text = $look.Label
    $b.Background = ConvertTo-Brush $look.Fill -Exact
}

function Set-DockDiscordLevelLook([int]$Level) {
    if (-not $script:DockDiscordFill) { return }
    $w = $script:DockDiscordTrack.ActualWidth
    if ($w -le 0) { $w = 170 }
    $script:DockDiscordFill.Width = $w * $Level / 100
    $script:DockDiscordPercent.Text = "$Level%"
}

# Click on "Mute mic": flips Windows' microphone mute.
function Switch-DockDiscordMute {
    try {
        $mic = Get-MicState
        if (-not $mic.Present) { Set-Status 'No microphone found.'; return }
        $want = -not $mic.Muted
        if (Set-MicMute $want) { Set-DockDiscordMuteLook $want; Set-Status $(if ($want) { 'Microphone muted' } else { 'Microphone on' }) }
        else { Set-Status 'Could not change the microphone.' }
    }
    catch { Set-Status $_.Exception.Message }
}

function Open-DockDiscordWindow {
    try {
        $p = Get-DockDiscordProcess
        if (-not $p) { Set-Status 'Discord has no window to show.'; return }
        Show-DockWindowOf ([int]$p.Id)
        Hide-DockPanel
    }
    catch { Set-Status $_.Exception.Message }
}

function New-DockDiscordBigButton([string]$Glyph, [string]$Label, [string]$Fill, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Border]::new()
    $b.Width = 150
    $b.Height = 90
    $b.CornerRadius = 18
    $b.Margin = '0,0,10,0'
    $b.Cursor = 'Hand'
    $b.Background = ConvertTo-Brush $Fill -Exact
    $b.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $b.BorderThickness = 1
    $sp = [Windows.Controls.StackPanel]::new()
    $sp.VerticalAlignment = 'Center'
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = $Glyph
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 26
    $g.HorizontalAlignment = 'Center'
    $g.Foreground = ConvertTo-Brush '#F0F0F7'
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Label
    $t.FontSize = 13
    $t.FontWeight = 'SemiBold'
    $t.Margin = '0,6,0,0'
    $t.HorizontalAlignment = 'Center'
    $t.Foreground = ConvertTo-Brush '#F0F0F7'
    [void]$sp.Children.Add($g)
    [void]$sp.Children.Add($t)
    $b.Child = $sp
    $b.Tag = @{ Glyph = $g; Label = $t; Click = $OnClick }
    $b.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; try { & $s.Tag.Click } catch { Set-Status $_.Exception.Message } })
    $b
}

function Set-DockDiscordLevelFromMouse($e) {
    try {
        $lvl = Get-DockDiscordLevelFromX ($e.GetPosition($script:DockDiscordTrack).X) $script:DockDiscordTrack.ActualWidth
        Set-DockDiscordLevelLook $lvl
        [void](Set-MicLevel $lvl)
    }
    catch { Set-Status $_.Exception.Message }
}

function New-DockDiscordPanel {
    $root = [Windows.Controls.StackPanel]::new()
    $root.Width = 320

    # Header: blue circle with a headset, name, call time
    $head = [Windows.Controls.StackPanel]::new()
    $head.Orientation = 'Horizontal'
    $head.Margin = '0,0,0,14'
    $circle = [Windows.Controls.Border]::new()
    $circle.Width = 40
    $circle.Height = 40
    $circle.CornerRadius = 20
    $circle.Background = ConvertTo-Brush '#5865F2' -Exact
    $ig = [Windows.Controls.TextBlock]::new()
    $ig.Text = [string][char]0xE7F6
    $ig.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $ig.FontSize = 20
    $ig.Foreground = [Windows.Media.Brushes]::White
    $ig.HorizontalAlignment = 'Center'
    $ig.VerticalAlignment = 'Center'
    $circle.Child = $ig
    [void]$head.Children.Add($circle)
    $col = [Windows.Controls.StackPanel]::new()
    $col.Margin = '12,0,0,0'
    $col.VerticalAlignment = 'Center'
    $name = [Windows.Controls.TextBlock]::new()
    $name.Text = 'Discord'
    $name.FontSize = 17
    $name.FontWeight = 'Bold'
    $name.Foreground = ConvertTo-Brush '#F0F0F7'
    [void]$col.Children.Add($name)
    $line = [Windows.Controls.StackPanel]::new()
    $line.Orientation = 'Horizontal'
    $dot = [Windows.Shapes.Ellipse]::new()
    $dot.Width = 8
    $dot.Height = 8
    $dot.Margin = '0,0,6,0'
    $dot.Fill = ConvertTo-Brush '#2FBF71' -Exact
    $dot.Visibility = 'Collapsed'
    $sub = [Windows.Controls.TextBlock]::new()
    $sub.FontSize = 12
    $sub.Text = 'Not running'
    $sub.Foreground = ConvertTo-Brush '#9A9AB0'
    [void]$line.Children.Add($dot)
    [void]$line.Children.Add($sub)
    [void]$col.Children.Add($line)
    [void]$head.Children.Add($col)
    [void]$root.Children.Add($head)
    $script:DockDiscordDot = $dot
    $script:DockDiscordSub = $sub

    # Two big buttons
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $mute = New-DockDiscordBigButton ([string][char]0xE720) 'Mute mic' '#33FFFFFF' { Switch-DockDiscordMute }
    $back = New-DockDiscordBigButton ([string][char]0xE717) 'Back to call' '#2FBF71' { Open-DockDiscordWindow }
    $back.Margin = '0'
    [void]$row.Children.Add($mute)
    [void]$row.Children.Add($back)
    [void]$root.Children.Add($row)
    $script:DockDiscordMuteButton = $mute

    # Microphone level row
    $lv = [Windows.Controls.Grid]::new()
    $lv.Margin = '0,16,0,0'
    foreach ($w in @('Auto', '*', 'Auto')) {
        $cd = [Windows.Controls.ColumnDefinition]::new()
        $cd.Width = [Windows.GridLength]::Auto
        if ($w -eq '*') { $cd.Width = [Windows.GridLength]::new(1, [Windows.GridUnitType]::Star) }
        $lv.ColumnDefinitions.Add($cd)
    }
    $sg = [Windows.Controls.TextBlock]::new()
    $sg.Text = [string][char]0xE767
    $sg.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $sg.FontSize = 16
    $sg.VerticalAlignment = 'Center'
    $sg.Foreground = ConvertTo-Brush '#F0F0F7'
    [Windows.Controls.Grid]::SetColumn($sg, 0)
    [void]$lv.Children.Add($sg)
    $track = [Windows.Controls.Grid]::new()
    $track.Height = 24
    $track.Margin = '10,0,10,0'
    $track.Background = [Windows.Media.Brushes]::Transparent
    $tb = [Windows.Controls.Border]::new()
    $tb.Height = 6
    $tb.CornerRadius = 3
    $tb.Background = ConvertTo-Brush '#40FFFFFF'
    $fill = [Windows.Controls.Border]::new()
    $fill.Height = 6
    $fill.CornerRadius = 3
    $fill.HorizontalAlignment = 'Left'
    $fill.Width = 0
    $fill.Background = ConvertTo-Brush '#F0F0F7'
    [void]$track.Children.Add($tb)
    [void]$track.Children.Add($fill)
    [Windows.Controls.Grid]::SetColumn($track, 1)
    [void]$lv.Children.Add($track)
    $pc = [Windows.Controls.TextBlock]::new()
    $pc.Text = '0%'
    $pc.FontSize = 13
    $pc.MinWidth = 38
    $pc.TextAlignment = 'Right'
    $pc.VerticalAlignment = 'Center'
    $pc.Foreground = ConvertTo-Brush '#F0F0F7'
    [Windows.Controls.Grid]::SetColumn($pc, 2)
    [void]$lv.Children.Add($pc)
    [void]$root.Children.Add($lv)
    $script:DockDiscordTrack = $track
    $script:DockDiscordFill = $fill
    $script:DockDiscordPercent = $pc
    $setFromMouse = {
        param($s, $e)
        try {
            $lvl = Get-DockDiscordLevelFromX ($e.GetPosition($script:DockDiscordTrack).X) $script:DockDiscordTrack.ActualWidth
            Set-DockDiscordLevelLook $lvl
            [void](Set-MicLevel $lvl)
        }
        catch { Set-Status $_.Exception.Message }
    }
    $track.Add_MouseLeftButtonDown({ param($s, $e) $script:DockDiscordDragging = $true; [void]$s.CaptureMouse(); & $setFromMouse $s $e }.GetNewClosure())
    $track.Add_MouseMove({ param($s, $e) if ($script:DockDiscordDragging) { & $setFromMouse $s $e } }.GetNewClosure())
    $track.Add_MouseLeftButtonUp({ param($s, $e) $script:DockDiscordDragging = $false; $s.ReleaseMouseCapture() })

    $cap = [Windows.Controls.TextBlock]::new()
    $cap.Text = 'Microphone level in Windows'
    $cap.FontSize = 11
    $cap.Margin = '26,2,0,0'
    $cap.Foreground = ConvertTo-Brush '#9A9AB0'
    [void]$root.Children.Add($cap)

    try { Update-DockDiscordPanel } catch { Set-Status $_.Exception.Message }
    $root
}

function Update-DockDiscordPanel {
    if (-not $script:DockDiscordSub) { return }
    try {
        $running = Test-DockDiscordRunning
        $call = Test-DockDiscordInCall (Get-DockDiscordMicEntries)
        $inCall = ($running -and $call.InCall)
        $time = ''
        if ($inCall) { $time = Get-DockDiscordCallTime $call.Start ([datetime]::UtcNow.ToFileTimeUtc()) }
        $script:DockDiscordSub.Text = Get-DockDiscordHeaderText $running $inCall $time
        $script:DockDiscordDot.Visibility = $(if ($inCall) { 'Visible' } else { 'Collapsed' })
        $script:DockDiscordSub.Foreground = ConvertTo-Brush $(if ($inCall) { '#F0F0F7' } else { '#9A9AB0' })
        $mic = Get-MicState
        Set-DockDiscordMuteLook ([bool]$mic.Muted)
        if (-not $script:DockDiscordDragging) { Set-DockDiscordLevelLook ([int]$mic.Level) }
    }
    catch { Set-Status $_.Exception.Message }
}

Register-DockPanel 'discord' 'New-DockDiscordPanel' 'Update-DockDiscordPanel'
# === End dock panel: discord ===========================================
#
#
#
# === Dock panel: phone =================================================
# Code for this panel goes between this line and its End line.
$script:DockPhoneAppId = 'Microsoft.YourPhone_8wekyb3d8bbwe!App'
$script:DockPhoneStoreUrl = 'ms-windows-store://pdp/?productid=9NMPJ99VJBWV'
$script:DockPhoneRows = $null
$script:DockPhoneRing = $null
$script:DockPhoneSub = $null
$script:DockPhoneDot = $null
$script:DockPhoneSetUp = $null
$script:DockPhoneList = $null
$script:DockPhoneLastKey = ''

# Does a file name look like something from a phone (photo, screenshot, video)?
function Test-DockPhoneFileName([string]$Name) {
    [bool]($Name -match '^(IMG|PXL|VID|Screenshot)[_-]')
}

# "just now", "5 min ago", "2 h ago", "3 d ago".
function Get-DockPhoneAgoText($When, $Now = $null) {
    if (-not $Now) { $Now = Get-Date }
    $mins = [Math]::Floor(($Now - $When).TotalMinutes)
    if ($mins -lt 1) { return 'just now' }
    if ($mins -lt 60) { return "$mins min ago" }
    if ($mins -lt 1440) { return "$([Math]::Floor($mins / 60)) h ago" }
    "$([Math]::Floor($mins / 1440)) d ago"
}

function Get-DockPhoneStatusText([bool]$Running, [bool]$Installed = $true) {
    if ($Running) { return 'Phone Link is running' }
    if (-not $Installed) { return 'Phone Link is not installed' }
    'Not linked yet'
}

function Test-DockPhoneRunning {
    try { [bool](Get-Process -Name PhoneExperienceHost -ErrorAction SilentlyContinue) } catch { $false }
}

function Test-DockPhoneInstalled {
    try { [bool](Get-AppxPackage -Name Microsoft.YourPhone -ErrorAction SilentlyContinue) } catch { $false }
}

# Opens Phone Link, or its Store page when it is not installed.
function Start-DockPhoneApp {
    try {
        if (Test-DockPhoneInstalled) {
            Start-Process explorer.exe "shell:AppsFolder\$script:DockPhoneAppId"
            Set-Status 'Opening Phone Link...'
        }
        else {
            Start-Process $script:DockPhoneStoreUrl
            Set-Status 'Phone Link is not installed. Opening the Store...'
        }
    }
    catch { Set-Status "Couldn't open Phone Link: $($_.Exception.Message)" }
}

# Newest phone-looking files in Downloads: objects with Name, FullName, When.
function Get-DockPhoneRecentFiles([int]$Count = 3) {
    try {
        $dir = Join-Path $env:USERPROFILE 'Downloads'
        if (-not (Test-Path $dir)) { return @() }
        @(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue |
            Where-Object { Test-DockPhoneFileName $_.Name } |
            Sort-Object LastWriteTime -Descending | Select-Object -First $Count |
            ForEach-Object { [pscustomobject]@{ Name = $_.Name; FullName = $_.FullName; When = $_.LastWriteTime } })
    }
    catch { @() }
}

function Open-DockPhoneFiles {
    try {
        $dir = Join-Path $env:USERPROFILE 'Downloads'
        if (Test-Path $dir) { Start-Process explorer.exe $dir; Set-Status 'Opening your Downloads folder...' }
        else { Start-DockPhoneApp }
    }
    catch { Set-Status $_.Exception.Message }
}

function New-DockPhonePanel {
    $root = [Windows.Controls.StackPanel]::new()
    $root.Width = 380
    $top = [Windows.Controls.StackPanel]::new()
    $top.Orientation = 'Horizontal'
    $top.Margin = '4,0,0,16'
    $grid = [Windows.Controls.Grid]::new()
    $grid.Width = 64
    $grid.Height = 64
    $ring = [Windows.Shapes.Ellipse]::new()
    $ring.StrokeThickness = 3
    $ring.Stroke = ConvertTo-Brush '#66FFFFFF'
    [void]$grid.Children.Add($ring)
    $g = [Windows.Controls.TextBlock]::new()
    $g.Text = [string][char]0xE8EA
    $g.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $g.FontSize = 26
    $g.HorizontalAlignment = 'Center'
    $g.VerticalAlignment = 'Center'
    $g.Foreground = ConvertTo-Brush '#F0F0F7'
    [void]$grid.Children.Add($g)
    [void]$top.Children.Add($grid)
    $info = [Windows.Controls.StackPanel]::new()
    $info.Margin = '14,6,0,0'
    $name = [Windows.Controls.TextBlock]::new()
    $name.Text = 'My phone'
    $name.FontSize = 20
    $name.FontWeight = 'Bold'
    $name.Foreground = ConvertTo-Brush '#F0F0F7'
    [void]$info.Children.Add($name)
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $row.Margin = '0,4,0,0'
    $dot = [Windows.Shapes.Ellipse]::new()
    $dot.Width = 8
    $dot.Height = 8
    $dot.Margin = '0,0,6,0'
    $dot.VerticalAlignment = 'Center'
    $dot.Fill = ConvertTo-Brush '#2FBF71'
    [void]$row.Children.Add($dot)
    $sub = [Windows.Controls.TextBlock]::new()
    $sub.FontSize = 12
    $sub.VerticalAlignment = 'Center'
    $sub.Foreground = ConvertTo-Brush '#C8C8DA'
    [void]$row.Children.Add($sub)
    $setUp = [Windows.Controls.Border]::new()
    $setUp.CornerRadius = 10
    $setUp.Padding = '10,2'
    $setUp.Margin = '8,0,0,0'
    $setUp.Cursor = 'Hand'
    $setUp.Background = ConvertTo-Brush '#40FFFFFF'
    $st = [Windows.Controls.TextBlock]::new()
    $st.Text = 'Set up'
    $st.FontSize = 11
    $st.Foreground = ConvertTo-Brush '#F0F0F7'
    $setUp.Child = $st
    $setUp.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; Start-DockPhoneApp })
    [void]$row.Children.Add($setUp)
    [void]$info.Children.Add($row)
    [void]$top.Children.Add($info)
    [void]$root.Children.Add($top)

    $btns = [Windows.Controls.WrapPanel]::new()
    $btns.Margin = '0,0,0,6'
    foreach ($b in @(@(0xE8BD, 'Messages'), @(0xE717, 'Calls'), @(0xEB9F, 'Photos'), @(0xE8B7, 'Files'))) {
        $files = ($b[1] -eq 'Files')
        $click = if ($files) { { Open-DockPhoneFiles } } else { { Start-DockPhoneApp } }
        [void]$btns.Children.Add((New-DockPanelButton ([string][char]$b[0]) $b[1] $click -Size 56))
    }
    [void]$root.Children.Add($btns)
    [void]$root.Children.Add((New-DockPanelHeading 'Recent'))
    $list = [Windows.Controls.StackPanel]::new()
    [void]$root.Children.Add($list)

    $script:DockPhoneRing = $ring
    $script:DockPhoneSub = $sub
    $script:DockPhoneDot = $dot
    $script:DockPhoneSetUp = $setUp
    $script:DockPhoneList = $list
    $script:DockPhoneLastKey = ''
    Update-DockPhonePanel
    $root
}

function Update-DockPhonePanel {
    try {
        if (-not $script:DockPhoneList) { return }
        $running = [bool](Test-DockPhoneRunning)
        $installed = if ($running) { $true } else { [bool](Test-DockPhoneInstalled) }
        $script:DockPhoneSub.Text = Get-DockPhoneStatusText $running $installed
        $script:DockPhoneDot.Visibility = if ($running) { 'Visible' } else { 'Collapsed' }
        $script:DockPhoneSetUp.Visibility = if ($running) { 'Collapsed' } else { 'Visible' }
        $script:DockPhoneRing.Stroke = if ($running) { ConvertTo-Brush '#2FBF71' } else { ConvertTo-Brush '#66FFFFFF' }
        $files = @(Get-DockPhoneRecentFiles 3)
        $key = ($files | ForEach-Object { $_.FullName }) -join '|'
        if ($key -eq $script:DockPhoneLastKey -and $script:DockPhoneList.Children.Count -gt 0) { return }
        $script:DockPhoneLastKey = $key
        $script:DockPhoneList.Children.Clear()
        if ($files.Count -eq 0) {
            $t = [Windows.Controls.TextBlock]::new()
            $t.Text = 'Nothing from your phone yet'
            $t.FontSize = 12
            $t.Margin = '4,0,0,6'
            $t.Foreground = ConvertTo-Brush '#9A9AB0'
            [void]$script:DockPhoneList.Children.Add($t)
            return
        }
        foreach ($f in $files) {
            $r = New-DockPanelBlock -Width 360 -Padding '12,8'
            $r.Margin = '0,0,0,6'
            $r.Cursor = 'Hand'
            $r.Tag = $f.FullName
            $g = [Windows.Controls.Grid]::new()
            $c1 = [Windows.Controls.ColumnDefinition]::new()
            $c2 = [Windows.Controls.ColumnDefinition]::new()
            $c2.Width = [Windows.GridLength]::Auto
            [void]$g.ColumnDefinitions.Add($c1)
            [void]$g.ColumnDefinitions.Add($c2)
            $n = [Windows.Controls.TextBlock]::new()
            $n.Text = $f.Name
            $n.FontSize = 13
            $n.TextTrimming = 'CharacterEllipsis'
            $n.Foreground = ConvertTo-Brush '#F0F0F7'
            [void]$g.Children.Add($n)
            $a = [Windows.Controls.TextBlock]::new()
            $a.Text = Get-DockPhoneAgoText $f.When
            $a.FontSize = 12
            $a.Margin = '10,0,0,0'
            $a.Foreground = ConvertTo-Brush '#9A9AB0'
            [Windows.Controls.Grid]::SetColumn($a, 1)
            [void]$g.Children.Add($a)
            $r.Child = $g
            $r.Add_MouseLeftButtonUp({ param($s, $e)
                $e.Handled = $true
                try { Start-Process -FilePath $s.Tag } catch { Set-Status "Couldn't open it: $($_.Exception.Message)" }
            })
            [void]$script:DockPhoneList.Children.Add($r)
        }
    }
    catch { try { Set-Status $_.Exception.Message } catch { } }
}

Register-DockPanel 'phone' 'New-DockPhonePanel' 'Update-DockPhonePanel'
# === End dock panel: phone =============================================
#
#
#
# === Widget: status tiles ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# Battery, storage and night light tiles. Each reads through a small function
# (Get-StatusBattery, Get-StatusStorage, Get-StatusNightLightData) so tests can swap them.
$script:StatusNightLightKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CloudStore\Store\DefaultAccount\Current\default$windows.data.bluelightreduction.bluelightreductionstate\windows.data.bluelightreduction.bluelightreductionstate'
$script:StatusNativeSource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowStatus {
    public static class Power {
        [StructLayout(LayoutKind.Sequential)]
        public struct SystemPowerStatus {
            public byte ACLineStatus; public byte BatteryFlag; public byte BatteryLifePercent;
            public byte SystemStatusFlag; public int BatteryLifeTime; public int BatteryFullLifeTime;
        }
        [DllImport("kernel32.dll")] static extern bool GetSystemPowerStatus(out SystemPowerStatus s);
        // Returns {AC, flag, percent, saver, secondsLeft}
        public static int[] Get() {
            SystemPowerStatus s;
            if (!GetSystemPowerStatus(out s)) return null;
            return new int[] { s.ACLineStatus, s.BatteryFlag, s.BatteryLifePercent, s.SystemStatusFlag, s.BatteryLifeTime };
        }
    }
}
'@
function Initialize-StatusNative {
    if ('GlowStatus.Power' -as [type]) { return $true }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:StatusNativeSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowStatus-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:StatusNativeSource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowStatus.Power' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:StatusNativeSource; return $true } catch { return $false }
    }
}
# Returns $null when there is no battery (or no Windows), else Percent/Charging/Plugged/Saver/Minutes.
function Get-StatusBattery {
    try {
        if ($PSVersionTable.PSVersion.Major -ge 6 -and -not $IsWindows) { return $null }
        if (-not (Initialize-StatusNative)) { return $null }
        $s = [GlowStatus.Power]::Get()
        if (-not $s -or ($s[1] -band 128) -or $s[1] -eq 255 -or $s[2] -gt 100) { return $null }
        [pscustomobject]@{
            Percent  = [int]$s[2]
            Charging = [bool]($s[1] -band 8)
            Plugged  = ($s[0] -eq 1)
            Saver    = [bool]($s[3] -band 1)
            Minutes  = $(if ($s[4] -gt 0) { [int][Math]::Round($s[4] / 60) } else { -1 })
        }
    }
    catch { $null }
}
function Get-StatusBatteryText($Battery) {
    if ($Battery.Charging) { return 'Charging' }
    if ($Battery.Saver) { return 'Battery saver on' }
    if (-not $Battery.Plugged -and $Battery.Minutes -gt 0) {
        $h = [int][Math]::Floor($Battery.Minutes / 60)
        $m = $Battery.Minutes % 60
        if ($h -gt 0) { return "$h h $m min left" }
        return "$m min left"
    }
    if ($Battery.Plugged) { return 'Plugged in' }
    'On battery'
}
function Get-StatusBatteryGlyph($Battery) {
    if ($Battery.Charging) { return [string][char]0xE83E }
    $level = [int][Math]::Floor($Battery.Percent / 10)
    # Battery0..Battery9 are E850..E859; the full battery is E83F.
    if ($level -ge 10) { return [string][char]0xE83F }
    [string][char](0xE850 + $level)
}
function Get-StatusStorage {
    try {
        $letter = ([string]$env:SystemDrive).TrimEnd(':\')
        if (-not $letter) { $letter = 'C' }
        $d = [IO.DriveInfo]::new($letter)
        if (-not $d.IsReady) { return $null }
        [pscustomobject]@{ Drive = "$($letter.ToUpper()):"; Free = [double]$d.AvailableFreeSpace; Total = [double]$d.TotalSize }
    }
    catch { $null }
}
function Get-StatusStorageInfo($Storage) {
    $used = if ($Storage.Total -gt 0) { [Math]::Min(1.0, [Math]::Max(0.0, ($Storage.Total - $Storage.Free) / $Storage.Total)) } else { 0.0 }
    [pscustomobject]@{
        Text     = '{0} free of {1} on {2}' -f (Format-Size $Storage.Free), (Format-Size $Storage.Total), $Storage.Drive
        Fraction = $used
        Warn     = ($Storage.Total -gt 0 -and ($Storage.Free / $Storage.Total) -lt 0.10)
    }
}
# --- Night light: the Data blob Windows keeps. 41 bytes = off, 43 bytes = on. -----
function Get-StatusNightLightData {
    $v = Get-RegValue $script:StatusNightLightKey 'Data'
    if ($v.Exists -and $v.Value -is [byte[]]) { return [byte[]]$v.Value }
    $null
}
function Set-StatusNightLightData([byte[]]$Data) {
    Set-RegValue $script:StatusNightLightKey 'Data' $Data 'Binary'
}
# $true/$false, or $null when the bytes don't look like what we know.
function Get-StatusNightLightState([byte[]]$Data) {
    if (-not $Data -or $Data.Length -lt 41) { return $null }
    if ($Data[0] -ne 0x43 -or $Data[1] -ne 0x42 -or $Data[2] -ne 0x01 -or $Data[3] -ne 0x00) { return $null }
    if ($Data.Length -eq 43 -and $Data[18] -eq 0x15 -and $Data[23] -eq 0x10 -and $Data[24] -eq 0x00) { return $true }
    if ($Data.Length -eq 41 -and $Data[18] -eq 0x13) { return $false }
    $null
}
# New bytes with the switch flipped, or $null when the shape is unknown.
function ConvertTo-StatusNightLightData([byte[]]$Data, [bool]$On, [long]$UnixSeconds = 0) {
    $state = Get-StatusNightLightState $Data
    if ($null -eq $state) { return $null }
    if ($UnixSeconds -le 0) { $UnixSeconds = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }
    $list = [Collections.Generic.List[byte]]::new()
    $list.AddRange($Data)
    if ($state -ne $On) {
        if ($On) { $list[18] = 0x15; $list.InsertRange(23, [byte[]]@(0x10, 0x00)) }
        else { $list[18] = 0x13; $list.RemoveRange(23, 2) }
    }
    # Bytes 10-14 hold the change time as a 5-byte varint.
    for ($i = 0; $i -lt 5; $i++) {
        $b = [byte](($UnixSeconds -shr (7 * $i)) -band 0x7F)
        if ($i -lt 4) { $b = [byte]($b -bor 0x80) }
        $list[10 + $i] = $b
    }
    , $list.ToArray()
}
# Returns Ok, On, Message.
function Switch-StatusNightLight([Nullable[bool]]$On = $null) {
    $data = Get-StatusNightLightData
    if (-not $data) { return [pscustomobject]@{ Ok = $false; On = $false; Message = 'Night light: not set up yet' } }
    $state = Get-StatusNightLightState $data
    if ($null -eq $state) { return [pscustomobject]@{ Ok = $false; On = $false; Message = "Night light: Glow can't change this one. Use Windows settings." } }
    $want = if ($null -eq $On) { -not $state } else { [bool]$On }
    if ($want -eq $state) { return [pscustomobject]@{ Ok = $true; On = $state; Message = "Night light: $(if ($state) { 'on' } else { 'off' })" } }
    $new = ConvertTo-StatusNightLightData $data $want
    $backup = Join-Path $script:DataDir 'nightlight-backup.bin'
    try {
        if (-not (Test-Path -LiteralPath $backup)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            [IO.File]::WriteAllBytes($backup, $data)
        }
        Set-StatusNightLightData $new
    }
    catch { return [pscustomobject]@{ Ok = $false; On = $state; Message = "Night light: couldn't change it ($($_.Exception.Message))" } }
    [pscustomobject]@{ Ok = $true; On = $want; Message = "Night light: $(if ($want) { 'on' } else { 'off' })" }
}
function Invoke-StatusCommand {
    param([string]$NightLight)
    switch -Regex ($NightLight) {
        '^(on|off)$' { $r = Switch-StatusNightLight ($NightLight -eq 'on') }
        '^status$' {
            $data = Get-StatusNightLightData
            if (-not $data) { Write-Host 'Night light: not set up yet'; return 1 }
            $s = Get-StatusNightLightState $data
            if ($null -eq $s) { Write-Warning "Night light: Glow can't read its state."; return 1 }
            Write-Host "Night light: $(if ($s) { 'on' } else { 'off' })"
            return 0
        }
        default { Write-Warning 'Use -NightLight on, off or status.'; return 1 }
    }
    if ($r.Ok) { Write-Host $r.Message; return 0 }
    Write-Warning $r.Message
    1
}
function New-StatusTiles {
    $tiles = @()
    $script:StatusBatteryTile = $null
    if (Get-StatusBattery) {
        $script:StatusBatteryTile = New-Tile ([string][char]0xE850) '' '' { Start-Process 'ms-settings:batterysaver' }
        $tiles += $script:StatusBatteryTile
    }
    $script:StatusStorageTile = New-Tile ([string][char]0xEDA2) 'Storage' '' {
        Show-Card 'Handy' $script:DiskCard
        Invoke-DiskUsage
    } 2
    $track = [Windows.Controls.Border]::new()
    $track.Height = 14
    $track.CornerRadius = 7
    $track.Margin = '0,10,0,0'
    $track.Background = ConvertTo-Brush '#26FFFFFF'
    $script:StatusStorageFill = [Windows.Controls.Border]::new()
    $script:StatusStorageFill.CornerRadius = 7
    $script:StatusStorageFill.HorizontalAlignment = 'Left'
    $script:StatusStorageFill.Width = 0
    $script:StatusStorageFill.Background = ConvertTo-Brush '#F0F0F7'
    $track.Child = $script:StatusStorageFill
    [void]$script:StatusStorageTile.Child.Children.Add($track)
    $script:StatusStorageTile.Tag.Title.Margin = '0,8,0,2'
    $tiles += $script:StatusStorageTile
    $script:StatusNightTile = New-Tile ([string][char]0xE793) 'Night light' '' {
        param($tile)
        if (-not (Get-StatusNightLightData)) { Start-Process 'ms-settings:nightlight'; Set-Status 'Night light: not set up yet'; return }
        $r = Switch-StatusNightLight
        if (-not $r.Ok) { Start-Process 'ms-settings:nightlight' }
        Set-Status $r.Message
        Update-StatusTiles
    }
    $tiles += $script:StatusNightTile
    $tiles
}
function Update-StatusTiles {
    if ($script:StatusBatteryTile) {
        $b = Get-StatusBattery
        if ($b) {
            $script:StatusBatteryTile.Tag.Icon.Child.Text = Get-StatusBatteryGlyph $b
            $script:StatusBatteryTile.Tag.Title.Text = "$($b.Percent)%"
            Set-TileOn $script:StatusBatteryTile $b.Charging (Get-StatusBatteryText $b)
        }
    }
    $s = Get-StatusStorage
    if ($s) {
        $info = Get-StatusStorageInfo $s
        $script:StatusStorageTile.Tag.Sub.Text = $info.Text
        $script:StatusStorageFill.Background = ConvertTo-Brush $(if ($info.Warn) { '#F2A65A' } else { '#F0F0F7' })
        $script:StatusStorageFill.Width = [Math]::Max(14, [Math]::Round(($script:StatusStorageTile.Width - 34) * $info.Fraction))
    }
    $data = Get-StatusNightLightData
    $state = if ($data) { Get-StatusNightLightState $data } else { $null }
    if (-not $data) { Set-TileOn $script:StatusNightTile $false 'Not set up yet' }
    elseif ($null -eq $state) { Set-TileOn $script:StatusNightTile $false 'Open settings' }
    else { Set-TileOn $script:StatusNightTile $state $(if ($state) { 'On' } else { 'Off' }) }
}

# === End widget: status tiles =============================================
#
#
#
# === Widget: focus ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# Do not disturb: turns notification banners off (the same switch as Windows'
# Settings > Notifications) and remembers what it was, so "off" puts it back.
$script:FocusRegPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'
$script:FocusRegName = 'NOC_GLOBAL_SETTING_TOASTS_ENABLED'
$script:FocusTile = $null

function Get-FocusNow { [datetime]::Now }
function Get-FocusFile { Join-Path $script:DataDir 'focus.json' }

# What Glow remembered: the value from before, and when a timed one ends.
function Read-FocusData {
    $r = [pscustomobject]@{ HadValue = $false; Value = 1; End = $null }
    try {
        $file = Get-FocusFile
        if (-not (Test-Path -LiteralPath $file)) { return $r }
        $j = Get-Content -LiteralPath $file -Raw | ConvertFrom-Json
        if ($j.PSObject.Properties['HadValue']) { $r.HadValue = [bool]$j.HadValue }
        if ($j.PSObject.Properties['Value'] -and $null -ne $j.Value) { $r.Value = [int]$j.Value }
        if ($j.PSObject.Properties['End'] -and $j.End) {
            $r.End = [datetime]::Parse([string]$j.End, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind)
        }
    }
    catch { Write-Verbose "focus.json: $($_.Exception.Message)" }
    $r
}

function Write-FocusData($Data) {
    New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
    $end = $null
    if ($Data.End) { $end = ([datetime]$Data.End).ToString('o') }
    [pscustomobject]@{ HadValue = [bool]$Data.HadValue; Value = [int]$Data.Value; End = $end } |
        ConvertTo-Json | Set-Content -LiteralPath (Get-FocusFile) -Encoding UTF8
}

function Get-FocusOn {
    $v = Get-RegValue $script:FocusRegPath $script:FocusRegName
    [bool]($v.Exists -and $null -ne $v.Value -and [int]$v.Value -eq 0)
}

# Turns it on. $Minutes 0 = until it is switched off.
function Set-FocusOn([int]$Minutes = 0) {
    $data = Read-FocusData
    if (-not (Get-FocusOn)) {
        # Remember the old value (a missing one stays missing) - but only
        # when it isn't already ours from an earlier switch-on.
        $cur = Get-RegValue $script:FocusRegPath $script:FocusRegName
        $data.HadValue = [bool]$cur.Exists
        $data.Value = if ($cur.Exists -and $null -ne $cur.Value) { [int]$cur.Value } else { 1 }
    }
    $data.End = $null
    if ($Minutes -gt 0) { $data.End = (Get-FocusNow).AddMinutes($Minutes) }
    Write-FocusData $data
    Set-RegValue $script:FocusRegPath $script:FocusRegName 0 'DWord'
}

function Set-FocusOff {
    $data = Read-FocusData
    if ($data.HadValue -and $data.Value -ne 0) {
        Set-RegValue $script:FocusRegPath $script:FocusRegName $data.Value 'DWord'
    }
    else {
        Remove-RegValue $script:FocusRegPath $script:FocusRegName
    }
    $file = Get-FocusFile
    if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
}

# True when a timed one has run out.
function Test-FocusExpired {
    if (-not (Get-FocusOn)) { return $false }
    $data = Read-FocusData
    [bool]($data.End -and $data.End -le (Get-FocusNow))
}

# Switches a timed one off when its time is up. Returns true if it did.
function Invoke-FocusExpiry {
    if (-not (Test-FocusExpired)) { return $false }
    Set-FocusOff
    $true
}

function Get-FocusSub {
    if (-not (Get-FocusOn)) { return 'Off' }
    $data = Read-FocusData
    if (-not $data.End) { return 'On' }
    $mins = [int][Math]::Ceiling(($data.End - (Get-FocusNow)).TotalMinutes)
    if ($mins -lt 1) { $mins = 1 }
    if ($mins -ge 120) { return "On for $([int][Math]::Ceiling($mins / 60.0)) h" }
    "On for $mins min"
}

# "on", "off", "status" or a number of minutes -> @{ Kind; Minutes }, or $null.
function ConvertFrom-FocusAction([string]$Action) {
    $a = "$Action".Trim().ToLowerInvariant()
    if ($a -in 'on', 'off', 'status') { return [pscustomobject]@{ Kind = $a; Minutes = 0 } }
    if ($a -match '^\d{1,4}$') {
        $m = [int]$a
        if ($m -ge 1 -and $m -le 1440) { return [pscustomobject]@{ Kind = 'on'; Minutes = $m } }
    }
    $null
}

function Invoke-FocusCommand {
    param([string]$Action)
    $do = ConvertFrom-FocusAction $Action
    if (-not $do) {
        Write-Warning "Use -Focus on, off, status, or a number of minutes (1 to 1440). Not '$Action'."
        return 1
    }
    try {
        [void](Invoke-FocusExpiry)
        switch ($do.Kind) {
            'on' {
                Set-FocusOn $do.Minutes
                if ($do.Minutes -gt 0) {
                    Write-Host "Do not disturb is on for $($do.Minutes) minutes (Glow switches it off when it's open; otherwise run -Focus off)."
                }
                else { Write-Host 'Do not disturb is on. Run -Focus off to switch it off.' }
            }
            'off' { Set-FocusOff; Write-Host 'Do not disturb is off.' }
            'status' {
                if (Get-FocusOn) {
                    $data = Read-FocusData
                    if ($data.End) { Write-Host "Do not disturb: on (until $($data.End.ToString('HH:mm')))" }
                    else { Write-Host 'Do not disturb: on' }
                }
                else { Write-Host 'Do not disturb: off' }
            }
        }
    }
    catch {
        Write-Warning "Couldn't change Do not disturb: $($_.Exception.Message)"
        return 1
    }
    0
}

function Set-FocusFromTile([int]$Minutes) {
    try {
        Set-FocusOn $Minutes
        Update-FocusTile
        Set-Status $(if ($Minutes -gt 0) { "Do not disturb is on for $Minutes minutes." } else { 'Do not disturb is on.' })
    }
    catch { Set-Status "Couldn't switch on Do not disturb: $($_.Exception.Message)" }
}

function New-FocusTile {
    $tile = New-Tile ([string][char]0xE7ED) 'Do not disturb' 'Off' {
        param($tile)
        if (Get-FocusOn) {
            Set-FocusOff
            Update-FocusTile
            Set-Status 'Do not disturb is off.'
        }
        else { Set-FocusFromTile 0 }
    }
    $menu = [Windows.Controls.ContextMenu]::new()
    foreach ($opt in @(@('For 30 minutes', 30), @('For 1 hour', 60), @('Until I switch it off', 0))) {
        $item = [Windows.Controls.MenuItem]::new()
        $item.Header = $opt[0]
        $item.Tag = $opt[1]
        $item.Add_Click({ param($src, $e) Set-FocusFromTile ([int]$src.Tag) })
        [void]$menu.Items.Add($item)
    }
    $tile.ContextMenu = $menu
    $script:FocusTile = $tile
    Update-FocusTile
    $tile
}

function Update-FocusTile {
    try { [void](Invoke-FocusExpiry) } catch { Write-Verbose "focus expiry: $($_.Exception.Message)" }
    if (-not $script:FocusTile) { return }
    Set-TileOn $script:FocusTile (Get-FocusOn) (Get-FocusSub)
}

# Once at start: a timed one that ran out while Glow was closed ends now.
function Register-FocusWindow($Window) {
    Update-FocusTile
}

# === End widget: focus =============================================
#
#
#
# === Widget: lighter glow ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)

# Glow should stay light and say so honestly. "Memory" is the private working set:
# the RAM only this process uses, which is what Task Manager's Memory column shows.
# It is counted by walking the process's working set pages and skipping shared ones
# (psapi QueryWorkingSet), which is cheap and needs no admin. If that fails we fall
# back to WorkingSet64, which also counts shared DLL pages (a bit higher).
$script:GlowMemorySource = @'
using System;
using System.Runtime.InteropServices;
namespace GlowGlowMemory {
    public static class Api {
        [DllImport("psapi.dll", SetLastError = true)]
        static extern bool QueryWorkingSet(IntPtr hProcess, IntPtr[] pv, int cb);
        [DllImport("psapi.dll", SetLastError = true)]
        static extern bool EmptyWorkingSet(IntPtr hProcess);
        [DllImport("kernel32.dll")]
        static extern IntPtr GetCurrentProcess();
        // Private working set in bytes, or -1 when it can't be read.
        public static long PrivateBytes() {
            IntPtr me = GetCurrentProcess();
            int count = 200000;
            for (int tries = 0; tries < 4; tries++) {
                IntPtr[] buf = new IntPtr[count + 1];
                if (QueryWorkingSet(me, buf, buf.Length * IntPtr.Size)) {
                    long n = (long)buf[0];
                    long priv = 0;
                    for (long i = 1; i <= n && i < buf.Length; i++) {
                        // Bit 8 of the page flags is "shared with another process".
                        if ((((long)buf[i]) & 0x100) == 0) priv++;
                    }
                    return priv * 4096;
                }
                if (Marshal.GetLastWin32Error() != 24) return -1;   // 24: buffer too small
                count *= 4;
            }
            return -1;
        }
        public static bool Trim() { return EmptyWorkingSet(GetCurrentProcess()); }
    }
}
'@
$script:GlowMemoryLastTrim = [datetime]::MinValue
$script:GlowMemoryTile = $null

function Initialize-GlowMemoryNative {
    if ('GlowGlowMemory.Api' -as [type]) { return $true }
    if ($env:OS -ne 'Windows_NT') { return $false }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:GlowMemorySource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowMemory-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:GlowMemorySource -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowGlowMemory.Api' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:GlowMemorySource; return $true } catch { return $false }
    }
}

# "34 MB" from bytes (whole megabytes, never "0 MB" for a running program).
function Format-GlowMemoryMb([double]$Bytes) {
    $mb = [int][Math]::Round($Bytes / 1MB)
    if ($mb -lt 1) { $mb = 1 }
    "$mb MB"
}

# Bytes this process uses by itself (private working set); see the note above.
function Get-GlowMemoryUse {
    $private = -1
    try { if (Initialize-GlowMemoryNative) { $private = [long][GlowGlowMemory.Api]::PrivateBytes() } } catch { }
    $ws = 0
    try { $ws = [long][Diagnostics.Process]::GetCurrentProcess().WorkingSet64 } catch { }
    $bytes = if ($private -gt 0) { $private } else { $ws }
    [pscustomobject]@{ PrivateBytes = [long]$bytes; WorkingSetBytes = [long]$ws }
}

# The clock is a function so tests can stub it.
function Get-GlowMemoryNow { [datetime]::UtcNow }

# True when the last trim was at least $MinSeconds ago.
function Test-GlowMemoryTrimDue([datetime]$Last, [datetime]$Now, [int]$MinSeconds = 30) {
    ($Now - $Last).TotalSeconds -ge $MinSeconds
}

# Gives memory back: collect garbage twice, then ask Windows to page out what Glow
# isn't using (it comes back on demand). Returns bytes used before and after.
function Optimize-GlowMemory {
    $before = (Get-GlowMemoryUse).PrivateBytes
    try {
        [GC]::Collect(); [GC]::WaitForPendingFinalizers(); [GC]::Collect()
    }
    catch { }
    try { if (Initialize-GlowMemoryNative) { [void][GlowGlowMemory.Api]::Trim() } } catch { }
    $script:GlowMemoryLastTrim = Get-GlowMemoryNow
    [pscustomobject]@{ Before = $before; After = (Get-GlowMemoryUse).PrivateBytes }
}

# Trims on its own, but never more than once every 30 seconds.
function Invoke-GlowMemoryAutoTrim {
    if (-not (Test-GlowMemoryTrimDue $script:GlowMemoryLastTrim (Get-GlowMemoryNow))) { return $false }
    try { [void](Optimize-GlowMemory); Update-GlowMemoryTile; $true } catch { $false }
}

function New-GlowMemoryTile {
    $use = Get-GlowMemoryUse
    $tile = New-Tile ([string][char]0xE950) 'Glow itself' ("Uses " + (Format-GlowMemoryMb $use.PrivateBytes)) {
        param($t)
        try {
            $r = Optimize-GlowMemory
            Update-GlowMemoryTile
            Set-Status ("Glow now uses {0} (was {1})." -f (Format-GlowMemoryMb $r.After), (Format-GlowMemoryMb $r.Before))
        }
        catch { Set-Status "Couldn't free memory: $($_.Exception.Message)" }
    }
    $script:GlowMemoryTile = $tile
    $tile
}

function Update-GlowMemoryTile {
    if (-not $script:GlowMemoryTile) { return }
    $script:GlowMemoryTile.Tag.Sub.Text = "Uses " + (Format-GlowMemoryMb (Get-GlowMemoryUse).PrivateBytes)
}

# Trims once a few seconds after the window first shows, when it is minimized, and
# after it has been in the background for 30 seconds.
function Register-GlowMemoryWindow($Window) {
    $first = [Windows.Threading.DispatcherTimer]::new()
    $first.Interval = [TimeSpan]::FromSeconds(5)
    $first.Add_Tick({ param($s, $e) $s.Stop(); [void](Invoke-GlowMemoryAutoTrim) })
    $back = [Windows.Threading.DispatcherTimer]::new()
    $back.Interval = [TimeSpan]::FromSeconds(30)
    $back.Add_Tick({ param($s, $e) $s.Stop(); [void](Invoke-GlowMemoryAutoTrim) })
    $Window.Add_ContentRendered({ $first.Start() }.GetNewClosure())
    $Window.Add_StateChanged({ if ($script:Window.WindowState -eq 'Minimized') { [void](Invoke-GlowMemoryAutoTrim) } })
    $Window.Add_Deactivated({ $back.Stop(); $back.Start() }.GetNewClosure())
    $Window.Add_Activated({ $back.Stop() }.GetNewClosure())
}

# === End widget: lighter glow =============================================
#
#
#
# === Widget: glass bubbles ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Little glass droplets that float behind the pages, like water on glass.
# One Canvas, 8 bubbles, a slow up-and-down drift each; nothing runs while
# Glow is minimized or hidden.
$script:BubblesCanvas = $null
$script:BubblesOn = $false
$script:BubblesRunning = $false
$script:BubblesButton = $null
$script:BubblesCount = 8
function Get-BubblesPath { Join-Path $script:DataDir 'bubbles.json' }

# Where the bubbles sit, as pixels in a Width x Height box. Same Seed, same
# bubbles. Sizes 12-46; positions keep inside the box and avoid piling up.
function Get-BubblesLayout {
    param([int]$Count = 8, [double]$Width = 760, [double]$Height = 640, [int]$Seed = 7)
    $rng = [System.Random]::new($Seed)
    $out = New-Object System.Collections.Generic.List[object]
    for ($i = 0; $i -lt $Count; $i++) {
        $best = $null; $bestGap = -1e9
        for ($try = 0; $try -lt 40; $try++) {
            $size = [double]$rng.Next(12, 47)
            $x = $rng.NextDouble() * [Math]::Max(0, $Width - $size)
            $y = $rng.NextDouble() * [Math]::Max(0, $Height - $size)
            # Smallest gap to any bubble already placed (negative = overlap).
            $gap = 1e9
            foreach ($o in $out) {
                $d = [Math]::Sqrt([Math]::Pow(($x + $size / 2) - ($o.X + $o.Size / 2), 2) + [Math]::Pow(($y + $size / 2) - ($o.Y + $o.Size / 2), 2))
                $gap = [Math]::Min($gap, $d - ($size + $o.Size) / 2)
            }
            if ($gap -gt $bestGap) { $bestGap = $gap; $best = [pscustomobject]@{ X = $x; Y = $y; Size = $size } }
            if ($gap -ge 12) { break }
        }
        $best | Add-Member -NotePropertyName Drift -NotePropertyValue ([double]$rng.Next(6, 15)) -PassThru |
            Add-Member -NotePropertyName Seconds -NotePropertyValue ([double]$rng.Next(6, 13)) -PassThru |
            Add-Member -NotePropertyName Phase -NotePropertyValue ($rng.NextDouble() * 6) -PassThru |
            ForEach-Object { $out.Add($_) }
    }
    ,$out.ToArray()
}

# Sunset shows them by default; Night keeps the page calm unless you ask.
function Get-BubblesDefault { $script:UiTheme -eq 'sunset' }
function Get-BubblesEnabled {
    try {
        if (Test-Path -LiteralPath (Get-BubblesPath)) {
            $j = Get-Content -LiteralPath (Get-BubblesPath) -Raw | ConvertFrom-Json
            $p = $j.PSObject.Properties['enabled']
            if ($p -and $p.Value -is [bool]) { return [bool]$p.Value }
        }
    }
    catch { }
    [bool](Get-BubblesDefault)
}
function Save-BubblesEnabled([bool]$On) {
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    ([pscustomobject]@{ enabled = $On } | ConvertTo-Json) | Set-Content -LiteralPath (Get-BubblesPath) -Encoding UTF8
}

function New-BubblesColor([string]$NightHex, [int]$Alpha) {
    $c = [Windows.Media.ColorConverter]::ConvertFromString((Get-ThemeColor $NightHex))
    [Windows.Media.Color]::FromArgb([byte]$Alpha, $c.R, $c.G, $c.B)
}

function New-BubblesBubble($Spec, [string]$Tint) {
    $g = [Windows.Controls.Grid]::new()
    $g.Width = $Spec.Size; $g.Height = $Spec.Size
    $g.IsHitTestVisible = $false
    $e = [Windows.Shapes.Ellipse]::new()
    $brush = [Windows.Media.RadialGradientBrush]::new()
    $brush.GradientOrigin = [Windows.Point]::new(0.3, 0.3)
    $brush.Center = [Windows.Point]::new(0.4, 0.4)
    $brush.RadiusX = 0.7; $brush.RadiusY = 0.7
    $brush.GradientStops.Add([Windows.Media.GradientStop]::new((New-BubblesColor '#F0F0F7' 90), 0))
    $brush.GradientStops.Add([Windows.Media.GradientStop]::new((New-BubblesColor $Tint 40), 0.55))
    $brush.GradientStops.Add([Windows.Media.GradientStop]::new((New-BubblesColor $Tint 15), 1))
    $e.Fill = $brush
    $e.Stroke = [Windows.Media.SolidColorBrush]::new((New-BubblesColor '#F0F0F7' 102))
    $e.StrokeThickness = 1
    [void]$g.Children.Add($e)
    $dot = [Windows.Shapes.Ellipse]::new()
    $dot.Width = [Math]::Max(3, $Spec.Size * 0.2); $dot.Height = $dot.Width
    $dot.Fill = [Windows.Media.SolidColorBrush]::new((New-BubblesColor '#F0F0F7' 190))
    $dot.HorizontalAlignment = 'Left'; $dot.VerticalAlignment = 'Top'
    $dot.Margin = [Windows.Thickness]::new($Spec.Size * 0.2, $Spec.Size * 0.18, 0, 0)
    [void]$g.Children.Add($dot)
    $g.RenderTransform = [Windows.Media.TranslateTransform]::new(0, 0)
    $g.Tag = $Spec
    $g
}

# Starts or stops every drift. Stopping releases the animations (no timers
# left behind); also off when Windows has window animations turned off.
function Set-BubblesAnimation([bool]$Run) {
    if (-not $script:BubblesCanvas) { return }
    if ($Run -and -not [Windows.SystemParameters]::ClientAreaAnimation) { $Run = $false }
    foreach ($b in $script:BubblesCanvas.Children) {
        $t = $b.RenderTransform
        if (-not $Run) { $t.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, $null); continue }
        $s = $b.Tag
        $a = [Windows.Media.Animation.DoubleAnimation]::new()
        $a.From = 0; $a.To = -$s.Drift
        $a.Duration = [Windows.Duration]::new([TimeSpan]::FromSeconds($s.Seconds))
        $a.AutoReverse = $true
        $a.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
        $a.BeginTime = [TimeSpan]::FromSeconds($s.Phase)
        $a.EasingFunction = [Windows.Media.Animation.SineEase]@{ EasingMode = 'EaseInOut' }
        [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($a, 20)
        $t.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, $a)
    }
    $script:BubblesRunning = $Run
}

function Update-BubblesPlace {
    if (-not $script:BubblesCanvas) { return }
    $w = [Math]::Max(1, $script:BubblesCanvas.ActualWidth); $h = [Math]::Max(1, $script:BubblesCanvas.ActualHeight)
    foreach ($b in $script:BubblesCanvas.Children) {
        [Windows.Controls.Canvas]::SetLeft($b, $b.Tag.X / 760 * $w)
        [Windows.Controls.Canvas]::SetTop($b, $b.Tag.Y / 640 * $h)
    }
}

function Test-BubblesShouldRun {
    $script:BubblesOn -and $script:Window -and $script:Window.IsVisible -and $script:Window.WindowState -ne 'Minimized'
}

# Turn the bubbles on or off now.
function Set-BubblesOn([bool]$On, [switch]$Remember) {
    $script:BubblesOn = $On
    if ($Remember) { Save-BubblesEnabled $On }
    if ($script:BubblesCanvas) {
        $script:BubblesCanvas.Visibility = if ($On) { 'Visible' } else { 'Collapsed' }
        Set-BubblesAnimation ([bool](Test-BubblesShouldRun))
    }
    if ($script:BubblesButton) { $script:BubblesButton.Content = if ($On) { 'Turn off' } else { 'Turn on' } }
}

function Register-BubblesWindow($Window) {
    $grid = $Window.FindName('PageGrid')
    if (-not $grid) { return }
    $canvas = [Windows.Controls.Canvas]::new()
    $canvas.IsHitTestVisible = $false
    $canvas.ClipToBounds = $true
    [Windows.Controls.Grid]::SetRowSpan($canvas, 3)
    $tints = '#C8BEFF', '#B4A9FF', '#8B7BFF', '#C8C0FF'
    $i = 0
    foreach ($spec in (Get-BubblesLayout -Count $script:BubblesCount -Width 760 -Height 640 -Seed 7)) {
        [void]$canvas.Children.Add((New-BubblesBubble $spec $tints[$i % $tints.Count]))
        $i++
    }
    $grid.Children.Insert(0, $canvas)
    $script:BubblesCanvas = $canvas
    $canvas.Add_SizeChanged({ Update-BubblesPlace })
    $Window.Add_StateChanged({ Set-BubblesAnimation ([bool](Test-BubblesShouldRun)) })
    $Window.Add_IsVisibleChanged({ Set-BubblesAnimation ([bool](Test-BubblesShouldRun)) })
    Set-BubblesOn ([bool](Get-BubblesEnabled))
}

function New-BubblesCards {
    $shell = New-CardShell 'Glass bubbles' "Little glass droplets floating behind Glow's pages, like water on glass. They use almost no power and stop when Glow is minimized."
    $btn = New-SmallButton $script:Window 'Turn on'
    $btn.HorizontalAlignment = 'Left'
    $script:BubblesButton = $btn
    $btn.Add_Click({
            try {
                Set-BubblesOn (-not $script:BubblesOn) -Remember
                Set-Status $(if ($script:BubblesOn) { 'Glass bubbles are on.' } else { 'Glass bubbles are off.' })
            }
            catch { Set-Status "Couldn't change the bubbles: $($_.Exception.Message)" }
        })
    [void]$shell.Panel.Children.Add($btn)
    $btn.Content = if (Get-BubblesEnabled) { 'Turn off' } else { 'Turn on' }
    , @{ Card = $shell.Card; Group = 'Looks'; Keywords = 'glass bubbles droplets water floating background decoration animation looks' }
}

# === End widget: glass bubbles =============================================
#
#
#
# === Widget: quick search ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Press a key anywhere and a small glass search box finds your apps and
# games. It runs as its own hidden Glow process ('-QuickSearch start'), so
# it works while Glow's window is closed.
$script:QuickSearchKeys = @(
    [pscustomobject]@{ Id = 'ctrl+alt+space'; Name = 'Ctrl+Alt+Space'; Mod = 3; Vk = 0x20 }
    [pscustomobject]@{ Id = 'alt+shift+space'; Name = 'Alt+Shift+Space'; Mod = 5; Vk = 0x20 }
)
$script:QuickSearchRunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$script:QuickSearchRunName = 'Glow quick search'
$script:QuickSearchMutexName = 'Glow.QuickSearch'
$script:QuickSearchQuitName = 'Glow.QuickSearch.Quit'
$script:QuickSearchAppCache = $null
$script:QuickSearchAppCacheTime = [datetime]::MinValue
$script:QuickSearchPopup = $null
$script:QuickSearchTile = $null

function Get-QuickSearchPath { Join-Path $script:DataDir 'quicksearch.json' }

# What Glow remembers: on or off, which key, why the key failed, and how
# often each app was opened.
function Read-QuickSearchState {
    $state = @{ On = $false; Key = 'ctrl+alt+space'; Error = ''; Counts = @{} }
    try {
        $path = Get-QuickSearchPath
        if (-not (Test-Path -LiteralPath $path)) { return $state }
        $j = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
        if (-not $j) { return $state }
        $p = $j.PSObject.Properties
        if ($p['on']) { $state.On = [bool]$j.on }
        if ($p['key'] -and (ConvertTo-QuickSearchKey ([string]$j.key))) { $state.Key = (ConvertTo-QuickSearchKey ([string]$j.key)).Id }
        if ($p['error']) { $state.Error = [string]$j.error }
        if ($p['counts'] -and $j.counts) {
            foreach ($c in $j.counts.PSObject.Properties) { $state.Counts[$c.Name] = [int]$c.Value }
        }
    }
    catch { }
    $state
}
function Save-QuickSearchState($State) {
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    $counts = [ordered]@{}
    foreach ($k in ($State.Counts.Keys | Sort-Object)) { $counts[$k] = $State.Counts[$k] }
    $data = [ordered]@{ on = [bool]$State.On; key = [string]$State.Key; error = [string]$State.Error; counts = $counts }
    ConvertTo-Json -InputObject $data -Depth 4 | Set-Content -LiteralPath (Get-QuickSearchPath) -Encoding UTF8
}

# 'Ctrl+Alt+Space' (or 'alt', 'ctrl') -> the key's name, modifiers and key code.
function ConvertTo-QuickSearchKey([string]$Text) {
    $t = ($Text -replace '\s', '').ToLowerInvariant()
    if ($t -eq 'ctrl') { $t = 'ctrl+alt+space' }
    if ($t -eq 'alt') { $t = 'alt+shift+space' }
    $script:QuickSearchKeys | Where-Object { $_.Id -eq $t } | Select-Object -First 1
}

# Start menu entries that aren't programs you'd search for.
function Test-QuickSearchJunk([string]$Name) {
    if (-not $Name -or -not $Name.Trim()) { return $true }
    $Name -match '(?i)\buninstall|\breadme\b|release notes|\bhelp\b|documentation|\bmanual\b|\blicen[cs]e|\bwebsite\b|redistributable|^about\b|\bcrash report|\bsetup$'
}

# How well a name fits the typed text: 3 starts with it, 2 a word starts
# with it, 1 contains it, 0 no match.
function Get-QuickSearchTier([string]$Name, [string]$Query) {
    $n = $Name.ToLowerInvariant()
    $q = $Query.Trim().ToLowerInvariant()
    if (-not $q) { return 0 }
    if ($n.StartsWith($q)) { return 3 }
    foreach ($w in ($n -split '[^a-z0-9]+')) { if ($w -and $w.StartsWith($q)) { return 2 } }
    if ($n.Contains($q)) { return 1 }
    0
}

# Apps and games in one list, no junk, one entry per name (a game wins over
# an app with the same name).
function Merge-QuickSearchApps($Apps, $Games) {
    $seen = @{}
    $out = @()
    foreach ($a in @(@($Games) + @($Apps))) {
        if (-not $a -or (Test-QuickSearchJunk ([string]$a.Name))) { continue }
        $k = ([string]$a.Name).Trim().ToLowerInvariant()
        if ($seen.ContainsKey($k)) { continue }
        $seen[$k] = $true
        $out += $a
    }
    @($out | Sort-Object Name)
}

# The best matches for what was typed (up to $Max); with nothing typed, the
# ones opened most often.
function Select-QuickSearchResults {
    param($Apps, [string]$Query, $Counts = @{}, [int]$Max = 6)
    $rows = @()
    foreach ($a in @($Apps)) {
        $count = 0
        $ck = ([string]$a.Name).ToLowerInvariant()
        if ($Counts.ContainsKey($ck)) { $count = [int]$Counts[$ck] }
        $tier = if ($Query.Trim()) { Get-QuickSearchTier ([string]$a.Name) $Query } else { 1 }
        if ($tier -eq 0 -or (-not $Query.Trim() -and $count -eq 0)) { continue }
        $rows += [pscustomobject]@{ Item = $a; Tier = $tier; Count = $count; Name = [string]$a.Name }
    }
    @($rows | Sort-Object @{ Expression = 'Tier'; Descending = $true }, @{ Expression = 'Count'; Descending = $true }, Name |
            Select-Object -First $Max | ForEach-Object { $_.Item })
}

function Add-QuickSearchCount([string]$Name) {
    try {
        $state = Read-QuickSearchState
        $k = $Name.ToLowerInvariant()
        $old = 0
        if ($state.Counts.ContainsKey($k)) { $old = $state.Counts[$k] }
        $state.Counts[$k] = $old + 1
        Save-QuickSearchState $state
    }
    catch { }
}

# Start menu apps and installed games, kept for 10 minutes.
function Get-QuickSearchApps {
    if ($script:QuickSearchAppCache -and ([datetime]::Now - $script:QuickSearchAppCacheTime).TotalMinutes -lt 10) { return $script:QuickSearchAppCache }
    $apps = @()
    $games = @()
    try {
        if (Get-Command Get-StartApps -ErrorAction SilentlyContinue) {
            $apps = @(Get-StartApps | Where-Object { $_.Name } | ForEach-Object {
                    [pscustomobject]@{ Name = [string]$_.Name; Kind = 'App'; Launch = "shell:AppsFolder\$($_.AppID)" } })
        }
    }
    catch { }
    try {
        $games = @(Get-InstalledGames | ForEach-Object { [pscustomobject]@{ Name = [string]$_.Name; Kind = 'Game'; Launch = [string]$_.Launch } })
    }
    catch { }
    $script:QuickSearchAppCache = @(Merge-QuickSearchApps $apps $games)
    $script:QuickSearchAppCacheTime = [datetime]::Now
    $script:QuickSearchAppCache
}

# Opens an app or game and counts it, so it comes up first next time.
function Start-QuickSearchApp($Item) {
    Add-QuickSearchCount ([string]$Item.Name)
    if ([string]$Item.Launch -like 'shell:*') { Start-Process 'explorer.exe' -ArgumentList ('"' + $Item.Launch + '"') }
    else { Start-Process ([string]$Item.Launch) }
}

# --- The key ---------------------------------------------------------------------
$script:QuickSearchNativeSource = @'
using System;
using System.Runtime.InteropServices;
using System.Windows.Interop;
namespace GlowQuickSearch {
    public class Hotkey {
        [DllImport("user32.dll", SetLastError = true)] static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);
        [DllImport("user32.dll", SetLastError = true)] static extern bool UnregisterHotKey(IntPtr hWnd, int id);
        public event Action Pressed;
        IntPtr handle;
        HwndSource source;
        public int LastError;
        IntPtr Hook(IntPtr hwnd, int msg, IntPtr wParam, IntPtr lParam, ref bool handled) {
            if (msg == 0x0312 && wParam.ToInt32() == 1) {
                handled = true;
                if (Pressed != null) Pressed();
            }
            return IntPtr.Zero;
        }
        // MOD_NOREPEAT (0x4000) so holding the keys doesn't open it over and over.
        public bool Register(IntPtr hwnd, uint modifiers, uint vk) {
            handle = hwnd;
            source = HwndSource.FromHwnd(hwnd);
            if (source == null) { LastError = -1; return false; }
            source.AddHook(Hook);
            if (!RegisterHotKey(hwnd, 1, modifiers | 0x4000, vk)) { LastError = Marshal.GetLastWin32Error(); return false; }
            return true;
        }
        public void Unregister() {
            if (handle != IntPtr.Zero) UnregisterHotKey(handle, 1);
            if (source != null) source.RemoveHook(Hook);
            handle = IntPtr.Zero;
        }
    }
}
'@
function Initialize-QuickSearchNative {
    if ('GlowQuickSearch.Hotkey' -as [type]) { return $true }
    try {
        $refs = @('PresentationCore', 'WindowsBase')
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:QuickSearchNativeSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowQuickSearch-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:QuickSearchNativeSource -ReferencedAssemblies $refs -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowQuickSearch.Hotkey' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:QuickSearchNativeSource -ReferencedAssemblies @('PresentationCore', 'WindowsBase'); return $true } catch { return $false }
    }
}
# Makes the key open the search; returns '' or why it didn't work.
function Register-QuickSearchKey($Window, [string]$KeyId, [scriptblock]$OnPressed) {
    $key = ConvertTo-QuickSearchKey $KeyId
    if (-not $key) { return "There's no key called '$KeyId'." }
    if (-not (Initialize-QuickSearchNative)) { return "Couldn't get ready to listen for the key." }
    $hwnd = [Windows.Interop.WindowInteropHelper]::new($Window).EnsureHandle()
    $script:QuickSearchHotkey = [GlowQuickSearch.Hotkey]::new()
    $script:QuickSearchHotkey.add_Pressed([Action]$OnPressed)
    if (-not $script:QuickSearchHotkey.Register($hwnd, [uint32]$key.Mod, [uint32]$key.Vk)) {
        return "Another program already uses $($key.Name). Pick the other key."
    }
    ''
}

# --- The pop-up ------------------------------------------------------------------
function New-QuickSearchRow($Item, [bool]$Selected) {
    $row = [Windows.Controls.Border]::new()
    $row.CornerRadius = 14
    $row.Padding = '10,8'
    $row.Margin = '0,2,0,0'
    $row.Background = if ($Selected) { ConvertTo-Brush '#26FFFFFF' } else { [Windows.Media.Brushes]::Transparent }
    $grid = [Windows.Controls.Grid]::new()
    foreach ($w in @('Auto', '*', 'Auto')) {
        $cd = [Windows.Controls.ColumnDefinition]::new()
        $cd.Width = [Windows.GridLength]::Auto
        if ($w -eq '*') { $cd.Width = [Windows.GridLength]::new(1, [Windows.GridUnitType]::Star) }
        [void]$grid.ColumnDefinitions.Add($cd)
    }
    $tile = [Windows.Controls.Border]::new()
    $tile.Width = 32
    $tile.Height = 32
    $tile.CornerRadius = 10
    $tile.Background = ConvertTo-Brush '#7C6CF2'
    $letter = [Windows.Controls.TextBlock]::new()
    $name = [string]$Item.Name
    $letter.Text = if ($name) { $name.Substring(0, 1).ToUpperInvariant() } else { '?' }
    $letter.FontSize = 15
    $letter.FontWeight = 'SemiBold'
    $letter.Foreground = ConvertTo-Brush '#FFFFFF'
    $letter.HorizontalAlignment = 'Center'
    $letter.VerticalAlignment = 'Center'
    $tile.Child = $letter
    [Windows.Controls.Grid]::SetColumn($tile, 0)
    $title = [Windows.Controls.TextBlock]::new()
    $title.Text = $name
    $title.FontSize = 14
    $title.Margin = '12,0,8,0'
    $title.VerticalAlignment = 'Center'
    $title.TextTrimming = 'CharacterEllipsis'
    $title.Foreground = ConvertTo-Brush '#F0F0F7'
    [Windows.Controls.Grid]::SetColumn($title, 1)
    $kind = [Windows.Controls.TextBlock]::new()
    $kind.Text = [string]$Item.Kind
    $kind.FontSize = 12
    $kind.VerticalAlignment = 'Center'
    $kind.Foreground = ConvertTo-Brush '#9A9AB0'
    [Windows.Controls.Grid]::SetColumn($kind, 2)
    foreach ($c in @($tile, $title, $kind)) { [void]$grid.Children.Add($c) }
    $row.Child = $grid
    $row
}

# Shows the current results and which one is selected.
function Update-QuickSearchPopup {
    $p = $script:QuickSearchPopup
    $p.Results = @(Select-QuickSearchResults -Apps (& $p.GetApps) -Query $p.Box.Text -Counts (Read-QuickSearchState).Counts -Max 6)
    if ($p.Index -ge $p.Results.Count) { $p.Index = 0 }
    $p.List.Children.Clear()
    for ($i = 0; $i -lt $p.Results.Count; $i++) { [void]$p.List.Children.Add((New-QuickSearchRow $p.Results[$i] ($i -eq $p.Index))) }
    $p.List.Visibility = if ($p.Results.Count) { 'Visible' } else { 'Collapsed' }
    $p.Hint.Visibility = if ($p.Box.Text.Trim() -and -not $p.Results.Count) { 'Visible' } else { 'Collapsed' }
}
function Move-QuickSearchSelection([int]$By) {
    $p = $script:QuickSearchPopup
    if (-not $p.Results.Count) { return }
    $p.Index = (($p.Index + $By) % $p.Results.Count + $p.Results.Count) % $p.Results.Count
    Update-QuickSearchPopup
}
function Hide-QuickSearchPopup {
    $p = $script:QuickSearchPopup
    if ($p -and $p.Window.IsVisible) { $p.Window.Hide() }
}
# Opens the selected result and closes the pop-up.
function Invoke-QuickSearchSelected {
    $p = $script:QuickSearchPopup
    if ($p.Index -lt $p.Results.Count) {
        $item = $p.Results[$p.Index]
        Hide-QuickSearchPopup
        try { & $p.OnOpen $item } catch { }
    }
}
function Show-QuickSearchPopup {
    $p = $script:QuickSearchPopup
    $p.Box.Text = ''
    $p.Index = 0
    Update-QuickSearchPopup
    $area = [Windows.SystemParameters]::WorkArea
    $p.Window.Left = $area.Left + ($area.Width - $p.Window.Width) / 2
    $p.Window.Top = $area.Top + $area.Height * 0.2
    $p.Window.Show()
    [void]$p.Window.Activate()
    [void]$p.Box.Focus()
}

# Builds the search box (not shown yet). -GetApps gives the apps to search and
# -OnOpen is run with the chosen one, so tests can stand in for both.
function New-QuickSearchPopup {
    param([scriptblock]$GetApps = { Get-QuickSearchApps }, [scriptblock]$OnOpen = { param($item) Start-QuickSearchApp $item })
    $win = [Windows.Window]::new()
    $win.WindowStyle = 'None'
    $win.AllowsTransparency = $true
    $win.Background = [Windows.Media.Brushes]::Transparent
    $win.ShowInTaskbar = $false
    $win.Topmost = $true
    $win.ResizeMode = 'NoResize'
    $win.SizeToContent = 'Height'
    $win.Width = 560
    $win.FontFamily = 'Segoe UI Variable Text, Segoe UI'
    $win.WindowStartupLocation = 'Manual'
    $card = [Windows.Controls.Border]::new()
    $card.CornerRadius = 24
    $card.Margin = '12'
    $card.Padding = '14'
    $card.Background = ConvertTo-Brush '#17171F'
    $card.BorderBrush = ConvertTo-Brush '#33FFFFFF'
    $card.BorderThickness = 1
    $card.Effect = [Windows.Media.Effects.DropShadowEffect]::new()
    $card.Effect.BlurRadius = 24
    $card.Effect.Opacity = 0.45
    $card.Effect.ShadowDepth = 4
    $stack = [Windows.Controls.StackPanel]::new()
    $bar = [Windows.Controls.Grid]::new()
    $c1 = [Windows.Controls.ColumnDefinition]::new()
    $c1.Width = [Windows.GridLength]::Auto
    $c2 = [Windows.Controls.ColumnDefinition]::new()
    [void]$bar.ColumnDefinitions.Add($c1)
    [void]$bar.ColumnDefinitions.Add($c2)
    $glass = [Windows.Controls.TextBlock]::new()
    $glass.Text = [string][char]0xE721
    $glass.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $glass.FontSize = 18
    $glass.Margin = '6,0,10,0'
    $glass.VerticalAlignment = 'Center'
    $glass.Foreground = ConvertTo-Brush '#9A9AB0'
    $box = [Windows.Controls.TextBox]::new()
    $box.FontSize = 18
    $box.Background = [Windows.Media.Brushes]::Transparent
    $box.BorderThickness = 0
    $box.Foreground = ConvertTo-Brush '#F0F0F7'
    $box.CaretBrush = ConvertTo-Brush '#F0F0F7'
    $box.VerticalContentAlignment = 'Center'
    $box.Padding = '0,6'
    $placeholder = [Windows.Controls.TextBlock]::new()
    $placeholder.Text = 'Search apps and games'
    $placeholder.FontSize = 18
    $placeholder.IsHitTestVisible = $false
    $placeholder.VerticalAlignment = 'Center'
    $placeholder.Foreground = ConvertTo-Brush '#7E7E96'
    $boxHost = [Windows.Controls.Grid]::new()
    [void]$boxHost.Children.Add($box)
    [void]$boxHost.Children.Add($placeholder)
    [Windows.Controls.Grid]::SetColumn($glass, 0)
    [Windows.Controls.Grid]::SetColumn($boxHost, 1)
    [void]$bar.Children.Add($glass)
    [void]$bar.Children.Add($boxHost)
    $list = [Windows.Controls.StackPanel]::new()
    $list.Margin = '0,10,0,0'
    $list.Visibility = 'Collapsed'
    $hint = [Windows.Controls.TextBlock]::new()
    $hint.Text = 'No apps or games match.'
    $hint.FontSize = 13
    $hint.Margin = '8,12,0,4'
    $hint.Foreground = ConvertTo-Brush '#9A9AB0'
    $hint.Visibility = 'Collapsed'
    foreach ($c in @($bar, $list, $hint)) { [void]$stack.Children.Add($c) }
    $card.Child = $stack
    $win.Content = $card
    $script:QuickSearchPopup = [pscustomobject]@{
        Window = $win; Box = $box; List = $list; Hint = $hint; Card = $card; Placeholder = $placeholder
        Results = @(); Index = 0; GetApps = $GetApps; OnOpen = $OnOpen
    }
    $box.Add_TextChanged({
            $script:QuickSearchPopup.Placeholder.Visibility = if ($script:QuickSearchPopup.Box.Text) { 'Collapsed' } else { 'Visible' }
            $script:QuickSearchPopup.Index = 0
            try { Update-QuickSearchPopup } catch { }
        })
    $win.Add_PreviewKeyDown({
            param($src, $e)
            switch ($e.Key) {
                'Down' { Move-QuickSearchSelection 1; $e.Handled = $true }
                'Up' { Move-QuickSearchSelection -1; $e.Handled = $true }
                'Return' { Invoke-QuickSearchSelected; $e.Handled = $true }
                'Escape' { Hide-QuickSearchPopup; $e.Handled = $true }
            }
        })
    $win.Add_Deactivated({ Hide-QuickSearchPopup })
    $script:QuickSearchPopup
}

# --- Starting and stopping the background process ---------------------------------
function Test-QuickSearchRunning {
    try {
        $m = [Threading.Mutex]::OpenExisting($script:QuickSearchMutexName)
        $m.Dispose()
        return $true
    }
    catch { return $false }
}
function Start-QuickSearchProcess {
    $launch = Get-GlowLaunch '-QuickSearch start'
    $start = @{ FilePath = $launch.File; WindowStyle = 'Hidden' }
    if ($launch.Arguments) { $start.ArgumentList = $launch.Arguments }
    Start-Process @start
}
function Stop-QuickSearchProcess {
    try {
        $quit = [Threading.EventWaitHandle]::OpenExisting($script:QuickSearchQuitName)
        [void]$quit.Set()
        $quit.Dispose()
    }
    catch { }
}
function Set-QuickSearchAtSignIn([bool]$On) {
    if ($On) {
        $launch = Get-GlowLaunch '-QuickSearch start'
        Set-RegValue $script:QuickSearchRunKey $script:QuickSearchRunName ("`"$($launch.File)`" $($launch.Arguments)") 'String'
    }
    else { Remove-RegValue $script:QuickSearchRunKey $script:QuickSearchRunName '' }
}

# Switches quick search on or off (and restarts it for a new key).
function Set-QuickSearch {
    param([bool]$On, [string]$KeyId = '')
    $state = Read-QuickSearchState
    if ($KeyId) { $state.Key = (ConvertTo-QuickSearchKey $KeyId).Id }
    $state.On = $On
    $state.Error = ''
    Save-QuickSearchState $state
    Set-QuickSearchAtSignIn $On
    Stop-QuickSearchProcess
    if ($On) {
        # Give a running copy a moment to let go of the key first.
        for ($i = 0; $i -lt 10 -and (Test-QuickSearchRunning); $i++) { Start-Sleep -Milliseconds 200 }
        Start-QuickSearchProcess
    }
}

function Format-QuickSearchStatus {
    $s = Read-QuickSearchState
    if (-not $s.On) { return 'Quick search is off.' }
    $key = ConvertTo-QuickSearchKey $s.Key
    $text = "Quick search is on ($($key.Name))"
    if (Test-QuickSearchRunning) { $text += ', running' } else { $text += ", but not running right now" }
    if ($s.Error) { $text += ". $($s.Error)" } else { $text += '.' }
    $text
}

# The hidden process: waits for the key and shows the search box.
function Start-QuickSearchService {
    $created = $false
    $mutex = [Threading.Mutex]::new($true, $script:QuickSearchMutexName, [ref]$created)
    if (-not $created) { Write-Host 'Quick search is already running.'; return 0 }
    try {
        Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
        $script:UiTheme = Get-GlowTheme
        $state = Read-QuickSearchState
        $quit = [Threading.EventWaitHandle]::new($false, [Threading.EventResetMode]::ManualReset, $script:QuickSearchQuitName)
        $popup = New-QuickSearchPopup
        $problem = Register-QuickSearchKey $popup.Window $state.Key { Show-QuickSearchPopup }
        $state = Read-QuickSearchState
        $state.Error = $problem
        Save-QuickSearchState $state
        if ($problem) { Write-Warning $problem; return 1 }
        # Warm the app list now so the first search is quick.
        [void](Get-QuickSearchApps)
        $timer = [Windows.Threading.DispatcherTimer]::new()
        $timer.Interval = [TimeSpan]::FromSeconds(1)
        $script:QuickSearchQuit = $quit
        $timer.Add_Tick({ if ($script:QuickSearchQuit.WaitOne(0)) { [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown() } })
        $timer.Start()
        [Windows.Threading.Dispatcher]::Run()
        $script:QuickSearchHotkey.Unregister()
        return 0
    }
    catch { Write-Warning $_.Exception.Message; return 1 }
    finally { $mutex.ReleaseMutex(); $mutex.Dispose() }
}

function Invoke-QuickSearchCommand {
    param([string]$Action)
    switch -Regex ($Action.Trim().ToLowerInvariant()) {
        '^status$' { Write-Host (Format-QuickSearchStatus); return 0 }
        '^on$' {
            try { Set-QuickSearch $true } catch { Write-Warning $_.Exception.Message; return 1 }
            Write-Host "Quick search is on ($((ConvertTo-QuickSearchKey (Read-QuickSearchState).Key).Name)). It starts when you sign in."
            return 0
        }
        '^off$' {
            try { Set-QuickSearch $false } catch { Write-Warning $_.Exception.Message; return 1 }
            Write-Host 'Quick search is off.'
            return 0
        }
        '^(ctrl|alt)$' {
            try { Set-QuickSearch $true $Action } catch { Write-Warning $_.Exception.Message; return 1 }
            Write-Host "Quick search is on ($((ConvertTo-QuickSearchKey (Read-QuickSearchState).Key).Name))."
            return 0
        }
        '^start$' {
            if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') { Write-Warning 'Quick search needs to run in an STA PowerShell (use -STA).'; return 1 }
            return (Start-QuickSearchService)
        }
        default { Write-Warning 'Use -QuickSearch on, off, status, ctrl or alt (the key: Ctrl+Alt+Space or Alt+Shift+Space).'; return 1 }
    }
}

# --- Home tile and card ------------------------------------------------------------
function Get-QuickSearchTileText {
    $s = Read-QuickSearchState
    if ($s.Error -and $s.On) { return @{ On = $false; Sub = 'Key is taken' } }
    if ($s.On) { return @{ On = $true; Sub = (ConvertTo-QuickSearchKey $s.Key).Name } }
    @{ On = $false; Sub = 'Off' }
}
function New-QuickSearchTile {
    $tile = New-Tile ([string][char]0xE721) 'Quick search' 'Off' {
        param($tile)
        $on = -not (Read-QuickSearchState).On
        Set-QuickSearch $on
        Update-QuickSearchTile
        Set-Status $(if ($on) { "Quick search is on. Press $((ConvertTo-QuickSearchKey (Read-QuickSearchState).Key).Name) anywhere." } else { 'Quick search is off.' })
    }
    $script:QuickSearchTile = $tile
    Update-QuickSearchTile
    $tile
}
function Update-QuickSearchTile {
    if (-not $script:QuickSearchTile) { return }
    $t = Get-QuickSearchTileText
    Set-TileOn $script:QuickSearchTile $t.On $t.Sub
}

function New-QuickSearchCards {
    $shell = New-CardShell 'Quick search' 'Press a key anywhere to search your apps and games. Glow keeps a small program running in the background for it.'
    $script:QuickSearchCardText = [Windows.Controls.TextBlock]::new()
    $script:QuickSearchCardText.Foreground = ConvertTo-Brush '#9A9AB0'
    $script:QuickSearchCardText.FontSize = 12
    $script:QuickSearchCardText.TextWrapping = 'Wrap'
    $script:QuickSearchCardText.Margin = '0,0,0,10'
    [void]$shell.Panel.Children.Add($script:QuickSearchCardText)
    $row = [Windows.Controls.WrapPanel]::new()
    $refresh = {
        $script:QuickSearchCardText.Text = Format-QuickSearchStatus
        Update-QuickSearchTile
    }
    $on = New-SmallButton $script:Window 'Turn on'
    $on.Add_Click({ try { Set-QuickSearch $true; Set-Status 'Quick search is on.' } catch { Set-Status "Couldn't turn on quick search: $($_.Exception.Message)" }; & $refresh }.GetNewClosure())
    $off = New-SmallButton $script:Window 'Turn off'
    $off.Add_Click({ try { Set-QuickSearch $false; Set-Status 'Quick search is off.' } catch { Set-Status "Couldn't turn off quick search: $($_.Exception.Message)" }; & $refresh }.GetNewClosure())
    [void]$row.Children.Add($on)
    [void]$row.Children.Add($off)
    foreach ($k in $script:QuickSearchKeys) {
        $b = New-SmallButton $script:Window "Use $($k.Name)"
        $b.Tag = $k.Id
        $b.Add_Click({
                param($src, $e)
                try { Set-QuickSearch $true ([string]$src.Tag); Set-Status "Quick search is on. Press $((ConvertTo-QuickSearchKey ([string]$src.Tag)).Name) anywhere." }
                catch { Set-Status "Couldn't change the key: $($_.Exception.Message)" }
                & $refresh
            }.GetNewClosure())
        [void]$row.Children.Add($b)
    }
    [void]$shell.Panel.Children.Add($row)
    & $refresh
    $script:QuickSearchCard = $shell.Card
    @{ Card = $shell.Card; Group = 'Handy'; Keywords = 'quick search find open apps games launcher hotkey shortcut ctrl alt space spotlight' }
}

# === End widget: quick search =============================================
#
#
#
# === Widget: home layout ==========================================
# Code for this widget goes between this line and its End line.
# (Keep these marker lines: they let widgets be built side by side.)
# Lets people arrange Home: move tiles left/right/to the start, hide them, put it all back.
# The saved layout is a small file, home.json: {"hidden":["Dark mode"],"order":["Clock","Memory"]}.
# Tiles are told apart by their title text, so the file survives new tiles appearing.
$script:HomeLayoutPanel = $null
$script:HomeLayoutDefault = @()
$script:HomeLayoutOrder = @()
$script:HomeLayoutHidden = @()
$script:HomeLayoutTiles = @{}
$script:HomeLayoutHid = @{}
$script:HomeLayoutShowButton = $null

function Get-HomeLayoutPath { Join-Path $script:DataDir 'home.json' }

# Saved order first, then tiles it doesn't know (new ones) go right after the tile
# that came before them by default, or at the start when nothing came before.
function Get-HomeLayoutOrder {
    param([string[]]$Default = @(), [string[]]$Saved = @())
    $out = [System.Collections.Generic.List[string]]::new()
    foreach ($k in @($Saved)) { if ($k -and (@($Default) -contains $k) -and -not $out.Contains($k)) { $out.Add($k) } }
    for ($i = 0; $i -lt @($Default).Count; $i++) {
        $k = @($Default)[$i]
        if ($out.Contains($k)) { continue }
        $at = 0
        for ($j = $i - 1; $j -ge 0; $j--) {
            $p = $out.IndexOf(@($Default)[$j])
            if ($p -ge 0) { $at = $p + 1; break }
        }
        $out.Insert($at, $k)
    }
    , @($out.ToArray())
}

# Moves one key: 'Left' / 'Right' step over the next tile that is showing, 'Start' goes first.
function Move-HomeLayoutKey {
    param([string[]]$Order, [string]$Key, [string]$How, [string[]]$Hidden = @())
    $list = [System.Collections.Generic.List[string]]::new()
    foreach ($k in @($Order)) { $list.Add($k) }
    $i = $list.IndexOf($Key)
    if ($i -lt 0) { return , @($list.ToArray()) }
    switch ($How) {
        'Start' { $list.RemoveAt($i); $list.Insert(0, $Key) }
        'Left' {
            $j = $i - 1
            while ($j -ge 0 -and (@($Hidden) -contains $list[$j])) { $j-- }
            if ($j -ge 0) { $list.RemoveAt($i); $list.Insert($j, $Key) }
        }
        'Right' {
            $j = $i + 1
            while ($j -lt $list.Count -and (@($Hidden) -contains $list[$j])) { $j++ }
            if ($j -lt $list.Count) { $list.RemoveAt($i); $list.Insert($j, $Key) }
        }
    }
    , @($list.ToArray())
}

function Set-HomeLayoutHidden {
    param([string[]]$Hidden = @(), [string]$Key, [bool]$Hide)
    $out = @(@($Hidden) | Where-Object { $_ -and $_ -ne $Key })
    if ($Hide) { $out += $Key }
    , @($out)
}

# A missing or broken file means the default layout.
function Read-HomeLayout {
    param([string]$Path = (Get-HomeLayoutPath))
    $r = @{ Hidden = @(); Order = @() }
    try {
        if (-not (Test-Path -LiteralPath $Path)) { return $r }
        $j = Get-Content -LiteralPath $Path -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        foreach ($name in 'hidden', 'order') {
            $p = $j.PSObject.Properties[$name]
            $v = if ($p) { @($p.Value | Where-Object { $_ -is [string] -and $_ }) } else { @() }
            if ($name -eq 'hidden') { $r.Hidden = $v } else { $r.Order = $v }
        }
    }
    catch { $r = @{ Hidden = @(); Order = @() } }
    $r
}
function Save-HomeLayout {
    param([string[]]$Hidden = @(), [string[]]$Order = @(), [string]$Path = (Get-HomeLayoutPath))
    try {
        $dir = Split-Path -Parent $Path
        if ($dir -and -not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
        $json = [pscustomobject]@{ hidden = @($Hidden); order = @($Order) } | ConvertTo-Json -Compress
        [IO.File]::WriteAllText($Path, $json, [Text.UTF8Encoding]::new($false))
        $true
    }
    catch { $false }
}

# The name a tile goes by: its title text. The clock's title is the time, so it is 'Clock'.
function Get-HomeLayoutKey($Tile) {
    try {
        if (-not $Tile -or -not $Tile.Tag) { return $null }
        $p = $Tile.Tag.PSObject.Properties['Title']
        if (-not $p -or -not $p.Value) { return $null }
        if ($script:ClockTime -and [object]::ReferenceEquals($p.Value, $script:ClockTime)) { return 'Clock' }
        if ($p.Value -is [Windows.Controls.TextBlock] -and $p.Value.Text) { return [string]$p.Value.Text }
    }
    catch { }
    $null
}
# Fallback for tiles without a Tag.Title: the first real text inside (not an icon glyph).
function Get-HomeLayoutFirstText($Tile) {
    try {
        $q = [System.Collections.Generic.Queue[object]]::new()
        if ($Tile.Child) { $q.Enqueue($Tile.Child) }
        while ($q.Count -gt 0) {
            $o = $q.Dequeue()
            if ($o -is [Windows.Controls.TextBlock]) {
                if ($o.Text -and $o.FontFamily.Source -notmatch 'Icons|MDL2') { return [string]$o.Text }
            }
            elseif ($o -is [Windows.Controls.Border]) { if ($o.Child) { $q.Enqueue($o.Child) } }
            elseif ($o -is [Windows.Controls.Panel]) { foreach ($c in $o.Children) { $q.Enqueue($c) } }
        }
    }
    catch { }
    $null
}

# Puts the tiles in the saved order and collapses the hidden ones. Tiles with no
# key stay where they are; keyed tiles share the places keyed tiles had.
function Update-HomeLayout {
    $panel = $script:HomeLayoutPanel
    if (-not $panel) { return }
    $all = @($panel.Children | ForEach-Object { $_ })
    $ordered = @($script:HomeLayoutOrder | ForEach-Object { $script:HomeLayoutTiles[$_] } | Where-Object { $_ })
    $n = 0
    $new = @()
    foreach ($c in $all) {
        if ($c.Uid -and $script:HomeLayoutTiles.ContainsKey($c.Uid) -and $n -lt $ordered.Count) { $new += $ordered[$n]; $n++ } else { $new += $c }
    }
    $panel.Children.Clear()
    foreach ($t in $new) { [void]$panel.Children.Add($t) }
    foreach ($k in @($script:HomeLayoutTiles.Keys)) {
        $t = $script:HomeLayoutTiles[$k]
        if (@($script:HomeLayoutHidden) -contains $k) { $t.Visibility = 'Collapsed'; $script:HomeLayoutHid[$k] = $true }
        elseif ($script:HomeLayoutHid.ContainsKey($k)) { $t.Visibility = 'Visible'; $script:HomeLayoutHid.Remove($k) }
    }
    if ($script:HomeLayoutShowButton) {
        $count = @($script:HomeLayoutHidden).Count
        $script:HomeLayoutShowButton.Content = "Show hidden tiles ($count)"
        $script:HomeLayoutShowButton.IsEnabled = $count -gt 0
    }
}

function Invoke-HomeLayoutAction {
    param([string]$Key, [string]$How)
    try {
        switch ($How) {
            'Hide' { $script:HomeLayoutHidden = Set-HomeLayoutHidden $script:HomeLayoutHidden $Key $true }
            'ShowAll' { $script:HomeLayoutHidden = @() }
            'Reset' {
                $script:HomeLayoutHidden = @()
                $script:HomeLayoutOrder = @($script:HomeLayoutDefault)
                $p = Get-HomeLayoutPath
                if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
            }
            default { $script:HomeLayoutOrder = Move-HomeLayoutKey $script:HomeLayoutOrder $Key $How $script:HomeLayoutHidden }
        }
        Update-HomeLayout
        if ($How -ne 'Reset') { [void](Save-HomeLayout $script:HomeLayoutHidden $script:HomeLayoutOrder) }
        Set-Status $(switch ($How) { 'Hide' { "Hid '$Key'. Bring it back under Make Home yours." } 'Reset' { 'Home is back as it was.' } 'ShowAll' { 'All tiles are showing.' } default { 'Moved.' } })
    }
    catch { Set-Status "Couldn't change Home: $($_.Exception.Message)" }
}

function New-HomeLayoutMenu([string]$Key) {
    $menu = [Windows.Controls.ContextMenu]::new()
    foreach ($item in @(@('Move left', 'Left'), @('Move right', 'Right'), @('Move to the start', 'Start'), @('Hide this tile', 'Hide'))) {
        $mi = [Windows.Controls.MenuItem]::new()
        $mi.Header = $item[0]
        $mi.Tag = "$($item[1])|$Key"
        $mi.Add_Click({ param($src, $e) $parts = ([string]$src.Tag).Split('|', 2); Invoke-HomeLayoutAction $parts[1] $parts[0] })
        [void]$menu.Items.Add($mi)
    }
    $menu
}

function Register-HomeLayoutWindow($Window) {
    if (-not $script:HomeCard) { return }
    $script:HomeLayoutPanel = $script:HomeCard
    $script:HomeLayoutTiles = @{}
    $default = @()
    foreach ($child in @($script:HomeCard.Children)) {
        $key = Get-HomeLayoutKey $child
        if (-not $key) { $key = Get-HomeLayoutFirstText $child }
        if (-not $key -or $script:HomeLayoutTiles.ContainsKey($key)) { continue }
        $child.Uid = $key
        $script:HomeLayoutTiles[$key] = $child
        $default += $key
        if (-not $child.ContextMenu) { $child.ContextMenu = New-HomeLayoutMenu $key }
    }
    $script:HomeLayoutDefault = $default
    $saved = Read-HomeLayout
    $script:HomeLayoutOrder = Get-HomeLayoutOrder $default $saved.Order
    $script:HomeLayoutHidden = @($saved.Hidden | Where-Object { $default -contains $_ })
    Update-HomeLayout
}

function New-HomeLayoutCards {
    $shell = New-CardShell 'Make Home yours' 'Right-click any tile to move or hide it.'
    $script:HomeLayoutShowButton = New-SmallButton $script:Window 'Show hidden tiles (0)'
    $script:HomeLayoutShowButton.IsEnabled = $false
    $script:HomeLayoutShowButton.Add_Click({ Invoke-HomeLayoutAction '' 'ShowAll' })
    $reset = New-SmallButton $script:Window 'Put Home back as it was'
    $reset.Add_Click({ Invoke-HomeLayoutAction '' 'Reset' })
    [void]$shell.Panel.Children.Add((New-CardRow @($script:HomeLayoutShowButton, $reset)))
    @{ Card = $shell.Card; Group = 'Home'; Keywords = 'home layout move hide tiles reorder arrange show hidden reset' }
}

# === End widget: home layout =============================================
#
#
#
# --- Small helpers for list cards ------------------------------------------------------
function New-ListLine([string]$Text, [string]$ButtonText, $Tag, [scriptblock]$OnClick) {
    $line = [Windows.Controls.DockPanel]::new()
    $line.Margin = '0,0,0,6'
    if ($ButtonText) {
        $b = New-SmallButton $script:Window $ButtonText
        $b.Tag = $Tag
        $b.Margin = '8,0,0,0'
        $b.Add_Click($OnClick)
        [Windows.Controls.DockPanel]::SetDock($b, 'Right')
        [void]$line.Children.Add($b)
    }
    $label = [Windows.Controls.TextBlock]::new()
    $label.Text = $Text
    $label.Foreground = ConvertTo-Brush '#E6E6F0'
    $label.VerticalAlignment = 'Center'
    $label.TextTrimming = 'CharacterEllipsis'
    [void]$line.Children.Add($label)
    $line
}
function New-CardRow([object[]]$Buttons) {
    $row = [Windows.Controls.WrapPanel]::new()
    foreach ($b in $Buttons) { $b.Margin = '0,0,8,6'; [void]$row.Children.Add($b) }
    $row
}
function New-ListPanel {
    $panel = [Windows.Controls.StackPanel]::new()
    $panel.Margin = '0,8,0,0'
    $panel
}

# --- What's slowing me down ---------------------------------------------------------------
function New-HogsCard {
    param($Window)
    $shell = New-CardShell "What's slowing me down" 'The apps using the most memory and CPU right now, all of an app''s windows and helpers together. Close closes the app the normal way first, so it can save. Parts of Windows that must keep running are never listed.'
    $find = New-SmallButton $Window 'Show what is busy'
    $find.Add_Click({ Invoke-ShowHogs })
    [void]$shell.Panel.Children.Add((New-CardRow @($find)))
    $script:HogsPanel = New-ListPanel
    [void]$shell.Panel.Children.Add($script:HogsPanel)
    $shell.Card
}
function Invoke-ShowHogs {
    try {
        $before = Get-ProcessSample
        $clock = [Diagnostics.Stopwatch]::StartNew()
        Start-Sleep -Milliseconds 700
        $after = Get-ProcessSample
        $hogs = @(Get-ResourceHogs -Before $before -After $after -Seconds $clock.Elapsed.TotalSeconds)
        $script:HogsPanel.Children.Clear()
        foreach ($h in $hogs) {
            $count = if ($h.Count -gt 1) { " ($($h.Count) parts)" } else { '' }
            $text = "{0}{1}:  {2} memory, {3}% CPU" -f $h.Name, $count, (Format-Size $h.Memory), $h.CpuPercent
            [void]$script:HogsPanel.Children.Add((New-ListLine $text 'Close' $h.Name {
                        param($src, $e)
                        try {
                            [void](Stop-App ([string]$src.Tag))
                            $src.Content = 'Closed'
                            $src.IsEnabled = $false
                            Set-Status "Closed $($src.Tag)."
                        }
                        catch { Set-Status "Couldn't close $($src.Tag): $($_.Exception.Message)" }
                    }))
        }
        Set-Status "The $($hogs.Count) busiest apps right now. Close any you aren't using."
    }
    catch { Set-Status "Couldn't look: $($_.Exception.Message)" }
}

# --- Overlays ---------------------------------------------------------------------------------
function New-OverlaysCard {
    param($Window)
    $shell = New-CardShell 'In-game overlays' "Overlays draw on top of your game and can cost FPS or cause stutter. Switch off the ones you don't use. Discord's overlay can only be switched off inside Discord: User Settings > Game Overlay > Enable in-game overlay."
    $script:OverlaysPanel = New-ListPanel
    $script:OverlaysPanel.Margin = '0,0,0,0'
    [void]$shell.Panel.Children.Add($script:OverlaysPanel)
    Update-OverlaysCard
    $shell.Card
}
function Update-OverlaysCard {
    $script:OverlaysPanel.Children.Clear()
    $steam = $null
    try { $steam = Get-SteamOverlay } catch { }
    if ($null -ne $steam) {
        $text = "Steam overlay: $(if ($steam) { 'on' } else { 'off' })"
        [void]$script:OverlaysPanel.Children.Add((New-ListLine $text $(if ($steam) { 'Switch off' } else { 'Switch on' }) (-not $steam) {
                    param($src, $e)
                    try {
                        Set-Status 'Changing the Steam overlay (Steam closes and opens again)...'
                        Set-SteamOverlay -On ([bool]$src.Tag)
                        Update-OverlaysCard
                        Set-Status "Steam overlay $(if ($src.Tag) { 'on' } else { 'off' })."
                    }
                    catch { Set-Status $_.Exception.Message }
                }))
    }
    $bar = Get-TweakState (Get-Tweak 'no-xbox-button')
    $text = "Xbox Game Bar (Windows key + G): $(if ($bar) { 'off' } else { 'on' })"
    [void]$script:OverlaysPanel.Children.Add((New-ListLine $text $(if ($bar) { 'Switch on' } else { 'Switch off' }) (-not $bar) {
                param($src, $e)
                try {
                    [void](Invoke-Changes -Desired @{ 'no-xbox-button' = [bool]$src.Tag; 'no-game-recording' = [bool]$src.Tag } -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin -Source 'Overlays')
                    foreach ($row in $script:Rows) { $row.Tweak = Get-Tweak $row.Tweak.Id }
                    Update-RowsKeepingChoices
                    Update-OverlaysCard
                    Set-Status "Xbox Game Bar $(if ($src.Tag) { 'off' } else { 'on' })."
                }
                catch { Set-Status $_.Exception.Message }
            }))
    foreach ($o in @(Get-OverlayProcesses)) {
        [void]$script:OverlaysPanel.Children.Add((New-ListLine "$($o.Name): running" 'Close' $o.Process {
                    param($src, $e)
                    try { [void](Stop-App ([string]$src.Tag)); Update-OverlaysCard; Set-Status "Closed $($src.Tag) until it next starts." }
                    catch { Set-Status $_.Exception.Message }
                }))
    }
    if ([bool](Get-Process -Name 'Discord' -ErrorAction SilentlyContinue)) {
        [void]$script:OverlaysPanel.Children.Add((New-ListLine "Discord: running (switch its overlay off in Discord's User Settings > Game Overlay)" '' $null {}))
    }
}

# --- Update all my apps ---------------------------------------------------------------------
function New-AppUpdatesCard {
    param($Window)
    $shell = New-CardShell 'Update all my apps' "Finds newer versions of the apps on your PC (Discord, Chrome, Steam, 7-Zip and many more, through Windows' own winget) and updates the ones you tick. Some apps ask for permission while they update. Close an app before updating it."
    $find = New-SmallButton $Window 'Find updates'
    $find.Add_Click({ Invoke-FindAppUpdates })
    $script:AppUpdateButton = New-SmallButton $Window 'Update the ticked apps'
    $script:AppUpdateButton.IsEnabled = $false
    $script:AppUpdateButton.Add_Click({ Invoke-UpdateTickedApps })
    [void]$shell.Panel.Children.Add((New-CardRow @($find, $script:AppUpdateButton)))
    $script:AppUpdatesPanel = New-ListPanel
    [void]$shell.Panel.Children.Add($script:AppUpdatesPanel)
    $shell.Card
}
# winget can take a while, so it runs as a hidden Glow in the background and
# a timer picks up the result.
function Start-GlowJob([string]$Arguments, [string]$OutFile, [scriptblock]$OnDone) {
    Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue
    $launch = Get-GlowLaunch "$Arguments -OutFile `"$OutFile`""
    $proc = Start-Process -FilePath $launch.File -ArgumentList $launch.Arguments -WindowStyle Hidden -PassThru
    $timer = [Windows.Threading.DispatcherTimer]::new()
    $timer.Interval = [TimeSpan]::FromSeconds(1)
    $timer.Tag = @{ Process = $proc; OutFile = $OutFile; OnDone = $OnDone }
    $timer.Add_Tick({
            param($src, $e)
            $job = $src.Tag
            if (-not $job.Process.HasExited) { return }
            $src.Stop()
            $data = $null
            try { if (Test-Path -LiteralPath $job.OutFile) { $data = Get-Content -LiteralPath $job.OutFile -Raw | ConvertFrom-Json } } catch { }
            & $job.OnDone $data $job.Process.ExitCode
        })
    $timer.Start()
}
function Get-JobFile([string]$Name) {
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    Join-Path $script:DataDir "$Name.json"
}
function Invoke-FindAppUpdates {
    $script:AppUpdatesPanel.Children.Clear()
    $script:AppUpdateButton.IsEnabled = $false
    Set-Status 'Looking for app updates. This takes up to a minute.'
    try {
        Start-GlowJob '-UpdateApps list' (Get-JobFile 'app-updates') {
            param($data, $code)
            Show-AppUpdates $data $code
        }
    }
    catch { Set-Status "Couldn't look for updates: $($_.Exception.Message)" }
}
function Show-AppUpdates($Data, [int]$Code) {
    $script:AppUpdatesPanel.Children.Clear()
    if ($Code -ne 0 -or -not $Data) { Set-Status $(if ($Data -and $Data.Error) { $Data.Error } else { "Couldn't look for updates (winget code $Code)." }); return }
    $apps = @($Data.Apps)
    foreach ($a in $apps) {
        $c = [Windows.Controls.CheckBox]::new()
        $c.Content = "$($a.Name)   $($a.Version) > $($a.Available)"
        $c.Tag = $a.Id
        $c.IsChecked = $true
        $c.Foreground = ConvertTo-Brush '#E6E6F0'
        $c.Margin = '0,0,0,6'
        [void]$script:AppUpdatesPanel.Children.Add($c)
    }
    $script:AppUpdateButton.IsEnabled = [bool]$apps
    Set-Status $(if ($apps) { "$($apps.Count) apps have a newer version. Untick any to leave as they are." } else { 'All your apps are up to date.' })
}
function Invoke-UpdateTickedApps {
    $ids = @($script:AppUpdatesPanel.Children | Where-Object { $_ -is [Windows.Controls.CheckBox] -and $_.IsChecked } | ForEach-Object { [string]$_.Tag })
    if (-not $ids) { Set-Status 'Tick the apps to update first.'; return }
    $script:AppUpdateButton.IsEnabled = $false
    $script:AppUpdateButton.Content = 'Updating...'
    Set-Status "Updating $($ids.Count) apps in the background. Glow keeps working meanwhile."
    try {
        Start-GlowJob "-UpdateApps $($ids -join ',')" (Get-JobFile 'app-updates-done') {
            param($data, $code)
            $script:AppUpdateButton.Content = 'Update the ticked apps'
            $msg = if ($data -and @($data.Updated)) { "Updated $(@($data.Updated).Count) apps." } else { 'No apps were updated.' }
            if ($data -and @($data.Failed)) { $msg += " Couldn't update: $(@($data.Failed) -join ', ')." }
            Invoke-FindAppUpdates
            Set-Status $msg
        }
    }
    catch { $script:AppUpdateButton.Content = 'Update the ticked apps'; Set-Status "Couldn't start: $($_.Exception.Message)" }
}

# --- What's using my disk ---------------------------------------------------------------------
function New-DiskCard {
    param($Window)
    $shell = New-CardShell "What's using my disk" 'The biggest folders: your own folders, app data, programs and Steam games. Open shows the folder; delete things there yourself if you no longer need them. Looking can take a few minutes on a full disk; Glow keeps working meanwhile.'
    $find = New-SmallButton $Window 'Look'
    $find.Add_Click({ Invoke-DiskUsage })
    [void]$shell.Panel.Children.Add((New-CardRow @($find)))
    $script:DiskPanel = New-ListPanel
    [void]$shell.Panel.Children.Add($script:DiskPanel)
    $shell.Card
}
function Invoke-DiskUsage {
    $script:DiskPanel.Children.Clear()
    Set-Status 'Adding up folder sizes in the background. This can take a few minutes on a full disk.'
    try {
        Start-GlowJob '-DiskUsage' (Get-JobFile 'disk-usage') {
            param($data, $code)
            $script:DiskPanel.Children.Clear()
            if (-not $data) { Set-Status "Couldn't add up the folders."; return }
            foreach ($f in @($data.Folders)) {
                [void]$script:DiskPanel.Children.Add((New-ListLine "$(Format-Size $f.Bytes)   $($f.Path)" 'Open' $f.Path {
                            param($src, $e)
                            try { Start-Process explorer.exe -ArgumentList "`"$($src.Tag)`"" } catch { Set-Status $_.Exception.Message }
                        }))
            }
            Set-Status "The $(@($data.Folders).Count) biggest folders. $($data.Free)"
        }
    }
    catch { Set-Status "Couldn't look: $($_.Exception.Message)" }
}

# --- Startup speed report -------------------------------------------------------------------
function New-StartupReportCard {
    param($Window)
    $shell = New-CardShell 'How fast Windows starts' "How long Windows took to start, the average of the last few starts, and which apps or drivers slowed it down most, from Windows' own records. Needs Run as admin."
    $script:StartupReportText = [Windows.Controls.TextBlock]::new()
    $script:StartupReportText.Foreground = ConvertTo-Brush '#C8C8DA'
    $script:StartupReportText.TextWrapping = 'Wrap'
    $script:StartupReportText.Margin = '0,0,0,8'
    $script:StartupReportText.Visibility = 'Collapsed'
    [void]$shell.Panel.Children.Add($script:StartupReportText)
    $show = New-SmallButton $Window 'Show'
    $show.Add_Click({ Invoke-StartupReport })
    [void]$shell.Panel.Children.Add((New-CardRow @($show)))
    $shell.Card
}
function Invoke-StartupReport {
    try {
        $apps = @($script:Rows | Where-Object { $_.Tweak.Group -eq 'Startup' -and (Get-TweakState $_.Tweak) }).Count
        $script:StartupReportText.Text = Format-StartupReport (Get-StartupReport -IsAdmin $script:IsAdmin) $apps
        $script:StartupReportText.Visibility = 'Visible'
        Set-Status 'Startup speed shown.'
    }
    catch { Set-Status "Couldn't read the startup times: $($_.Exception.Message)" }
}

function New-CleanCard {
    param($Window)
    $shell = New-CardShell 'Clean up junk files' 'Temporary files, old Windows Update downloads, crash dumps and the Recycle Bin. Only files older than a day go, and files in use stay. Your documents, downloads and games are never touched.'
    $script:CleanList = [Windows.Controls.TextBlock]::new()
    $script:CleanList.Foreground = ConvertTo-Brush '#C8C8DA'
    $script:CleanList.Margin = '0,0,0,8'
    $script:CleanList.Visibility = 'Collapsed'
    [void]$shell.Panel.Children.Add($script:CleanList)
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $find = New-SmallButton $Window 'Find junk'
    $find.Add_Click({ Invoke-FindJunk })
    $script:CleanButton = New-SmallButton $Window 'Clean up'
    $script:CleanButton.IsEnabled = $false
    $script:CleanButton.Add_Click({ Invoke-CleanJunk })
    [void]$row.Children.Add($find)
    [void]$row.Children.Add($script:CleanButton)
    [void]$shell.Panel.Children.Add($row)
    $script:WeeklyCleanBox = [Windows.Controls.CheckBox]::new()
    $script:WeeklyCleanBox.Content = 'Clean up by itself every Sunday (temporary files and crash dumps, never the Recycle Bin)'
    $script:WeeklyCleanBox.Foreground = ConvertTo-Brush '#C8C8DA'
    $script:WeeklyCleanBox.Margin = '0,10,0,0'
    $script:WeeklyCleanBox.IsChecked = Test-WeeklyClean
    $script:WeeklyCleanBox.Add_Click({
            param($src, $e)
            try {
                Set-WeeklyClean ([bool]$src.IsChecked)
                Set-Status $(if ($src.IsChecked) { 'Glow cleans up junk files every Sunday.' } else { 'The weekly clean-up is off.' })
            }
            catch { $src.IsChecked = Test-WeeklyClean; Set-Status "Couldn't change the weekly clean-up: $($_.Exception.Message)" }
        })
    [void]$shell.Panel.Children.Add($script:WeeklyCleanBox)
    $shell.Card
}
function Invoke-FindJunk {
    try {
        $report = @(Get-JunkReport -IsAdmin $script:IsAdmin)
        $total = 0.0
        $lines = foreach ($r in $report) {
            $total += $r.Bytes
            if ($r.Note) { "$($r.Name): $($r.Note)" } else { "$($r.Name): $(Format-Size $r.Bytes)" }
        }
        $script:CleanList.Text = ($lines -join "`n")
        $script:CleanList.Visibility = 'Visible'
        $script:CleanButton.IsEnabled = $total -gt 0
        $script:CleanButton.Content = "Clean up $(Format-Size $total)"
        Set-Status "Found $(Format-Size $total) of junk."
    }
    catch { Set-Status "Couldn't look for junk: $($_.Exception.Message)" }
}
function Invoke-CleanJunk {
    try {
        $r = Clear-Junk -IsAdmin $script:IsAdmin
        $msg = "Freed $(Format-Size $r.Freed)."
        if ($r.Left) { $msg += " $($r.Left) files are in use and stayed." }
        Invoke-FindJunk
        Set-Status $msg
    }
    catch { Set-Status "Couldn't clean up: $($_.Exception.Message)" }
}

function New-AppsCard {
    param($Window)
    $shell = New-CardShell 'Remove preinstalled apps' "Apps that come with Windows that most people never use, like Candy Crush, Clipchamp, News and Solitaire. Pick the ones to remove; any of them can be installed again from the Microsoft Store. The Store, Xbox apps, Photos and Calculator are never on the list."
    $script:AppsPanel = [Windows.Controls.WrapPanel]::new()
    $script:AppsPanel.Margin = '0,0,0,8'
    [void]$shell.Panel.Children.Add($script:AppsPanel)
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $find = New-SmallButton $Window 'Find preinstalled apps'
    $find.Add_Click({ Invoke-FindApps })
    $script:RemoveAppsButton = New-SmallButton $Window 'Remove the ticked apps'
    $script:RemoveAppsButton.IsEnabled = $false
    $script:RemoveAppsButton.Add_Click({ Invoke-RemoveApps })
    [void]$row.Children.Add($find)
    [void]$row.Children.Add($script:RemoveAppsButton)
    [void]$shell.Panel.Children.Add($row)
    $shell.Card
}
function Invoke-FindApps {
    try {
        $script:AppsPanel.Children.Clear()
        $found = @(Get-InstalledRemovableApps)
        foreach ($a in $found) {
            $c = [Windows.Controls.CheckBox]::new()
            $c.Content = $a.Title
            $c.Tag = $a.Name
            $c.IsChecked = $true
            $c.Foreground = ConvertTo-Brush '#E6E6F0'
            $c.Margin = '0,0,16,6'
            [void]$script:AppsPanel.Children.Add($c)
        }
        $script:RemoveAppsButton.IsEnabled = [bool]$found
        Set-Status $(if ($found) { "Found $($found.Count) preinstalled apps. Untick any you want to keep." } else { 'None of those apps are on this PC. Nice and clean.' })
    }
    catch { Set-Status "Couldn't list apps: $($_.Exception.Message)" }
}
function Invoke-RemoveApps {
    $names = @($script:AppsPanel.Children | Where-Object { $_.IsChecked } | ForEach-Object { [string]$_.Tag })
    if (-not $names) { Set-Status 'Tick the apps to remove first.'; return }
    try {
        $r = Remove-PreinstalledApps -Names $names
        $msg = if ($r.Removed) { "Removed $($r.Removed -join ', ')." } else { 'Nothing was removed.' }
        if ($r.Failed) { $msg += " Couldn't remove: $($r.Failed -join '; ')" }
        Invoke-FindApps
        Set-Status $msg
    }
    catch { Set-Status "Couldn't remove apps: $($_.Exception.Message)" }
}

function New-RestorePointCard {
    param($Window)
    $shell = New-CardShell 'Make a restore point' "A safety net for the whole PC: if anything ever goes wrong, Windows can go back to how it is now (search 'Create a restore point' in Start). Takes up to a minute. Needs Run as admin; turns on System Protection for $env:SystemDrive if it's off."
    $script:RestorePointButton = New-SmallButton $Window 'Make a restore point'
    $script:RestorePointButton.HorizontalAlignment = 'Left'
    $script:RestorePointButton.Add_Click({ Invoke-MakeRestorePoint })
    [void]$shell.Panel.Children.Add($script:RestorePointButton)
    $shell.Card
}
function Invoke-MakeRestorePoint {
    if (-not $script:IsAdmin) { Set-Status 'Making a restore point needs administrator. Click Run as admin first.'; return }
    # In the background, so Glow keeps responding while Windows works.
    $launch = Get-GlowLaunch '-RestorePoint'
    try { $script:RestoreProcess = Start-Process -FilePath $launch.File -ArgumentList $launch.Arguments -WindowStyle Hidden -PassThru }
    catch { Set-Status "Couldn't start: $($_.Exception.Message)"; return }
    $script:RestorePointButton.IsEnabled = $false
    $script:RestorePointButton.Content = 'Making a restore point...'
    Set-Status 'Making a restore point. This takes up to a minute.'
    $script:RestoreTimer = [Windows.Threading.DispatcherTimer]::new()
    $script:RestoreTimer.Interval = [TimeSpan]::FromSeconds(1)
    $script:RestoreTimer.Add_Tick({ Complete-RestorePoint })
    $script:RestoreTimer.Start()
}
function Complete-RestorePoint {
    if (-not $script:RestoreProcess.HasExited) { return }
    $script:RestoreTimer.Stop()
    $script:RestorePointButton.IsEnabled = $true
    $script:RestorePointButton.Content = 'Make a restore point'
    if ($script:RestoreProcess.ExitCode -eq 0) { Set-Status 'Made a restore point. Windows can go back to how your PC is now.' }
    else { Set-Status "Windows couldn't make a restore point. Search 'Create a restore point' in Start to check System Protection is on." }
}

function New-SettingsLinksCard {
    param($Window)
    $shell = New-CardShell 'Windows settings' 'Jump straight to the Settings page you need.'
    $wrap = [Windows.Controls.WrapPanel]::new()
    foreach ($l in $script:SettingsLinks) {
        $b = New-SmallButton $Window $l[0]
        $b.Margin = '0,0,8,8'
        $b.Tag = $l[1]
        $b.Add_Click({ param($src, $e) try { Start-Process $src.Tag } catch { Set-Status "Couldn't open Settings: $($_.Exception.Message)" } })
        [void]$wrap.Children.Add($b)
    }
    [void]$shell.Panel.Children.Add($wrap)
    $shell.Card
}

function New-ShareCard {
    param($Window)
    $shell = New-CardShell 'Share your setup' "Copy a code of your Glow setup and paste it to a friend in a chat. They click Paste a setup code, check the switches and click Apply."
    $row = [Windows.Controls.StackPanel]::new()
    $row.Orientation = 'Horizontal'
    $copy = New-SmallButton $Window 'Copy my setup code'
    $copy.Add_Click({ Invoke-CopySetupCode })
    $paste = New-SmallButton $Window 'Paste a setup code'
    $paste.Add_Click({ Invoke-PasteSetupCode })
    [void]$row.Children.Add($copy)
    [void]$row.Children.Add($paste)
    [void]$shell.Panel.Children.Add($row)
    $shell.Card
}
function Invoke-CopySetupCode {
    try {
        $switches = Get-CurrentSwitches
        foreach ($r in @(Get-PendingRows)) { if ($switches.Contains($r.Tweak.Id)) { $switches[$r.Tweak.Id] = [bool]$r.Switch.IsChecked } }
        $accent = if ($script:AccentPending) { $script:AccentPending } else { Get-CurrentAccent }
        $code = ConvertTo-SetupCode -Switches $switches -Accent $accent
        [Windows.Clipboard]::SetText($code)
        Set-Status 'Copied your setup code. Paste it to a friend; they click Paste a setup code in Glow.'
    }
    catch { Set-Status "Couldn't copy the code: $($_.Exception.Message)" }
}
function Invoke-PasteSetupCode {
    try {
        $text = [Windows.Clipboard]::GetText()
        if (-not $text) { Set-Status 'Copy a Glow setup code first (it starts with GLOW1-), then click Paste a setup code.'; return }
        $file = ConvertFrom-SetupCode $text
    }
    catch { Set-Status $_.Exception.Message; return }
    $skipped = @(Set-Choices -Switches $file.Switches -Accent $file.Accent)
    $msg = 'Loaded the setup code. Check the switches, then click Apply to use it.'
    if ($skipped) { $msg += "`nNot available on this PC: " + ($skipped -join ', ') }
    if ($file.Unknown) { $msg += "`nIgnored options this version of Glow doesn't know: " + ($file.Unknown -join ', ') }
    Set-Status $msg
}

function Show-KeysCard {
    $script:SearchBox.Text = ''
    $script:NavButtons['Handy'].IsChecked = $true
    $script:KeysCard.BringIntoView()
}

function New-AddStartupCard {
    param($Window)
    $shell = New-CardShell 'Add an app to startup' 'Pick an app to start each time you sign in, like Discord or a game launcher. It shows up in this list, where you can switch it off again.'
    $pick = New-SmallButton $Window 'Pick an app...'
    $pick.HorizontalAlignment = 'Left'
    $pick.Add_Click({ Invoke-AddStartupApp })
    [void]$shell.Panel.Children.Add($pick)
    $shell.Card
}
function Invoke-AddStartupApp {
    $dlg = [Microsoft.Win32.OpenFileDialog]::new()
    $dlg.Filter = 'Apps (*.exe)|*.exe'
    $dlg.Title = 'Pick an app to start when you sign in'
    if (-not $dlg.ShowDialog($script:Window)) { return }
    Add-StartupRow $dlg.FileName
}
function Add-StartupRow([string]$Path) {
    try { $id = Add-StartupFolderApp $Path }
    catch { Set-Status $_.Exception.Message; return }
    $tweak = Get-Tweak $id
    $list = $script:Window.FindName('TweakList')
    $row = New-TweakRow -Window $script:Window -Tweak $tweak -Unavailable ''
    $row.Switch.Add_Checked({ Update-Buttons })
    $row.Switch.Add_Unchecked({ Update-Buttons })
    $last = @($script:Rows | Where-Object { $_.Tweak.Group -eq 'Startup' } | Select-Object -Last 1)
    $at = if ($last) { $list.Children.IndexOf($last[0].Card) + 1 } else { $list.Children.IndexOf($script:AddStartupCard) }
    $list.Children.Insert($at, $row.Card)
    $script:Rows += $row
    Update-RowsKeepingChoices
    Update-Visibility
    Set-Status "$($tweak.Title) now starts when you sign in."
}

function New-RestartTaskbarCard {
    param($Window)
    $shell = New-CardShell 'Restart the taskbar' "Fixes a taskbar or Start menu that's stuck, frozen or showing the wrong thing. Open File Explorer windows close."
    $b = New-SmallButton $Window 'Restart the taskbar'
    $b.HorizontalAlignment = 'Left'
    $b.Add_Click({
            if (-not (Confirm-Glow 'Restart the taskbar now? Open File Explorer windows will close.' 'Restart the taskbar')) { return }
            try { Restart-Explorer; Set-Status 'The taskbar restarted.' } catch { Set-Status "Couldn't restart the taskbar: $($_.Exception.Message)" }
        })
    [void]$shell.Panel.Children.Add($b)
    $shell.Card
}
function Update-GlassCard {
    param([int]$Tries = 1)
    if ($script:IsWin11 -and $script:TtbStatus) {
        # Windows can take a few seconds to list an app that just installed.
        for ($i = 0; $i -lt $Tries; $i++) {
            $script:TtbReady = [bool](Get-TranslucentTB)
            if ($script:TtbReady) { break }
            if ($i -lt $Tries - 1) { Start-Sleep -Seconds 1 }
        }
        $script:TtbStatus.Text = if ($script:TtbReady) { 'TranslucentTB is installed. Pick a style:' } else { 'Step 1: install TranslucentTB. Step 2: pick a style.' }
        $script:TtbInstall.Visibility = if ($script:TtbReady) { 'Collapsed' } else { 'Visible' }
        foreach ($b in $script:GlassButtons.Values) { $b.IsEnabled = $script:TtbReady }
        $on = $script:TtbReady -and (Test-Path -LiteralPath (Get-GlassPath))
    }
    else { $on = Get-TweakState (Get-Tweak 'glass-taskbar') }
    $current = (Get-GlassStrength).Id
    foreach ($id in $script:GlassButtons.Keys) {
        $b = $script:GlassButtons[$id]
        $picked = $on -and $id -eq $current
        $b.BorderBrush = ConvertTo-Brush $(if ($picked) { '#8B7BFF' } else { '#34344A' })
        $b.FontWeight = if ($picked) { [Windows.FontWeights]::SemiBold } else { [Windows.FontWeights]::Normal }
    }
}
function Invoke-InstallTranslucentTB {
    try { $script:TtbProcess = Start-TranslucentTBInstall }
    catch { Set-Status "Couldn't start the install: $($_.Exception.Message)"; return }
    if (-not $script:TtbProcess) {
        Set-Status 'The Microsoft Store opened on TranslucentTB. Click Get there, then come back and pick a style.'
        return
    }
    $script:TtbInstall.IsEnabled = $false
    $script:TtbInstall.Content = 'Installing...'
    Set-Status 'Installing TranslucentTB from the Microsoft Store. This takes a minute.'
    $script:TtbTimer = [Windows.Threading.DispatcherTimer]::new()
    $script:TtbTimer.Interval = [TimeSpan]::FromSeconds(1)
    $script:TtbTimer.Add_Tick({ Complete-TranslucentTBInstall })
    $script:TtbTimer.Start()
}
function Complete-TranslucentTBInstall {
    if (-not $script:TtbProcess.HasExited) { return }
    $script:TtbTimer.Stop()
    $script:TtbInstall.IsEnabled = $true
    $script:TtbInstall.Content = 'Install TranslucentTB (free)'
    Update-GlassCard -Tries 5
    if ($script:TtbReady) {
        Invoke-GlassStrength (Get-GlassStrength).Id
        Set-Status 'TranslucentTB is installed and your taskbar is see-through. If TranslucentTB shows a welcome window, click Continue. Pick another style any time.'
    }
    else {
        Start-Process "ms-windows-store://pdp/?ProductId=$script:TtbStoreId"
        Set-Status "The install didn't finish, so the Microsoft Store opened on TranslucentTB. Click Get there, then come back and pick a style."
    }
}

function Invoke-GlassStrength([string]$Id) {
    try {
        $r = Set-GlassStrength $Id -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin
        if ($r.Changed -and $r.NeedsRestart) { Restart-Explorer }
        foreach ($row in $script:Rows) { $row.Tweak = Get-Tweak $row.Tweak.Id }
        Update-RowsKeepingChoices
        Update-GlassCard
        $name = (Get-GlassStrength).Name
        $msg = "See-through taskbar: $name."
        if ($r.Skipped) { $msg += ' Not available: ' + ($r.Skipped -join ', ') }
        Set-Status $msg
    }
    catch { Set-Status "Couldn't change the glass: $($_.Exception.Message)" }
}

function New-DarkKeyCard {
    param($Window)
    $shell = New-CardShell 'Switch dark mode with a key' "Adds 'Glow - Dark mode on or off' to your Start menu, with the keyboard shortcut Ctrl+Alt+D. Press it anywhere to switch between dark and light mode. If the dark mode schedule is on, it switches again at the next scheduled time."
    $button = New-SmallButton $Window 'Add the Ctrl+Alt+D shortcut'
    $button.HorizontalAlignment = 'Left'
    $button.Add_Click({ Invoke-DarkKeyShortcut })
    [void]$shell.Panel.Children.Add($button)
    $shell.Card
}
function Invoke-DarkKeyShortcut {
    try {
        [void](New-GlowShortcut -Name 'Glow - Dark mode on or off' -Arguments '-Toggle dark-mode' -Description 'Switch between dark and light mode' -Hotkey 'Ctrl+Alt+D')
        Set-Status 'Added. Press Ctrl+Alt+D to switch between dark and light mode (it can take a few seconds to start working).'
    }
    catch { Set-Status "Couldn't add the shortcut: $($_.Exception.Message)" }
}
function Invoke-GamingKey {
    try {
        [void](New-GlowShortcut -Name 'Glow - Gaming on or off' -Arguments '-GameSession toggle' -Description 'Start or end a game session' -Hotkey 'Ctrl+Alt+G')
        Set-Status 'Added. Press Ctrl+Alt+G to start a game session, and again to end it (it can take a few seconds to start working).'
    }
    catch { Set-Status "Couldn't add the shortcut: $($_.Exception.Message)" }
}
function Invoke-SessionShortcuts {
    try {
        [void](New-GlowShortcut -Name 'Glow - Start gaming' -Arguments '-GameSession start' -Description 'Switch on the Max FPS options')
        [void](New-GlowShortcut -Name 'Glow - Stop gaming' -Arguments '-GameSession stop' -Description 'Put the Max FPS options back')
        Set-Status "Added 'Glow - Start gaming' and 'Glow - Stop gaming' to your Start menu. Search for them, or pin them."
    }
    catch { Set-Status "Couldn't add the shortcuts: $($_.Exception.Message)" }
}

function New-HistoryCard {
    $shell = New-CardShell 'History' 'What Glow changed, newest first. Undo all puts everything back the way it was before your first change.'
    $script:HistoryPanel = $shell.Panel
    $script:HistoryHeaderCount = $shell.Panel.Children.Count
    $shell.Card
}

function Update-HistoryCard {
    if (-not $script:HistoryPanel) { return }
    while ($script:HistoryPanel.Children.Count -gt $script:HistoryHeaderCount) {
        $script:HistoryPanel.Children.RemoveAt($script:HistoryPanel.Children.Count - 1)
    }
    $entries = @(Read-History)
    if (-not $entries) {
        $none = [Windows.Controls.TextBlock]::new()
        $none.Text = 'Nothing yet. Changes you apply show up here.'
        $none.Foreground = ConvertTo-Brush '#9A9AB0'
        [void]$script:HistoryPanel.Children.Add($none)
        return
    }
    foreach ($e in $entries | Select-Object -First 50) {
        $f = Format-HistoryEntry $e
        $h = [Windows.Controls.TextBlock]::new()
        $h.Text = $f.Heading
        $h.FontWeight = [Windows.FontWeights]::SemiBold
        $h.Margin = '0,8,0,2'
        [void]$script:HistoryPanel.Children.Add($h)
        foreach ($item in $f.Items) {
            $i = [Windows.Controls.TextBlock]::new()
            $i.Text = "  $item"
            $i.Foreground = ConvertTo-Brush '#B8B8CC'
            $i.FontSize = 12
            $i.TextWrapping = 'Wrap'
            [void]$script:HistoryPanel.Children.Add($i)
        }
    }
}

# Tips that Glow can't switch for you, shown on a tab and found by search.
function Get-InfoCards {
    @(
        [pscustomobject]@{
            Group = 'Gaming'; Title = 'Biggest win: pause Wallpaper Engine while you play'
            Lines = @(
                'A moving wallpaper keeps using your graphics card during games. In Wallpaper Engine, open Settings > Performance and set:'
                '  Other application focused: Pause'
                '  Other application maximized: Pause'
                '  Other application fullscreen: Stop (free memory)'
                'This usually gives back more FPS than any Windows setting.'
            )
        }
        [pscustomobject]@{
            Group = 'Startup'; Title = 'Apps that start with Windows'
            Lines = @(
                'These apps open by themselves when you sign in, and many keep running in the background. Switch off the ones you would rather open yourself; nothing is uninstalled.'
                'This lists apps set up for your account, including your Startup folder. Apps set up for everyone on the PC are in Task Manager > Startup apps.'
                if (-not @(Get-StartupTweaks).Count) { 'No apps start with Windows for your account right now.' }
            )
        }
        [pscustomobject]@{
            Group = 'Gaming'; Title = 'Also worth checking'
            Lines = @(
                'Update your graphics driver from NVIDIA, AMD or Intel.'
                'Plug a gaming laptop in: most run much slower on battery.'
                "In each game, lower the setting that costs most (usually shadows or resolution) before anything else."
            )
        }
    )
}

# Shows the current tab, or everything that matches the search box.
function Update-Visibility {
    $q = $script:SearchBox.Text.Trim()
    $script:SearchHint.Visibility = if ($script:SearchBox.Text) { 'Collapsed' } else { 'Visible' }
    $shown = 0
    foreach ($r in $script:Rows) {
        $visible = if ($q) { (Test-Match "$($r.Tweak.Title) $($r.Tweak.Description)" $q) } else { $r.Tweak.Group -eq $script:CurrentGroup }
        $r.Card.Visibility = if ($visible) { 'Visible' } else { 'Collapsed' }
        if ($visible) { $shown++ }
    }
    $accentVisible = if ($q) { Test-Match 'Accent color colour hex wallpaper' $q } else { $script:CurrentGroup -eq 'Effects' }
    $script:AccentCard.Visibility = if ($accentVisible) { 'Visible' } else { 'Collapsed' }
    if ($accentVisible) { $shown++ }
    $scheduleVisible = if ($q) { Test-Match 'Dark mode schedule light evening morning night automatic time' $q } else { $script:CurrentGroup -eq 'Effects' }
    $script:ScheduleCard.Visibility = if ($scheduleVisible) { 'Visible' } else { 'Collapsed' }
    if ($scheduleVisible) { $shown++ }
    foreach ($c in $script:InfoCards) {
        $info = $c.Tag
        $visible = if ($q) { Test-Match "$($info.Title) $($info.Lines -join ' ')" $q } else { $script:CurrentGroup -eq $info.Group }
        $c.Visibility = if ($visible) { 'Visible' } else { 'Collapsed' }
        if ($visible) { $shown++ }
    }
    foreach ($c in $script:LookCards) {
        $visible = if ($q) { Test-Match "$($c.Tag.Name) $($c.Tag.Description) look" $q } else { $script:CurrentGroup -eq 'Looks' }
        $c.Visibility = if ($visible) { 'Visible' } else { 'Collapsed' }
        if ($visible) { $shown++ }
    }
    foreach ($x in $script:ExtraCards) {
        $visible = if ($q) { Test-Match $x.Keywords $q } else { $script:CurrentGroup -eq $x.Group }
        $x.Card.Visibility = if ($visible) { 'Visible' } else { 'Collapsed' }
        if ($visible) { $shown++ }
    }
    Update-PageHeader $q
    $script:NoResults.Text = "Nothing matches '$q'."
    $script:NoResults.Visibility = if ($q -and $shown -eq 0) { 'Visible' } else { 'Collapsed' }
}

function Update-Buttons {
    if ($script:Batch -gt 0) { return }
    $script:ButtonUpdates++
    $pending = @(Get-PendingRows)
    $schedulePending = Test-SchedulePending
    Update-Highlights -SchedulePending $schedulePending
    $n = $pending.Count + $(if ($script:AccentPending) { 1 } else { 0 }) + $(if ($schedulePending) { 1 } else { 0 })
    $script:ApplyButton.IsEnabled = $n -gt 0
    $script:ApplyButton.Content = if ($n -eq 0) { 'Apply' } elseif ($n -eq 1) { 'Apply 1 change' } else { "Apply $n changes" }
    $restart = [bool]$script:AccentPending
    foreach ($r in $pending) { if ($r.Tweak.NeedsRestart) { $restart = $true } }
    $script:RestartNote.Text = if ($restart) { 'Applying restarts the taskbar, so open File Explorer windows will close.' } else { '' }
    $script:UndoButton.IsEnabled = $script:HasBackup -or [bool]$script:ScheduleCurrent
    Update-NavBadges -Pending $pending -SchedulePending $schedulePending
}

# Sections, in sidebar order; Ctrl+1 to Ctrl+9 open them.
$script:NavOrder = @('Home', 'Looks', 'Taskbar', 'Effects', 'Declutter', 'Privacy', 'Handy', 'Gaming', 'Startup', 'History')

# The little count on each sidebar section of changes not applied yet.
function Update-NavBadges {
    param($Pending, [bool]$SchedulePending)
    if (-not $script:NavButtons) { return }
    $counts = @{}
    foreach ($r in @($Pending)) { $counts[$r.Tweak.Group] = [int]$counts[$r.Tweak.Group] + 1 }
    $effects = [int]$counts['Effects'] + $(if ($script:AccentPending) { 1 } else { 0 }) + $(if ($SchedulePending) { 1 } else { 0 })
    $counts['Effects'] = $effects
    foreach ($group in $script:NavOrder) {
        $nav = $script:NavButtons[$group]
        [void]$nav.ApplyTemplate()
        $badge = $nav.Template.FindName('Badge', $nav)
        if (-not $badge) { continue }
        $n = [int]$counts[$group]
        $badge.Visibility = if ($n -gt 0) { 'Visible' } else { 'Collapsed' }
        $nav.Template.FindName('BadgeText', $nav).Text = [string]$n
    }
}

# Window size, place and section, remembered between runs.
function Get-UiPath { Join-Path $script:DataDir 'window.json' }
function Read-UiPrefs {
    try {
        if (-not (Test-Path -LiteralPath (Get-UiPath))) { return $null }
        Get-Content -LiteralPath (Get-UiPath) -Raw | ConvertFrom-Json
    }
    catch { $null }
}
function Save-UiPrefs {
    try {
        $w = $script:Window
        $bounds = if ($w.WindowState -eq 'Maximized') { $w.RestoreBounds } else { [Windows.Rect]::new($w.Left, $w.Top, $w.ActualWidth, $w.ActualHeight) }
        $data = [ordered]@{
            left = [int]$bounds.Left; top = [int]$bounds.Top; width = [int]$bounds.Width; height = [int]$bounds.Height
            maximized = ($w.WindowState -eq 'Maximized'); section = $script:CurrentGroup
        }
        if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
        ConvertTo-Json -InputObject $data | Set-Content -LiteralPath (Get-UiPath) -Encoding UTF8
    }
    catch { }
}
function Restore-UiPrefs {
    $p = Read-UiPrefs
    if (-not $p) { return }
    try {
        $w = $script:Window
        $screenLeft = [Windows.SystemParameters]::VirtualScreenLeft
        $screenTop = [Windows.SystemParameters]::VirtualScreenTop
        $screenRight = $screenLeft + [Windows.SystemParameters]::VirtualScreenWidth
        $screenBottom = $screenTop + [Windows.SystemParameters]::VirtualScreenHeight
        # Only where it still fits on the screens you have now.
        if ($p.width -ge $w.MinWidth -and $p.height -ge $w.MinHeight -and
            $p.left -ge $screenLeft - 8 -and $p.top -ge $screenTop - 8 -and
            $p.left + 120 -le $screenRight -and $p.top + 60 -le $screenBottom) {
            $w.WindowStartupLocation = 'Manual'
            $w.Left = $p.left
            $w.Top = $p.top
            $w.Width = [Math]::Min($p.width, $screenRight - $screenLeft)
            $w.Height = [Math]::Min($p.height, $screenBottom - $screenTop)
        }
        if ($p.maximized) { $w.WindowState = 'Maximized' }
        if ($script:NavOrder -contains $p.section) { $script:NavButtons[[string]$p.section].IsChecked = $true }
    }
    catch { }
}

$script:PageText = @{
    Home      = @('Home', 'The things you use most, one click each.')
    Looks     = @('Looks', 'Pick a ready-made look to start from. Nothing changes until you click Apply, and Undo all puts everything back.')
    Taskbar   = @('Taskbar & Start', 'Tidy up the taskbar and make Start show what you want.')
    Effects   = @('Window effects', 'Dark mode, glass, accent colors and how quick things feel.')
    Declutter = @('Declutter', 'Fewer ads, tips and things you never asked for.')
    Privacy   = @('Privacy', 'Less of your activity used for ads and suggestions. None of these turn off anything you need.')
    Handy     = @('Handy', 'Small things that save time every day.')
    Gaming    = @('Gaming', 'Find what slows your games down, and get more FPS.')
    Startup   = @('Startup', 'Choose which apps open by themselves when you sign in.')
    History   = @('History', 'Updates, settings Glow keeps for you, and what Glow changed and when.')
}

# The title and line at the top of the page.
function Update-PageHeader([string]$Query) {
    if (-not $script:PageTitle) { return }
    if ($Query) {
        $script:PageTitle.Text = 'Search'
        $script:PageDescription.Text = "Options from every tab that match '$Query'."
        return
    }
    $text = $script:PageText[$script:CurrentGroup]
    if (-not $text) { return }
    $script:PageTitle.Text = $text[0]
    $script:PageDescription.Text = $text[1]
}

function Show-Group([string]$Group) {
    $script:CurrentGroup = $Group
    if ($script:SearchBox.Text) { $script:SearchBox.Text = '' }
    if ($Group -eq 'History') { Update-HistoryCard }
    Update-Visibility
}

function Set-Status([string]$Text) { $script:StatusText.Text = $Text }

function Invoke-Apply {
    if ((Get-PendingCount) -eq 0) { return }
    $pending = Get-PendingRows
    $desired = @{}
    foreach ($r in $pending) { $desired[$r.Tweak.Id] = [bool]$r.Switch.IsChecked }
    $schedulePending = Test-SchedulePending
    $scheduleOn = [bool]$script:SchedSwitch.IsChecked
    if ($schedulePending -and $scheduleOn) {
        try {
            $dark = ConvertTo-ScheduleTime $script:SchedDark.Text
            $light = ConvertTo-ScheduleTime $script:SchedLight.Text
            if ($dark -eq $light) { throw 'Dark and light mode need different times.' }
        }
        catch { Set-Status "Dark mode schedule: $($_.Exception.Message)"; return }
    }
    $script:Window.Cursor = 'Wait'
    try {
        $result = Invoke-Changes -Desired $desired -IsWin11 $script:IsWin11 -IsAdmin $script:IsAdmin -Accent $script:AccentPending -Source 'Glow window'
        if ($result.Changed) { Update-KeepFile }
        $errors = @($result.Errors)
        $n = $result.Changed
        if ($result.NeedsRestart) { Restart-Explorer }
        elseif ($result.Changed) { Send-ColorChange }
        if ($schedulePending) {
            try {
                if ($scheduleOn) { Set-DarkSchedule -Dark $dark -Light $light } else { Set-DarkSchedule }
                $n++
            }
            catch { $errors += "Dark mode schedule: $($_.Exception.Message)" }
        }
        Update-Rows
        if ($errors) {
            Set-Status ("Done, but some changes didn't stick:`n" + ($errors -join "`n"))
        }
        else {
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

# Asks yes or no. Its own function so the window test can answer for you.
function Confirm-Glow([string]$Text, [string]$Title) {
    ([Windows.MessageBox]::Show($Text, $Title, 'YesNo', 'Question')) -eq 'Yes'
}

function Invoke-Undo {
    $ok = Confirm-Glow 'Put every setting Glow changed back the way it was before you first used Glow, and turn off the dark mode schedule and Keep my settings?' 'Undo all'
    if (-not $ok) { return }
    $script:Window.Cursor = 'Wait'
    try {
        $errors = @()
        if (Get-Schedule) {
            try { Set-DarkSchedule } catch { $errors += "Dark mode schedule: $($_.Exception.Message)" }
        }
        if (Test-KeepSettings) {
            try { Set-KeepSettings $false } catch { $errors += "Keep my settings: $($_.Exception.Message)" }
        }
        Remove-Item -LiteralPath (Get-SessionPath) -Force -ErrorAction SilentlyContinue
        $errors += @(Restore-Backup)
        Add-HistoryEntry -Source 'Glow window' -Items @('Undo all: put everything back')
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

function Invoke-ResetRow($Tweak) {
    try {
        $result = Reset-Tweak $Tweak
        if ($null -eq $result) { Set-Status "Glow hasn't changed '$($Tweak.Title)', so there's nothing to put back."; return }
        if ($result.NeedsRestart) { Restart-Explorer } elseif ($result.Changed) { Send-ColorChange }
        if ($result.Changed) { Update-KeepFile }
        Update-RowsKeepingChoices -Except $Tweak.Id
        if ($result.Errors) { Set-Status ("Couldn't put it all back:`n" + ($result.Errors -join "`n")) }
        else { Set-Status "Put back '$($Tweak.Title)' the way it was before Glow." }
    }
    catch { Set-Status "Something went wrong: $($_.Exception.Message)" }
}

# Reads every option from Windows again, but keeps the switches you've
# changed and not applied yet (apart from -Except).
function Update-RowsKeepingChoices([string]$Except) {
    $choices = @{}
    foreach ($r in @(Get-PendingRows)) { if ($r.Tweak.Id -ne $Except) { $choices[$r.Tweak.Id] = [bool]$r.Switch.IsChecked } }
    $accent = $script:AccentPending
    Update-Rows
    if ($choices.Count -or $accent) { [void](Set-Choices -Switches $choices -Accent $accent) }
}

function Invoke-Recommended {
    [void](Set-Choices -Switches (Get-RecommendedSwitches))
    Set-Status 'Recommended options are switched on. Click Apply to use them.'
}

$script:SetupFilter = 'Glow setup (*.glow.json)|*.glow.json|All files (*.*)|*.*'

function Invoke-SaveSetup {
    $dlg = [Microsoft.Win32.SaveFileDialog]::new()
    $dlg.Filter = $script:SetupFilter
    $dlg.FileName = 'My Glow setup.glow.json'
    if (-not $dlg.ShowDialog($script:Window)) { return }
    $switches = [ordered]@{}
    foreach ($r in $script:Rows) {
        if ($r.Tweak.Group -ne 'Startup') { $switches[$r.Tweak.Id] = [bool]$r.Switch.IsChecked }
    }
    try {
        $accent = if ($script:AccentPending) { $script:AccentPending } else { $script:AccentCurrent }
        Export-GlowProfile -Path $dlg.FileName -Switches $switches -Accent $accent
        Set-Status "Saved your setup to $($dlg.FileName)."
    }
    catch { Set-Status "Couldn't save your setup: $($_.Exception.Message)" }
}

function Invoke-LoadSetup {
    $dlg = [Microsoft.Win32.OpenFileDialog]::new()
    $dlg.Filter = $script:SetupFilter
    if (-not $dlg.ShowDialog($script:Window)) { return }
    try { $file = Import-GlowProfile -Path $dlg.FileName }
    catch { Set-Status "Couldn't load that file: $($_.Exception.Message)"; return }
    $skipped = @(Set-Choices -Switches $file.Switches -Accent $file.Accent)
    $msg = "Loaded $([IO.Path]::GetFileName($dlg.FileName)). Click Apply to use it."
    if ($skipped) { $msg += "`nNot available on this PC: " + ($skipped -join ', ') }
    if ($file.Unknown) { $msg += "`nIgnored options this version of Glow doesn't know: " + ($file.Unknown -join ', ') }
    Set-Status $msg
}

function Invoke-AddToStart {
    if ((Get-GlowLauncher) -and (Test-Path -LiteralPath (Join-Path (Get-ShortcutFolder) 'Glow.lnk'))) {
        Set-Status 'Glow is already in your Start menu. Search for Glow, or find it under All apps.'
        return
    }
    try {
        [void](New-GlowShortcut -Name 'Glow')
        Set-Status 'Glow is in your Start menu now. Search for Glow, or find it under All apps.'
    }
    catch { Set-Status "Couldn't add Glow to Start: $($_.Exception.Message)" }
}

function Restart-AsAdmin {
    try {
        Start-Glow -AsAdmin
        $script:Window.Close()
    }
    catch {
        Set-Status 'Glow was not restarted as administrator.'
    }
}

function Enable-DarkTitleBar($Window) {
    try {
        if (-not (Initialize-Native)) { return }
        $handle = [Windows.Interop.WindowInteropHelper]::new($Window).Handle
        $on = 1
        [void][GlowNative.Win32]::DwmSetWindowAttribute($handle, 20, [ref]$on, 4)
    }
    catch { }
}

# Quick actions in the menu you get when you right-click Glow on the
# taskbar or in Start. Only for installed Glow, which has Glow.exe.
function Get-JumpActions {
    @(
        ,@('Dark mode on or off', '-Toggle dark-mode', 'Switch between dark and light mode')
        ,@('Glass look', '-Look glass', 'Clear frosted glass, like a phone')
        ,@('Start gaming', '-GameSession start', 'Switch on the Max FPS options')
        ,@('Stop gaming', '-GameSession stop', 'Put the Max FPS options back')
        ,@('Restart the taskbar', '-RestartTaskbar', 'Fixes a stuck taskbar or Start menu')
    )
}
function Set-GlowJumpList {
    $exe = Get-GlowLauncher
    if (-not $exe) { return }
    try {
        $list = [Windows.Shell.JumpList]::new()
        $list.ShowRecentCategory = $false
        $list.ShowFrequentCategory = $false
        foreach ($a in Get-JumpActions) {
            $task = [Windows.Shell.JumpTask]::new()
            $task.Title = $a[0]
            $task.Arguments = $a[1]
            $task.Description = $a[2]
            $task.ApplicationPath = $exe
            $task.IconResourcePath = $exe
            $task.WorkingDirectory = Split-Path -Parent $exe
            $list.JumpItems.Add($task)
        }
        $list.Apply()
    }
    catch { }
}

function Show-GlowWindow {
    Initialize-GlowWindow
    [void]$script:Window.ShowDialog()
}

# Builds the window and fills it in, without showing it.
function Initialize-GlowWindow {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    # Installed Glow: show as its own app on the taskbar, so it has the Glow
    # icon and pins as Glow rather than as Windows PowerShell.
    if (Get-GlowLauncher) {
        try { if (Initialize-Native) { [void][GlowNative.Win32]::SetCurrentProcessExplicitAppUserModelID($script:AppId) } } catch { }
    }
    $script:GlassUi = Test-GlassWindow
    $script:UiTheme = Get-GlowTheme
    Set-GlowJumpList
    $script:Window = [Windows.Markup.XamlReader]::Parse((Get-WindowXaml -Glass:$script:GlassUi))
    $icon = Join-Path (Split-Path -Parent $script:GlowPath) 'Glow.ico'
    if (Test-Path -LiteralPath $icon) {
        try { $script:Window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$icon) } catch { }
    }
    $script:ApplyButton = $script:Window.FindName('ApplyButton')
    $script:UndoButton = $script:Window.FindName('UndoButton')
    $script:StatusText = $script:Window.FindName('StatusText')
    $script:RestartNote = $script:Window.FindName('RestartNote')
    $adminButton = $script:Window.FindName('AdminButton')
    $list = $script:Window.FindName('TweakList')

    $script:IsWin11 = (Get-WindowsBuild) -ge 22000
    $script:IsAdmin = Test-IsAdmin
    $isAdmin = $script:IsAdmin

    # Window state, set before any event handler can read it.
    $script:AccentCurrent = $null
    $script:AccentPending = $null
    $script:ScheduleCurrent = $null
    $script:CurrentGroup = 'Looks'
    $script:HasBackup = $false
    $script:LookCountText = @{}

    $script:SearchBox = $script:Window.FindName('SearchBox')
    $script:PageTitle = $script:Window.FindName('PageTitle')
    $script:PageDescription = $script:Window.FindName('PageDescription')
    $script:SearchHint = $script:Window.FindName('SearchHint')

    $script:LookCards = @()
    foreach ($look in @(Get-Looks) + @(Get-MyLooks)) {
        $card = New-LookCard -Window $script:Window -Look $look
        $card.Tag = $look
        [void]$list.Children.Add($card)
        $script:LookCards += $card
    }
    $script:MyLookCard = New-MyLookCard -Window $script:Window
    [void]$list.Children.Add($script:MyLookCard)
    Add-ExtraCard $script:MyLookCard 'Looks' 'Make your own look save custom name my look'
    $script:ThemeCard = New-ThemeCard -Window $script:Window
    [void]$list.Children.Add($script:ThemeCard)
    Add-ExtraCard $script:ThemeCard 'Looks' "Glow's theme sunset glass night dark purple amber orange colors"

    $script:Rows = @()
    $script:AccentCard = New-AccentCard -Window $script:Window
    $script:ScheduleCard = New-ScheduleCard -Window $script:Window
    $lastEffects = (Get-Tweaks | Where-Object Group -eq 'Effects' | Select-Object -Last 1).Id
    $firstGaming = (Get-Tweaks | Where-Object Group -eq 'Gaming' | Select-Object -First 1).Id
    $script:InfoCards = @()
    $script:ExtraCards = @()
    $script:FirstStartupCard = $null
    Reset-StartupApps
    foreach ($t in Get-Tweaks) {
        if ($t.Id -eq $firstGaming) {
            $checkup = New-CheckupCard -Window $script:Window
            $script:CheckupCard = $checkup
            [void]$list.Children.Add($checkup)
            Add-ExtraCard $checkup 'Gaming' 'FPS check-up check up driver battery memory wallpaper engine slow games'
            $script:UseLessCard = New-UseLessCard -Window $script:Window
            [void]$list.Children.Add($script:UseLessCard)
            $script:HogsCard = New-HogsCard -Window $script:Window
            [void]$list.Children.Add($script:HogsCard)
            Add-ExtraCard $script:HogsCard 'Gaming' "What's slowing me down busy apps memory cpu close task manager hogs"
            $script:OverlaysCard = New-OverlaysCard -Window $script:Window
            [void]$list.Children.Add($script:OverlaysCard)
            Add-ExtraCard $script:OverlaysCard 'Gaming' 'In-game overlays steam discord nvidia xbox game bar afterburner rtss overwolf fps stutter'
            Add-ExtraCard $script:UseLessCard 'Gaming' 'Use less memory ram cpu background edge widgets copilot telemetry faster lighter meter'
            $session = New-SessionCard -Window $script:Window
            [void]$list.Children.Add($session)
            Add-ExtraCard $session 'Gaming' 'Game session max fps start stop gaming shortcut'
            $play = New-PlayCard -Window $script:Window
            [void]$list.Children.Add($play)
            Add-ExtraCard $play 'Gaming' 'Play with Max FPS game shortcut launcher steam epic find my games start session'
            $script:PauseCard = New-PauseUpdatesCard -Window $script:Window
            [void]$list.Children.Add($script:PauseCard)
            Add-ExtraCard $script:PauseCard 'Gaming' 'Pause Windows Update updates restart stop weeks resume'
            $gpu = New-GpuCard -Window $script:Window
            [void]$list.Children.Add($gpu)
            Add-ExtraCard $gpu 'Gaming' 'Graphics card GPU for a game laptop high performance nvidia amd intel exe'
            foreach ($info in Get-InfoCards | Where-Object Group -eq 'Gaming') {
                $card = New-InfoCard -Title $info.Title -Lines $info.Lines
                $card.Tag = $info
                [void]$list.Children.Add($card)
                $script:InfoCards += $card
            }
        }
        $unavailable = Get-Availability $t $script:IsWin11 $isAdmin
        if ($unavailable -eq 'needs administrator') { $unavailable = 'click Run as admin to use this' }
        $row = New-TweakRow -Window $script:Window -Tweak $t -Unavailable $unavailable
        $row.Switch.Add_Checked({ Update-Buttons })
        $row.Switch.Add_Unchecked({ Update-Buttons })
        [void]$list.Children.Add($row.Card)
        $script:Rows += $row
        if ($t.Group -eq 'Startup' -and -not $script:FirstStartupCard) { $script:FirstStartupCard = $row.Card }
        if ($t.Id -eq $lastEffects) {
            [void]$list.Children.Add($script:AccentCard)
            [void]$list.Children.Add($script:ScheduleCard)
            $key = New-DarkKeyCard -Window $script:Window
            [void]$list.Children.Add($key)
            Add-ExtraCard $key 'Effects' 'Dark mode shortcut key keyboard Ctrl+Alt+D switch toggle light'
            $glassCard = New-GlassCard -Window $script:Window
            [void]$list.Children.Add($glassCard)
            Add-ExtraCard $glassCard 'Effects' 'See-through taskbar glass strength clear frosted milky transparent TranslucentTB phone'
            $script:FixGlassCard = New-FixGlassCard -Window $script:Window
            [void]$list.Children.Add($script:FixGlassCard)
            Add-ExtraCard $script:FixGlassCard 'Effects' 'Transparency not working fix glass see-through solid taskbar broken help report'
        }
    }

    $links = New-SettingsLinksCard -Window $script:Window
    [void]$list.Children.Add($links)
    Add-ExtraCard $links 'Handy' 'Windows settings display colors taskbar sound startup graphics game mode storage update open'
    $script:KeysCard = New-InfoCard -Title 'Keyboard shortcuts' -Lines @(
        'Ctrl+1 to Ctrl+9: open a section, top to bottom'
        'Ctrl+F: search every option'
        'Ctrl+Enter: Apply'
        'Ctrl+S / Ctrl+O: save or load a setup file'
        'F1: show this card'
        'Anywhere in Windows, once added: Ctrl+Alt+D dark mode on or off, Ctrl+Alt+G game session'
    )
    [void]$list.Children.Add($script:KeysCard)
    Add-ExtraCard $script:KeysCard 'Handy' 'Keyboard shortcuts keys hotkeys help F1 ctrl'
    $restartCard = New-RestartTaskbarCard -Window $script:Window
    $script:RestartTaskbarCard = $restartCard
    [void]$list.Children.Add($restartCard)
    Add-ExtraCard $restartCard 'Handy' 'Restart the taskbar explorer stuck frozen start menu fix'
    $script:CleanCard = New-CleanCard -Window $script:Window
    [void]$list.Children.Add($script:CleanCard)
    Add-ExtraCard $script:CleanCard 'Handy' 'Clean up junk files temp temporary disk space free recycle bin windows update cache'
    $script:AppsCard = New-AppsCard -Window $script:Window
    [void]$list.Children.Add($script:AppsCard)
    Add-ExtraCard $script:AppsCard 'Handy' 'Remove preinstalled apps bloatware debloat candy crush clipchamp news uninstall'
    $script:RestorePointCard = New-RestorePointCard -Window $script:Window
    [void]$list.Children.Add($script:RestorePointCard)
    $script:AppUpdatesCard = New-AppUpdatesCard -Window $script:Window
    [void]$list.Children.Add($script:AppUpdatesCard)
    Add-ExtraCard $script:AppUpdatesCard 'Handy' 'Update all my apps winget upgrade discord chrome steam new version'
    $script:DiskCard = New-DiskCard -Window $script:Window
    [void]$list.Children.Add($script:DiskCard)
    Add-ExtraCard $script:DiskCard 'Handy' "What's using my disk space biggest folders storage full drive"
    Add-ExtraCard $script:RestorePointCard 'Handy' 'Restore point system restore safety backup undo whole pc'

    $script:AddStartupCard = New-AddStartupCard -Window $script:Window
    [void]$list.Children.Add($script:AddStartupCard)
    Add-ExtraCard $script:AddStartupCard 'Startup' 'Add an app to startup sign in launch discord steam'

    $script:StartupReportCard = New-StartupReportCard -Window $script:Window
    if ($script:FirstStartupCard) { $list.Children.Insert($list.Children.IndexOf($script:FirstStartupCard), $script:StartupReportCard) }
    else { [void]$list.Children.Add($script:StartupReportCard) }
    Add-ExtraCard $script:StartupReportCard 'Startup' 'How fast Windows starts boot time slow startup speed report'
    foreach ($info in Get-InfoCards | Where-Object Group -eq 'Startup') {
        $card = New-InfoCard -Title $info.Title -Lines $info.Lines
        $card.Tag = $info
        if ($script:FirstStartupCard) { $list.Children.Insert($list.Children.IndexOf($script:FirstStartupCard), $card) }
        else { [void]$list.Children.Add($card) }
        $script:InfoCards += $card
    }

    $news = New-InfoCard -Title "What's new in Glow" -Lines @($script:WhatsNew | Select-Object -First 2 | ForEach-Object { $_.Items })
    [void]$list.Children.Add($news)
    Add-ExtraCard $news 'History' "What's new changes version update features"
    $share = New-ShareCard -Window $script:Window
    [void]$list.Children.Add($share)
    Add-ExtraCard $share 'History' 'Share setup code copy paste friend send'
    $update = New-UpdateCard -Window $script:Window
    [void]$list.Children.Add($update)
    Add-ExtraCard $update 'History' 'Updates update new version github check automatic'
    $keep = New-KeepCard -Window $script:Window
    [void]$list.Children.Add($keep)
    Add-ExtraCard $keep 'History' 'Keep my settings windows update reset sign in put back'
    $history = New-HistoryCard
    [void]$list.Children.Add($history)
    Add-ExtraCard $history 'History' 'History changes changed log undo'

    $script:NoResults = [Windows.Controls.TextBlock]::new()
    $script:NoResults.Foreground = ConvertTo-Brush '#9A9AB0'
    $script:NoResults.Margin = '4,8,0,0'
    [void]$list.Children.Add($script:NoResults)

    if (-not $isAdmin -and ($script:Rows | Where-Object { $_.Tweak.NeedsAdmin })) {
        $adminButton.Visibility = 'Visible'
    }

    $script:Window.FindName('NavHome').Add_Checked({ Show-Group 'Home' })
    $script:Window.FindName('NavLooks').Add_Checked({ Show-Group 'Looks' })
    $script:Window.FindName('NavTaskbar').Add_Checked({ Show-Group 'Taskbar' })
    $script:Window.FindName('NavEffects').Add_Checked({ Show-Group 'Effects' })
    $script:Window.FindName('NavDeclutter').Add_Checked({ Show-Group 'Declutter' })
    $script:Window.FindName('NavPrivacy').Add_Checked({ Show-Group 'Privacy' })
    $script:Window.FindName('NavHandy').Add_Checked({ Show-Group 'Handy' })
    $script:Window.FindName('NavGaming').Add_Checked({ Show-Group 'Gaming' })
    $script:Window.FindName('NavStartup').Add_Checked({ Show-Group 'Startup' })
    $script:Window.FindName('NavHistory').Add_Checked({ Show-Group 'History' })
    $script:ApplyButton.Add_Click({ Invoke-Apply })
    $script:UndoButton.Add_Click({ Invoke-Undo })
    $script:Window.FindName('RecommendedButton').Add_Click({ Invoke-Recommended })
    $adminButton.Add_Click({ Restart-AsAdmin })
    $script:Window.FindName('SaveButton').Add_Click({ Invoke-SaveSetup })
    $script:Window.FindName('LoadButton').Add_Click({ Invoke-LoadSetup })
    $script:Window.FindName('ShortcutButton').Add_Click({ Invoke-AddToStart })
    # Installed TranslucentTB from the Store yourself? Glow notices when you come back.
    $script:Window.Add_Activated({
            if ($script:IsWin11 -and $script:TtbStatus -and -not $script:TtbReady) { Update-GlassCard }
        })
    $script:Window.Add_SourceInitialized({
            param($src, $e)
            Enable-DarkTitleBar $src
            if ($script:GlassUi) {
                $script:GlassHow = Enable-GlassBackdrop $src
                # Windows said no: use the solid look rather than a broken one.
                if (-not $script:GlassHow) { $src.Background = ConvertTo-Brush '#0E0E15' }
            }
        })
    $script:SearchBox.Add_TextChanged({ Update-Visibility })
    $script:SearchBox.Add_KeyDown({ param($src, $e) if ($e.Key -eq 'Escape') { $src.Text = '' } })
    $script:Window.Add_PreviewKeyDown({
            param($src, $e)
            if ($e.Key.ToString() -eq 'F1') { $e.Handled = $true; Show-KeysCard; return }
            if ([Windows.Input.Keyboard]::Modifiers -ne 'Control') { return }
            switch ($e.Key.ToString()) {
                'Return' { $e.Handled = $true; Invoke-Apply }
                'S' { $e.Handled = $true; Invoke-SaveSetup }
                'O' { $e.Handled = $true; Invoke-LoadSetup }
                'F' { $e.Handled = $true; [void]$script:SearchBox.Focus(); $script:SearchBox.SelectAll() }
                default {
                    if ($e.Key.ToString() -match '^D([1-9])$') {
                        $e.Handled = $true
                        $script:NavButtons[$script:NavOrder[[int]$Matches[1] - 1]].IsChecked = $true
                    }
                }
            }
        })
    $script:Window.Add_Closing({ Save-UiPrefs })

    $script:NavButtons = [ordered]@{}
    foreach ($g in $script:NavOrder) { $script:NavButtons[$g] = $script:Window.FindName("Nav$g") }

    $script:HomeCard = New-HomeCard
    $list.Children.Insert(0, $script:HomeCard)
    Add-ExtraCard $script:HomeCard 'Home' 'Home tiles dark mode transparency use less memory clean update busy check-up restart taskbar game mode clock'
    foreach ($maker in $script:WidgetCardMakers) {
        if (-not (Get-Command $maker -ErrorAction SilentlyContinue)) { continue }
        try {
            foreach ($c in @(& $maker)) { [void]$list.Children.Add($c.Card); Add-ExtraCard $c.Card $c.Group $c.Keywords }
        }
        catch { Write-Verbose "$maker failed: $($_.Exception.Message)" }
    }
    foreach ($hook in $script:WidgetWindowHooks) {
        if (Get-Command $hook -ErrorAction SilentlyContinue) { try { & $hook $script:Window } catch { Write-Verbose "$hook failed: $($_.Exception.Message)" } }
    }
    $script:CurrentGroup = 'Home'
    Update-Rows
    Show-Group 'Home'
    Restore-UiPrefs
    Set-Status ''
    $script:UpdateRestart = $script:Window.FindName('UpdateButton')
    $script:UpdateRestart.Add_Click({ Restart-Glow })
    Update-UpdateCard
    try {
        $news = @(Get-UpdateNews)
        if ($news) { Set-Status ('Glow was updated. New: ' + ($news -join '; ') + '.') }
    }
    catch { }
    try { Start-UpdateCheck } catch { }
    try { Sync-UpdateTask } catch { }
}

# ---------------------------------------------------------------------------
# Start
# ---------------------------------------------------------------------------

if ($NoGui) { return }

if ($env:OS -ne 'Windows_NT') {
    Write-Error 'Glow only runs on Windows.'
    return
}

if ($List -or $Recommended -or $Load -or $Save -or $Accent -or $Look -or $On -or $Off -or $Toggle -or $Reset -or $Schedule -or $ApplySchedule -or
    $GameSession -or $Checkup -or $Keep -or $Update -or $FastGpu -or $NormalGpu -or $Glass -or $RestartTaskbar -or $Share -or $SaveLook -or $Play -or $Undo -or $Cleanup -or
    $Clean -or $RemoveApps -or $RestorePoint -or $UseLess -or $WeeklyClean -or $PauseUpdates -or $Games -or $FixGlass -or
    $Hogs -or $SteamOverlay -or $UpdateApps -or $DiskUsage -or $StartupReport -or $Theme -or
    $Volume -or $Brightness -or $Media -or $ListApps -or $Launch -or $Bluetooth -or $Power -or $Mic -or $Dock -or
    $NightLight -or $Focus -or $QuickSearch -or $Widgets) {
    $cliOut = @(Invoke-GlowCommand -List:$List -Recommended:$Recommended -Load $Load -Save $Save -Accent $Accent -Look $Look `
            -On $On -Off $Off -Toggle $Toggle -Reset $Reset -Schedule $Schedule -ApplySchedule:$ApplySchedule -GameSession $GameSession `
            -Checkup:$Checkup -Keep $Keep -Update:$Update -FastGpu $FastGpu -NormalGpu $NormalGpu -Glass $Glass -RestartTaskbar:$RestartTaskbar -Share:$Share -SaveLook $SaveLook -Play $Play -Undo:$Undo -Cleanup:$Cleanup -NoRestart:$NoRestart `
            -Clean:$Clean -RemoveApps $RemoveApps -RestorePoint:$RestorePoint -UseLess $UseLess `
            -KeepRecycleBin:$KeepRecycleBin -WeeklyClean $WeeklyClean -PauseUpdates $PauseUpdates -Games:$Games -FixGlass:$FixGlass `
            -Hogs:$Hogs -SteamOverlay $SteamOverlay -UpdateApps $UpdateApps -DiskUsage:$DiskUsage -StartupReport:$StartupReport -OutFile $OutFile -Theme $Theme `
            -Volume $Volume -Brightness $Brightness -Media $Media -ListApps:$ListApps -Launch $Launch `
            -Bluetooth $Bluetooth -Power $Power -Mic $Mic -Dock $Dock `
            -NightLight $NightLight -Focus $Focus -QuickSearch $QuickSearch -Widgets $Widgets)
    # Anything a command writes (like the -Share code) is printed; the last item is the exit code.
    if ($cliOut.Count -gt 1) { $cliOut[0..($cliOut.Count - 2)] | ForEach-Object { Write-Host $_ } }
    exit $(if ($cliOut.Count) { [int]$cliOut[-1] } else { 0 })
}

# WPF needs a single-threaded apartment; relaunch if this host isn't one.
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    Start-Glow
    return
}

try {
    Show-GlowWindow
}
catch {
    Add-Type -AssemblyName PresentationFramework
    [void][Windows.MessageBox]::Show("Glow hit a problem and has to close:`n`n$($_.Exception.Message)", 'Glow', 'OK', 'Error')
}

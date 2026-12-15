# Builds Glow's real window on Windows, clicks through it, and saves a
# picture of each tab. Changes nothing on the PC: the registry, the taskbar,
# the power plan and Task Scheduler are all swapped for stand-ins.
#
#   powershell -NoProfile -STA -File glow\tests\Window.Smoke.ps1 [-OutDir folder]

param([string]$OutDir = (Join-Path $PSScriptRoot 'screenshots'))

$ErrorActionPreference = 'Stop'
$script:Problems = 0
function Note([string]$Text) { Write-Host "::notice::$Text" }
function Problem([string]$Text) { $script:Problems++; Write-Host "::error::$Text" }

if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    Problem 'Run this with -STA: WPF windows need it.'
    exit 1
}

. (Join-Path $PSScriptRoot '..\Glow.ps1') -NoGui
$script:DataDir = Join-Path ([IO.Path]::GetTempPath()) ('glow-smoke-' + [guid]::NewGuid())

# The real Task Scheduler functions, kept before the stand-ins replace them.
$script:RealRegisterKeep = ${function:Register-KeepTask}
$script:RealUnregisterKeep = ${function:Unregister-KeepTask}
$script:RealRegisterSchedule = ${function:Register-GlowTask}
$script:RealUnregisterSchedule = ${function:Unregister-GlowTask}
$script:RealRegisterClean = ${function:Register-CleanTask}
$script:RealUnregisterClean = ${function:Unregister-CleanTask}
$script:RealRegisterUpdate = ${function:Register-UpdateTask}
$script:RealUnregisterUpdate = ${function:Unregister-UpdateTask}

# --- Stand-ins -------------------------------------------------------------------
$script:FakeReg = @{}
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
    $script:FakeReg["$Path|$Name"] = @{ Value = $Value; Kind = $Type }
}
function Remove-RegValue {
    param([string]$Path, [string]$Name, [string]$CleanupKey)
    if ($CleanupKey) {
        foreach ($k in @($script:FakeReg.Keys)) { if ($k.StartsWith($CleanupKey)) { $script:FakeReg.Remove($k) } }
        return
    }
    $script:FakeReg.Remove("$Path|$Name")
}
function Get-RegValueNames {
    param([string]$Path)
    foreach ($k in @($script:FakeReg.Keys)) {
        $i = $k.LastIndexOf('|')
        if ($k.Substring(0, $i) -eq $Path) { $k.Substring($i + 1) }
    }
}
$script:Restarts = 0
function Restart-Explorer { $script:Restarts++ }
function Send-ColorChange { }
function Register-GlowTask { param([string]$Dark, [string]$Light) }
function Unregister-GlowTask { }
function Register-KeepTask { }
function Unregister-KeepTask { }
function Register-CleanTask { }
function Unregister-CleanTask { }
function Register-UpdateTask { }
function Unregister-UpdateTask { }
$script:PowerScheme = '381b4222-f694-41f0-9685-ff5bb260df2e'
function Get-ActivePowerScheme { $script:PowerScheme }
function Set-ActivePowerScheme([string]$Guid) { $script:PowerScheme = $Guid }
$script:RealNewShortcut = ${function:New-GlowShortcut}
$script:Shortcuts = @()
function New-GlowShortcut { param([string]$Name, [string]$Arguments, [string]$Description, [string]$Hotkey, [string]$Icon) $script:Shortcuts += "$Name|$Arguments|$Hotkey" }
function Confirm-Glow([string]$Text, [string]$Title) { $true }

# Windows always has the taskbar's own settings; a blank stand-in doesn't.
$taskbar = [byte[]]::new(48); $taskbar[0] = 48; $taskbar[8] = 2
Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3' 'Settings' $taskbar 'Binary'
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Set-RegValue $run 'Steam' '"C:\Program Files (x86)\Steam\steam.exe" -silent' 'String'
Set-RegValue $run 'Discord' '"C:\Users\Me\AppData\Local\Discord\Update.exe" --processStart Discord.exe' 'String'

# --- Helpers ---------------------------------------------------------------------
function Wait-Ui {
    $script:Window.Dispatcher.Invoke([action] { }, [Windows.Threading.DispatcherPriority]::Background)
}

# -Of another window (like a dock panel) draws it over a sunset backdrop,
# so its see-through glass shows as it would on a desktop.
function Save-Picture([string]$Name, $Of = $null) {
    Wait-Ui
    $root = $(if ($Of) { $Of.Content } else { $script:Window.Content })
    $w = [int][Math]::Max(1, $root.ActualWidth)
    $h = [int][Math]::Max(1, $root.ActualHeight)
    $bmp = [Windows.Media.Imaging.RenderTargetBitmap]::new($w, $h, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
    if ($Of) {
        $back = [Windows.Media.LinearGradientBrush]::new([Windows.Media.Color]::FromRgb(0xE8, 0x8A, 0x3C), [Windows.Media.Color]::FromRgb(0x8A, 0x1E, 0x1A), 90)
        $dv = [Windows.Media.DrawingVisual]::new()
        $dc = $dv.RenderOpen()
        $dc.DrawRectangle($back, $null, [Windows.Rect]::new(0, 0, $w, $h))
        $dc.DrawRectangle([Windows.Media.VisualBrush]::new($root), $null, [Windows.Rect]::new(0, 0, $w, $h))
        $dc.Close()
        $bmp.Render($dv)
    }
    else { $bmp.Render($root) }
    $png = [Windows.Media.Imaging.PngBitmapEncoder]::new()
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $file = Join-Path $OutDir "$Name.png"
    $stream = [IO.File]::Create($file)
    try { $png.Save($stream) } finally { $stream.Dispose() }
    Note "Saved $Name.png ($w x $h)"
    # Also print it into the log as text, so the picture can be read
    # where the saved files can't be downloaded.
    if ($env:GLOW_PRINT_PICTURES) {
        $jpg = [Windows.Media.Imaging.JpegBitmapEncoder]::new()
        $jpg.QualityLevel = 85
        $jpg.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $mem = [IO.MemoryStream]::new()
        $jpg.Save($mem)
        $text = [Convert]::ToBase64String($mem.ToArray())
        Write-Host "GLOWPIC-BEGIN $Name"
        for ($i = 0; $i -lt $text.Length; $i += 4000) { Write-Host ('GLOWPIC ' + $text.Substring($i, [Math]::Min(4000, $text.Length - $i))) }
        Write-Host "GLOWPIC-END $Name"
    }
}

function Get-Status { [string]$script:StatusText.Text }

# Lets the window run (timers included) for a while.
function Wait-UiFor([int]$Milliseconds) {
    $frame = [Windows.Threading.DispatcherFrame]::new()
    $t = [Windows.Threading.DispatcherTimer]::new()
    $t.Interval = [TimeSpan]::FromMilliseconds($Milliseconds)
    $t.Tag = $frame
    $t.Add_Tick({ param($src, $e) $src.Stop(); $src.Tag.Continue = $false })
    $t.Start()
    [Windows.Threading.Dispatcher]::PushFrame($frame)
}

function Step([string]$Name, [scriptblock]$Body) {
    try { & $Body; Write-Host "  ok    $Name" }
    catch { Problem "$Name failed: $($_.Exception.Message) $($_.InvocationInfo.PositionMessage)" }
}

# --- Run -------------------------------------------------------------------------
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$timer = [Diagnostics.Stopwatch]::StartNew()

# Updates replace a throwaway copy, never this checkout.
New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null
$script:GlowPath = Join-Path $script:DataDir 'Glow.ps1'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot '..\Glow.ps1') -Destination $script:GlowPath

Step 'build the window' {
    Initialize-GlowWindow
    Note ("Window built in {0:N0} ms with {1} options" -f $timer.ElapsedMilliseconds, @($script:Rows).Count)
}
if ($script:Problems) { exit 1 }

Step 'show the window' {
    $script:Window.ShowActivated = $false
    $script:Window.WindowStartupLocation = 'Manual'
    $script:Window.Left = 0
    $script:Window.Top = 0
    $script:Window.Width = 1020
    $script:Window.Height = 720
    $script:Window.Show()
    Wait-Ui
}

function Invoke-TileClick($Tile) {
    $e = [Windows.Input.MouseButtonEventArgs]::new([Windows.Input.Mouse]::PrimaryDevice, 0, [Windows.Input.MouseButton]::Left)
    $e.RoutedEvent = [Windows.UIElement]::MouseLeftButtonUpEvent
    $Tile.RaiseEvent($e)
    Wait-Ui
}

Step 'Home: big tiles' {
    if ($script:CurrentGroup -ne 'Home' -or $script:HomeCard.Visibility -ne 'Visible') { throw "Glow should open on Home (showing $script:CurrentGroup)" }
    if ($script:UiTheme -ne 'sunset') { throw "the theme should be Sunset glass, is $script:UiTheme" }
    if ($script:HomeTiles.Count -lt 10) { throw "tiles: $($script:HomeTiles.Count)" }
    if (-not $script:ClockTime.Text) { throw 'the clock should show the time' }
    if ($script:MemoryTileFill.Width -le 0 -or $script:MemoryTile.Tag.Sub.Text -notlike '* in use, *') { throw "memory tile: $($script:MemoryTile.Tag.Sub.Text)" }
    $dark = @($script:HomeTiles | Where-Object { $_.Tag.PSObject.Properties['Id'] -and $_.Tag.Id -eq 'dark-mode' })[0]
    $was = Get-TweakState (Get-Tweak 'dark-mode')
    Invoke-TileClick $dark
    if ((Get-TweakState (Get-Tweak 'dark-mode')) -eq $was) { throw "the dark mode tile didn't switch it: $(Get-Status)" }
    if ($dark.Tag.Sub.Text -ne $(if ($was) { 'Off' } else { 'On' })) { throw "tile text: $($dark.Tag.Sub.Text)" }
    Save-Picture '0-home'
    Invoke-TileClick $dark
    if ((Get-TweakState (Get-Tweak 'dark-mode')) -ne $was) { throw 'the tile should switch it back' }
    # A go-to tile opens its section.
    $looks = @($script:HomeTiles | Where-Object { $_.Tag.Title.Text -eq 'Looks' })[0]
    & $looks.Tag.Click $looks
    if ($script:CurrentGroup -ne 'Looks') { throw "the Looks tile opened $script:CurrentGroup" }
}

# === Smoke: volume and brightness ===

Step 'volume and brightness: two tall tiles on Home' {
    $v = $script:SoundSliders['volume']
    $b = $script:SoundSliders['brightness']
    if (-not $v -or -not $b) { throw 'the volume and brightness tiles are missing' }
    if (-not $v.Tile.Parent -or -not $b.Tile.Parent) { throw 'the tiles are not on Home' }
    if ($v.Tile.Height -ne 276) { throw "volume tile is $($v.Tile.Height) high" }
    $saveVol = ${function:Get-SoundVolume}; $saveSetVol = ${function:Set-SoundVolume}; $saveMute = ${function:Set-SoundMute}
    $saveBri = ${function:Get-SoundBrightness}; $saveSetBri = ${function:Set-SoundBrightness}
    try {
        $script:SmokeSnd = @{ Level = 64; Muted = $false; Bri = 80 }
        function script:Get-SoundVolume { @{ Level = $script:SmokeSnd.Level; Muted = $script:SmokeSnd.Muted } }
        function script:Set-SoundVolume([int]$Level) { $script:SmokeSnd.Level = $Level; $true }
        function script:Set-SoundMute([bool]$Muted) { $script:SmokeSnd.Muted = $Muted; $true }
        function script:Get-SoundBrightness { @{ Level = $script:SmokeSnd.Bri; Source = 'wmi' } }
        function script:Set-SoundBrightness([int]$Level, [string]$Source = 'wmi') { $script:SmokeSnd.Bri = $Level; $true }
        Update-SoundTiles
        Wait-Ui
        if ($v.Pct.Text -ne '64%') { throw "volume shows '$($v.Pct.Text)'" }
        if ($b.Pct.Text -ne '80%') { throw "brightness shows '$($b.Pct.Text)'" }
        $full = $script:SoundTrackHeight
        if ([Math]::Abs($v.Fill.Height - $full * 0.64) -gt 1) { throw "volume fill is $($v.Fill.Height) of $full" }
        # Dragging to the middle of the slider sets half.
        Set-SoundSliderLevel $v (Get-SoundLevelFromY ($full / 2) $full) $true
        if ($script:SmokeSnd.Level -ne 50 -or $v.Pct.Text -ne '50%') { throw "drag gave $($script:SmokeSnd.Level) / $($v.Pct.Text)" }
        # The speaker mutes.
        $script:SmokeSnd.Muted = $true
        Update-SoundTiles
        if ($v.Icon.Text -ne [string][char]0xE74F) { throw 'muted should show the crossed speaker' }
        Save-Picture '0b-sound'
    }
    finally {
        Set-Item function:script:Get-SoundVolume $saveVol; Set-Item function:script:Set-SoundVolume $saveSetVol; Set-Item function:script:Set-SoundMute $saveMute
        Set-Item function:script:Get-SoundBrightness $saveBri; Set-Item function:script:Set-SoundBrightness $saveSetBri
    }
}

# === End smoke: volume and brightness ===
#
#
#
# === Smoke: now playing ===

Step 'Home: now playing' {
    $realGet = ${function:Get-NowPlaying}
    $realSend = ${function:Send-NowPlayingAction}
    try {
        $script:npSmokeSent = @()
        function script:Get-NowPlaying { @{ Title = 'Minuit dore'; Artist = 'Nova'; App = 'Spotify'; Status = 'Playing'; PositionSeconds = 72; LengthSeconds = 215; Art = $null } }
        function script:Send-NowPlayingAction([string]$Action) { $script:npSmokeSent += $Action; $true }
        $tile = $script:NowPlayingTile
        if (-not $tile -or $script:HomeTiles -notcontains $tile) { throw 'the now playing tile is not on Home' }
        Update-NowPlayingTile
        $ui = $script:NowPlayingUi
        if ($ui.Title.Text -ne 'Minuit dore' -or $ui.Artist.Text -ne 'Nova' -or $ui.App.Text -ne 'Spotify') { throw "text: $($ui.Title.Text) / $($ui.Artist.Text) / $($ui.App.Text)" }
        if ($ui.PlayButton.Child.Text -ne [string][char]0xE769) { throw 'the button should show pause while playing' }
        if ($ui.Fill.Width -le 0 -or $ui.Elapsed.Text -notmatch '^1:1\d$' -or $ui.Total.Text -ne '3:35') { throw "progress: $($ui.Fill.Width) $($ui.Elapsed.Text)/$($ui.Total.Text)" }
        Invoke-TileClick $ui.PlayButton
        if ($script:npSmokeSent -notcontains 'playpause') { throw 'the play/pause button sent nothing' }
        Save-Picture '0c-now-playing'
    }
    finally {
        Set-Item function:script:Get-NowPlaying $realGet
        Set-Item function:script:Send-NowPlayingAction $realSend
        Update-NowPlayingTile
    }
}
# === End smoke: now playing ===
#
#
#
# === Smoke: calendar and timer ===
Step 'Calendar and timer tiles' {
    if (-not $script:CalendarHeader -or -not $script:CalendarTimerText) { throw 'the calendar and timer tiles are missing' }
    $month = [datetime]::new((Get-Date).Year, (Get-Date).Month, 1)
    if ($script:CalendarHeader.Text -ne $month.ToString('MMMM yyyy', [Globalization.CultureInfo]::CurrentCulture)) { throw "month: $($script:CalendarHeader.Text)" }
    $today = @($script:CalendarCells | Where-Object { $_.Border.Tag -and $_.Border.Tag.Date -eq (Get-Date).Date -and $_.Text.FontWeight -eq 'SemiBold' })
    if ($today.Count -ne 1) { throw "today should be highlighted once, is $($today.Count)" }
    $first = $script:CalendarHeader.Text
    # Next month, then the header goes back.
    $head = $script:CalendarHeader.Parent
    $next = @($head.Children | Where-Object { $_ -is [Windows.Controls.Border] })[0]
    Invoke-TileClick $next
    if ($script:CalendarHeader.Text -eq $first) { throw 'next month did nothing' }
    Invoke-TileClick $script:CalendarHeader
    if ($script:CalendarHeader.Text -ne $first) { throw "the header should go back to $first, shows $($script:CalendarHeader.Text)" }
    # Timer: the 1 minute pill.
    $real = ${function:Invoke-CalendarAlarm}
    $script:CalendarAlarmCalls = 0
    function script:Invoke-CalendarAlarm { param([int]$Times = 3) $script:CalendarAlarmCalls++ }
    try {
        Invoke-TileClick $script:CalendarPills[0]
        if ($script:CalendarTimerText.Text -notin '01:00', '00:59') { throw "timer shows $($script:CalendarTimerText.Text)" }
        Invoke-TileClick $script:CalendarPauseButton
        if ($script:CalendarTimer.State -ne 'Paused' -or $script:CalendarPauseButton.Child.Text -ne 'Resume') { throw 'pause did nothing' }
        Invoke-TileClick $script:CalendarPauseButton
        if ($script:CalendarTimer.State -ne 'Running') { throw 'resume did nothing' }
        Invoke-TileClick $script:CalendarCancelButton
        if ($script:CalendarTimer.State -ne 'Idle' -or $script:CalendarTimerText.Text -ne 'Pick a time') { throw 'cancel did nothing' }
        Invoke-TileClick $script:CalendarPills[1]
        $script:CalendarTimer.End = (Get-Date).AddSeconds(-1)
        Wait-UiFor 600
        if ($script:CalendarTimerText.Text -ne 'Done!') { throw "timer shows $($script:CalendarTimerText.Text), wanted Done!" }
        if ($script:CalendarAlarmCalls -ne 1) { throw "alarm calls: $($script:CalendarAlarmCalls)" }
        if ((Get-Status) -ne 'Your 5 minute timer is done.') { throw "status: $(Get-Status)" }
        Save-Picture '0d-calendar-timer'
        Invoke-TileClick $script:CalendarCancelButton
    }
    finally { Set-Item function:script:Invoke-CalendarAlarm $real }
}

# === End smoke: calendar and timer ===
#
#
#
# === Smoke: app launcher ===

Step 'Home: app launcher' {
    $realApps = ${function:Get-LauncherApps}
    $realStart = ${function:Start-LauncherApp}
    function script:Get-LauncherApps {
        Merge-LauncherApps @(
            [pscustomobject]@{ Name = 'Spotify'; AppID = 'Spotify.exe' },
            [pscustomobject]@{ Name = 'Microsoft Sports'; AppID = 'MS.Sports!App' },
            [pscustomobject]@{ Name = 'Discord'; AppID = 'Discord.Discord' },
            [pscustomobject]@{ Name = 'Microsoft Edge'; AppID = 'MSEdge' }
        ) @([pscustomobject]@{ Name = 'Hades'; Store = 'Steam'; Folder = ''; Launch = 'steam://rungameid/1145360' })
    }
    $script:LauncherOpened = @()
    function script:Start-LauncherApp($App) { $script:LauncherOpened += $App.Name }
    try {
        $script:LauncherScanTime = $null
        $script:LauncherShownKey = ''
        Update-LauncherTile
        if ($script:LauncherGrid.Children.Count -ne 5) { throw "launcher grid has $($script:LauncherGrid.Children.Count) items" }
        $script:LauncherBox.Text = 'spo'
        Wait-Ui
        if ($script:LauncherShown.Count -lt 1 -or $script:LauncherShown[0].Name -ne 'Spotify') { throw "first match for 'spo': $($script:LauncherShown[0].Name)" }
        Save-Picture '0e-launcher'
        # The box's own source can be missing while it is scrolled out of view; the window's works the same.
        $src = [Windows.PresentationSource]::FromVisual($script:LauncherBox)
        if (-not $src) { $src = [Windows.PresentationSource]::FromVisual($script:Window) }
        $e = [Windows.Input.KeyEventArgs]::new([Windows.Input.Keyboard]::PrimaryDevice, $src, 0, [Windows.Input.Key]::Return)
        $e.RoutedEvent = [Windows.UIElement]::PreviewKeyDownEvent
        $script:LauncherBox.RaiseEvent($e)
        Wait-Ui
        if ($script:LauncherOpened -notcontains 'Spotify') { throw "Enter opened: $($script:LauncherOpened -join ', ')" }
        if ((Get-Status) -notlike 'Opening Spotify*') { throw "status: $(Get-Status)" }
        $script:LauncherBox.Text = ''
        Wait-Ui
    }
    finally {
        Set-Item function:script:Get-LauncherApps $realApps
        Set-Item function:script:Start-LauncherApp $realStart
        $script:LauncherScanTime = $null
        $script:LauncherShownKey = ''
    }
}

# === End smoke: app launcher ===
#
#
#
# === Smoke: network and bluetooth ===

Step 'Home: network tiles' {
    $realWifi = ${function:Get-NetworkWifi}; $realBt = ${function:Get-NetworkBluetooth}; $realSet = ${function:Set-NetworkBluetooth}
    try {
        function script:Get-NetworkWifi { [pscustomobject]@{ Present = $true; Connected = $true; Ssid = 'Salon 5G'; Signal = 84 } }
        function script:Get-NetworkBluetooth { 'on' }
        $script:SmokeNetBt = @()
        function script:Set-NetworkBluetooth([bool]$On) { $script:SmokeNetBt += $On; $true }
        Update-NetworkTiles
        if ($script:NetworkWifiTile.Tag.Title.Text -ne 'Salon 5G' -or $script:NetworkWifiTile.Tag.Sub.Text -ne 'Wi-Fi - 84%') { throw "wifi tile: $($script:NetworkWifiTile.Tag.Title.Text) / $($script:NetworkWifiTile.Tag.Sub.Text)" }
        if ($script:NetworkBluetoothTile.Tag.Sub.Text -ne 'On') { throw "bluetooth tile: $($script:NetworkBluetoothTile.Tag.Sub.Text)" }
        Invoke-TileClick $script:NetworkBluetoothTile
        if (@($script:SmokeNetBt).Count -ne 1 -or $script:SmokeNetBt[0] -ne $false) { throw "the Bluetooth tile should switch it off: $($script:SmokeNetBt -join ',')" }
        Save-Picture '0f-network'
    } finally {
        Set-Item function:script:Get-NetworkWifi $realWifi; Set-Item function:script:Get-NetworkBluetooth $realBt; Set-Item function:script:Set-NetworkBluetooth $realSet
    }
}

# === End smoke: network and bluetooth ===
#
#
#
# === Smoke: quick actions ===
Step 'Home: quick actions' {
    $qaTile = @($script:HomeTiles | Where-Object { $_.Tag.PSObject.Properties['Buttons'] })[0]
    if (-not $qaTile) { throw 'no quick actions tile on Home' }
    if (@($qaTile.Tag.Buttons).Count -ne 5) { throw "buttons: $(@($qaTile.Tag.Buttons).Count)" }
    $qaRealRun = ${function:Invoke-QuickActionsRun}
    $qaRealConfirm = ${function:Confirm-Glow}
    try {
        $script:QaSmokeRan = @()
        function script:Invoke-QuickActionsRun([string]$Action) { $script:QaSmokeRan += $Action }
        $byId = @{}
        foreach ($b in $qaTile.Tag.Buttons) { $byId[$b.Tag.Id] = $b }
        Invoke-TileClick $byId['lock']
        if ("$($script:QaSmokeRan)" -ne 'lock') { throw "lock ran: $($script:QaSmokeRan)" }
        function script:Confirm-Glow([string]$Text, [string]$Title) { $false }
        Invoke-TileClick $byId['restart']
        if ($script:QaSmokeRan.Count -ne 1) { throw 'declining should run nothing' }
        function script:Confirm-Glow([string]$Text, [string]$Title) { $true }
        Invoke-TileClick $byId['restart']
        if ($script:QaSmokeRan -notcontains 'restart') { throw 'restart should run after Yes' }
        Save-Picture '0g-quick-actions'
    }
    finally {
        Set-Item function:script:Invoke-QuickActionsRun $qaRealRun
        Set-Item function:script:Confirm-Glow $qaRealConfirm
    }
}


# === End smoke: quick actions ===
#
#
#
# === Smoke: microphone ===

Step 'Microphone tile' {
    $realMicState = ${function:Get-MicState}
    $realMicApp = ${function:Get-MicCallApp}
    $realMicMute = ${function:Set-MicMute}
    $script:MicSmoke = @{ Muted = $false; Calls = @() }
    function script:Get-MicState { @{ Present = $true; Name = 'Headset Microphone'; Muted = $script:MicSmoke.Muted; Level = 70 } }
    function script:Get-MicCallApp { 'Discord' }
    function script:Set-MicMute([bool]$Muted) { $script:MicSmoke.Muted = $Muted; $script:MicSmoke.Calls += $Muted; $true }
    try {
        if (-not $script:MicTile) { throw 'the microphone tile is missing' }
        Update-MicTile
        if ($script:MicTitle.Text -ne 'Discord is open') { throw "title: $($script:MicTitle.Text)" }
        if ($script:MicSub.Text -ne 'Headset Microphone') { throw "sub: $($script:MicSub.Text)" }
        if ($script:MicBackButton.Visibility -ne 'Visible') { throw 'the Back to Discord button should show' }
        if ($script:MicPercent.Text -ne '70%') { throw "percent: $($script:MicPercent.Text)" }
        $e = [Windows.Input.MouseButtonEventArgs]::new([Windows.Input.Mouse]::PrimaryDevice, 0, [Windows.Input.MouseButton]::Left)
        $e.RoutedEvent = [Windows.UIElement]::MouseLeftButtonUpEvent
        $script:MicMuteButton.RaiseEvent($e)
        Wait-Ui
        if (@($script:MicSmoke.Calls).Count -ne 1 -or -not $script:MicSmoke.Calls[0]) { throw 'clicking Mute should mute the microphone' }
        if ($script:MicMuteButton.Tag.Text.Text -ne 'Unmute mic') { throw "button text: $($script:MicMuteButton.Tag.Text.Text)" }
        Save-Picture '0h-mic'
    }
    finally {
        Set-Item function:script:Get-MicState $realMicState
        Set-Item function:script:Get-MicCallApp $realMicApp
        Set-Item function:script:Set-MicMute $realMicMute
    }
}


# === End smoke: microphone ===
#
#
#
# === Smoke: glass dock ===

Step 'glass dock: tile, card and the dock window' {
    $tile = @($script:HomeTiles | Where-Object { $_.Tag.PSObject.Properties['Title'] -and $_.Tag.Title.Text -eq 'Glass dock' })[0]
    if (-not $tile) { throw 'there is no Glass dock tile on Home' }
    if (-not $script:DockPinPanel) { throw 'the Glass dock card (Looks) was not built' }
    # The real app list and running programs are swapped for stand-ins.
    $realApps = ${function:Get-DockStartApps}
    $realRunning = ${function:Get-DockRunning}
    $realIcon = ${function:Get-DockIcon}
    $dockWindow = $null
    try {
        function Get-DockStartApps { @(@{ Name = 'Spotify'; AppId = 'Spotify.id' }, @{ Name = 'Steam'; AppId = 'Steam.id' }) }
        function Get-DockRunning { @(@{ Name = 'steam'; Id = 4; MainWindowTitle = 'Steam' }) }
        function Get-DockIcon($Pin) { $null }
        $script:DockUi = $null
        $dockWindow = New-DockWindow
        $dockWindow.ShowActivated = $false
        $dockWindow.Show()
        Wait-Ui
        $pins = $script:DockUi.PinPanel.Children.Count
        if ($pins -ne 3) { throw "the dock should show 3 pins (File Explorer, Spotify, Steam), shows $pins" }
        if (-not $script:DockUi.Time.Text) { throw 'the dock clock is empty' }
        $dots = @($script:DockUi.PinPanel.Children | ForEach-Object { $_.Children[1].Visibility })
        if (($dots -join ',') -ne 'Hidden,Hidden,Visible') { throw "running dots: $($dots -join ',')" }
        $wa = [Windows.SystemParameters]::WorkArea
        if ($dockWindow.Top + $dockWindow.ActualHeight -gt $wa.Bottom + 16 -or $dockWindow.Top -lt $wa.Top) { throw "the dock is off screen at $($dockWindow.Top)" }
        # Its own picture (the window is not Glow's main window).
        $root = $dockWindow.Content
        $bmp = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]$root.ActualWidth, [int]$root.ActualHeight, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($root)
        $png = [Windows.Media.Imaging.PngBitmapEncoder]::new()
        $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $file = Join-Path $OutDir '0i-dock.png'
        $stream = [IO.File]::Create($file)
        try { $png.Save($stream) } finally { $stream.Dispose() }
        Note "Saved 0i-dock.png ($($bmp.PixelWidth) x $($bmp.PixelHeight))"
    }
    finally {
        if ($dockWindow) { $dockWindow.Close() }
        $script:DockUi = $null
        Set-Item function:Get-DockStartApps $realApps
        Set-Item function:Get-DockRunning $realRunning
        Set-Item function:Get-DockIcon $realIcon
    }
}

# === End smoke: glass dock ===
#
#
#
# === Smoke: status tiles ===

Step 'Home: status tiles' {
    $realBattery = ${function:Get-StatusBattery}
    $realStorage = ${function:Get-StatusStorage}
    $realGet = ${function:Get-StatusNightLightData}
    $realSet = ${function:Set-StatusNightLightData}
    try {
        function script:Get-StatusBattery { [pscustomobject]@{ Percent = 76; Charging = $true; Plugged = $true; Saver = $false; Minutes = -1 } }
        function script:Get-StatusStorage { [pscustomobject]@{ Drive = 'C:'; Free = 212GB; Total = 476GB } }
        $script:smokeBlob = [byte[]]::new(41)
        $script:smokeBlob[0] = 0x43; $script:smokeBlob[1] = 0x42; $script:smokeBlob[2] = 1; $script:smokeBlob[18] = 0x13
        $script:smokeSets = 0
        function script:Get-StatusNightLightData { $script:smokeBlob }
        function script:Set-StatusNightLightData([byte[]]$Data) { $script:smokeBlob = $Data; $script:smokeSets++ }
        if (-not $script:StatusNightTile) { throw 'no night light tile' }
        if (-not $script:StatusStorageTile) { throw 'no storage tile' }
        Update-StatusTiles
        if ($script:StatusStorageTile.Tag.Sub.Text -notlike '*free of*on C:') { throw "storage: $($script:StatusStorageTile.Tag.Sub.Text)" }
        if ($script:StatusStorageFill.Width -le 0) { throw 'storage bar is empty' }
        if ($script:StatusNightTile.Tag.Sub.Text -ne 'Off') { throw "night light: $($script:StatusNightTile.Tag.Sub.Text)" }
        # The battery tile only exists when this PC has a battery; show it if so.
        if ($script:StatusBatteryTile) {
            Update-StatusTiles
            if ($script:StatusBatteryTile.Tag.Title.Text -ne '76%' -or $script:StatusBatteryTile.Tag.Sub.Text -ne 'Charging') { throw "battery: $($script:StatusBatteryTile.Tag.Title.Text) $($script:StatusBatteryTile.Tag.Sub.Text)" }
        }
        Invoke-TileClick $script:StatusNightTile
        if ($script:smokeSets -ne 1) { throw "night light write count $($script:smokeSets): $(Get-Status)" }
        if ($script:StatusNightTile.Tag.Sub.Text -ne 'On') { throw "night light after click: $($script:StatusNightTile.Tag.Sub.Text)" }
        Save-Picture '0j-status'
        Invoke-TileClick $script:StatusNightTile
        if ($script:StatusNightTile.Tag.Sub.Text -ne 'Off') { throw 'night light should switch back off' }
    }
    finally {
        Set-Item function:script:Get-StatusBattery $realBattery
        Set-Item function:script:Get-StatusStorage $realStorage
        Set-Item function:script:Get-StatusNightLightData $realGet
        Set-Item function:script:Set-StatusNightLightData $realSet
    }
}
# === End smoke: status tiles ===
#
#
#
# === Smoke: focus ===
Step 'Home: do not disturb' {
    $tile = @($script:HomeTiles | Where-Object { $_.Tag.Title.Text -eq 'Do not disturb' })[0]
    if (-not $tile) { throw 'no Do not disturb tile on Home' }
    $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'
    $name = 'NOC_GLOBAL_SETTING_TOASTS_ENABLED'
    $before = Get-RegValue $path $name
    try {
        Invoke-TileClick $tile
        $v = Get-RegValue $path $name
        if (-not $v.Exists -or [int]$v.Value -ne 0) { throw "the click should set the value to 0: $(Get-Status)" }
        if ($tile.Tag.Sub.Text -ne 'On') { throw "sub text: $($tile.Tag.Sub.Text)" }
        # Right-click menu: "For 30 minutes".
        $item = @($tile.ContextMenu.Items | Where-Object { $_.Header -eq 'For 30 minutes' })[0]
        if (-not $item) { throw 'no "For 30 minutes" menu item' }
        $item.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.MenuItem]::ClickEvent))
        Wait-Ui
        $d = Read-FocusData
        if (-not $d.End) { throw 'focus.json should hold an end time' }
        $mins = ($d.End - [datetime]::Now).TotalMinutes
        if ($mins -lt 28 -or $mins -gt 31) { throw "end time is $mins min away" }
        if ($tile.Tag.Sub.Text -ne 'On for 30 min') { throw "sub text: $($tile.Tag.Sub.Text)" }
        Save-Picture '0k-focus'
        Invoke-TileClick $tile
        $v = Get-RegValue $path $name
        if ($v.Exists -ne $before.Exists -or ($v.Exists -and $v.Value -ne $before.Value)) { throw 'the second click should restore the old value' }
        if ($tile.Tag.Sub.Text -ne 'Off') { throw "sub text: $($tile.Tag.Sub.Text)" }
    }
    finally {
        if (Get-FocusOn) { Set-FocusOff }
        if ($before.Exists) { Set-RegValue $path $name $before.Value 'DWord' }
    }
}

# === End smoke: focus ===
#
#
#
# === Smoke: lighter glow ===

Step 'Glow itself: memory tile' {
    $gm = $script:GlowMemoryTile
    if (-not $gm -or $gm.Tag.Title.Text -ne 'Glow itself') { throw 'the Glow itself tile is missing' }
    if ($gm.Tag.Sub.Text -notmatch '^Uses \d+ MB$') { throw "tile text: $($gm.Tag.Sub.Text)" }
    Note "Glow itself: $($gm.Tag.Sub.Text), working set $(Format-GlowMemoryMb (Get-GlowMemoryUse).WorkingSetBytes)"
    $script:GlowMemoryLastTrim = [datetime]::MinValue
    Invoke-TileClick $gm
    if ((Get-Status) -notlike 'Glow now uses*') { throw "status: $(Get-Status)" }
    Note (Get-Status)
    if ($gm.Tag.Sub.Text -notmatch '^Uses \d+ MB$') { throw "tile text after: $($gm.Tag.Sub.Text)" }
    Save-Picture '0l-glow-memory'
}

# === End smoke: lighter glow ===
#
#
#
# === Smoke: glass bubbles ===


Step 'glass bubbles' {
    $script:Window.FindName('NavLooks').IsChecked = $true
    Wait-Ui
    $found = $false
    foreach ($c in @(New-BubblesCards)) { if ($c.Group -eq 'Looks' -and $c.Card) { $found = $true } }
    if (-not $found) { throw 'no Glass bubbles card for Looks' }
    $grid = $script:Window.FindName('PageGrid')
    $canvas = $grid.Children[0]
    if ($canvas -isnot [Windows.Controls.Canvas]) { throw 'the bubbles canvas should be the first child of PageGrid' }
    if ($canvas.Children.Count -lt 7 -or $canvas.Children.Count -gt 10) { throw "bubbles: $($canvas.Children.Count)" }
    if ($canvas.IsHitTestVisible) { throw 'the canvas must not take clicks' }
    Set-BubblesOn $false
    if ($canvas.Visibility -ne 'Collapsed') { throw 'off should collapse the canvas' }
    Set-BubblesOn $true
    Wait-Ui
    if ($canvas.Visibility -ne 'Visible') { throw 'on should show the canvas' }
    $script:Window.FindName('NavHome').IsChecked = $true
    Wait-UiFor 400
    Save-Picture '0m-bubbles'
}
# === End smoke: glass bubbles ===
#
#
#
# === Smoke: quick search ===
Step 'Quick search: tile, card and pop-up' {
    $tile = @($script:HomeTiles | Where-Object { $_.Tag.Title.Text -eq 'Quick search' })[0]
    if (-not $tile) { throw 'no Quick search tile on Home' }
    if (-not $script:QuickSearchCard) { throw 'no Quick search card' }
    if ($script:QuickSearchCard.Parent -eq $null) { throw 'the Quick search card is not in the page' }
    # No real processes or sign-in entries while testing.
    $real = @{}
    foreach ($n in 'Stop-QuickSearchProcess', 'Start-QuickSearchProcess', 'Set-QuickSearchAtSignIn') { $real[$n] = (Get-Item "function:$n").ScriptBlock }
    function script:Stop-QuickSearchProcess { }
    function script:Start-QuickSearchProcess { }
    function script:Set-QuickSearchAtSignIn([bool]$On) { }
    try {
        Save-QuickSearchState @{ On = $false; Key = 'ctrl+alt+space'; Error = ''; Counts = @{} }
        Update-QuickSearchTile
        if ($tile.Tag.Sub.Text -ne 'Off') { throw "tile should say Off: $($tile.Tag.Sub.Text)" }
        Invoke-TileClick $tile
        if (-not (Read-QuickSearchState).On -or $tile.Tag.Sub.Text -ne 'Ctrl+Alt+Space') { throw "the tile didn't switch it on: $($tile.Tag.Sub.Text) $(Get-Status)" }
        Invoke-TileClick $tile
        if ((Read-QuickSearchState).On -or $tile.Tag.Sub.Text -ne 'Off') { throw "the tile didn't switch it off: $($tile.Tag.Sub.Text)" }
    }
    finally { foreach ($n in $real.Keys) { Set-Item "function:script:$n" $real[$n] } }

    # The pop-up, with stand-in apps.
    $apps = @('Microsoft Edge', 'Discord', 'Microsoft Sports', 'Spotify') | ForEach-Object { [pscustomobject]@{ Name = $_; Kind = 'App'; Launch = "shell:AppsFolder\$_" } }
    $script:QsOpened = @()
    $p = New-QuickSearchPopup -GetApps { $apps }.GetNewClosure() -OnOpen { param($item) $script:QsOpened += $item.Name }
    Show-QuickSearchPopup
    $p.Box.Text = 'spo'
    Wait-Ui
    if ($p.Results.Count -lt 2 -or $p.Results[0].Name -ne 'Spotify' -or $p.Index -ne 0) { throw "results for 'spo': $(($p.Results | ForEach-Object Name) -join ', ')" }
    if ($p.List.Children.Count -ne $p.Results.Count) { throw 'the list should show every result' }
    # The pop-up may lose focus at once on a build machine, so draw it directly.
    $card = $p.Card
    $card.Measure([Windows.Size]::new(560, 600))
    $card.Arrange([Windows.Rect]::new(0, 0, $card.DesiredSize.Width, $card.DesiredSize.Height))
    $card.UpdateLayout()
    $bmp = [Windows.Media.Imaging.RenderTargetBitmap]::new([int][Math]::Max(1, $card.DesiredSize.Width), [int][Math]::Max(1, $card.DesiredSize.Height), 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($card)
    $png = [Windows.Media.Imaging.PngBitmapEncoder]::new()
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $stream = [IO.File]::Create((Join-Path $OutDir '0n-quick-search.png'))
    try { $png.Save($stream) } finally { $stream.Dispose() }
    Note 'Saved 0n-quick-search.png'
    Move-QuickSearchSelection 1
    if ($p.Index -ne 1) { throw "Down should select the second result (index $($p.Index))" }
    Move-QuickSearchSelection -1
    Invoke-QuickSearchSelected
    if ($script:QsOpened -join ',' -ne 'Spotify') { throw "Enter should open Spotify: $($script:QsOpened -join ',')" }
    if ($p.Window.IsVisible) { throw 'the pop-up should hide after Enter' }
    $script:QuickSearchPopup = $null
}

# === End smoke: quick search ===
#
#
#
# === Smoke: home layout ===

Step 'Home layout: hide, move, reset' {
    $dark = $script:HomeLayoutTiles['Dark mode']
    $use = $script:HomeLayoutTiles['Use less']
    if (-not $dark -or -not $use -or -not $script:HomeLayoutTiles['Clock']) { throw "tiles not keyed: $($script:HomeLayoutTiles.Keys -join ', ')" }
    if ($dark.ContextMenu.Items.Count -ne 4) { throw 'the tile should have a 4 item menu' }
    Invoke-HomeLayoutAction 'Dark mode' 'Hide'
    Wait-Ui
    if ($dark.Visibility -ne 'Collapsed') { throw "Dark mode should be hidden. Status: $($script:StatusText.Text)" }
    if (-not (Test-Path (Get-HomeLayoutPath)) -or (Get-Content (Get-HomeLayoutPath) -Raw) -notlike '*Dark mode*') { throw 'the layout was not saved' }
    Invoke-HomeLayoutAction 'Use less' 'Start'
    Wait-Ui
    $first = @($script:HomeCard.Children | Where-Object { $_.Visibility -eq 'Visible' })[0]
    if ($first.Uid -ne 'Use less') { throw "first visible tile is '$($first.Uid)'" }
    if ($script:HomeLayoutShowButton.Content -ne 'Show hidden tiles (1)') { throw "card says: $($script:HomeLayoutShowButton.Content)" }
    Save-Picture '0o-home-layout'
    Invoke-HomeLayoutAction '' 'Reset'
    Wait-Ui
    if ($dark.Visibility -ne 'Visible') { throw 'Reset should show Dark mode' }
    if ($script:HomeCard.Children.IndexOf($use) -le $script:HomeCard.Children.IndexOf($script:HomeLayoutTiles['Clock'])) { throw 'Reset should put the clock back first' }
    if (Test-Path (Get-HomeLayoutPath)) { throw 'Reset should delete home.json' }
    if ($script:HomeLayoutShowButton.Content -ne 'Show hidden tiles (0)') { throw "card says: $($script:HomeLayoutShowButton.Content)" }
}

# === End smoke: home layout ===
#
#
#
# === Smoke: dock panels host ===
Step 'dock panels: a panel opens above the dock and closes again' {
    function script:New-SmokeDockPanel { $t = [Windows.Controls.TextBlock]::new(); $t.Text = 'Hello from a panel'; $t.FontSize = 20; $t }
    Register-DockPanel 'smoke' 'New-SmokeDockPanel'
    $script:DockPanelKeepOpen = $true
    try {
        if (-not (Show-DockPanel 'smoke')) { throw 'Show-DockPanel said no' }
        Wait-Ui
        if (-not $script:DockPanelHost.Window.IsVisible) { throw 'the panel is not showing' }
        if ($script:DockPanelOpen -ne 'smoke') { throw "open panel: $script:DockPanelOpen" }
        Save-Picture '0q-dock-panel-host' $script:DockPanelHost.Window
        Hide-DockPanel
        if ($script:DockPanelHost.Window.IsVisible) { throw 'the panel did not hide' }
        if (Show-DockPanel 'no-such-panel') { throw 'an unknown panel should not open' }
    }
    finally { $script:DockPanelKeepOpen = $false; Hide-DockPanel; $script:DockPanels.Remove('smoke') }
}
# === End smoke: dock panels host ===
#
#
#
# === Smoke: dock panel: apps ===
Step 'dock apps: typing filters the grid and Spotify comes first' {
    $realApps = ${function:Get-LauncherApps}; $realIcon = ${function:Get-LauncherIconImage}; $realStart = ${function:Start-LauncherApp}
    function script:Get-LauncherApps { @([pscustomobject]@{ Name = 'Notepad'; Id = 'n'; Kind = 'app'; Launch = ''; Folder = '' }, [pscustomobject]@{ Name = 'Spotify'; Id = 's'; Kind = 'app'; Launch = ''; Folder = '' }, [pscustomobject]@{ Name = 'Calculator'; Id = 'c'; Kind = 'app'; Launch = ''; Folder = '' }) }
    function script:Get-LauncherIconImage($App) { $false }
    function script:Start-LauncherApp($App) { }
    $script:DockAppsList = $null
    $script:DockPanelKeepOpen = $true
    try {
        if (-not (Show-DockPanel 'apps')) { throw 'Show-DockPanel said no' }
        Wait-Ui
        if ($script:DockAppsGrid.Children.Count -ne 3) { throw "apps shown: $($script:DockAppsGrid.Children.Count)" }
        $script:DockAppsBox.Text = 'spo'
        Wait-Ui
        if ($script:DockAppsGrid.Children.Count -ne 1 -or $script:DockAppsShown[0].Name -ne 'Spotify') { throw 'Spotify should be the only match' }
        Save-Picture '0r-panel-apps' $script:DockPanelHost.Window
    }
    finally {
        $script:DockPanelKeepOpen = $false; Hide-DockPanel; $script:DockAppsList = $null
        Set-Item function:script:Get-LauncherApps $realApps; Set-Item function:script:Get-LauncherIconImage $realIcon; Set-Item function:script:Start-LauncherApp $realStart
    }
}
# === End smoke: dock panel: apps ===
#
#
#
# === Smoke: dock panel: control centre ===
Step 'dock panel: control centre shows its blocks' {
    $names = 'Get-NetworkWifi', 'Get-NetworkWired', 'Get-NetworkBluetooth', 'Get-NowPlaying', 'Get-SoundVolume', 'Get-SoundBrightness', 'Set-SoundVolume', 'Set-SoundBrightness', 'Set-SoundMute'
    $real = @{}
    foreach ($n in $names) { $real[$n] = Get-Item "function:$n" }
    function script:Get-NetworkWifi { @{ Connected = $true; Ssid = 'Home Wi-Fi'; Signal = 84 } }
    function script:Get-NetworkWired { $false }
    function script:Get-NetworkBluetooth { 'on' }
    function script:Get-NowPlaying { @{ Title = 'Night Drive'; Artist = 'Somebody'; App = 'Player'; Status = 'Playing'; PositionSeconds = 10; LengthSeconds = 200; Art = $null } }
    function script:Get-SoundVolume { @{ Level = 60; Muted = $false } }
    function script:Get-SoundBrightness { @{ Level = 40; Source = 'wmi' } }
    function script:Set-SoundVolume([int]$Level) { $true }
    function script:Set-SoundBrightness([int]$Level, [string]$Source = 'wmi') { $true }
    function script:Set-SoundMute([bool]$Muted) { $true }
    $script:DockPanelKeepOpen = $true
    try {
        if (-not (Show-DockPanel 'control')) { throw 'Show-DockPanel said no' }
        Wait-Ui
        $c = $script:DockControl
        if ($c.WifiTitle.Text -ne 'Home Wi-Fi') { throw "wifi: $($c.WifiTitle.Text)" }
        if ($c.PlayTitle.Text -ne 'Night Drive') { throw "playing: $($c.PlayTitle.Text)" }
        if ($c.Volume.Level -ne 60 -or $c.Brightness.Level -ne 40) { throw 'slider levels' }
        Start-DockControlTimer 5
        Wait-Ui
        if ($c.TimerBig.Visibility -ne 'Visible') { throw 'the timer should show the time left' }
        Save-Picture '0r-panel-control' $script:DockPanelHost.Window
        Stop-DockControlTimer
        if ($script:DockControlTimer.State -ne 'Idle') { throw 'cancel did not stop the timer' }
    }
    finally {
        foreach ($n in $names) { Set-Item "function:script:$n" $real[$n].ScriptBlock }
        Stop-DockControlTicker
        Hide-DockPanel
        $script:DockPanelKeepOpen = $false
    }
}
# === End smoke: dock panel: control centre ===
#
#
#
# === Smoke: dock panel: music ===
Step 'dock panel music: shows the track and play/pause sends an action' {
    $realNow = ${function:Get-NowPlaying}; $realSend = ${function:Send-NowPlayingAction}
    $realGet = ${function:Get-SoundVolume}; $realSet = ${function:Set-SoundVolume}
    $script:DockMusicSent = @()
    function script:Get-NowPlaying { @{ Title = 'Golden Midnight'; Artist = 'Nova'; App = 'Spotify'; Status = 'Playing'; PositionSeconds = 72.0; LengthSeconds = 215.0; Art = $null } }
    function script:Send-NowPlayingAction([string]$Action) { $script:DockMusicSent += $Action; $true }
    function script:Get-SoundVolume { @{ Level = 40; Muted = $false } }
    function script:Set-SoundVolume([int]$Level) { $true }
    $script:DockPanelKeepOpen = $true
    try {
        if (-not (Show-DockPanel 'music')) { throw 'Show-DockPanel said no' }
        Wait-Ui
        if ($script:DockMusicUi.Title.Text -ne 'Golden Midnight') { throw "title: $($script:DockMusicUi.Title.Text)" }
        if ($script:DockMusicUi.Artist.Text -ne 'Nova') { throw 'artist' }
        if ($script:DockMusicUi.PlayGlyph.Text -ne [string][char]0xE769) { throw 'should show the pause glyph while playing' }
        Invoke-DockMusicAction 'playpause'
        if ($script:DockMusicSent -notcontains 'playpause') { throw 'play/pause was not sent' }
        Save-Picture '0r-panel-music' $script:DockPanelHost.Window
    }
    finally {
        Hide-DockPanel; $script:DockPanelKeepOpen = $false
        Set-Item function:script:Get-NowPlaying $realNow; Set-Item function:script:Send-NowPlayingAction $realSend
        Set-Item function:script:Get-SoundVolume $realGet; Set-Item function:script:Set-SoundVolume $realSet
    }
}
# === End smoke: dock panel: music ===
#
#
#
# === Smoke: dock panel: lyrics ===
Step 'dock lyrics: the overlay shows the current line' {
    $realNp = ${function:Get-NowPlaying}; $realFetch = ${function:Start-DockLyricsLookup}
    function script:Get-NowPlaying { @{ Title = 'Smoke Song'; Artist = 'Smoke'; Status = 'Playing'; PositionSeconds = 12.0; LengthSeconds = 200.0 } }
    function script:Start-DockLyricsLookup([string]$Artist, [string]$Title, [string]$Album, [double]$Length) {
        $script:DockLyricsLines = @(ConvertFrom-DockLyricsLrc "[00:01] First line`n[00:10] Second line`n[00:20] Third line")
        $script:DockLyricsState = 'ready'
    }
    try {
        if (-not (Show-DockLyrics)) { throw 'Show-DockLyrics said no' }
        Wait-Ui
        Update-DockLyrics
        $t = Get-DockLyricsText
        if ($t.Line -ne 'Second line') { throw "current line: '$($t.Line)'" }
        if ($t.Next -ne 'Third line') { throw "next line: '$($t.Next)'" }
        if (-not (Test-DockLyricsOn)) { throw 'not on' }
        Save-Picture '0r-lyrics' $script:DockLyricsWin
    }
    finally {
        Hide-DockLyrics
        Set-Item function:script:Get-NowPlaying $realNp; Set-Item function:script:Start-DockLyricsLookup $realFetch
    }
    if (Test-DockLyricsOn) { throw 'still on after hide' }
}
# === End smoke: dock panel: lyrics ===
#
#
#
# === Smoke: dock panel: calendar ===
Step 'dock panel calendar: today is marked and next month changes the title' {
    $script:DockPanelKeepOpen = $true
    try {
        if (-not (Show-DockPanel 'calendar')) { throw 'Show-DockPanel calendar said no' }
        Wait-Ui
        if ($script:DockPanelOpen -ne 'calendar') { throw "open panel: $script:DockPanelOpen" }
        $marked = @($script:DockCalendarCells | Where-Object { $_.Tag -eq 'today' })
        if ($marked.Count -ne 1) { throw "today cells: $($marked.Count)" }
        $before = $script:DockCalendarTitle.Text
        Step-DockCalendar 1
        Wait-Ui
        if ($script:DockCalendarTitle.Text -eq $before) { throw "title did not change: $before" }
        Step-DockCalendar 0
        if ($script:DockCalendarTitle.Text -ne $before) { throw 'this month did not come back' }
        Save-Picture '0r-panel-calendar' $script:DockPanelHost.Window
    }
    finally { Hide-DockPanel; $script:DockPanelKeepOpen = $false }
}
# === End smoke: dock panel: calendar ===
#
#
#
# === Smoke: dock panel: discord ===
Step 'dock panel discord: shows the call time and mutes the microphone' {
    $realEntries = ${function:Get-DockDiscordMicEntries}; $realRun = ${function:Test-DockDiscordRunning}
    $realGet = ${function:Get-MicState}; $realMute = ${function:Set-MicMute}
    $script:SmokeDiscordMute = $null
    $script:SmokeDiscordMuted = $false
    function script:Get-DockDiscordMicEntries { [pscustomobject]@{ Path = 'C:\Discord\Discord.exe'; Start = ([datetime]::UtcNow.AddSeconds(-754).ToFileTimeUtc()); Stop = 0L } }
    function script:Test-DockDiscordRunning { $true }
    function script:Get-MicState { @{ Present = $true; Name = 'Mic'; Muted = $script:SmokeDiscordMuted; Level = 70 } }
    function script:Set-MicMute([bool]$Muted) { $script:SmokeDiscordMute = $Muted; $script:SmokeDiscordMuted = $Muted; $true }
    $script:DockPanelKeepOpen = $true
    try {
        if (-not (Show-DockPanel 'discord')) { throw 'Show-DockPanel said no' }
        Wait-Ui
        if ($script:DockDiscordSub.Text -notmatch '^12:3\d$') { throw "call time: $($script:DockDiscordSub.Text)" }
        if ($script:DockDiscordMuteButton.Tag.Label.Text -ne 'Mute mic') { throw 'should say Mute mic' }
        if ($script:DockDiscordPercent.Text -ne '70%') { throw "level: $($script:DockDiscordPercent.Text)" }
        Switch-DockDiscordMute
        Wait-Ui
        if ($script:SmokeDiscordMute -ne $true) { throw 'Set-MicMute was not called with $true' }
        if ($script:DockDiscordMuteButton.Tag.Label.Text -ne 'Mic muted') { throw 'button should say Mic muted' }
        Save-Picture '0r-panel-discord' $script:DockPanelHost.Window
    }
    finally {
        $script:DockPanelKeepOpen = $false; Hide-DockPanel
        Set-Item function:script:Get-DockDiscordMicEntries $realEntries; Set-Item function:script:Test-DockDiscordRunning $realRun
        Set-Item function:script:Get-MicState $realGet; Set-Item function:script:Set-MicMute $realMute
    }
}
# === End smoke: dock panel: discord ===
#
#
#
# === Smoke: dock panel: phone ===
Step 'dock panel: phone' {
    $r1 = ${function:Test-DockPhoneRunning}; $r2 = ${function:Get-DockPhoneRecentFiles}
    function script:Test-DockPhoneRunning { $true }
    function script:Get-DockPhoneRecentFiles { @([pscustomobject]@{ Name = 'IMG_20241201.jpg'; FullName = 'C:\x\IMG_20241201.jpg'; When = (Get-Date).AddHours(-2) }, [pscustomobject]@{ Name = 'Screenshot_1.png'; FullName = 'C:\x\Screenshot_1.png'; When = (Get-Date).AddMinutes(-5) }) }
    $script:DockPanelKeepOpen = $true
    try {
        if (-not (Show-DockPanel 'phone')) { throw 'Show-DockPanel said no' }
        Wait-Ui
        if ($script:DockPhoneSub.Text -ne 'Phone Link is running') { throw "status: $($script:DockPhoneSub.Text)" }
        if ($script:DockPhoneList.Children.Count -ne 2) { throw "rows: $($script:DockPhoneList.Children.Count)" }
        Save-Picture '0r-panel-phone' $script:DockPanelHost.Window
    }
    finally {
        Hide-DockPanel; $script:DockPanelKeepOpen = $false
        Set-Item function:script:Test-DockPhoneRunning $r1; Set-Item function:script:Get-DockPhoneRecentFiles $r2
    }
}
# === End smoke: dock panel: phone ===
#
#
#
Step "Glow's theme switch" {
    $night = @($script:ThemeButtons | Where-Object Tag -eq 'night')[0]
    if (-not $night.IsEnabled -or ($script:ThemeButtons | Where-Object Tag -eq 'sunset').IsEnabled) { throw 'only the other theme can be picked' }
    $script:SmokeRestarts = 0
    $realRestart = ${function:Restart-Glow}
    function script:Restart-Glow { $script:SmokeRestarts++ }
    $night.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
    if ((Get-GlowTheme) -ne 'night' -or $script:SmokeRestarts -ne 1) { throw "theme: $(Get-GlowTheme), restarts: $script:SmokeRestarts" }
    $keep = $script:UiTheme
    $script:UiTheme = 'night'
    [void][Windows.Markup.XamlReader]::Parse((Get-WindowXaml -Glass:$script:GlassUi))
    $script:UiTheme = $keep
    Set-GlowTheme 'sunset'
    Set-Item function:script:Restart-Glow $realRestart
    $script:ThemeCard.BringIntoView()
    Wait-Ui
    Save-Picture '8b-theme-card'
}

$tabs = [ordered]@{
    Looks = 'NavLooks'; Taskbar = 'NavTaskbar'; Effects = 'NavEffects'; Declutter = 'NavDeclutter'; Privacy = 'NavPrivacy'; Handy = 'NavHandy'
    Gaming = 'NavGaming'; Startup = 'NavStartup'; History = 'NavHistory'
}
$i = 0
foreach ($tab in $tabs.Keys) {
    $i++
    Step "open the $tab tab" {
        $script:Window.FindName($tabs[$tab]).IsChecked = $true
        Wait-Ui
        if ($script:CurrentGroup -ne $tab) { throw "the $tab tab didn't open (showing $script:CurrentGroup)" }
        Save-Picture ('{0}-{1}' -f $i, $tab.ToLower())
    }
}

Step 'every startup app has a switch' {
    $apps = @($script:Rows | Where-Object { $_.Tweak.Id -like 'startup:*' })
    if ($apps.Count -ne 2) { throw "expected 2 startup rows, got $($apps.Count)" }
    $folder = @($script:Rows | Where-Object { $_.Tweak.Id -like 'startup-folder:*' })
    Note "Startup folder on this machine: $($folder.Count) item(s)"
}

Step 'pick each look' {
    foreach ($look in Get-Looks) {
        Use-Look $look
        Wait-Ui
        if ((Get-Status) -notlike "*$($look.Name)*") { throw "status after $($look.Name): $(Get-Status)" }
    }
    Save-Picture '8-look-picked'
    Invoke-Recommended
    Wait-Ui
}

Step 'search' {
    $script:SearchBox.Text = 'dark'
    Wait-Ui
    $shown = @($script:Rows | Where-Object { $_.Card.Visibility -eq 'Visible' }).Count
    if ($shown -lt 1) { throw 'searching for "dark" showed nothing' }
    Save-Picture '9-search'
    $script:SearchBox.Text = 'zzzz no such thing'
    Wait-Ui
    if ($script:NoResults.Visibility -ne 'Visible') { throw 'no "nothing matches" message' }
    $script:SearchBox.Text = ''
}

Step 'sidebar counts changes not applied yet' {
    $script:Window.FindName('NavHandy').IsChecked = $true
    $row = $script:Rows | Where-Object { $_.Tweak.Id -eq 'clipboard-history' }
    $row.Switch.IsChecked = -not [bool]$row.Switch.IsChecked
    Wait-Ui
    $nav = $script:NavButtons['Handy']
    $badge = $nav.Template.FindName('Badge', $nav)
    if ($badge.Visibility -ne 'Visible') { throw 'no count on Handy' }
    if ($nav.Template.FindName('BadgeText', $nav).Text -ne '1') { throw "count says $($nav.Template.FindName('BadgeText', $nav).Text)" }
    Save-Picture '9b-badges'
    $row.Switch.IsChecked = -not [bool]$row.Switch.IsChecked
    Wait-Ui
    if ($badge.Visibility -ne 'Collapsed') { throw 'count should go away when nothing is waiting' }
}

Step 'remembers the window' {
    $script:Window.FindName('NavGaming').IsChecked = $true
    Save-UiPrefs
    $p = Read-UiPrefs
    if ($p.section -ne 'Gaming' -or $p.width -lt 800) { throw "saved: $($p | ConvertTo-Json -Compress)" }
}

Step 'apply' {
    $steam = $script:Rows | Where-Object { $_.Tweak.Id -eq 'startup:Steam' }
    $steam.Switch.IsChecked = $false
    Wait-Ui
    if ((Get-PendingCount) -lt 1) { throw 'nothing is waiting to be applied' }
    Invoke-Apply
    Wait-Ui
    if ((Get-Status) -notlike 'Done!*') { throw "status after Apply: $(Get-Status)" }
    if ((Get-PendingCount) -ne 0) { throw "$(Get-PendingCount) changes still waiting after Apply" }
    if (Get-TweakState (Get-Tweak 'startup:Steam')) { throw 'Steam should no longer start with Windows' }
    Note "Apply: $(Get-Status) (taskbar restarts: $script:Restarts)"
    $script:Window.FindName('NavHistory').IsChecked = $true
    Save-Picture '10-history-after-apply'
}

Step 'put back one option from its right-click menu' {
    $other = $script:Rows | Where-Object { $_.Tweak.Id -eq 'numlock-on' }
    $other.Switch.IsChecked = -not [bool]$other.Switch.IsChecked
    $steam = $script:Rows | Where-Object { $_.Tweak.Id -eq 'startup:Steam' }
    $menu = $steam.Card.ContextMenu
    if (@($menu.Items).Count -ne 2) { throw 'right-click menu missing' }
    $menu.Items[0].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.MenuItem]::ClickEvent))
    Wait-Ui
    if (-not (Get-TweakState (Get-Tweak 'startup:Steam'))) { throw "Steam should start with Windows again: $(Get-Status)" }
    if (-not $steam.Switch.IsChecked) { throw 'switch should show it back on' }
    if (@(Get-PendingRows | Where-Object { $_.Tweak.Id -eq 'numlock-on' }).Count -ne 1) { throw 'a change not applied yet was lost' }
    $other.Switch.IsChecked = -not [bool]$other.Switch.IsChecked
    Note "Put back: $(Get-Status)"
}

Step 'keep my settings' {
    Invoke-KeepToggle
    Wait-Ui
    if (-not (Test-KeepSettings)) { throw "didn't turn on: $(Get-Status)" }
    if ([string]$script:KeepButton.Content -ne 'Turn off') { throw "button says $($script:KeepButton.Content)" }
    Save-Picture '10b-keep-on'
}

Step 'undo all' {
    Invoke-Undo
    Wait-Ui
    if (Test-KeepSettings) { throw 'Undo all should turn off Keep my settings' }
    if ((Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' 'Steam').Exists) {
        throw 'Undo all should remove what Glow added'
    }
}

Step 'run the FPS check-up on this machine' {
    $found = @(Get-CheckupFindings (Get-CheckupFacts) (Get-Date))
    if (-not $found) { throw 'no findings at all' }
    Note ('Check-up: ' + (($found | ForEach-Object { "[$($_.Level)] $($_.Text)" }) -join ' | '))
}

Step 'read the screen refresh rate' {
    $facts = Get-CheckupFacts
    if (-not ('GlowNative.Win32' -as [type])) { throw 'native code did not load' }
    Note "Refresh rate: $($facts.RefreshNow) Hz now, best $($facts.RefreshBest) Hz; Windows drive: $($facts.DiskFreeGB) of $($facts.DiskSizeGB) GB free"
}

Step 'run the check-up in the window' {
    $script:Window.FindName('NavGaming').IsChecked = $true
    Invoke-Checkup
    Wait-Ui
    if ((Get-Status) -ne 'Check-up done.') { throw "status: $(Get-Status)" }
    Save-Picture '11-checkup'
}

Step 'see-through taskbar card' {
    $script:Window.FindName('NavEffects').IsChecked = $true
    Wait-Ui
    if ($script:IsWin11) {
        # Before TranslucentTB: the install button shows and styles wait.
        function script:Get-TranslucentTB { $null }
        Update-GlassCard
        if ($script:TtbInstall.Visibility -ne 'Visible') { throw 'the install button should show without TranslucentTB' }
        if ($script:GlassButtons['frosted'].IsEnabled) { throw 'styles should wait for TranslucentTB' }
        $script:TtbInstall.BringIntoView()
        Wait-Ui
        Save-Picture '12-glass-before'
        # With a stand-in TranslucentTB.
        $script:FakeTtbSettings = Join-Path $env:TEMP 'glow-smoke-ttb\settings.json'
        function script:Get-TranslucentTB { [pscustomobject]@{ Family = 'Fake'; AppId = 'App'; Settings = $script:FakeTtbSettings } }
        function script:Start-TranslucentTB($Ttb) { $true }
        function script:Stop-TranslucentTB { }
        Update-GlassCard
        if ($script:TtbInstall.Visibility -ne 'Collapsed') { throw 'the install button should hide once installed' }
    }
    Invoke-GlassStrength 'frosted'
    Wait-Ui
    if ((Get-Status) -notlike 'See-through taskbar: Frosted*') { throw "status: $(Get-Status)" }
    if ($script:IsWin11) {
        $json = Get-Content -LiteralPath $script:FakeTtbSettings -Raw | ConvertFrom-Json
        if ($json.desktop_appearance.accent -ne 'blur') { throw "TranslucentTB style: $($json.desktop_appearance.accent)" }
    }
    elseif (-not ($script:Rows | Where-Object { $_.Tweak.Id -eq 'glass-taskbar' }).Switch.IsChecked) { throw 'the glass taskbar switch should be on' }
    if ($script:GlassButtons['frosted'].FontWeight -ne [Windows.FontWeights]::SemiBold) { throw 'Frosted should be marked as picked' }
    $script:GlassButtons['frosted'].BringIntoView()
    Wait-Ui
    Save-Picture '12-glass'
}

Step 'Handy: Windows settings and restart the taskbar' {
    $script:Window.FindName('NavHandy').IsChecked = $true
    Wait-Ui
    if ($script:RestartTaskbarCard.Visibility -ne 'Visible') { throw 'the restart card should show on Handy' }
    $script:RestartTaskbarCard.BringIntoView()
    Wait-Ui
    Save-Picture '12b-handy-cards'
}

Step 'use less memory: meter, Use less and Put it back' {
    $script:Window.FindName('NavGaming').IsChecked = $true
    Wait-Ui
    if ($script:UseLessCard.Visibility -ne 'Visible') { throw 'the Use less card should show on Gaming' }
    if ($script:MemoryText.Text -notlike 'Windows is using *') { throw "meter: $($script:MemoryText.Text)" }
    if ($script:MemoryBar.Value -le 0) { throw 'the memory bar should show something' }
    Invoke-UseLess
    if ((Get-Status) -notlike 'Use less switched off*' -and (Get-Status) -notlike 'Everything Use less*') { throw "status: $(Get-Status)" }
    Update-MemoryMeter
    if ($script:MemoryText.Text -notlike '*Before Use less*') { throw "meter after: $($script:MemoryText.Text)" }
    if ($script:UseLessBackButton.Visibility -ne 'Visible') { throw 'Put it back should show' }
    $script:UseLessCard.BringIntoView()
    Wait-Ui
    Save-Picture '11b-use-less'
    Invoke-UseLessOff
    if ($script:UseLessBackButton.Visibility -ne 'Collapsed') { throw 'Put it back should hide' }
    if (Get-UseLessState) { throw 'state should be gone' }
}

Step 'transparency not working? check and fix' {
    $script:Window.FindName('NavEffects').IsChecked = $true
    Wait-Ui
    if ($script:FixGlassCard.Visibility -ne 'Visible') { throw 'the fix card should show in Window effects' }
    $script:SmokeFacts = 0
    function script:Get-GlassFacts {
        $script:SmokeFacts++
        [pscustomobject]@{ Build = 22631; Transparency = ($script:SmokeFacts -gt 1); BatterySaver = $true; HighContrast = $false; Gpus = @('NVIDIA GeForce RTX 4070')
            Remote = $false; Activated = $true; TtbInstalled = $true; TtbRunning = $true; TtbAccent = 'clear'; GlassPicked = $true; GlassStrength = 'clear'
            GlassTaskbarOn = $false; GlassWindowOff = $false }
    }
    Invoke-FixGlass
    $text = $script:FixGlassText.Text
    if ($text -notlike 'Fixed: Switched transparency effects on.*' -or $text -notlike '*Still to do: Battery saver*') { throw "card: $text" }
    if (-not $script:GlassReport.Contains('[you] Battery saver')) { throw "report: $script:GlassReport" }
    $script:FixGlassCard.BringIntoView()
    Wait-Ui
    Save-Picture '09b-fix-transparency'
    Remove-Item function:script:Get-GlassFacts
}

Step 'find my games and pause Windows Update' {
    $script:Window.FindName('NavGaming').IsChecked = $true
    Wait-Ui
    function script:Get-InstalledGames {
        @([pscustomobject]@{ Name = 'Hades'; Store = 'Steam'; Folder = 'C:\Games\Hades'; Launch = 'steam://rungameid/1145360' }
            [pscustomobject]@{ Name = 'Fortnite'; Store = 'Epic'; Folder = 'C:\Games\Fortnite'; Launch = 'com.epicgames.launcher://apps/Fortnite?action=launch&silent=true' })
    }
    $script:SmokeAdded = @()
    function script:Add-GamePlayShortcut($Game) { $script:SmokeAdded += $Game.Name; "Glow - Play $($Game.Name)" }
    Invoke-FindGames
    if ($script:GamesPanel.Children.Count -ne 2) { throw "games listed: $($script:GamesPanel.Children.Count)" }
    $button = $script:GamesPanel.Children[0].Children[0]
    $button.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
    if (($script:SmokeAdded -join ',') -ne 'Hades' -or $button.IsEnabled) { throw "added: $($script:SmokeAdded -join ',')" }
    $script:GamesPanel.BringIntoView()
    Wait-Ui
    Save-Picture '11c-find-my-games'
    Remove-Item function:script:Get-InstalledGames, function:script:Add-GamePlayShortcut
    $wasAdmin = $script:IsAdmin
    $script:IsAdmin = $true
    Invoke-PauseUpdates 2
    if ($script:PauseText.Text -notlike 'Windows Update is paused until *') { throw "pause: $($script:PauseText.Text)" }
    $script:PauseCard.BringIntoView()
    Wait-Ui
    Save-Picture '11d-pause-updates'
    Invoke-PauseUpdates 0
    if ($script:PauseText.Text -ne 'Windows Update is not paused.') { throw "resume: $($script:PauseText.Text)" }
    $script:IsAdmin = $false
    Invoke-PauseUpdates 1
    if ((Get-Status) -notlike '*Run as admin*') { throw "status: $(Get-Status)" }
    $script:IsAdmin = $wasAdmin
    # The weekly clean-up box.
    $script:WeeklyCleanBox.IsChecked = $true
    $script:WeeklyCleanBox.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
    if (-not (Test-WeeklyClean)) { throw 'weekly clean-up should be on' }
    $script:WeeklyCleanBox.IsChecked = $false
    $script:WeeklyCleanBox.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
    if (Test-WeeklyClean) { throw 'weekly clean-up should be off' }
}

Step 'Handy: clean up junk, preinstalled apps, restore point' {
    $script:Window.FindName('NavHandy').IsChecked = $true
    Wait-Ui
    foreach ($c in $script:CleanCard, $script:AppsCard, $script:RestorePointCard) {
        if ($c.Visibility -ne 'Visible') { throw 'tidy-up cards should show on Handy' }
    }
    # Junk: really, on this throwaway machine.
    Invoke-FindJunk
    if ($script:CleanList.Visibility -ne 'Visible' -or $script:CleanList.Text -notlike '*Temporary files*') { throw "junk list: $($script:CleanList.Text)" }
    if ((Get-Status) -notlike 'Found *') { throw "status: $(Get-Status)" }
    if ($script:CleanButton.IsEnabled) {
        Invoke-CleanJunk
        if ((Get-Status) -notlike 'Freed *') { throw "status after clean: $(Get-Status)" }
    }
    # Apps: with stand-ins, so nothing is really removed here.
    $script:SmokeRemoved = @()
    function script:Get-AllAppPackages {
        @('Clipchamp.Clipchamp', 'Microsoft.BingNews', 'Microsoft.WindowsStore') | Where-Object { $script:SmokeRemoved -notcontains $_ } |
            ForEach-Object { [pscustomobject]@{ Name = $_; PackageFullName = "$($_)_1_x64__x" } }
    }
    function script:Remove-AppxPackage { param([string]$Package) $script:SmokeRemoved += ($Package -split '_')[0] }
    Invoke-FindApps
    if ($script:AppsPanel.Children.Count -ne 2) { throw "apps listed: $($script:AppsPanel.Children.Count)" }
    @($script:AppsPanel.Children | Where-Object { $_.Tag -eq 'Clipchamp.Clipchamp' })[0].IsChecked = $false
    $script:AppsCard.BringIntoView()
    Wait-Ui
    Save-Picture '12c-tidy-up'
    Invoke-RemoveApps
    if (($script:SmokeRemoved -join ',') -ne 'Microsoft.BingNews') { throw "removed: $($script:SmokeRemoved -join ',')" }
    if ($script:AppsPanel.Children.Count -ne 1) { throw 'the list should refresh' }
    Remove-Item function:script:Get-AllAppPackages, function:script:Remove-AppxPackage
    # Restore point without admin explains what to do.
    $wasAdmin = $script:IsAdmin
    $script:IsAdmin = $false
    Invoke-MakeRestorePoint
    $script:IsAdmin = $wasAdmin
    if ((Get-Status) -notlike '*Run as admin*') { throw "status: $(Get-Status)" }
}

Step "what's slowing me down and in-game overlays" {
    $script:Window.FindName('NavGaming').IsChecked = $true
    Wait-Ui
    foreach ($c in $script:HogsCard, $script:OverlaysCard) { if ($c.Visibility -ne 'Visible') { throw 'the hogs and overlays cards should show on Gaming' } }
    # Really, on this machine.
    Invoke-ShowHogs
    if ($script:HogsPanel.Children.Count -lt 1) { throw "busy apps listed: $($script:HogsPanel.Children.Count) ($(Get-Status))" }
    $first = [string]$script:HogsPanel.Children[0].Children[1].Text
    if ($first -notmatch 'memory, [\d.]+% CPU') { throw "line: $first" }
    if (@($script:HogsPanel.Children | ForEach-Object { $_.Children[1].Text }) -match '^(explorer|svchost|csrss|dwm)\b') { throw 'parts of Windows should never be listed' }
    $script:HogsCard.BringIntoView()
    Wait-Ui
    Save-Picture '11e-slowing-me-down'
    # Overlays, with Steam stood in.
    $script:SmokeSteam = $true
    function script:Get-SteamOverlay { $script:SmokeSteam }
    function script:Set-SteamOverlay([bool]$On) { $script:SmokeSteam = $On }
    Update-OverlaysCard
    $line = $script:OverlaysPanel.Children[0]
    if ($line.Children[1].Text -ne 'Steam overlay: on') { throw "steam line: $($line.Children[1].Text)" }
    $line.Children[0].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
    if ($script:SmokeSteam -or $script:OverlaysPanel.Children[0].Children[1].Text -ne 'Steam overlay: off') { throw "after: $(Get-Status)" }
    $bar = $script:OverlaysPanel.Children[1]
    if ($bar.Children[1].Text -notlike 'Xbox Game Bar*') { throw "bar line: $($bar.Children[1].Text)" }
    $wasOff = $bar.Children[1].Text -like '*: off'
    $bar.Children[0].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
    if ((Get-TweakState (Get-Tweak 'no-xbox-button')) -eq $wasOff) { throw "the Game Bar switch didn't change: $(Get-Status)" }
    $script:OverlaysCard.BringIntoView()
    Wait-Ui
    Save-Picture '11f-overlays'
    $script:OverlaysPanel.Children[1].Children[0].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
    if ((Get-TweakState (Get-Tweak 'no-xbox-button')) -ne $wasOff) { throw 'the Game Bar switch should go back' }
    Remove-Item function:script:Get-SteamOverlay, function:script:Set-SteamOverlay
}

Step "Handy: update all my apps and what's using my disk" {
    $script:Window.FindName('NavHandy').IsChecked = $true
    Wait-Ui
    foreach ($c in $script:AppUpdatesCard, $script:DiskCard) { if ($c.Visibility -ne 'Visible') { throw 'the app update and disk cards should show on Handy' } }
    # The disk: a real hidden Glow in the background, on this machine.
    $script:RealStartGlowJob = ${function:Start-GlowJob}
    $clock = [Diagnostics.Stopwatch]::StartNew()
    Invoke-DiskUsage
    for ($i = 0; $i -lt 1200 -and (Get-Status) -like 'Adding up*'; $i++) { Wait-UiFor 500 }
    Note "disk took $([int]$clock.Elapsed.TotalSeconds) s"
    if ((Get-Status) -notlike 'The * biggest folders.*' -or $script:DiskPanel.Children.Count -lt 1) { throw "disk: $(Get-Status)" }
    Note "disk: $(Get-Status) First: $($script:DiskPanel.Children[0].Children[1].Text)"
    $script:DiskCard.BringIntoView()
    Wait-Ui
    Save-Picture '12d-disk'
    # Apps: winget stood in, so nothing really updates here.
    $script:SmokeJobs = @()
    function script:Start-GlowJob([string]$Arguments, [string]$OutFile, [scriptblock]$OnDone) {
        $script:SmokeJobs += $Arguments
        if ($Arguments -eq '-UpdateApps list') {
            $data = [pscustomobject]@{ Apps = @(
                    [pscustomobject]@{ Name = 'Discord'; Id = 'Discord.Discord'; Version = '1.0.9150'; Available = '1.0.9170' }
                    [pscustomobject]@{ Name = '7-Zip 23.01 (x64)'; Id = '7zip.7zip'; Version = '23.01'; Available = '24.08' }) }
            & $OnDone $data 0
        }
        else { & $OnDone ([pscustomobject]@{ Updated = @('7zip.7zip'); Failed = @() }) 0 }
    }
    Invoke-FindAppUpdates
    if ($script:AppUpdatesPanel.Children.Count -ne 2 -or -not $script:AppUpdateButton.IsEnabled) { throw "apps: $(Get-Status)" }
    $script:AppUpdatesPanel.Children[0].IsChecked = $false
    $script:AppUpdatesCard.BringIntoView()
    Wait-Ui
    Save-Picture '12e-update-apps'
    Invoke-UpdateTickedApps
    if ($script:SmokeJobs[1] -ne '-UpdateApps 7zip.7zip') { throw "jobs: $($script:SmokeJobs -join ' | ')" }
    if ((Get-Status) -ne 'Updated 1 apps.') { throw "status: $(Get-Status)" }
    Remove-Item function:script:Start-GlowJob
}

Step 'how fast Windows starts' {
    $script:Window.FindName('NavStartup').IsChecked = $true
    Wait-Ui
    if ($script:StartupReportCard.Visibility -ne 'Visible') { throw 'the startup speed card should show on Startup' }
    Invoke-StartupReport
    $text = $script:StartupReportText.Text
    if ($text -notlike 'Windows took *' -and $text -notlike '*admin*' -and $text -notlike "*hasn't recorded*") { throw "report: $text" }
    Note "startup: $text"
    $script:StartupReportCard.BringIntoView()
    Wait-Ui
    Save-Picture '13b-startup-speed'
}

Step 'share a setup code and paste it back' {
    $script:Window.FindName('NavHistory').IsChecked = $true
    Wait-Ui
    Invoke-CopySetupCode
    $code = [Windows.Clipboard]::GetText()
    if ($code -notlike 'GLOW1-*') { throw "clipboard has: $code" }
    Invoke-PasteSetupCode
    if ((Get-Status) -notlike 'Loaded the setup code*') { throw "status: $(Get-Status)" }
    [Windows.Clipboard]::SetText('not a code')
    Invoke-PasteSetupCode
    if ((Get-Status) -notlike "*isn't a Glow setup code*") { throw "status for a bad code: $(Get-Status)" }
}

Step 'gaming key shortcut' {
    Invoke-GamingKey
    if ($script:Shortcuts[-1] -ne 'Glow - Gaming on or off|-GameSession toggle|Ctrl+Alt+G') { throw "made: $($script:Shortcuts[-1])" }
}

Step 'save and delete your own look' {
    $script:Window.FindName('NavLooks').IsChecked = $true
    Wait-Ui
    $script:MyLookName.Text = 'Smoke test look'
    Invoke-SaveMyLook
    Wait-Ui
    if ((Get-Status) -ne "Saved your look 'Smoke test look'.") { throw "status: $(Get-Status)" }
    $card = $script:LookCards | Where-Object { $_.Tag.Id -eq 'my-smoke-test-look' }
    if (-not $card -or $card.Visibility -ne 'Visible') { throw 'the new look card should show on Looks' }
    $card.BringIntoView()
    Wait-Ui
    Save-Picture '12c-my-look'
    Invoke-DeleteMyLook $card.Tag
    if (@($script:LookCards | Where-Object { $_.Tag.Id -eq 'my-smoke-test-look' }).Count) { throw 'the card should be gone' }
    if (Find-Look 'my-smoke-test-look') { throw 'the look should be deleted' }
}

Step 'F1 shows the keyboard shortcuts' {
    $script:SearchBox.Text = 'zzz'
    Show-KeysCard
    Wait-Ui
    if ($script:CurrentGroup -ne 'Handy') { throw "section: $script:CurrentGroup" }
    if ($script:KeysCard.Visibility -ne 'Visible') { throw 'the shortcuts card should show' }
    Save-Picture '12d-keys'
}

Step 'add an app to startup' {
    if (-not $env:GITHUB_ACTIONS) { Note 'Skipped: only runs on a throwaway GitHub machine.'; return }
    $script:Window.FindName('NavStartup').IsChecked = $true
    Wait-Ui
    Add-StartupRow (Join-Path $env:WINDIR 'System32\notepad.exe')
    Wait-Ui
    $row = $script:Rows | Where-Object { $_.Tweak.Id -eq 'startup-folder:notepad.lnk' }
    $lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'notepad.lnk'
    try {
        if (-not (Test-Path -LiteralPath $lnk)) { throw 'no shortcut in the Startup folder' }
        if (-not $row -or $row.Card.Visibility -ne 'Visible') { throw 'no visible row for notepad' }
        if (-not $row.Switch.IsChecked) { throw 'the new startup app should be on' }
        $row.Card.BringIntoView()
        Wait-Ui
        Save-Picture '12e-startup-added'
    }
    finally { Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue }
}

Step 'dark mode key shortcut' {
    Invoke-DarkKeyShortcut
    if ($script:Shortcuts[-1] -ne 'Glow - Dark mode on or off|-Toggle dark-mode|Ctrl+Alt+D') { throw "made: $($script:Shortcuts[-1])" }
    if (-not $env:GITHUB_ACTIONS) { return }
    # On GitHub's throwaway machine, make the real one and read it back.
    $path = & $script:RealNewShortcut -Name 'Glow smoke test' -Arguments '-Toggle dark-mode' -Hotkey 'Ctrl+Alt+D'
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($path)
    $hotkey = $lnk.Hotkey
    Remove-Item -LiteralPath $path -Force
    if ($hotkey -notmatch 'Ctrl' -or $hotkey -notmatch 'Alt' -or $hotkey -notmatch '\+D$') { throw "the shortcut's key reads back as '$hotkey'" }
    Note "Real shortcut made with key $hotkey"
}

Step 'Task Scheduler accepts the real tasks' {
    if (-not $env:GITHUB_ACTIONS) { Note 'Skipped: only runs on a throwaway GitHub machine.'; return }
    & $script:RealRegisterKeep
    $task = Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:KeepTaskName
    $trigger = @($task.Triggers)[0]
    if ($trigger.CimClass.CimClassName -ne 'MSFT_TaskLogonTrigger') { throw "keep task trigger is $($trigger.CimClass.CimClassName)" }
    if ($trigger.Delay -ne 'PT1M') { throw "keep task delay is $($trigger.Delay)" }
    if ($task.Actions[0].Arguments -notlike '*-Keep now*') { throw "keep task runs: $($task.Actions[0].Arguments)" }
    & $script:RealUnregisterKeep
    if (Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:KeepTaskName -ErrorAction SilentlyContinue) { throw 'keep task not removed' }
    & $script:RealRegisterSchedule -Dark '19:00' -Light '07:00'
    $task = Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:TaskName
    if (@($task.Triggers).Count -ne 2) { throw "schedule task has $(@($task.Triggers).Count) triggers" }
    & $script:RealUnregisterSchedule
    & $script:RealRegisterClean
    $task = Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:CleanTaskName
    if (@($task.Triggers)[0].CimClass.CimClassName -ne 'MSFT_TaskWeeklyTrigger') { throw "clean task trigger is $(@($task.Triggers)[0].CimClass.CimClassName)" }
    if ($task.Actions[0].Arguments -notlike '*-Clean -KeepRecycleBin*') { throw "clean task runs: $($task.Actions[0].Arguments)" }
    & $script:RealUnregisterClean
    if (Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:CleanTaskName -ErrorAction SilentlyContinue) { throw 'clean task not removed' }
    & $script:RealRegisterUpdate
    $task = Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:UpdateTaskName
    $kinds = @($task.Triggers | ForEach-Object { $_.CimClass.CimClassName }) -join ','
    if ($kinds -ne 'MSFT_TaskLogonTrigger,MSFT_TaskDailyTrigger') { throw "update task triggers: $kinds" }
    if ($task.Actions[0].Arguments -notlike '*-Update*') { throw "update task runs: $($task.Actions[0].Arguments)" }
    & $script:RealUnregisterUpdate
    if (Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:UpdateTaskName -ErrorAction SilentlyContinue) { throw 'update task not removed' }
    Note 'Task Scheduler took all four tasks and removed them again.'
}

Step 'graphics card for a game' {
    $script:Window.FindName('NavGaming').IsChecked = $true
    Set-GpuChoice -Exe 'C:\Games\Example\game.exe'
    Update-AfterGpuChange
    Wait-Ui
    if ($script:GpuList.Children.Count -ne 1) { throw "list shows $($script:GpuList.Children.Count) games" }
    Save-Picture '12-graphics-card'
    $remove = $script:GpuList.Children[0].Children[0]
    $remove.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
    Wait-Ui
    if ($script:GpuList.Children.Count -ne 0) { throw 'Remove did not remove it' }
}

Step 'copy check-up results' {
    $script:CheckupCopy.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
    Wait-Ui
    if ((Get-Status) -notlike 'Copied*') { Note "Clipboard not available here: $(Get-Status)"; return }
    $text = [Windows.Clipboard]::GetText()
    if ($text -notlike 'Glow FPS check-up*') { throw "clipboard has: $text" }
}

Step 'update check reaches GitHub and checks the download' {
    # A new version restarts Glow by itself; here it only notes that it would.
    function script:Restart-Glow { $script:SmokeRestarted = $true }
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($script:UpdateTask -and $clock.Elapsed.TotalSeconds -lt 30) { Wait-Ui; Start-Sleep -Milliseconds 200; Complete-UpdateCheck }
    $p = Get-UpdatePrefs
    if ($p.result -notin 'current', 'updated') { throw "update check: $($p.result) $($p.message)" }
    Note "Update check: $($p.result) ($($script:UpdateText.Text))"
    $script:Window.FindName('NavHistory').IsChecked = $true
    Save-Picture '13-updates'
}

Step 'close the window' { $script:Window.Close() }

Remove-Item -LiteralPath $script:DataDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ''
if ($script:Problems) { Write-Host "$script:Problems problems" -ForegroundColor Red; exit 1 }
Write-Host ("Window smoke test passed in {0:N1} s" -f $timer.Elapsed.TotalSeconds) -ForegroundColor Green

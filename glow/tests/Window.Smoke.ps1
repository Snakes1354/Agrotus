# Builds Glow's settings window, the dock and every dock panel on Windows,
# clicks through them and saves a picture of each. Changes nothing on the PC: the registry, the taskbar,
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

Step 'build the settings window' {
    Initialize-GlowWindow
    Note ("Settings window built in {0:N0} ms" -f $timer.ElapsedMilliseconds)
}
if ($script:Problems) { exit 1 }

Step 'show the settings window' {
    $script:Window.ShowActivated = $false
    $script:Window.WindowStartupLocation = 'Manual'
    $script:Window.Left = 0
    $script:Window.Top = 0
    $script:Window.Width = 560
    $script:Window.Height = 760
    $script:Window.Show()
    Wait-Ui
}

Step 'settings: dock, look, updates and uninstall cards' {
    $cards = @($script:SettingsBody.Children)
    if ($cards.Count -ne 4) { throw "cards: $($cards.Count)" }
    $titles = @($cards | ForEach-Object { $_.Child.Children[0].Text }) -join ','
    if ($titles -ne 'Glass dock,Look,Updates,Uninstall') { throw "titles: $titles" }
    if ($script:SettingsPinList.Children.Count -lt 1) { throw 'no apps listed on the dock' }
    Save-Picture '1-settings'
}

Step 'settings: add an app to the dock and remove it' {
    $realApps = ${function:Get-DockStartApps}
    try {
        function script:Get-DockStartApps { @(@{ Name = 'Smoke App'; AppId = 'Smoke.App' }) }
        Update-SettingsPins
        $script:SettingsAddBox.Items.Clear()
        Update-SettingsAddList
        Wait-Ui
        if ($script:SettingsAddBox.Items.Count -ne 1) { throw "apps to add: $($script:SettingsAddBox.Items.Count)" }
        $script:SettingsAddBox.SelectedIndex = 0
        $before = $script:SettingsPinList.Children.Count
        $add = $script:SettingsAddBox.Parent.Children[0]
        $add.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        Wait-Ui
        if ($script:SettingsPinList.Children.Count -ne $before + 1) { throw "after add: $($script:SettingsPinList.Children.Count) ($(Get-Status))" }
        if (@(Get-DockPins | Where-Object Name -eq 'Smoke App').Count -ne 1) { throw 'not saved in dock.json' }
        $row = @($script:SettingsPinList.Children | Where-Object { $_.Children[1].Text -eq 'Smoke App' })[0]
        $row.Children[0].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        Wait-Ui
        if (@(Get-DockPins | Where-Object Name -eq 'Smoke App').Count) { throw 'Remove did not remove it' }
    }
    finally {
        Set-Item function:script:Get-DockStartApps $realApps
        Remove-Item -LiteralPath (Get-DockPath) -Force -ErrorAction SilentlyContinue
        Update-SettingsPins
    }
}

Step "settings: Glow's look" {
    $radios = @($script:SettingsBody.Children[1].Child.Children | Where-Object { $_ -is [Windows.Controls.RadioButton] })
    if ($radios.Count -ne 2) { throw "looks: $($radios.Count)" }
    $script:SmokeRestarts = 0
    $realRestart = ${function:Restart-Glow}; $realExtras = ${function:Restart-GlowExtrasForTheme}
    function script:Restart-Glow { $script:SmokeRestarts++ }
    function script:Restart-GlowExtrasForTheme { }
    try {
        $night = @($radios | Where-Object Tag -eq 'night')[0]
        $night.IsChecked = $true
        Wait-Ui
        if ((Get-GlowTheme) -ne 'night' -or $script:SmokeRestarts -ne 1) { throw "theme: $(Get-GlowTheme), restarts: $script:SmokeRestarts" }
        $keep = $script:UiTheme
        $script:UiTheme = 'night'
        [void][Windows.Markup.XamlReader]::Parse((Get-WindowXaml -Glass:$script:GlassUi))
        $script:UiTheme = $keep
    }
    finally {
        Set-GlowTheme 'sunset'
        Set-Item function:script:Restart-Glow $realRestart; Set-Item function:script:Restart-GlowExtrasForTheme $realExtras
    }
}

function Invoke-TileClick($Tile) {
    $e = [Windows.Input.MouseButtonEventArgs]::new([Windows.Input.Mouse]::PrimaryDevice, 0, [Windows.Input.MouseButton]::Left)
    $e.RoutedEvent = [Windows.UIElement]::MouseLeftButtonUpEvent
    $Tile.RaiseEvent($e)
    Wait-Ui
}

Step 'glass dock: the native taskbar helper builds and reads windows and icons' {
    if (-not (Initialize-DockBar)) { throw 'GlowBar did not compile' }
    $wins = @([GlowBar.Native]::TaskbarWindows())
    Note "Windows the taskbar would show here: $($wins.Count)"
    $h = [GlowBar.Native]::BigIcon((Join-Path $env:WINDIR 'System32\notepad.exe'))
    if ($h -eq [IntPtr]::Zero) { throw 'no icon for Notepad' }
    [void][GlowBar.Native]::DestroyIcon($h)
    [void](Get-DockTaskbarPins)
    [GlowBar.Native]::WatchForeground()
}

Step 'glass dock: pins and open windows, like the taskbar' {
    # The real app list and windows are swapped for stand-ins.
    $real = @{}
    foreach ($n in 'Get-DockStartApps', 'Get-DockTaskbarPins', 'Get-DockWindows', 'Get-DockForeground', 'Get-DockIcon') { $real[$n] = (Get-Item "function:$n").ScriptBlock }
    $dockWindow = $null
    try {
        $notepad = Join-Path $env:WINDIR 'System32\notepad.exe'
        function script:Get-DockStartApps { @(@{ Name = 'Spotify'; AppId = 'Spotify.id' }, @{ Name = 'Steam'; AppId = 'Steam.id' }) }
        function script:Get-DockTaskbarPins { @() }
        function script:Get-DockWindows {
            @(@{ Handle = [IntPtr]4; Pid = 4; Title = 'Steam'; Path = 'C:\Steam\steam.exe'; Minimized = $false },
                @{ Handle = [IntPtr]5; Pid = 5; Title = 'Notes - Notepad'; Path = (Join-Path $env:WINDIR 'System32\notepad.exe'); Minimized = $false })
        }
        function script:Get-DockForeground { [IntPtr]4 }
        function script:Get-DockIcon($Pin) { $null }
        $script:DockUi = $null
        $dockWindow = New-DockWindow
        $dockWindow.ShowActivated = $false
        $dockWindow.Show()
        Wait-Ui
        $cells = @($script:DockUi.PinPanel.Children)
        $names = ($cells | ForEach-Object { $_.Tag.Key }) -join ','
        if ($names -notlike 'pin:File Explorer,pin:Spotify,pin:Steam,app:*notepad.exe') { throw "items: $names" }
        $dots = @($cells | ForEach-Object { "$($_.Children[1].Visibility)/$($_.Children[1].Width)" }) -join ','
        if ($dots -ne 'Hidden/5,Hidden/5,Visible/16,Visible/5') { throw "dots: $dots" }
        if (-not $script:DockUi.Time.Text) { throw 'the dock clock is empty' }
        $menu = $cells[3].ContextMenu
        $menu.PlacementTarget = $cells[3]
        Update-DockItemMenu $menu
        $headers = @($menu.Items | Where-Object { $_ -is [Windows.Controls.MenuItem] } | ForEach-Object { $_.Header }) -join ','
        if ($headers -ne 'Notes - Notepad,New window,Close window,Pin to dock') { throw "menu: $headers" }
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
        Save-Picture '0i-dock-bar' $dockWindow
    }
    finally {
        if ($dockWindow) { $dockWindow.Close() }
        $script:DockUi = $null
        foreach ($n in $real.Keys) { Set-Item "function:script:$n" $real[$n] }
    }
}

Step 'glass dock: tray icons show on the dock and clicks reach their app' {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $real = @{}
    foreach ($n in 'Get-DockStartApps', 'Get-DockTaskbarPins', 'Get-DockWindows', 'Get-DockForeground', 'Get-DockIcon') { $real[$n] = (Get-Item "function:$n").ScriptBlock }
    $dockWindow = $null
    $icon = $null
    $clicks = [Collections.ArrayList]::new()
    try {
        function script:Get-DockStartApps { @() }
        function script:Get-DockTaskbarPins { @() }
        function script:Get-DockWindows { @() }
        function script:Get-DockForeground { [IntPtr]::Zero }
        function script:Get-DockIcon($Pin) { $null }
        $script:DockUi = $null
        $dockWindow = New-DockWindow
        $dockWindow.ShowActivated = $false
        $dockWindow.Show()
        Wait-Ui
        Start-DockTray
        if (-not [GlowBar.Tray]::Running) { throw 'the tray window did not start' }
        # An app with a tray icon (here: this test itself).
        $icon = [Windows.Forms.NotifyIcon]::new()
        $icon.Icon = [Drawing.SystemIcons]::Information
        $icon.Text = 'Glow tray test'
        $icon.Add_MouseUp({ param($s, $e) [void]$clicks.Add([string]$e.Button) }.GetNewClosure())
        $icon.Visible = $true
        $found = $null
        for ($i = 0; $i -lt 50 -and -not $found; $i++) {
            [Windows.Forms.Application]::DoEvents()
            $found = @(Get-DockTrayIcons) | Where-Object { $_.Tip -eq 'Glow tray test' } | Select-Object -First 1
            if (-not $found) { Start-Sleep -Milliseconds 100 }
        }
        if (-not $found) { throw "the dock never heard the tray icon (it has: $((@(Get-DockTrayIcons) | ForEach-Object { $_.Tip }) -join ', '))" }
        Note "Tray icons on the dock: $(@(Get-DockTrayIcons).Count)"
        Update-DockTray
        Wait-Ui
        $cell = @($script:DockUi.TrayPanel.Children | Where-Object { $_.Tag -eq $found.Key })[0]
        if (-not $cell) { throw 'no button for the tray icon on the dock' }
        if (-not $cell.Children[0].Source) { throw 'the tray icon has no picture' }
        if ($cell.ToolTip -ne 'Glow tray test') { throw "tooltip: $($cell.ToolTip)" }
        if (-not [GlowBar.Tray]::Click($found.Key, 0, 10, 10)) { throw 'the left click was not sent' }
        [void][GlowBar.Tray]::Click($found.Key, 1, 10, 10)
        for ($i = 0; $i -lt 30 -and $clicks.Count -lt 2; $i++) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 50 }
        if (($clicks -join ',') -ne 'Left,Right') { throw "the app got: $($clicks -join ',')" }
        Save-Picture '0j-dock-tray' $dockWindow
        # The icon goes away with its app.
        $icon.Visible = $false
        [Windows.Forms.Application]::DoEvents()
        if (@(Get-DockTrayIcons) | Where-Object { $_.Key -eq $found.Key }) { throw 'the icon stayed after its app removed it' }
    }
    finally {
        if ($icon) { $icon.Dispose() }
        Stop-DockTray
        if ($dockWindow) { $dockWindow.Close() }
        $script:DockUi = $null
        foreach ($n in $real.Keys) { Set-Item "function:script:$n" $real[$n] }
    }
    if ([GlowBar.Tray]::Running) { throw 'the tray window is still there after stopping' }
}

# === End smoke: glass dock ===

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

Step 'Task Scheduler accepts the real update task' {
    if (-not $env:GITHUB_ACTIONS) { Note 'Skipped: only runs on a throwaway GitHub machine.'; return }
    & $script:RealRegisterUpdate
    $task = Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:UpdateTaskName
    $kinds = @($task.Triggers | ForEach-Object { $_.CimClass.CimClassName }) -join ','
    if ($kinds -ne 'MSFT_TaskLogonTrigger,MSFT_TaskDailyTrigger') { throw "update task triggers: $kinds" }
    if ($task.Actions[0].Arguments -notlike '*-Update*') { throw "update task runs: $($task.Actions[0].Arguments)" }
    & $script:RealUnregisterUpdate
    if (Get-ScheduledTask -TaskPath $script:TaskPath -TaskName $script:UpdateTaskName -ErrorAction SilentlyContinue) { throw 'update task not removed' }
    Note 'Task Scheduler took the update task and removed it again.'
}

Step 'update check reaches GitHub and checks the download' {
    # A new version restarts Glow by itself; here it only notes that it would.
    function script:Restart-Glow { $script:SmokeRestarted = $true }
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($script:UpdateTask -and $clock.Elapsed.TotalSeconds -lt 30) { Wait-Ui; Start-Sleep -Milliseconds 200; Complete-UpdateCheck }
    $p = Get-UpdatePrefs
    if ($p.result -notin 'current', 'updated') { throw "update check: $($p.result) $($p.message)" }
    Note "Update check: $($p.result) ($($script:SettingsUpdateText.Text))"
    Save-Picture '13-updates'
}

Step 'close the window' { $script:Window.Close() }

Remove-Item -LiteralPath $script:DataDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ''
if ($script:Problems) { Write-Host "$script:Problems problems" -ForegroundColor Red; exit 1 }
Write-Host ("Window smoke test passed in {0:N1} s" -f $timer.Elapsed.TotalSeconds) -ForegroundColor Green

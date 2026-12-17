#Requires -Version 5.1
<#
.SYNOPSIS
    Glow: a glass dock for Windows.

.DESCRIPTION
    A glass dock at the bottom of the screen. Its buttons open glass panels:
    your apps, a control centre (Wi-Fi, sound, brightness, timer, power),
    music with live lyrics, a calendar, your Discord call and your phone.
    Opening Glow again shows a small settings window. Glow never touches the
    wallpaper.

.PARAMETER Settings
    Open the settings window.
.PARAMETER Dock
    The glass dock: 'on', 'off', 'start' or 'status'.
.PARAMETER Theme
    Glow's look: 'sunset' (warm amber glass) or 'night' (dark purple).
.PARAMETER Update
    Check GitHub for a newer Glow and install it.
.PARAMETER Cleanup
    Put Windows back to how it was before Glow: stop the dock (the Windows
    taskbar comes back), undo every setting older versions changed, and
    remove Glow's start at sign-in, update task and data. The uninstaller
    runs this.
.PARAMETER Volume
    Sound volume: 0 to 100, 'mute', 'unmute' or 'status'.
.PARAMETER Brightness
    Screen brightness: 0 to 100 or 'status'.
.PARAMETER Media
    What's playing: 'playpause', 'next', 'previous' or 'status'.
.PARAMETER ListApps
    Lists the apps and games the apps panel can open.
.PARAMETER Launch
    Opens an app or game by name (part of the name is enough).
.PARAMETER Bluetooth
    'on', 'off' or 'status' for Bluetooth; also shows the Wi-Fi network.
.PARAMETER Power
    'screenshot', 'lock', 'sleep', 'restart' or 'shutdown'.
.PARAMETER Mic
    Microphone: 'mute', 'unmute', 'toggle', 0 to 100 or 'status'.
.PARAMETER NoGui
    Load Glow's functions without opening anything (used by the tests).

.EXAMPLE
    .\Glow.ps1 -Dock on
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [switch]$Settings,
    [string]$Dock,
    [string]$Theme,
    [switch]$Update,
    [switch]$Cleanup,
    [string]$Volume,
    [string]$Brightness,
    [string]$Media,
    [switch]$ListApps,
    [string]$Launch,
    [string]$Bluetooth,
    [string]$Power,
    [string]$Mic,
    [switch]$NoGui,
    # Options of older Glow versions (old tasks and shortcuts still pass them).
    [Parameter(ValueFromRemainingArguments = $true)]
    [object[]]$Legacy
)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$script:DataDir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Glow'
# This file. Updates replace it, and Windows tasks and shortcuts run it.
$script:GlowPath = $PSCommandPath

$script:NativeError = ''
$script:GlassUi = $false
$script:BrushCache = @{}
$script:UpdateTask = $null
$script:UpdateTimer = $null
$script:UpdateReady = $false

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
# Dark mode schedule
# ---------------------------------------------------------------------------

$script:TaskPath = '\Glow\'

# What changed in each version, newest first. Shown in the settings window
# once after Glow updates itself.
$script:GlowVersion = '2026.12.16.6'
$script:WhatsNew = @(
    [pscustomobject]@{ Version = '2026.12.16.6'; Items = @(
            'Tray icons are on the dock now, next to Wi-Fi and the clock: click or right-click one just like on the Windows taskbar'
        )
    }
    [pscustomobject]@{ Version = '2026.12.16.5'; Items = @(
            'Uninstalling Glow puts Windows back to default: the taskbar comes back, and every setting an older Glow changed goes back to how it was'
        )
    }
    [pscustomobject]@{ Version = '2026.12.16.4'; Items = @(
            'The dock is now your taskbar: it hides the Windows taskbar, keeps the bottom of the screen, and shows your taskbar pins and every open window',
            'Click an app to bring it forward, click again to minimize it; right-click for its windows, a new window, close and pin',
            'Turn it off in Glow settings to get the Windows taskbar back'
        )
    }
    [pscustomobject]@{ Version = '2026.12.16.3'; Items = @(
            'Glow is now a glass dock: click its buttons for your apps, the control centre, music with live lyrics, the calendar, your Discord call and your phone',
            'Opening Glow shows a small settings window for the dock, the look and updates',
            'The old tweak pages, desktop widgets and quick search are gone, and Glow uses far less memory'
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
    if (-not $seen) { return @() }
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
    # The real definitions, at the start of a line (Invoke-GlowCommand is near
    # the end, so a download cut short fails here).
    if ($new.Length -lt 50000 -or $new -notmatch '(?m)^function Get-WindowXaml\b' -or $new -notmatch '(?m)^function Invoke-GlowCommand\b') {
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
    'updated'
}

# ---------------------------------------------------------------------------
# Keep my settings: big Windows updates sometimes put settings back to
# Windows' own. With this on, Glow re-applies your setup when you sign in.
# ---------------------------------------------------------------------------

# Runs Glow without the window. Returns the exit code.
# Takes away what Glow added outside its own folder: the scheduled tasks and
# the Start menu shortcuts it made. Your settings stay as they are. Used when
# Glow is uninstalled. Returns what it did.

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

# Glass unless you switched it off: every Windows 10 and 11 can blur
# behind a window (with transparency effects on or off).
function Get-GlassWindowOffPath { Join-Path $script:DataDir 'glass-window-off' }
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

# Downloads in the background; a timer picks up the result, so the window
# never waits for the network.

# === Volume and brightness =======================================

# Volume and brightness for the control centre, and -Volume / -Brightness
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

# === Now playing =================================================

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

# === Calendar and timer ==========================================
      # first day of the month on show
      # the date "today" was last drawn for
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

# === App launcher ================================================
# Apps and games the apps panel can open, found once and cached.
$script:LauncherApps = @()          # everything found, sorted by name
$script:LauncherScanTime = $null    # when we last looked
$script:LauncherIcons = @{}         # app id -> picture (or $false when it has none)
$script:LauncherLinks = $null       # Start menu shortcut name -> file, built on first use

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

# === Network and bluetooth =======================================
# Wi-Fi and Bluetooth for the control centre, and the -Bluetooth command.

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
function Open-NetworkSettings([string]$Uri, [string]$Fallback) {
    try { Start-Process $Uri } catch {
        if ($Fallback) { try { Start-Process $Fallback } catch { Set-Status "Couldn't open Windows settings: $($_.Exception.Message)" } }
        else { Set-Status "Couldn't open Windows settings: $($_.Exception.Message)" }
    }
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

# === Quick actions ===============================================

# Screenshot, lock, sleep, restart and shut down, for the control centre and apps panel.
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
function Confirm-Glow([string]$Text, [string]$Title) {
    ([Windows.MessageBox]::Show($Text, $Title, 'YesNo', 'Question')) -eq 'Yes'
}

function Invoke-PowerAction {
    param([string]$Action, [bool]$Confirm = $true)
    $id = ConvertTo-QuickActionsId $Action
    if (-not $id) { throw "Unknown action: $Action" }
    $def = @($script:QuickActionsList | Where-Object { $_.Id -eq $id })[0]
    if ($Confirm -and $def.Ask) {
        $what = @{ sleep = 'Put the PC to sleep'; restart = 'Restart the PC'; shutdown = 'Shut down the PC' }[$id]
        $text = "$what now?"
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

# === Microphone ==================================================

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

# === Glass dock ==================================================
# The glass dock: a floating glass bar with your favourite apps, along the
# bottom of the screen. It runs as its own hidden Glow process
# (-Dock start); the settings window and -Dock on/off switch it on and off.
# On uninstall remove: the Run value 'Glow glass dock' (HKCU ...\Run), the
# process started with '-Dock start' (signal the 'Glow.Dock.Quit' event) and
# the file dock.json in Glow's data folder.
$script:DockRunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$script:DockRunName = 'Glow glass dock'
$script:DockUi = $null
$script:DockQuit = $null
$script:DockTick = 0
$script:DockIconCache = @{}

function Get-DockPath { Join-Path $script:DataDir 'dock.json' }

# What dock.json holds: @{ On; Pins } where Pins is $null until the user (or
# the first start) has decided on the pins.
function Read-DockSettings {
    $result = @{ On = $false; Pins = $null; Taskbar = $true; Hidden = @() }
    $path = Get-DockPath
    if (-not (Test-Path -LiteralPath $path)) { return $result }
    try {
        $j = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
        if ($j.PSObject.Properties['on']) { $result.On = [bool]$j.on }
        if ($j.PSObject.Properties['taskbar']) { $result.Taskbar = [bool]$j.taskbar }
        if ($j.PSObject.Properties['hidden'] -and $null -ne $j.hidden) { $result.Hidden = @(@($j.hidden) | ForEach-Object { [string]$_ }) }
        if ($j.PSObject.Properties['pins'] -and $null -ne $j.pins) {
            $result.Pins = @(@($j.pins) | Where-Object { $_ -and $_.PSObject.Properties['name'] } | ForEach-Object {
                    @{
                        Name  = [string]$_.name
                        AppId = $(if ($_.PSObject.Properties['appId']) { [string]$_.appId } else { '' })
                        Exe   = $(if ($_.PSObject.Properties['exe']) { [string]$_.exe } else { '' })
                        Path  = $(if ($_.PSObject.Properties['path']) { [string]$_.path } else { '' })
                    }
                })
        }
    }
    catch { }
    $result
}

# -Taskbar and -Hidden keep what dock.json has when they're left out.
function Save-DockSettings {
    param([bool]$On, $Pins, $Taskbar = $null, $Hidden = $null)
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    $old = Read-DockSettings
    $data = [ordered]@{ on = $On }
    $data.taskbar = $(if ($null -ne $Taskbar) { [bool]$Taskbar } else { $old.Taskbar })
    $data.hidden = @($(if ($null -ne $Hidden) { @($Hidden) } else { @($old.Hidden) }) | Where-Object { $_ })
    # No pins key until they're decided, so the defaults can still be found.
    if ($null -ne $Pins) {
        $data.pins = @(@($Pins) | Where-Object { $_ } | ForEach-Object {
                $o = [ordered]@{ name = $_.Name; appId = $_.AppId; exe = $_.Exe }
                if ($_.ContainsKey('Path') -and $_.Path) { $o.path = $_.Path }
                $o
            })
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
    # A dock that was stopped by force can't give the taskbar back itself.
    if (-not (Test-DockRunning)) { try { Restore-GlowTaskbar } catch { } }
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

# --- The dock as the taskbar -----------------------------------------------------
# With "Use the dock as the taskbar" on (the default), the dock hides the
# Windows taskbar while it runs, keeps the bottom of the screen for itself
# (maximized windows stop above it, like with the taskbar) and shows what
# the taskbar shows: your taskbar pins and every open window, the active one
# lit up. When the dock closes, the taskbar comes back as it was; if the dock
# ever stops without closing, the next Glow start puts it back
# (taskbar.json remembers how it was).
$script:DockBarSource = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
namespace GlowBar {
public class Win {
    public IntPtr Handle; public int Pid; public string Title; public string Path; public bool Minimized;
}
public static class Native {
    delegate bool EnumProc(IntPtr h, IntPtr l);
    delegate void WinEventProc(IntPtr hook, uint ev, IntPtr h, int obj, int child, uint thread, uint time);
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] struct APPBARDATA { public int cbSize; public IntPtr hWnd; public uint uCallbackMessage; public uint uEdge; public RECT rc; public IntPtr lParam; }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct SHFILEINFO {
        public IntPtr hIcon; public int iIcon; public uint attr;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string name;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 80)] public string type;
    }
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongW")] static extern int GetWindowLong(IntPtr h, int i);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out int pid);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern void SwitchToThisWindow(IntPtr h, bool alt);
    [DllImport("user32.dll")] static extern int GetSystemMetrics(int i);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern uint RegisterWindowMessage(string s);
    [DllImport("user32.dll")] static extern IntPtr SetWinEventHook(uint min, uint max, IntPtr mod, WinEventProc f, uint pid, uint tid, uint flags);
    [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr h);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int size);
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool QueryFullProcessImageName(IntPtr h, int flags, StringBuilder s, ref int size);
    [DllImport("shell32.dll")] static extern IntPtr SHAppBarMessage(uint msg, ref APPBARDATA d);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SHGetFileInfo(string path, uint attr, ref SHFILEINFO fi, uint size, uint flags);
    [DllImport("shell32.dll")] static extern int SHGetImageList(int list, ref Guid riid, out IntPtr ppv);
    [DllImport("comctl32.dll")] static extern IntPtr ImageList_GetIcon(IntPtr himl, int i, int flags);

    static string ClassOf(IntPtr h) { StringBuilder sb = new StringBuilder(256); GetClassName(h, sb, 256); return sb.ToString(); }

    public static string ProcessPath(int pid) {
        IntPtr h = OpenProcess(0x1000, false, pid);
        if (h == IntPtr.Zero) { return ""; }
        try { StringBuilder sb = new StringBuilder(1024); int n = sb.Capacity; return QueryFullProcessImageName(h, 0, sb, ref n) ? sb.ToString() : ""; }
        finally { CloseHandle(h); }
    }

    // The windows the Windows taskbar would show, in Z order.
    public static List<Win> TaskbarWindows() {
        List<Win> list = new List<Win>();
        int me = System.Diagnostics.Process.GetCurrentProcess().Id;
        EnumWindows(delegate (IntPtr h, IntPtr l) {
            if (!IsWindowVisible(h)) { return true; }
            int ex = GetWindowLong(h, -20);
            bool appWin = (ex & 0x40000) != 0;
            if (!appWin && ((ex & 0x80) != 0 || (ex & 0x08000000) != 0 || GetWindow(h, 4) != IntPtr.Zero)) { return true; }
            int cloaked;
            if (DwmGetWindowAttribute(h, 14, out cloaked, 4) == 0 && cloaked != 0) { return true; }
            int len = GetWindowTextLength(h);
            if (len == 0) { return true; }
            string c = ClassOf(h);
            if (c == "Progman" || c == "WorkerW" || c == "Shell_TrayWnd" || c == "Shell_SecondaryTrayWnd") { return true; }
            int pid; GetWindowThreadProcessId(h, out pid);
            if (pid == me) { return true; }
            StringBuilder sb = new StringBuilder(len + 1); GetWindowText(h, sb, len + 1);
            string path = ProcessPath(pid);
            if (path.EndsWith("ApplicationFrameHost.exe", StringComparison.OrdinalIgnoreCase)) {
                // A Store app: the real app is a child window of another process.
                string inner = "";
                EnumChildWindows(h, delegate (IntPtr ch, IntPtr l2) {
                    int cp; GetWindowThreadProcessId(ch, out cp);
                    if (cp != pid) { inner = ProcessPath(cp); return false; }
                    return true;
                }, IntPtr.Zero);
                if (inner.Length > 0) { path = inner; }
            }
            Win w = new Win(); w.Handle = h; w.Pid = pid; w.Title = sb.ToString(); w.Path = path; w.Minimized = IsIconic(h);
            list.Add(w);
            return true;
        }, IntPtr.Zero);
        return list;
    }

    // The last window outside the dock that had the focus (a click on the
    // dock takes it, so this is how the dock knows the active app).
    public static IntPtr LastForeground = IntPtr.Zero;
    static WinEventProc fgProc;
    static IntPtr fgHook = IntPtr.Zero;
    public static void WatchForeground() {
        if (fgHook != IntPtr.Zero) { return; }
        int me = System.Diagnostics.Process.GetCurrentProcess().Id;
        LastForeground = GetForegroundWindow();
        fgProc = delegate (IntPtr hook, uint ev, IntPtr h, int obj, int child, uint thread, uint time) {
            if (h == IntPtr.Zero) { return; }
            int p; GetWindowThreadProcessId(h, out p);
            if (p != me) { LastForeground = h; }
        };
        fgHook = SetWinEventHook(3, 3, IntPtr.Zero, fgProc, 0, 0, 0);
    }

    public static void Activate(IntPtr h) {
        if (IsIconic(h)) { ShowWindow(h, 9); }
        if (!SetForegroundWindow(h)) { SwitchToThisWindow(h, true); }
        LastForeground = h;
    }
    public static void Minimize(IntPtr h) { ShowWindow(h, 6); }
    public static void Close(IntPtr h) { PostMessage(h, 0x0010, IntPtr.Zero, IntPtr.Zero); }

    // A 48 pixel icon (32 when Windows has no bigger one) for a file, shortcut or program.
    public static IntPtr BigIcon(string path) {
        SHFILEINFO fi = new SHFILEINFO();
        if (SHGetFileInfo(path, 0, ref fi, (uint)Marshal.SizeOf(fi), 0x4000) != IntPtr.Zero) {
            Guid g = new Guid("46EB5926-582E-4017-9FDF-E8998DAA0950");
            IntPtr il;
            try {
                if (SHGetImageList(2, ref g, out il) == 0) {
                    IntPtr icon = ImageList_GetIcon(il, fi.iIcon, 1);
                    if (icon != IntPtr.Zero) { return icon; }
                }
            }
            catch { }
        }
        fi = new SHFILEINFO();
        SHGetFileInfo(path, 0, ref fi, (uint)Marshal.SizeOf(fi), 0x100);
        return fi.hIcon;
    }

    // --- The Windows taskbar ---
    static List<IntPtr> Trays() {
        List<IntPtr> list = new List<IntPtr>();
        EnumWindows(delegate (IntPtr h, IntPtr l) {
            string c = ClassOf(h);
            if ((c == "Shell_TrayWnd" || c == "Shell_SecondaryTrayWnd") && !GlowBar.Tray.IsOurs(h)) { list.Add(h); }
            return true;
        }, IntPtr.Zero);
        return list;
    }
    static APPBARDATA Bar(IntPtr h) { APPBARDATA d = new APPBARDATA(); d.cbSize = Marshal.SizeOf(d); d.hWnd = h; return d; }
    static IntPtr Tray() { foreach (IntPtr t in Trays()) { if (ClassOf(t) == "Shell_TrayWnd") { return t; } } return IntPtr.Zero; }
    public static bool GetAutoHide() { APPBARDATA d = Bar(Tray()); return (SHAppBarMessage(4, ref d).ToInt64() & 1) != 0; }
    public static void SetAutoHide(bool on) { APPBARDATA d = Bar(Tray()); d.lParam = (IntPtr)(on ? 1 : 2); SHAppBarMessage(10, ref d); }
    public static bool TaskbarVisible() { foreach (IntPtr t in Trays()) { if (IsWindowVisible(t)) { return true; } } return false; }
    public static void ShowTaskbars(bool show) { foreach (IntPtr t in Trays()) { ShowWindow(t, show ? 5 : 0); } }

    // --- The dock's own space at the bottom of the screen (an app bar) ---
    static uint barMsg = 0;
    public static volatile bool PosChanged = false;
    public static volatile int FullScreen = -1;
    public static void RegisterBar(IntPtr h) {
        barMsg = RegisterWindowMessage("GlowDockAppBar");
        APPBARDATA d = Bar(h); d.uCallbackMessage = barMsg;
        SHAppBarMessage(0, ref d);
        System.Windows.Interop.HwndSource src = System.Windows.Interop.HwndSource.FromHwnd(h);
        if (src != null) { src.AddHook(Hook); }
    }
    static IntPtr Hook(IntPtr hwnd, int msg, IntPtr w, IntPtr l, ref bool handled) {
        if (barMsg != 0 && (uint)msg == barMsg) {
            int code = w.ToInt32();
            if (code == 1) { PosChanged = true; }
            else if (code == 2) { FullScreen = l != IntPtr.Zero ? 1 : 0; }
        }
        return IntPtr.Zero;
    }
    // Keeps $height pixels along the bottom of the main screen. Returns the top edge.
    public static int SetBarBottom(IntPtr h, int height) {
        APPBARDATA d = Bar(h);
        d.uEdge = 3;
        d.rc.Left = 0; d.rc.Right = GetSystemMetrics(0);
        d.rc.Bottom = GetSystemMetrics(1); d.rc.Top = d.rc.Bottom - height;
        SHAppBarMessage(2, ref d);
        d.rc.Top = d.rc.Bottom - height;
        SHAppBarMessage(3, ref d);
        return d.rc.Top;
    }
    public static void RemoveBar(IntPtr h) { APPBARDATA d = Bar(h); SHAppBarMessage(1, ref d); barMsg = 0; }
}

// --- Tray icons -------------------------------------------------------------
// Apps add their tray icons by sending them to the window of class
// Shell_TrayWnd that comes first. While the dock is the taskbar it keeps a
// hidden window of that class on top, so it hears every icon, and passes
// every message on to the Windows taskbar, so Windows keeps working as before.
public class TrayIcon {
    public string Key = ""; public IntPtr Owner; public uint Id; public uint CallbackMessage; public uint Version;
    public string Tip = ""; public bool Hidden; public IntPtr Icon; public string Path = "";
    public TrayIcon Copy() { TrayIcon t = (TrayIcon)MemberwiseClone(); t.Icon = IntPtr.Zero; return t; }
}
public static class Tray {
    delegate IntPtr WndProc(IntPtr h, uint m, IntPtr w, IntPtr l);
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct WNDCLASS {
        public uint style; public WndProc lpfnWndProc; public int cbClsExtra, cbWndExtra;
        public IntPtr hInstance, hIcon, hCursor, hbrBackground; public string lpszMenuName, lpszClassName;
    }
    [StructLayout(LayoutKind.Sequential)] struct COPYDATA { public IntPtr dwData; public int cbData; public IntPtr lpData; }
    [StructLayout(LayoutKind.Sequential)] struct MSG { public IntPtr hwnd; public uint message; public IntPtr wParam, lParam; public uint time; public int x, y; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern ushort RegisterClassW(ref WNDCLASS c);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateWindowExW(uint ex, string cls, string title, uint style, int x, int y, int w, int h, IntPtr parent, IntPtr menu, IntPtr inst, IntPtr param);
    [DllImport("user32.dll")] static extern IntPtr DefWindowProcW(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern bool DestroyWindow(IntPtr h);
    [DllImport("user32.dll")] static extern int GetMessageW(out MSG m, IntPtr h, uint min, uint max);
    [DllImport("user32.dll")] static extern bool TranslateMessage(ref MSG m);
    [DllImport("user32.dll")] static extern IntPtr DispatchMessageW(ref MSG m);
    [DllImport("user32.dll")] static extern void PostQuitMessage(int code);
    [DllImport("user32.dll")] static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern bool SendNotifyMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, IntPtr l, uint flags, uint ms, out IntPtr result);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindowExW(IntPtr parent, IntPtr after, string cls, string title);
    [DllImport("user32.dll")] static extern bool IsWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] static extern IntPtr CopyIcon(IntPtr h);
    [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);
    [DllImport("user32.dll")] static extern bool AllowSetForegroundWindow(int pid);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out int pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern uint RegisterWindowMessageW(string s);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr GetModuleHandleW(string name);

    const string Title = "GlowTray";
    static readonly object gate = new object();
    static List<TrayIcon> icons = new List<TrayIcon>();
    static IntPtr hwnd = IntPtr.Zero;
    static Thread thread;
    static WndProc proc;
    static uint taskbarCreated;
    static IntPtr explorer = IntPtr.Zero;
    // Goes up by one each time an icon is added, changed or removed.
    public static volatile int Changes = 0;
    // Where the icons are on screen (what apps get when they ask where their icon is).
    public static int Left, Top, Right, Bottom;

    public static bool Running { get { return hwnd != IntPtr.Zero; } }
    public static bool IsOurs(IntPtr h) {
        if (h == IntPtr.Zero) { return false; }
        if (h == hwnd) { return true; }
        StringBuilder sb = new StringBuilder(16);
        GetWindowTextW(h, sb, 16);
        return sb.ToString() == Title;
    }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);

    public static bool Start() {
        if (hwnd != IntPtr.Zero) { return true; }
        taskbarCreated = RegisterWindowMessageW("TaskbarCreated");
        ManualResetEvent ready = new ManualResetEvent(false);
        thread = new Thread(Loop);
        thread.IsBackground = true;
        thread.Start(ready);
        ready.WaitOne(5000);
        if (hwnd == IntPtr.Zero) { return false; }
        explorer = Explorer();
        // Every app adds its icons again (as when Explorer restarts), now to us.
        Broadcast();
        return true;
    }
    public static void Stop() {
        IntPtr h = hwnd;
        if (h == IntPtr.Zero) { return; }
        PostMessageW(h, 0x0010, IntPtr.Zero, IntPtr.Zero);
        if (thread != null) { thread.Join(3000); }
        hwnd = IntPtr.Zero;
        thread = null;
        lock (gate) {
            foreach (TrayIcon t in icons) { if (t.Icon != IntPtr.Zero) { DestroyIcon(t.Icon); } }
            icons.Clear();
            Changes++;
        }
        // The icons go back to the Windows taskbar.
        Broadcast();
    }
    static void Broadcast() { SendNotifyMessageW((IntPtr)0xFFFF, taskbarCreated, IntPtr.Zero, IntPtr.Zero); }

    static void Loop(object o) {
        try {
            IntPtr inst = GetModuleHandleW(null);
            if (proc == null) {
                proc = WindowProc;
                WNDCLASS wc = new WNDCLASS();
                wc.lpfnWndProc = proc; wc.hInstance = inst; wc.lpszClassName = "Shell_TrayWnd";
                RegisterClassW(ref wc);
            }
            // Hidden, always on top (so it comes first), never in Alt+Tab.
            hwnd = CreateWindowExW(0x88, "Shell_TrayWnd", Title, 0x80000000, Left, Top, Math.Max(0, Right - Left), Math.Max(0, Bottom - Top), IntPtr.Zero, IntPtr.Zero, inst, IntPtr.Zero);
        }
        catch { hwnd = IntPtr.Zero; }
        ((ManualResetEvent)o).Set();
        if (hwnd == IntPtr.Zero) { return; }
        SetWindowPos(hwnd, (IntPtr)(-1), 0, 0, 0, 0, 0x13);
        MSG m;
        while (GetMessageW(out m, IntPtr.Zero, 0, 0) > 0) { TranslateMessage(ref m); DispatchMessageW(ref m); }
    }

    static IntPtr Explorer() {
        IntPtr h = IntPtr.Zero;
        while ((h = FindWindowExW(IntPtr.Zero, h, "Shell_TrayWnd", null)) != IntPtr.Zero) {
            if (!IsOurs(h)) { return h; }
        }
        return IntPtr.Zero;
    }
    static IntPtr Forward(uint m, IntPtr w, IntPtr l) {
        if (explorer == IntPtr.Zero || !IsWindow(explorer)) { explorer = Explorer(); }
        if (explorer == IntPtr.Zero) { return IntPtr.Zero; }
        IntPtr r;
        SendMessageTimeoutW(explorer, m, w, l, 0x2, 2000, out r);
        return r;
    }

    static IntPtr WindowProc(IntPtr h, uint m, IntPtr w, IntPtr l) {
        try {
            if (m == 0x0010) { DestroyWindow(h); return IntPtr.Zero; }
            if (m == 0x0002) { PostQuitMessage(0); return IntPtr.Zero; }
            if (m == 0x004A) {
                COPYDATA cd = (COPYDATA)Marshal.PtrToStructure(l, typeof(COPYDATA));
                long kind = cd.dwData.ToInt64();
                if (kind == 1) {
                    try { OnIcon(cd); } catch { }
                    Forward(m, w, l);
                    return (IntPtr)1;
                }
                if (kind == 3) { IntPtr r; if (IconRect(cd, out r)) { return r; } }
                return Forward(m, w, l);
            }
            if (m == taskbarCreated) { return IntPtr.Zero; }
            if (m == 0x0111 || (m >= 0x0400 && m < 0x8000) || m >= 0xC000) { return Forward(m, w, l); }
        }
        catch { }
        return DefWindowProcW(h, m, w, l);
    }

    static TrayIcon Find(string key) { foreach (TrayIcon t in icons) { if (t.Key == key) { return t; } } return null; }

    // Shell_NotifyIcon: [signature, NIM_ code, NOTIFYICONDATA with 32 bit handles].
    static void OnIcon(COPYDATA cd) {
        int n = cd.cbData; IntPtr p = cd.lpData;
        if (n < 32) { return; }
        uint msg = (uint)Marshal.ReadInt32(p, 4);
        IntPtr owner = new IntPtr(Marshal.ReadInt32(p, 12));
        uint id = (uint)Marshal.ReadInt32(p, 16);
        uint flags = (uint)Marshal.ReadInt32(p, 20);
        Guid guid = Guid.Empty;
        if ((flags & 0x20) != 0 && n >= 960) { byte[] b = new byte[16]; Marshal.Copy(new IntPtr(p.ToInt64() + 944), b, 0, 16); guid = new Guid(b); }
        string key = guid != Guid.Empty ? guid.ToString() : owner.ToInt64() + ":" + id;
        lock (gate) {
            TrayIcon t = Find(key);
            if (msg == 2) {
                if (t != null) { if (t.Icon != IntPtr.Zero) { DestroyIcon(t.Icon); } icons.Remove(t); Changes++; }
                return;
            }
            if (msg == 4) {
                if (t != null && n >= 812) { t.Version = (uint)Marshal.ReadInt32(p, 808); }
                return;
            }
            if (msg != 0 && msg != 1) { return; }
            if (t == null) {
                // An icon changed that we never saw added: only worth keeping with a picture.
                if (msg == 1 && (flags & 2) == 0) { return; }
                t = new TrayIcon();
                t.Key = key;
                int pid; GetWindowThreadProcessId(owner, out pid);
                t.Path = Native.ProcessPath(pid);
                icons.Add(t);
            }
            if (owner != IntPtr.Zero) { t.Owner = owner; }
            t.Id = id;
            if ((flags & 1) != 0) { t.CallbackMessage = (uint)Marshal.ReadInt32(p, 24); }
            if ((flags & 2) != 0) {
                IntPtr hi = new IntPtr(Marshal.ReadInt32(p, 28));
                IntPtr copy = hi == IntPtr.Zero ? IntPtr.Zero : CopyIcon(hi);
                if (t.Icon != IntPtr.Zero) { DestroyIcon(t.Icon); }
                t.Icon = copy;
            }
            if ((flags & 4) != 0 && n >= 288) {
                string tip = Marshal.PtrToStringUni(new IntPtr(p.ToInt64() + 32), 128);
                int z = tip.IndexOf('\0');
                t.Tip = z >= 0 ? tip.Substring(0, z) : tip;
            }
            if ((flags & 8) != 0 && n >= 296) {
                int state = Marshal.ReadInt32(p, 288), mask = Marshal.ReadInt32(p, 292);
                if ((mask & 1) != 0) { t.Hidden = (state & 1) != 0; }
            }
            Changes++;
        }
    }

    // Shell_NotifyIconGetRect: 1 asks for the top left corner, 2 the bottom right.
    static IntPtr Pack(int x, int y) { return (IntPtr)((y << 16) | (x & 0xFFFF)); }
    static bool IconRect(COPYDATA cd, out IntPtr r) {
        r = IntPtr.Zero;
        if (cd.cbData < 24 || Right <= Left) { return false; }
        int msg = Marshal.ReadInt32(cd.lpData, 4);
        string key = new IntPtr(Marshal.ReadInt32(cd.lpData, 16)).ToInt64() + ":" + (uint)Marshal.ReadInt32(cd.lpData, 20);
        if (cd.cbData >= 40) {
            byte[] b = new byte[16]; Marshal.Copy(new IntPtr(cd.lpData.ToInt64() + 24), b, 0, 16);
            Guid g = new Guid(b);
            if (g != Guid.Empty) { key = g.ToString(); }
        }
        lock (gate) { if (Find(key) == null) { return false; } }
        if (msg == 1) { r = Pack(Left, Top); return true; }
        if (msg == 2) { r = Pack(Right, Bottom); return true; }
        return false;
    }

    // Once a second: stay first, follow the dock, drop icons of apps that
    // closed, and ask for the icons again when Explorer started over.
    public static void Keep() {
        if (hwnd == IntPtr.Zero) { return; }
        SetWindowPos(hwnd, (IntPtr)(-1), Left, Top, Math.Max(0, Right - Left), Math.Max(0, Bottom - Top), 0x10);
        lock (gate) {
            int before = icons.Count;
            icons.RemoveAll(delegate (TrayIcon t) {
                if (t.Owner != IntPtr.Zero && IsWindow(t.Owner)) { return false; }
                if (t.Icon != IntPtr.Zero) { DestroyIcon(t.Icon); }
                return true;
            });
            if (icons.Count != before) { Changes++; }
        }
        IntPtr now = Explorer();
        if (now != IntPtr.Zero && now != explorer) {
            bool restarted = explorer != IntPtr.Zero && !IsWindow(explorer);
            explorer = now;
            if (restarted) { Broadcast(); }
        }
    }

    public static List<TrayIcon> Icons() {
        List<TrayIcon> list = new List<TrayIcon>();
        lock (gate) { foreach (TrayIcon t in icons) { TrayIcon c = t.Copy(); c.Hidden = t.Hidden || t.Icon == IntPtr.Zero; list.Add(c); } }
        return list;
    }
    public static System.Windows.Media.ImageSource Image(string key) {
        lock (gate) {
            TrayIcon t = Find(key);
            if (t == null || t.Icon == IntPtr.Zero) { return null; }
            try {
                System.Windows.Media.Imaging.BitmapSource s = System.Windows.Interop.Imaging.CreateBitmapSourceFromHIcon(t.Icon,
                    System.Windows.Int32Rect.Empty, System.Windows.Media.Imaging.BitmapSizeOptions.FromEmptyOptions());
                s.Freeze();
                return s;
            }
            catch { return null; }
        }
    }

    // A click on an icon, as the Windows taskbar sends it: 0 left, 1 right,
    // 2 double. x and y are where on screen (pixels).
    public static bool Click(string key, int button, int x, int y) {
        TrayIcon t;
        lock (gate) { t = Find(key); if (t != null) { t = t.Copy(); } }
        if (t == null || t.CallbackMessage == 0 || !IsWindow(t.Owner)) { return false; }
        int pid; GetWindowThreadProcessId(t.Owner, out pid);
        AllowSetForegroundWindow(pid);
        uint[] msgs;
        if (button == 1) { msgs = t.Version >= 3 ? new uint[] { 0x204, 0x205, 0x7B } : new uint[] { 0x204, 0x205 }; }
        else if (button == 2) { msgs = new uint[] { 0x201, 0x202, 0x203, 0x202 }; }
        else { msgs = t.Version >= 3 ? new uint[] { 0x201, 0x202, 0x400 } : new uint[] { 0x201, 0x202 }; }
        foreach (uint m in msgs) {
            IntPtr w, l;
            if (t.Version >= 4) { w = Pack(x, y); l = (IntPtr)(((long)(t.Id & 0xFFFF) << 16) | (m & 0xFFFF)); }
            else { w = (IntPtr)(long)t.Id; l = (IntPtr)(long)m; }
            SendNotifyMessageW(t.Owner, t.CallbackMessage, w, l);
        }
        return true;
    }
}
}
'@

function Initialize-DockBar {
    if ('GlowBar.Native' -as [type]) { return $true }
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    $refs = @([Windows.Interop.HwndSource].Assembly.Location, [Windows.Threading.Dispatcher].Assembly.Location)
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        $hash = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:DockBarSource))[0..5] | ForEach-Object { $_.ToString('x2') })
        $dll = Join-Path $script:DataDir "GlowBar-$hash.dll"
        if (-not (Test-Path -LiteralPath $dll)) {
            if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
            Add-Type -TypeDefinition $script:DockBarSource -ReferencedAssemblies $refs -OutputAssembly $dll -OutputType Library
        }
        if (-not ('GlowBar.Native' -as [type])) { Add-Type -Path $dll }
        return $true
    }
    catch {
        try { Add-Type -TypeDefinition $script:DockBarSource -ReferencedAssemblies $refs; return $true } catch { return $false }
    }
}

# The windows the taskbar would show: @{ Handle; Pid; Title; Path; Minimized }.
# Behind a function so tests can stand in.
# 'chrome' for C:\...\chrome.exe (or a shortcut's name without .lnk).
function Get-DockExeName([string]$Path) { (("$Path" -split '[\\/]')[-1]) -replace '\.[^.]*$', '' }

function Get-DockWindows {
    if (-not (Initialize-DockBar)) { return @() }
    try {
        @([GlowBar.Native]::TaskbarWindows() | ForEach-Object {
                @{ Handle = $_.Handle; Pid = $_.Pid; Title = [string]$_.Title; Path = [string]$_.Path; Minimized = [bool]$_.Minimized }
            })
    }
    catch { @() }
}

function Get-DockForeground {
    if (-not ('GlowBar.Native' -as [type])) { return [IntPtr]::Zero }
    [GlowBar.Native]::LastForeground
}

# What a taskbar shortcut opens, as a pin: Exe is the program's name without
# .exe, used to match its windows. Discord's shortcut starts Update.exe with
# --processStart Discord.exe; that counts as Discord.
function ConvertTo-DockLnkPin([string]$LnkPath, [string]$Target, [string]$Arguments) {
    $exe = ''
    if ($Target) { $exe = Get-DockExeName ($Target) }
    if ($Arguments -match '--processStart\s+"?([^"\s]+)\.exe') { $exe = $Matches[1] }
    @{
        Name   = Get-DockExeName ($LnkPath)
        AppId  = ''
        Exe    = $exe
        Path   = $LnkPath
        Target = $(if ($exe -eq (Get-DockExeName $Target)) { [string]$Target } else { '' })
        Source = 'taskbar'
    }
}

# The order of the taskbar's pins: Windows keeps the shortcut names, in
# order, inside the Taskband value. Names it doesn't mention go last.
function Get-DockTaskbandOrder([byte[]]$Bytes, [string[]]$Names) {
    $text = ''
    if ($Bytes) {
        $text = [Text.Encoding]::Unicode.GetString($Bytes)
        if ($Bytes.Length -gt 1) { $text += '|' + [Text.Encoding]::Unicode.GetString($Bytes, 1, $Bytes.Length - 1) }
    }
    $i = 0
    @($Names | ForEach-Object {
            $at = $text.IndexOf("$_", [StringComparison]::OrdinalIgnoreCase)
            [pscustomobject]@{ Name = $_; At = $(if ($at -ge 0) { $at } else { [int]::MaxValue }); I = $i++ }
        } | Sort-Object At, I | ForEach-Object { $_.Name })
}

# The apps pinned to the Windows taskbar, in its order.
function Get-DockTaskbarPins {
    $dir = Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar'
    if (-not (Test-Path -LiteralPath $dir)) { return @() }
    $files = @(Get-ChildItem -LiteralPath $dir -Filter '*.lnk' -ErrorAction SilentlyContinue)
    if (-not $files.Count) { return @() }
    $bytes = $null
    try { $bytes = [byte[]](Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband' -Name Favorites -ErrorAction Stop).Favorites } catch { }
    $order = Get-DockTaskbandOrder $bytes @($files | ForEach-Object { $_.Name })
    $shell = New-Object -ComObject WScript.Shell
    @(foreach ($n in $order) {
            $f = $files | Where-Object { $_.Name -eq $n } | Select-Object -First 1
            try {
                $l = $shell.CreateShortcut($f.FullName)
                ConvertTo-DockLnkPin $f.FullName ([string]$l.TargetPath) ([string]$l.Arguments)
            }
            catch { }
        })
}

# The dock's apps in taskbar mode: the taskbar's pins, then the dock's own
# pins that aren't on the taskbar, without the ones you hid.
function Get-DockBarPins {
    param($TaskbarPins, $DockPins, $Hidden)
    $out = @()
    foreach ($p in @($TaskbarPins) + @($DockPins)) {
        if (-not $p -or @($Hidden) -contains $p.Name) { continue }
        $dupe = $out | Where-Object { $_.Name -eq $p.Name -or ($p.Exe -and $_.Exe -eq $p.Exe) }
        if (-not $dupe) { $out += $p }
    }
    $out
}

# What the dock shows: each pin with its open windows, then every other app
# with windows open, grouped by program like the taskbar does.
# Returns @{ Key; Name; Pin; Windows; Path; Active } in order. Apps keep
# the place they had ($Order: the keys last time), new ones go last, and an
# app's windows stay in one order, so nothing jumps around as focus moves.
function Get-DockBarItems {
    param($Pins, $Windows, $Foreground = [IntPtr]::Zero, $Order = @())
    $left = [Collections.ArrayList]::new()
    foreach ($w in @(@($Windows) | Where-Object { $_ } | Sort-Object { [int64]$_.Handle })) { [void]$left.Add($w) }
    $items = @()
    foreach ($pin in @($Pins)) {
        if (-not $pin) { continue }
        $plain = ($pin.Name -replace '\s', '')
        $mine = @($left | Where-Object {
                $exe = Get-DockExeName ([string]$_.Path)
                ($pin.ContainsKey('Target') -and $pin.Target -and [string]$_.Path -eq $pin.Target) -or
                ($pin.Exe -and $exe -eq $pin.Exe) -or (-not $pin.Exe -and $exe -eq $plain)
            })
        foreach ($m in $mine) { $left.Remove($m) }
        $items += @{
            Key = "pin:$($pin.Name)"; Name = $pin.Name; Pin = $pin; Windows = $mine
            Path = $(if ($pin.ContainsKey('Path') -and $pin.Path) { $pin.Path } elseif ($mine.Count) { $mine[0].Path } else { '' })
            Active = [bool]($mine | Where-Object { $_.Handle -eq $Foreground })
        }
    }
    $groups = [ordered]@{}
    foreach ($w in $left) {
        $key = $(if ($w.Path) { ([string]$w.Path).ToLowerInvariant() } else { "pid:$($w.Pid)" })
        if (-not $groups.Contains($key)) { $groups[$key] = @() }
        $groups[$key] += $w
    }
    $known = @($Order)
    # (Windows PowerShell's sort isn't stable: first-seen order breaks ties.)
    $seen = 0
    $keys = @($groups.Keys | ForEach-Object {
            $i = [array]::IndexOf($known, "app:$_")
            [pscustomobject]@{ Key = $_; At = $(if ($i -lt 0) { [int]::MaxValue } else { $i }); Seen = $seen++ }
        } | Sort-Object At, Seen | ForEach-Object { $_.Key })
    foreach ($key in $keys) {
        $ws = @($groups[$key])
        $items += @{
            Key = "app:$key"; Name = $ws[0].Title; Pin = $null; Windows = $ws; Path = $ws[0].Path
            Active = [bool]($ws | Where-Object { $_.Handle -eq $Foreground })
        }
    }
    $items
}

# Which window a click brings forward: the one after the active one (so
# clicks cycle through an app's windows). 'minimize' when the app's only
# window is the active one and not minimized, as with the taskbar.
function Get-DockClickTarget($Windows, $Foreground) {
    $ws = @($Windows)
    if (-not $ws.Count) { return $null }
    $at = -1
    for ($i = 0; $i -lt $ws.Count; $i++) { if ($ws[$i].Handle -eq $Foreground) { $at = $i } }
    if ($at -lt 0) { return $ws[0] }
    if ($ws.Count -eq 1) { if ($ws[0].Minimized) { return $ws[0] } return 'minimize' }
    $ws[($at + 1) % $ws.Count]
}

# Icons by path (a shortcut or a program), cached.
function Get-DockPathIcon([string]$Path) {
    if (-not $Path) { return $null }
    if ($script:DockIconCache.ContainsKey($Path)) { return $script:DockIconCache[$Path] }
    $source = $null
    try {
        if ((Initialize-DockBar) -and (Test-Path -LiteralPath $Path)) {
            $h = [GlowBar.Native]::BigIcon($Path)
            if ($h -ne [IntPtr]::Zero) {
                $source = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($h, [Windows.Int32Rect]::Empty,
                    [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
                $source.Freeze()
                [void][GlowBar.Native]::DestroyIcon($h)
            }
        }
    }
    catch { $source = $null }
    $script:DockIconCache[$Path] = $source
    $source
}

# --- Taking over from the Windows taskbar -----------------------------------
function Get-DockTaskbarStatePath { Join-Path $script:DataDir 'taskbar.json' }
$script:DockTaskbarOn = $false

function Enable-DockTaskbar {
    if ($script:DockTaskbarOn -or -not $script:DockUi) { return }
    if (-not (Initialize-DockBar)) { return }
    $path = Get-DockTaskbarStatePath
    # Remember how the taskbar was, once (a restart of the dock keeps the first).
    if (-not (Test-Path -LiteralPath $path)) {
        ConvertTo-Json -InputObject @{ autoHide = [GlowBar.Native]::GetAutoHide() } | Set-Content -LiteralPath $path -Encoding UTF8
    }
    [GlowBar.Native]::SetAutoHide($true)
    [GlowBar.Native]::ShowTaskbars($false)
    Start-DockTray
    $hwnd = [Windows.Interop.WindowInteropHelper]::new($script:DockUi.Window).Handle
    [GlowBar.Native]::RegisterBar($hwnd)
    $script:DockTaskbarOn = $true
    Set-DockBarSpace
}

# Keeps the dock's height (plus a gap above and below) along the bottom.
function Set-DockBarSpace {
    $ui = $script:DockUi
    if (-not $script:DockTaskbarOn -or -not $ui -or $ui.Window.ActualHeight -le 0) { return }
    $scale = 1.0
    try { $scale = [Windows.PresentationSource]::FromVisual($ui.Window).CompositionTarget.TransformToDevice.M22 } catch { }
    $dip = $ui.Window.ActualHeight - 2 * 16 + 2 * 8
    $hwnd = [Windows.Interop.WindowInteropHelper]::new($ui.Window).Handle
    [void][GlowBar.Native]::SetBarBottom($hwnd, [int][Math]::Ceiling($dip * $scale))
    Set-DockWindowPosition
}

function Disable-DockTaskbar {
    Stop-DockTray
    if ($script:DockTaskbarOn -and $script:DockUi) {
        try { [GlowBar.Native]::RemoveBar([Windows.Interop.WindowInteropHelper]::new($script:DockUi.Window).Handle) } catch { }
    }
    $script:DockTaskbarOn = $false
    Restore-GlowTaskbar
}

# Puts the Windows taskbar back as it was before the dock took over. Safe to
# call any time: does nothing unless taskbar.json says the dock changed it.
function Restore-GlowTaskbar {
    $path = Get-DockTaskbarStatePath
    if (-not (Test-Path -LiteralPath $path)) { return }
    $autoHide = $false
    try { $autoHide = [bool](Get-Content -LiteralPath $path -Raw | ConvertFrom-Json).autoHide } catch { }
    if (Initialize-DockBar) {
        try { [GlowBar.Native]::SetAutoHide($autoHide); [GlowBar.Native]::ShowTaskbars($true) } catch { }
    }
    Remove-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
}

# Each second while the dock is the taskbar: keep the Windows taskbar hidden
# (Windows shows it again after Explorer restarts), make room again when
# Windows asks, and step aside for full-screen games and videos.
function Step-DockTaskbar {
    if (-not $script:DockTaskbarOn) { return }
    if ([GlowBar.Native]::TaskbarVisible()) { [GlowBar.Native]::ShowTaskbars($false) }
    if ([GlowBar.Native]::PosChanged) { [GlowBar.Native]::PosChanged = $false; Set-DockBarSpace }
    $fs = [GlowBar.Native]::FullScreen
    if ($fs -ge 0) {
        [GlowBar.Native]::FullScreen = -1
        $w = $script:DockUi.Window
        if ($fs -eq 1) { Hide-DockPanel; $w.Topmost = $false; $w.Visibility = 'Hidden' }
        else { $w.Visibility = 'Visible'; $w.Topmost = $true; Set-DockWindowPosition }
    }
}

# --- Tray icons ---------------------------------------------------------------
# While the dock is the taskbar, the apps' tray icons (the ones by the clock)
# show on the dock: GlowBar.Tray hears them instead of the hidden Windows
# taskbar, and passes everything on to it, so they go back when the dock stops.
function Start-DockTray {
    try { if (Initialize-DockBar) { [void][GlowBar.Tray]::Start() } }
    catch { Write-Warning "The dock couldn't show the tray icons: $($_.Exception.Message)" }
}

function Stop-DockTray {
    if (-not ('GlowBar.Tray' -as [type])) { return }
    try { [GlowBar.Tray]::Stop() } catch { }
    if ($script:DockUi) {
        $script:DockUi.TrayPanel.Children.Clear()
        $script:DockUi.TrayPanel.Visibility = 'Collapsed'
        $script:DockUi.TrayChanges = -1
    }
}

# The icons to show: @{ Key; Tip; Path }, without hidden ones. $Icons stands
# in for the live list in tests.
function Get-DockTrayIcons($Icons = $null) {
    if ($null -eq $Icons) {
        if (-not ('GlowBar.Tray' -as [type]) -or -not [GlowBar.Tray]::Running) { return @() }
        $Icons = @([GlowBar.Tray]::Icons())
    }
    @($Icons | Where-Object { $_ -and -not $_.Hidden } | ForEach-Object {
            $tip = [string]$_.Tip
            if (-not $tip.Trim()) { $tip = Get-DockExeName $_.Path }
            @{ Key = [string]$_.Key; Tip = $tip; Path = [string]$_.Path }
        })
}

# One tray icon: a click goes to its app, as a click on the Windows taskbar would.
function New-DockTrayButton($Icon) {
    $cell = [Windows.Controls.Grid]::new()
    $cell.Width = 26
    $cell.Height = 40
    $cell.Background = [Windows.Media.Brushes]::Transparent
    $cell.Cursor = 'Hand'
    $cell.Tag = $Icon.Key
    if ($Icon.Tip) { $cell.ToolTip = $Icon.Tip }
    $img = [Windows.Controls.Image]::new()
    $img.Width = 18
    $img.Height = 18
    $img.Stretch = 'Uniform'
    [Windows.Media.RenderOptions]::SetBitmapScalingMode($img, 'HighQuality')
    try { $img.Source = [GlowBar.Tray]::Image($Icon.Key) } catch { }
    [void]$cell.Children.Add($img)
    $send = {
        param($s, [int]$Button)
        $pt = $s.PointToScreen([Windows.Point]::new($s.ActualWidth / 2, $s.ActualHeight / 2))
        [void][GlowBar.Tray]::Click([string]$s.Tag, $Button, [int]$pt.X, [int]$pt.Y)
    }.GetNewClosure()
    # A double click is sent whole when it starts; its second release sends nothing.
    $state = @{ Double = $false }
    $cell.Add_MouseLeftButtonDown({
            param($s, $e)
            $state.Double = $e.ClickCount -ge 2
            if ($state.Double) { try { & $send $s 2 } catch { } }
            $e.Handled = $true
        }.GetNewClosure())
    $cell.Add_MouseLeftButtonUp({ param($s, $e) if (-not $state.Double) { try { & $send $s 0 } catch { } }; $e.Handled = $true }.GetNewClosure())
    $cell.Add_MouseRightButtonUp({ param($s, $e) try { & $send $s 1 } catch { }; $e.Handled = $true }.GetNewClosure())
    $cell
}

# Each second: rebuild the icons when one was added, changed or removed, and
# tell Windows where they are (apps put their pop-ups next to them).
function Update-DockTray {
    $ui = $script:DockUi
    if (-not $ui -or -not ('GlowBar.Tray' -as [type]) -or -not [GlowBar.Tray]::Running) { return }
    $changes = [GlowBar.Tray]::Changes
    if ($changes -ne $ui.TrayChanges) {
        $ui.TrayChanges = $changes
        $ui.TrayPanel.Children.Clear()
        foreach ($icon in @(Get-DockTrayIcons)) { [void]$ui.TrayPanel.Children.Add((New-DockTrayButton $icon)) }
        $ui.TrayPanel.Visibility = $(if ($ui.TrayPanel.Children.Count) { 'Visible' } else { 'Collapsed' })
    }
    $target = $(if ($ui.TrayPanel.Visibility -eq 'Visible' -and $ui.TrayPanel.ActualWidth -gt 0) { $ui.TrayPanel } else { $ui.Window })
    try {
        $a = $target.PointToScreen([Windows.Point]::new(0, 0))
        $b = $target.PointToScreen([Windows.Point]::new($target.ActualWidth, $target.ActualHeight))
        [GlowBar.Tray]::Left = [int]$a.X; [GlowBar.Tray]::Top = [int]$a.Y
        [GlowBar.Tray]::Right = [int]$b.X; [GlowBar.Tray]::Bottom = [int]$b.Y
    }
    catch { }
    [GlowBar.Tray]::Keep()
}

# One app on the dock: its icon, and under it a dot while it has windows
# open (a wider bar when it is the active app). Tag is the item from
# Get-DockBarItems; Update-DockWindow swaps in a fresh one every second.
function New-DockPinButton($Item) {
    if ($Item -and -not $Item.ContainsKey('Key')) {
        $Item = @{ Key = "pin:$($Item.Name)"; Name = $Item.Name; Pin = $Item; Windows = @(); Path = ''; Active = $false }
    }
    $cell = [Windows.Controls.Grid]::new()
    $cell.Width = 52
    $cell.Height = 56
    $cell.Cursor = 'Hand'
    $cell.Background = [Windows.Media.Brushes]::Transparent
    $cell.ToolTip = $Item.Name
    $cell.Tag = $Item
    $holder = [Windows.Controls.Grid]::new()
    $holder.Width = 44
    $holder.Height = 44
    $holder.VerticalAlignment = 'Top'
    $holder.Margin = '0,3,0,0'
    $holder.RenderTransformOrigin = [Windows.Point]::new(0.5, 0.5)
    $holder.RenderTransform = [Windows.Media.ScaleTransform]::new(1, 1)
    $icon = $null
    if ($Item.Path) { $icon = Get-DockPathIcon $Item.Path }
    if (-not $icon -and $Item.Pin) { $icon = Get-DockIcon $Item.Pin }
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
        $name = "$($Item.Name)".Trim()
        $letter.Text = $(if ($name) { $name.Substring(0, 1).ToUpper() } else { '?' })
        $letter.FontSize = 20
        $letter.FontWeight = 'SemiBold'
        $letter.Foreground = ConvertTo-Brush '#FFFFFF'
        $letter.HorizontalAlignment = 'Center'
        $letter.VerticalAlignment = 'Center'
        $circle.Child = $letter
        [void]$holder.Children.Add($circle)
    }
    [void]$cell.Children.Add($holder)
    $dot = [Windows.Controls.Border]::new()
    $dot.Width = 5
    $dot.Height = 4
    $dot.CornerRadius = 2
    $dot.Background = ConvertTo-Brush '#FFFFFF'
    $dot.VerticalAlignment = 'Bottom'
    $dot.HorizontalAlignment = 'Center'
    $dot.Margin = '0,0,0,1'
    $dot.Visibility = 'Hidden'
    $dot.Name = 'RunningDot'
    [void]$cell.Children.Add($dot)
    Set-DockItemLook $cell
    $cell.Add_MouseEnter({ param($s, $e) Set-DockIconScale $s 1.15 })
    $cell.Add_MouseLeave({ param($s, $e) Set-DockIconScale $s 1 })
    $cell.Add_MouseLeftButtonUp({ param($s, $e) try { Invoke-DockItemClick $s } catch { } })
    $menu = [Windows.Controls.ContextMenu]::new()
    $menu.Add_Opened({ param($m, $e) try { Update-DockItemMenu $m } catch { } })
    [void]$menu.Items.Add([Windows.Controls.MenuItem]::new())
    $cell.ContextMenu = $menu
    $cell
}

# The dot: hidden with no windows, a dot when open, a bar when active.
function Set-DockItemLook($Cell) {
    $item = $Cell.Tag
    $n = @($item.Windows).Count
    $tip = $item.Name
    if ($n -eq 1) { $tip = $item.Windows[0].Title }
    elseif ($n -gt 1) { $tip = "$($item.Name) ($n windows)" }
    $Cell.ToolTip = $tip
    foreach ($c in $Cell.Children) {
        if ($c.Name -ne 'RunningDot') { continue }
        $c.Visibility = $(if ($n) { 'Visible' } else { 'Hidden' })
        $c.Width = $(if ($item.Active) { 16 } else { 5 })
        $c.Opacity = $(if ($item.Active) { 1 } else { 0.75 })
    }
    $Cell.Background = $(if ($item.Active) { ConvertTo-Brush '#1FFFFFFF' } else { [Windows.Media.Brushes]::Transparent })
}

# Opens what an item opens: its panel (Discord, Spotify), otherwise the
# app (when nothing is open), or brings its window forward, or minimizes it
# when it is already in front.
function Invoke-DockItemClick($Cell) {
    $item = $Cell.Tag
    $panel = $(if ($item.Pin) { Get-DockPinPanel $item.Pin.Name } else { '' })
    if ($panel -and @($item.Windows).Count -and (Show-DockPanel $panel $Cell)) { return }
    if (-not @($item.Windows).Count) { Start-DockItem $item; return }
    $target = Get-DockClickTarget $item.Windows (Get-DockForeground)
    if ($target -eq 'minimize') { [GlowBar.Native]::Minimize($item.Windows[0].Handle); [GlowBar.Native]::LastForeground = [IntPtr]::Zero }
    elseif ($target) { [GlowBar.Native]::Activate($target.Handle) }
    Update-DockWindow
}

# Starts an item's app (another window of it, when it is open already).
function Start-DockItem($Item) {
    $pin = $Item.Pin
    if ($pin -and $pin.ContainsKey('Path') -and $pin.Path) { Start-Process -FilePath $pin.Path; return }
    if ($pin -and $pin.AppId) { $l = Get-DockLaunch $pin; Start-Process -FilePath $l.File -ArgumentList $l.Arguments; return }
    if ($Item.Path) { Start-Process -FilePath $Item.Path }
}

# The right-click menu, made fresh each time: the app's windows, a new
# window, close, and pin or remove.
function Update-DockItemMenu($Menu) {
    $item = $Menu.PlacementTarget.Tag
    $Menu.Items.Clear()
    function Add-Entry([string]$Header, $Tag, [scriptblock]$Click) {
        $mi = [Windows.Controls.MenuItem]::new()
        $mi.Header = $Header
        $mi.Tag = $Tag
        $mi.Add_Click($Click)
        [void]$Menu.Items.Add($mi)
    }
    foreach ($w in @($item.Windows)) {
        $title = "$($w.Title)"
        if ($title.Length -gt 48) { $title = $title.Substring(0, 47) + '...' }
        Add-Entry $title $w { param($s, $e) try { [GlowBar.Native]::Activate($s.Tag.Handle) } catch { } }
    }
    if (@($item.Windows).Count) { [void]$Menu.Items.Add([Windows.Controls.Separator]::new()) }
    Add-Entry $(if (@($item.Windows).Count) { 'New window' } else { "Open $($item.Name)" }) $item { param($s, $e) try { Start-DockItem $s.Tag } catch { } }
    if (@($item.Windows).Count) {
        $label = $(if (@($item.Windows).Count -gt 1) { 'Close all windows' } else { 'Close window' })
        Add-Entry $label $item { param($s, $e) foreach ($w in @($s.Tag.Windows)) { try { [GlowBar.Native]::Close($w.Handle) } catch { } } }
    }
    [void]$Menu.Items.Add([Windows.Controls.Separator]::new())
    if (-not $item.Pin) {
        Add-Entry 'Pin to dock' $item {
            param($s, $e)
            try {
                $name = Get-DockExeName $s.Tag.Path
                [void](Add-DockPin @{ Name = $name; AppId = ''; Exe = $name; Path = [string]$s.Tag.Path })
                Update-DockWindow -Pins (Get-DockShownPins)
            }
            catch { }
        }
    }
    elseif ($item.Pin.ContainsKey('Source') -and $item.Pin.Source -eq 'taskbar') {
        Add-Entry 'Hide from dock' $item { param($s, $e) try { Hide-DockPin $s.Tag.Pin.Name } catch { } }
    }
    else {
        Add-Entry 'Remove from dock' $item { param($s, $e) try { Remove-DockPin $s.Tag.Pin.Name } catch { } }
    }
}

# The pins the dock shows: in taskbar mode the taskbar's pins come first.
function Get-DockShownPins {
    $s = Read-DockSettings
    if ($s.Taskbar) { return @(Get-DockBarPins (Get-DockTaskbarPins) (Get-DockPins) $s.Hidden) }
    @(Get-DockPins | Where-Object { @($s.Hidden) -notcontains $_.Name })
}

function Hide-DockPin([string]$Name) {
    $s = Read-DockSettings
    Save-DockSettings $s.On $s.Pins -Hidden (@($s.Hidden) + $Name | Select-Object -Unique)
    if ($script:DockUi) { Update-DockWindow -Pins (Get-DockShownPins) }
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
    $apps.Add_MouseLeftButtonUp({ param($s, $e) try { if (-not (Show-DockPanel 'apps' $s)) { Start-Glow '-Settings' } } catch { } })
    $appsMenu = [Windows.Controls.ContextMenu]::new()
    $openGlow = [Windows.Controls.MenuItem]::new()
    $openGlow.Header = 'Glow settings'
    $openGlow.Add_Click({ try { Start-Glow '-Settings' } catch { } })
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
    # The apps' tray icons (while the dock is the taskbar).
    $trayPanel = [Windows.Controls.StackPanel]::new()
    $trayPanel.Orientation = 'Horizontal'
    $trayPanel.VerticalAlignment = 'Center'
    $trayPanel.Margin = '0,0,6,0'
    $trayPanel.Visibility = 'Collapsed'
    [void]$row.Children.Add($trayPanel)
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
        Pins = @(); Stamp = $null; Signature = ''; Order = @()
        TrayPanel = $trayPanel; TrayChanges = -1
    }
    $w.Add_SizeChanged({ param($s, $e) if ($script:DockTaskbarOn) { Set-DockBarSpace } else { Set-DockWindowPosition } })
    Update-DockWindow -Pins @(Get-DockShownPins)
    Update-DockClock
    $w
}

function Set-DockWindowPosition {
    $ui = $script:DockUi
    if (-not $ui -or $ui.Window.ActualWidth -le 0) { return }
    $wa = [Windows.SystemParameters]::WorkArea
    $area = @{ X = $wa.Left; Y = $wa.Top; Width = $wa.Width; Height = $wa.Height }
    # As the taskbar, the dock sits in the space it keeps at the bottom of the screen.
    if ($script:DockTaskbarOn) { $area = @{ X = 0; Y = 0; Width = [Windows.SystemParameters]::PrimaryScreenWidth; Height = [Windows.SystemParameters]::PrimaryScreenHeight } }
    $pos = Get-DockPosition -WorkArea $area -Width $ui.Window.ActualWidth -Height $ui.Window.ActualHeight -Gap 8 -Pad 16
    $ui.Window.Left = $pos.Left
    $ui.Window.Top = $pos.Top
}

# Shows the apps: rebuilt when the list changes (an app opens or closes, or
# $Pins is given), else each one's dot, active bar and tooltip refresh.
function Update-DockWindow {
    param($Pins)
    $ui = $script:DockUi
    if (-not $ui) { return }
    $rebuild = $PSBoundParameters.ContainsKey('Pins')
    if ($rebuild) { $ui.Pins = @($Pins) }
    $items = @(Get-DockBarItems $ui.Pins (Get-DockWindows) (Get-DockForeground) $ui.Order)
    $ui.Order = @($items | ForEach-Object { $_.Key })
    $sig = $ui.Order -join '|'
    if ($rebuild -or $sig -ne $ui.Signature -or $ui.PinPanel.Children.Count -ne $items.Count) {
        $ui.Signature = $sig
        $ui.PinPanel.Children.Clear()
        foreach ($it in $items) { [void]$ui.PinPanel.Children.Add((New-DockPinButton $it)) }
        return
    }
    for ($i = 0; $i -lt $items.Count; $i++) {
        $cell = $ui.PinPanel.Children[$i]
        $cell.Tag = $items[$i]
        Set-DockItemLook $cell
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
    if ($script:DockUi) { Update-DockWindow -Pins (Get-DockShownPins) }
}

function Add-DockPin($App) {
    $s = Read-DockSettings
    $pins = @(Get-DockPins)
    if ($pins | Where-Object { $_.Name -eq $App.Name }) { return $false }
    $pins += @{ Name = $App.Name; AppId = $App.AppId; Exe = $(if ($App.ContainsKey('Exe')) { $App.Exe } else { '' }); Path = $(if ($App.ContainsKey('Path')) { $App.Path } else { '' }) }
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
        $w = New-DockWindow
        $w.Show()
        try { if (Initialize-DockBar) { [GlowBar.Native]::WatchForeground() } } catch { }
        # As the taskbar: hide the Windows one and keep the bottom of the screen.
        if ((Read-DockSettings).Taskbar) { try { Enable-DockTaskbar } catch { Write-Warning "The dock couldn't take over the taskbar: $($_.Exception.Message)"; Restore-GlowTaskbar } }
        try { if (Get-Command Restore-DockLyrics -ErrorAction SilentlyContinue) { Restore-DockLyrics } } catch { }
        $script:DockTick = 0
        $script:DockRestart = $false
        $script:DockScriptStamp = ''
        try { $script:DockScriptStamp = [string](Get-Item -LiteralPath $script:GlowPath).LastWriteTimeUtc.Ticks } catch { }
        try { [void](Remove-GlowLegacy) } catch { }
        $timer = [Windows.Threading.DispatcherTimer]::new()
        $timer.Interval = [TimeSpan]::FromSeconds(1)
        $timer.Add_Tick({
                if ($script:DockQuit.WaitOne(0)) {
                    try { Disable-DockTaskbar } catch { }
                    $script:DockUi.Window.Close()
                    [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()
                    return
                }
                $script:DockTick++
                # Glow was updated: start again with the new version.
                if ($script:DockTick % 10 -eq 0) {
                    $now = ''
                    try { $now = [string](Get-Item -LiteralPath $script:GlowPath).LastWriteTimeUtc.Ticks } catch { }
                    if ($now -and $script:DockScriptStamp -and $now -ne $script:DockScriptStamp) {
                        $script:DockRestart = $true
                        try { Disable-DockTaskbar } catch { }
                        $script:DockUi.Window.Close()
                        [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()
                        return
                    }
                }
                Update-DockPanel
                # Stay light: give memory back now and then while no panel is open.
                if ($script:DockTick % 60 -eq 0 -and -not $script:DockPanelOpen) { try { [void](Optimize-GlowMemory) } catch { } }
                # A change made in Glow (add or remove an app, taskbar on or
                # off) or to the taskbar's pins shows up here.
                $stamp = ''
                if (Test-Path -LiteralPath (Get-DockPath)) { $stamp = [string](Get-Item -LiteralPath (Get-DockPath)).LastWriteTimeUtc.Ticks }
                $pinDir = Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar'
                if (Test-Path -LiteralPath $pinDir) { $stamp += '|' + [string](Get-Item -LiteralPath $pinDir).LastWriteTimeUtc.Ticks }
                try {
                    if ($stamp -ne [string]$script:DockUi.Stamp) {
                        $script:DockUi.Stamp = $stamp
                        $want = [bool](Read-DockSettings).Taskbar
                        if ($want -and -not $script:DockTaskbarOn) { Enable-DockTaskbar }
                        elseif (-not $want -and $script:DockTaskbarOn) { Disable-DockTaskbar; Set-DockWindowPosition }
                        Update-DockWindow -Pins @(Get-DockShownPins)
                    }
                    else { Update-DockWindow }
                    Step-DockTaskbar
                    Update-DockTray
                }
                catch { }
                if ($script:DockTick % 15 -eq 0) { Update-DockClock }
            })
        $timer.Start()
        [Windows.Threading.Dispatcher]::Run()
        $timer.Stop()
    }
    catch { Write-Warning "The glass dock stopped: $($_.Exception.Message)"; return 1 }
    finally {
        # Whatever happened, the Windows taskbar comes back (with its tray icons).
        try { Stop-DockTray } catch { }
        try { Restore-GlowTaskbar } catch { }
        try { $mutex.ReleaseMutex() } catch { }
        $mutex.Dispose()
    }
    if ($script:DockRestart) { try { Start-DockProcess } catch { } }
    return 0
}

# === Dock glass ==========================================================
$script:DesktopWidgetsMode = $false

# The glass the dock and its panels are made of: warm amber in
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

# After a theme change, the dock starts again in the new look.
function Restart-GlowExtrasForTheme {
    try { if ((Read-DockSettings).On -and (Test-DockRunning)) { Stop-DockProcess; Start-DockProcess } } catch { }
}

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

# One lookup, start to end (the real-machine test uses it).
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

# What the overlay shows now (the window tests read it).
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
# === Dock panel: discord ===============================================
# Discord has no public call API, so "in a call" means Discord is using the
# microphone right now (Windows keeps that per app in the registry).
$script:DockDiscordMicKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone\NonPackaged'
$script:DockDiscordMuteButton = $null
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
# === Dock panel: phone =================================================
# Code for this panel goes between this line and its End line.
$script:DockPhoneAppId = 'Microsoft.YourPhone_8wekyb3d8bbwe!App'
$script:DockPhoneStoreUrl = 'ms-windows-store://pdp/?productid=9NMPJ99VJBWV'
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
# === Glow's own memory ====================================================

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

function Enable-DarkTitleBar($Window) {
    try {
        if (-not (Initialize-Native)) { return }
        $handle = [Windows.Interop.WindowInteropHelper]::new($Window).Handle
        $on = 1
        [void][GlowNative.Win32]::DwmSetWindowAttribute($handle, 20, [ref]$on, 4)
    }
    catch { }
}

# ---------------------------------------------------------------------------
# Glow's settings window: the dock, the look and updates. Everything else
# happens on the dock itself.
# ---------------------------------------------------------------------------

# The settings window. Night colors here; ConvertTo-ThemeXaml swaps them for
# Sunset glass.
function Get-WindowXaml {
    param([switch]$Glass)
    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Glow" Width="540" Height="680" MinWidth="460" MinHeight="480"
        WindowStartupLocation="CenterScreen" Background="#0E0E15" Foreground="#F0F0F7"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13">
  <Window.Resources>
    <LinearGradientBrush x:Key="AccentGlow" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#8B7BFF" Offset="0"/>
      <GradientStop Color="#7C6CF2" Offset="0.5"/>
      <GradientStop Color="#D06CF0" Offset="1"/>
    </LinearGradientBrush>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#F0F0F7"/>
      <Setter Property="Background" Value="#1C1C26"/>
      <Setter Property="BorderBrush" Value="#30303F"/>
      <Setter Property="Padding" Value="14,7"/>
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
                <Setter TargetName="Bd" Property="Background" Value="#262633"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.45"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#F0F0F7"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,4,0,4"/>
    </Style>
    <Style TargetType="RadioButton">
      <Setter Property="Foreground" Value="#F0F0F7"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,4,0,4"/>
    </Style>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="#17171F"/>
      <Setter Property="BorderBrush" Value="#262633"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="12"/>
      <Setter Property="Padding" Value="18,16"/>
      <Setter Property="Margin" Value="0,0,0,12"/>
    </Style>
  </Window.Resources>
  <Grid x:Name="Root">
    <Grid.Background>
      <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
        <GradientStop Color="#16132A" Offset="0"/>
        <GradientStop Color="#0E0E15" Offset="0.45"/>
      </LinearGradientBrush>
    </Grid.Background>
    <DockPanel Margin="24,20,24,16">
      <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="0,0,0,18">
        <Ellipse Width="36" Height="36" Fill="{StaticResource AccentGlow}"/>
        <StackPanel Margin="12,0,0,0" VerticalAlignment="Center">
          <TextBlock Text="Glow" FontSize="22" FontWeight="SemiBold"/>
          <TextBlock x:Name="VersionText" Foreground="#9A9AB0" FontSize="12"/>
        </StackPanel>
      </StackPanel>
      <TextBlock x:Name="StatusText" DockPanel.Dock="Bottom" Foreground="#9A9AB0" Margin="0,10,0,0" TextWrapping="Wrap"/>
      <ScrollViewer VerticalScrollBarVisibility="Auto">
        <StackPanel x:Name="Body"/>
      </ScrollViewer>
    </DockPanel>
  </Grid>
</Window>
'@
    if ($Glass) {
        # See-through panels over the blurred desktop.
        $xaml = $xaml.Replace('<Setter Property="Background" Value="#17171F"/>', '<Setter Property="Background" Value="#14FFFFFF"/>')
        $xaml = $xaml.Replace('<GradientStop Color="#16132A" Offset="0"/>', '<GradientStop Color="#4D16132A" Offset="0"/>')
        $xaml = $xaml.Replace('<GradientStop Color="#0E0E15" Offset="0.45"/>', '<GradientStop Color="#260E0E15" Offset="0.45"/>')
    }
    ConvertTo-ThemeXaml $xaml $script:UiTheme
}

function Set-Status([string]$Text) { if ($script:StatusText) { $script:StatusText.Text = $Text } }

# A card: a title, a line of explanation, then what goes in it.
function New-SettingsCard([string]$Title, [string]$Text) {
    $card = [Windows.Controls.Border]::new()
    $card.Style = $script:Window.FindResource('Card')
    $stack = [Windows.Controls.StackPanel]::new()
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $Title
    $t.FontSize = 16
    $t.FontWeight = 'SemiBold'
    [void]$stack.Children.Add($t)
    if ($Text) {
        $d = [Windows.Controls.TextBlock]::new()
        $d.Text = $Text
        $d.TextWrapping = 'Wrap'
        $d.Margin = '0,4,0,10'
        $d.Foreground = ConvertTo-Brush '#9A9AB0'
        [void]$stack.Children.Add($d)
    }
    $card.Child = $stack
    [void]$script:SettingsBody.Children.Add($card)
    $stack
}

function New-SettingsButton([string]$Text, [scriptblock]$OnClick) {
    $b = [Windows.Controls.Button]::new()
    $b.Content = $Text
    $b.Margin = '0,0,8,0'
    $b.Add_Click($OnClick)
    $b
}

# The apps on the dock, each with Remove.
function Update-SettingsPins {
    $list = $script:SettingsPinList
    if (-not $list) { return }
    $list.Children.Clear()
    foreach ($pin in @(Get-DockPins)) {
        $row = [Windows.Controls.DockPanel]::new()
        $row.Margin = '0,2,0,2'
        $rm = New-SettingsButton 'Remove' {
            param($src, $e)
            try { Remove-DockPin ([string]$src.Tag); Update-SettingsPins; Set-Status "Removed $($src.Tag) from the dock." }
            catch { Set-Status "Couldn't remove it: $($_.Exception.Message)" }
        }
        $rm.Tag = $pin.Name
        $rm.Padding = '10,3'
        [Windows.Controls.DockPanel]::SetDock($rm, 'Right')
        [void]$row.Children.Add($rm)
        $n = [Windows.Controls.TextBlock]::new()
        $n.Text = $pin.Name
        $n.VerticalAlignment = 'Center'
        [void]$row.Children.Add($n)
        [void]$list.Children.Add($row)
    }
    if ($list.Children.Count -eq 0) {
        $n = [Windows.Controls.TextBlock]::new()
        $n.Text = 'No apps on the dock yet.'
        $n.Foreground = ConvertTo-Brush '#9A9AB0'
        [void]$list.Children.Add($n)
    }
}

# The Start menu apps you can add, filled in the first time the list opens.
function Update-SettingsAddList {
    if ($script:SettingsAddBox.Items.Count) { return }
    foreach ($a in @(Get-DockStartApps | Sort-Object { $_.Name })) {
        $item = [Windows.Controls.ComboBoxItem]::new()
        $item.Content = $a.Name
        $item.Tag = $a
        [void]$script:SettingsAddBox.Items.Add($item)
    }
}

function Update-SettingsUpdates {
    if (-not $script:SettingsUpdateText) { return }
    $p = Get-UpdatePrefs
    $text = "Version $script:GlowVersion."
    if ($script:UpdateTask) { $text += ' Checking for a new version...' }
    elseif ($p.result -eq 'updated') { $text += ' A new version was installed.' }
    elseif ($p.result -eq 'current' -and $p.lastCheck) { $text += " Up to date (checked $($p.lastCheck))." }
    elseif ($p.result -eq 'failed') { $text += " The last check didn't work: $($p.message)" }
    $script:SettingsUpdateText.Text = $text
}

function Start-UpdateCheck([switch]$Force) {
    if ($script:UpdateTask) { return }
    $p = Get-UpdatePrefs
    if (-not $Force) {
        if (-not $p.auto) { return }
        $last = [datetime]::MinValue
        if ($p.lastCheck -and [datetime]::TryParse($p.lastCheck, [ref]$last) -and ((Get-Date) - $last).TotalMinutes -lt 60 -and $p.result -ne 'failed') { return }
    }
    try { $script:UpdateTask = Start-RemoteGlowDownload }
    catch { Save-UpdateCheck 'failed' $_.Exception.Message; Update-SettingsUpdates; return }
    Update-SettingsUpdates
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
            Set-Status 'Glow was updated. The dock starts again with the new version by itself; open Glow again for the new settings.'
        }
        else { Set-Status 'Glow is up to date.' }
    }
    catch { Save-UpdateCheck 'failed' $_.Exception.Message; Set-Status "Couldn't check for updates: $($_.Exception.Message)" }
    Update-SettingsUpdates
}

function Restart-Glow {
    try {
        Start-Glow '-Settings'
        $script:Window.Close()
    }
    catch { Set-Status "Couldn't restart Glow: $($_.Exception.Message)" }
}

# Clears the old right-click actions from Glow on the taskbar and in Start.
function Set-GlowJumpList {
    if (-not (Get-GlowLauncher)) { return }
    try {
        $list = [Windows.Shell.JumpList]::new()
        $list.ShowRecentCategory = $false
        $list.ShowFrequentCategory = $false
        $list.Apply()
    }
    catch { }
}

function Initialize-GlowWindow {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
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
    $script:StatusText = $script:Window.FindName('StatusText')
    $script:SettingsBody = $script:Window.FindName('Body')
    $script:Window.FindName('VersionText').Text = "Version $script:GlowVersion"
    $script:Window.Add_SourceInitialized({
            param($src, $e)
            Enable-DarkTitleBar $src
            if ($script:GlassUi) {
                $how = Enable-GlassBackdrop $src
                if (-not $how) { $src.Background = ConvertTo-Brush '#0E0E15' }
            }
        })

    # The dock.
    $dock = New-SettingsCard 'Glass dock' 'The glass bar at the bottom of your screen. Click its buttons for your apps, the control centre, music, the calendar and more.'
    $on = [Windows.Controls.CheckBox]::new()
    $on.Content = 'Show the dock (it starts when you sign in)'
    $on.IsChecked = [bool](Read-DockSettings).On
    $on.Add_Click({
            param($src, $e)
            $want = [bool]$src.IsChecked
            try { Set-DockOn $want; Set-Status $(if ($want) { 'The dock is on.' } else { 'The dock is off.' }) }
            catch { Set-Status "Couldn't switch the dock: $($_.Exception.Message)" }
        })
    [void]$dock.Children.Add($on)
    $bar = [Windows.Controls.CheckBox]::new()
    $bar.Content = 'Use the dock as the taskbar (hides the Windows taskbar while the dock runs)'
    $bar.IsChecked = [bool](Read-DockSettings).Taskbar
    $bar.Add_Click({
            param($src, $e)
            $want = [bool]$src.IsChecked
            try {
                $s = Read-DockSettings
                Save-DockSettings $s.On $s.Pins -Taskbar $want
                Set-Status $(if ($want) { 'The dock is your taskbar now.' } else { 'The Windows taskbar is back.' })
            }
            catch { Set-Status "Couldn't change it: $($_.Exception.Message)" }
        })
    $script:SettingsTaskbarBox = $bar
    [void]$dock.Children.Add($bar)
    $pinsTitle = [Windows.Controls.TextBlock]::new()
    $pinsTitle.Text = 'Apps on the dock'
    $pinsTitle.FontWeight = 'SemiBold'
    $pinsTitle.Margin = '0,12,0,6'
    [void]$dock.Children.Add($pinsTitle)
    $script:SettingsPinList = [Windows.Controls.StackPanel]::new()
    [void]$dock.Children.Add($script:SettingsPinList)
    Update-SettingsPins
    $addRow = [Windows.Controls.DockPanel]::new()
    $addRow.Margin = '0,10,0,0'
    $add = New-SettingsButton 'Add' {
        $app = $script:SettingsAddBox.SelectedItem
        if (-not $app) { Set-Status 'Pick an app first.'; return }
        try {
            if (Add-DockPin $app.Tag) { Set-Status "Added $($app.Tag.Name) to the dock." } else { Set-Status "$($app.Tag.Name) is already on the dock." }
            Update-SettingsPins
        }
        catch { Set-Status "Couldn't add it: $($_.Exception.Message)" }
    }
    $add.Margin = '8,0,0,0'
    [Windows.Controls.DockPanel]::SetDock($add, 'Right')
    [void]$addRow.Children.Add($add)
    $script:SettingsAddBox = [Windows.Controls.ComboBox]::new()
    $script:SettingsAddBox.IsEditable = $false
    $script:SettingsAddBox.Add_DropDownOpened({ Update-SettingsAddList })
    [void]$addRow.Children.Add($script:SettingsAddBox)
    [void]$dock.Children.Add($addRow)

    # The look.
    $look = New-SettingsCard 'Look' 'Glow and the dock come in two looks. Glow opens again in the one you pick.'
    foreach ($t in $script:GlowThemes) {
        $r = [Windows.Controls.RadioButton]::new()
        $r.GroupName = 'Theme'
        $r.Content = "$($t.Name): $($t.Description)"
        $r.Tag = $t.Id
        $r.IsChecked = ($t.Id -eq $script:UiTheme)
        $r.Add_Checked({
                param($src, $e)
                if ([string]$src.Tag -eq $script:UiTheme) { return }
                try { Set-GlowTheme ([string]$src.Tag); Restart-GlowExtrasForTheme; Restart-Glow }
                catch { Set-Status "Couldn't change the look: $($_.Exception.Message)" }
            })
        [void]$look.Children.Add($r)
    }

    # Updates.
    $up = New-SettingsCard 'Updates' ''
    $script:SettingsUpdateText = [Windows.Controls.TextBlock]::new()
    $script:SettingsUpdateText.TextWrapping = 'Wrap'
    $script:SettingsUpdateText.Foreground = ConvertTo-Brush '#9A9AB0'
    $script:SettingsUpdateText.Margin = '0,4,0,8'
    [void]$up.Children.Add($script:SettingsUpdateText)
    $auto = [Windows.Controls.CheckBox]::new()
    $auto.Content = 'Update Glow by itself'
    $auto.IsChecked = [bool](Get-UpdatePrefs).auto
    $auto.Add_Click({ param($src, $e) try { Set-AutoUpdate ([bool]$src.IsChecked) } catch { Set-Status $_.Exception.Message } })
    [void]$up.Children.Add($auto)
    $check = New-SettingsButton 'Check now' { Start-UpdateCheck -Force }
    $check.HorizontalAlignment = 'Left'
    $check.Margin = '0,8,0,0'
    [void]$up.Children.Add($check)
    Update-SettingsUpdates

    $about = New-SettingsCard 'Uninstall' 'Remove Glow in Windows Settings > Apps > Installed apps. The dock and everything Glow added go with it.'
    [void]$about

    try {
        $news = @(Get-UpdateNews)
        if ($news) { Set-Status ('Glow was updated. New: ' + ($news -join '; ') + '.') }
    }
    catch { }
    try { Start-UpdateCheck } catch { }
    try { Sync-UpdateTask } catch { }
}

function Show-GlowWindow {
    Initialize-GlowWindow
    [void]$script:Window.ShowDialog()
}

# ---------------------------------------------------------------------------
# Leftovers from older Glow: scheduled tasks, background apps and shortcuts
# for features Glow no longer has. Cleared once, the first time this Glow runs.
# ---------------------------------------------------------------------------
$script:LegacyRunNames = @('Glow quick search', 'Glow desktop widgets', 'Glow see-through taskbar')
function Get-LegacyMarker { Join-Path $script:DataDir 'legacy-cleared' }

function Remove-GlowLegacy {
    param([switch]$Force)
    $out = @()
    if (-not $Force -and (Test-Path -LiteralPath (Get-LegacyMarker))) { return $out }
    try {
        foreach ($t in @(Get-ScheduledTask -TaskPath $script:TaskPath -ErrorAction SilentlyContinue)) {
            if ($t.TaskName -eq $script:UpdateTaskName) { continue }
            Unregister-ScheduledTask -TaskName $t.TaskName -TaskPath $script:TaskPath -Confirm:$false -ErrorAction SilentlyContinue
            $out += "Removed the scheduled task $($t.TaskName)."
        }
    }
    catch { }
    $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $stop = @()
    foreach ($name in $script:LegacyRunNames) {
        if ((Get-RegValue $runKey $name).Exists) {
            Remove-RegValue $runKey $name ''
            $out += "$name no longer starts when you sign in."
            $stop += $name
        }
    }
    if ($stop.Count) {
        try {
            Get-CimInstance Win32_Process |
                Where-Object { $_.CommandLine -like '*-QuickSearch start*' -or $_.CommandLine -like '*-Widgets start*' } |
                ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        }
        catch { }
    }
    $folder = Get-ShortcutFolder
    if ($folder -and (Test-Path -LiteralPath $folder)) {
        foreach ($lnk in @(Get-ChildItem -LiteralPath $folder -Filter 'Glow - *.lnk' -ErrorAction SilentlyContinue)) {
            Remove-Item -LiteralPath $lnk.FullName -Force -ErrorAction SilentlyContinue
            $out += "Removed the shortcut $($lnk.BaseName)."
        }
    }
    try {
        if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
        Set-Content -LiteralPath (Get-LegacyMarker) -Value $script:GlowVersion
    }
    catch { }
    $out
}

# Takes away what Glow added outside its own folder: the dock, its start at
# sign-in, the update task and old leftovers. The uninstaller runs it.
# --- Back to default ----------------------------------------------------------
# Older Glow versions changed Windows settings (taskbar, effects, privacy and
# more) and kept the original of each in backup.json. Uninstalling puts all
# of them back.
function Get-BackupPath { Join-Path $script:DataDir 'backup.json' }

# backup.json's entries: @{ Path; Name; Exists; Value; Kind; CleanupKey }.
function Read-GlowBackup {
    $path = Get-BackupPath
    if (-not (Test-Path -LiteralPath $path)) { return }
    $data = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
    foreach ($item in $data) { if ($item) { $item } }
}

# Windows PowerShell 5.1 could save a list as {"value":[...],"Count":n}.
function ConvertFrom-SavedValue($Value) {
    if ($Value -is [psobject] -and $Value.PSObject.Properties.Name -contains 'value' -and
        $Value.PSObject.Properties.Name -contains 'Count') { return , @($Value.value) }
    $Value
}

function Set-ActivePowerScheme([string]$Guid) {
    $out = powercfg.exe /setactive $Guid 2>&1
    if ($LASTEXITCODE -ne 0) { throw "Windows couldn't switch to that power plan. $out" }
}

# Puts every saved setting back. Returns how many it put back and the
# ones it couldn't; backup.json goes once everything is back.
function Restore-GlowBackup {
    $done = 0
    $errors = @()
    foreach ($e in @(Read-GlowBackup)) {
        try {
            if ($e.Kind -eq 'PowerPlan') { Set-ActivePowerScheme ([string]$e.Value) }
            elseif ($e.Exists) {
                $v = ConvertFrom-SavedValue $e.Value
                if ($e.Kind -eq 'Binary') { $v = [byte[]]@($v) }
                elseif ($e.Kind -eq 'MultiString') { $v = [string[]]@($v) }
                Set-RegValue $e.Path $e.Name $v $e.Kind
            }
            else {
                $key = $(if ($e.PSObject.Properties['CleanupKey']) { [string]$e.CleanupKey } else { '' })
                Remove-RegValue $e.Path $e.Name $key
            }
            $done++
        }
        catch { $errors += "$($e.Path)\$($e.Name): $($_.Exception.Message)" }
    }
    if (-not $errors) { Remove-Item -LiteralPath (Get-BackupPath) -Force -ErrorAction SilentlyContinue }
    [pscustomobject]@{ Restored = $done; Errors = $errors }
}

# Restarts Windows Explorer so taskbar and Start settings take effect.
function Restart-Explorer {
    Get-Process -Name explorer -ErrorAction SilentlyContinue | Stop-Process -Force
    # Windows normally starts Explorer again by itself; give it a few seconds.
    $back = $false
    for ($i = 0; $i -lt 20 -and -not $back; $i++) {
        Start-Sleep -Milliseconds 250
        $back = [bool](Get-Process -Name explorer -ErrorAction SilentlyContinue)
    }
    if (-not $back) { Start-Process explorer.exe }
}

# Puts Windows back to how it was before Glow, and takes away everything
# Glow added: the dock (the Windows taskbar comes back), its start at
# sign-in, the update task, old leftovers, every setting older versions
# changed, and Glow's data folder. The uninstaller runs it (-Cleanup).
function Remove-GlowExtras {
    try { Stop-DockProcess } catch { }
    try { Restore-GlowTaskbar } catch { }
    # Whatever happened before, the Windows taskbar shows again.
    try { if (Initialize-DockBar) { [GlowBar.Native]::ShowTaskbars($true) } } catch { }
    if ((Get-RegValue $script:DockRunKey $script:DockRunName).Exists) {
        Set-DockAtSignIn $false
        'The glass dock no longer starts when you sign in.'
    }
    Unregister-UpdateTask
    Remove-Item -LiteralPath (Get-UpdateTaskMarker) -Force -ErrorAction SilentlyContinue
    Remove-GlowLegacy -Force
    $back = Restore-GlowBackup
    if ($back.Restored) {
        "Put back $($back.Restored) Windows settings the way they were before Glow."
        try { Restart-Explorer } catch { }
    }
    foreach ($err in $back.Errors) { "Couldn't put back $err" }
    # Glow's own files (settings, caches); what's in use goes with the uninstaller.
    if (-not $back.Errors -and (Test-Path -LiteralPath $script:DataDir)) {
        Get-ChildItem -LiteralPath $script:DataDir -Force -ErrorAction SilentlyContinue |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $script:DataDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    'Windows is back to how it was before Glow.'
}

# Opening Glow: the first time it switches the dock on; after that it opens
# the settings window (and starts the dock if it should be running).
function Start-GlowApp {
    try { [void](Remove-GlowLegacy) } catch { }
    # The dock stopped without giving the taskbar back: do it now.
    try { if (-not (Test-DockRunning)) { Restore-GlowTaskbar } } catch { }
    try { Sync-UpdateTask } catch { }
    $first = -not (Test-Path -LiteralPath (Get-DockPath))
    if ($first) {
        try { Set-DockOn $true; return } catch { }
    }
    elseif ((Read-DockSettings).On -and -not (Test-DockRunning)) {
        try { Start-DockProcess } catch { }
    }
    Show-GlowWindow
}

# ---------------------------------------------------------------------------
# The command line
# ---------------------------------------------------------------------------
function Invoke-GlowCommand {
    param(
        [switch]$Update, [switch]$Cleanup, [string]$Theme, [string]$Dock,
        [string]$Volume, [string]$Brightness, [string]$Media, [switch]$ListApps, [string]$Launch,
        [string]$Bluetooth, [string]$Power, [string]$Mic
    )
    if ($Cleanup) {
        foreach ($line in @(Remove-GlowExtras)) { Write-Host $line }
        return 0
    }
    if ($Update) {
        try { [void](Remove-GlowLegacy) } catch { }
        try {
            $result = Install-GlowUpdate (Get-RemoteGlow)
            Save-UpdateCheck $result
            if ($result -eq 'updated') {
                # The dock sees the new file and starts again by itself.
                Write-Host 'Glow was updated.'
            }
            else { Write-Host 'Glow is up to date.' }
            return 0
        }
        catch {
            Save-UpdateCheck 'failed' $_.Exception.Message
            Write-Warning "Couldn't update: $($_.Exception.Message)"
            return 1
        }
    }
    if ($Dock) { return (Invoke-DockCommand -Action $Dock) }
    if ($Volume -or $Brightness) { return (Invoke-SoundCommand -Volume $Volume -Brightness $Brightness) }
    if ($Media) { return (Invoke-MediaCommand -Action $Media) }
    if ($ListApps -or $Launch) { return (Invoke-LauncherCommand -List:$ListApps -Launch $Launch) }
    if ($Bluetooth) { return (Invoke-NetworkCommand -Bluetooth $Bluetooth) }
    if ($Power) { return (Invoke-PowerCommand -Action $Power) }
    if ($Mic) { return (Invoke-MicCommand -Mic $Mic) }
    if ($Theme) {
        try { Set-GlowTheme $Theme }
        catch { Write-Warning $_.Exception.Message; return 1 }
        Restart-GlowExtrasForTheme
        Write-Host "Glow's look is $((Get-GlowThemeInfo (Get-GlowTheme)).Name)."
        return 0
    }
    return 0
}

# ---------------------------------------------------------------------------
# Start
# ---------------------------------------------------------------------------

if ($NoGui) { return }

if ($env:OS -ne 'Windows_NT') {
    Write-Error 'Glow only runs on Windows.'
    return
}

# Something from an older Glow (a scheduled task or a shortcut): clear the
# leftovers and stop.
if ($Legacy) {
    try { [void](Remove-GlowLegacy) } catch { }
    exit 0
}

if ($Update -or $Cleanup -or $Theme -or $Volume -or $Brightness -or $Media -or $ListApps -or $Launch -or
    $Bluetooth -or $Power -or $Mic -or $Dock) {
    $cliOut = @(Invoke-GlowCommand -Update:$Update -Cleanup:$Cleanup -Theme $Theme -Dock $Dock `
            -Volume $Volume -Brightness $Brightness -Media $Media -ListApps:$ListApps -Launch $Launch `
            -Bluetooth $Bluetooth -Power $Power -Mic $Mic)
    if ($cliOut.Count -gt 1) { $cliOut[0..($cliOut.Count - 2)] | ForEach-Object { Write-Host $_ } }
    exit $(if ($cliOut.Count) { [int]$cliOut[-1] } else { 0 })
}

# WPF needs a single-threaded apartment; relaunch if this host isn't one.
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    Start-Glow $(if ($Settings) { '-Settings' } else { '' })
    return
}

try {
    if ($Settings) { Show-GlowWindow } else { Start-GlowApp }
}
catch {
    Add-Type -AssemblyName PresentationFramework
    [void][Windows.MessageBox]::Show("Glow hit a problem and has to close:`n`n$($_.Exception.Message)", 'Glow', 'OK', 'Error')
}

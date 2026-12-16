# Installs Glow-Setup.exe for real, checks the app works, then uninstalls it.
# Runs on GitHub's Windows machine. Changes this PC, so don't run it on yours.
param([Parameter(Mandatory)][string]$Setup)
$ErrorActionPreference = 'Stop'
$script:Failed = 0
function Check([string]$Name, [bool]$Ok) {
    if ($Ok) { Write-Host "  ok    $Name" } else { Write-Host "  FAIL  $Name"; $script:Failed++ }
}
function Wait-Until([scriptblock]$Test, [int]$Seconds = 60) {
    $end = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $end) { if (& $Test) { return $true }; Start-Sleep -Milliseconds 500 }
    $false
}
function Show-Screen([string]$Name) {
    try {
        Add-Type -AssemblyName System.Drawing, System.Windows.Forms
        $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
        $bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
        $g = [Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size)
        $mem = New-Object IO.MemoryStream
        $bmp.Save($mem, [Drawing.Imaging.ImageFormat]::Jpeg)
        $text = [Convert]::ToBase64String($mem.ToArray())
        Write-Host "GLOWPIC-BEGIN $Name"
        for ($i = 0; $i -lt $text.Length; $i += 4000) { Write-Host ('GLOWPIC ' + $text.Substring($i, [Math]::Min(4000, $text.Length - $i))) }
        Write-Host "GLOWPIC-END $Name"
    }
    catch { Write-Host "  (no screenshot: $($_.Exception.Message))" }
}

$dir = Join-Path $env:LOCALAPPDATA 'Programs\Glow'
$programs = [Environment]::GetFolderPath('Programs')
$startLnk = Join-Path $programs 'Glow.lnk'
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{6F1C2B7E-3D4A-4E8B-9A51-0C7D2E9F4B13}_is1'

Write-Host 'Install'
$p = Start-Process -FilePath $Setup -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait -PassThru
Check 'setup finished without errors' ($p.ExitCode -eq 0)
foreach ($f in 'Glow.exe', 'Glow.ps1', 'Glow.ico') { Check "installed $f" (Test-Path (Join-Path $dir $f)) }
Check 'Start menu shortcut' (Test-Path $startLnk)
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($startLnk)
Check 'shortcut opens Glow.exe' ($lnk.TargetPath -eq (Join-Path $dir 'Glow.exe'))
Check 'listed in Apps' (Test-Path $uninstallKey)
if (Test-Path $uninstallKey) { Write-Host "        $((Get-ItemProperty $uninstallKey).DisplayName) $((Get-ItemProperty $uninstallKey).DisplayVersion)" }

Write-Host 'Glow.exe on the command line'
$p = Start-Process -FilePath (Join-Path $dir 'Glow.exe') -ArgumentList '-Dock', 'status' -Wait -PassThru
Check 'Glow.exe -Dock status returns 0' ($p.ExitCode -eq 0)
$p = Start-Process -FilePath (Join-Path $dir 'Glow.exe') -ArgumentList '-Volume', 'loud' -Wait -PassThru
Check 'Glow.exe passes back errors' ($p.ExitCode -eq 1)

# The dock holds a named lock while it runs (what Glow itself checks).
function Test-Dock { $m = $null; if ([Threading.Mutex]::TryOpenExisting('Glow.Dock', [ref]$m)) { $m.Dispose(); $true } else { $false } }

Write-Host 'The first start switches the glass dock on'
$launch = Start-Process -FilePath (Join-Path $dir 'Glow.exe') -PassThru
Check 'Glow.exe left at once' ($launch.WaitForExit(30000))
Check 'the dock is running' (Wait-Until { Test-Dock } 60)
$run = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue
Check 'the dock starts at sign-in' ([bool]($run -and $run.PSObject.Properties['Glow glass dock']))
Start-Sleep -Seconds 4
try { (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 2 } catch { }
Show-Screen 'installed-dock'

Write-Host 'Opening Glow again shows its settings'
$before = @(Get-Process powershell -ErrorAction SilentlyContinue | ForEach-Object Id)
$launch = Start-Process -FilePath (Join-Path $dir 'Glow.exe') -PassThru
$win = $null
$opened = Wait-Until {
    $script:win = Get-Process powershell -ErrorAction SilentlyContinue |
        Where-Object { $before -notcontains $_.Id -and $_.MainWindowTitle -eq 'Glow' } | Select-Object -First 1
    [bool]$script:win
} 90
Check 'the settings window opened' $opened
Check 'Glow.exe left at once' ($launch.WaitForExit(10000))
if ($opened) {
    Start-Sleep -Seconds 3
    Show-Screen 'installed-settings'
    [void]$script:win.CloseMainWindow()
    Check 'the window closes' ($script:win.WaitForExit(20000))
}
Check 'the dock is still running' (Test-Dock)

Write-Host 'Uninstall'
$extra = Join-Path $programs 'Glow - Test.lnk'
Copy-Item $startLnk $extra
Set-Content -Path (Join-Path $dir 'Glow.ps1.bak') -Value 'old'
$unins = Join-Path $dir 'unins000.exe'
Check 'uninstaller is there' (Test-Path $unins)
Start-Process -FilePath $unins -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait
Check 'Glow folder removed' (Wait-Until { -not (Test-Path $dir) } 60)
Check 'Start menu shortcut removed' (-not (Test-Path $startLnk))
Check 'Glow - shortcuts removed' (-not (Test-Path $extra))
Check 'gone from Apps' (-not (Test-Path $uninstallKey))
Check 'the dock stopped' (Wait-Until { -not (Test-Dock) } 30)
$run = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue
Check 'the dock no longer starts at sign-in' (-not ($run -and $run.PSObject.Properties['Glow glass dock']))
Check 'Glow data removed' (-not (Test-Path (Join-Path $env:LOCALAPPDATA 'Glow')))
Add-Type -Namespace GlowCheck -Name Win -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)] public static extern System.IntPtr FindWindow(string c, string t);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr h);
'@
Check 'the Windows taskbar is back' ([GlowCheck.Win]::IsWindowVisible([GlowCheck.Win]::FindWindow('Shell_TrayWnd', $null)))

if ($script:Failed) { Write-Host "$script:Failed check(s) failed"; exit 1 }
Write-Host 'All install checks passed'

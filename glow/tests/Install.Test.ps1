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
$saved = Join-Path $env:TEMP 'glow-install-test.glow.json'
Remove-Item $saved -ErrorAction SilentlyContinue
$p = Start-Process -FilePath (Join-Path $dir 'Glow.exe') -ArgumentList '-Save', "`"$saved`"" -Wait -PassThru
Check 'Glow.exe -Save returns 0' ($p.ExitCode -eq 0)
Check 'Glow.exe -Save wrote the file' (Test-Path $saved)
$p = Start-Process -FilePath (Join-Path $dir 'Glow.exe') -ArgumentList '-On', 'no-such-option' -Wait -PassThru
Check 'Glow.exe passes back errors' ($p.ExitCode -eq 1)

Write-Host 'The Glass look'
$p = Start-Process -FilePath (Join-Path $dir 'Glow.exe') -ArgumentList '-Look', 'glass' -Wait -PassThru
Check 'Glow.exe -Look glass returns 0' ($p.ExitCode -eq 0)
Start-Sleep -Seconds 6

Write-Host 'Glow.exe opens the window'
$before = @(Get-Process powershell -ErrorAction SilentlyContinue | ForEach-Object Id)
$launch = Start-Process -FilePath (Join-Path $dir 'Glow.exe') -PassThru
$win = $null
$opened = Wait-Until {
    $script:win = Get-Process powershell -ErrorAction SilentlyContinue |
        Where-Object { $before -notcontains $_.Id -and $_.MainWindowTitle -eq 'Glow' } | Select-Object -First 1
    [bool]$script:win
} 90
Check 'the Glow window opened' $opened
Check 'Glow.exe left at once' ($launch.WaitForExit(10000))
if ($opened) {
    Start-Sleep -Seconds 3
    Show-Screen 'installed-app'
    [void]$script:win.CloseMainWindow()
    Check 'the window closes' ($script:win.WaitForExit(20000))
}

Write-Host 'TranslucentTB from the Microsoft Store (information only)'
$winget = Get-Command winget.exe -ErrorAction SilentlyContinue
if ($winget) {
    $w = Start-Process -FilePath $winget.Source -PassThru -NoNewWindow -ArgumentList 'install', '--id', '9PF4KZ2VN4W9', '--source', 'msstore', '--exact', '--accept-package-agreements', '--accept-source-agreements', '--silent'
    if ($w.WaitForExit(240000)) { Write-Host "        winget exit code $($w.ExitCode)" } else { Write-Host '        winget still running after 4 minutes'; $w.Kill() }
    $pkg = Get-AppxPackage -Name '*TranslucentTB*' -ErrorAction SilentlyContinue
    if ($pkg) { Write-Host "        installed: $($pkg.PackageFamilyName) $($pkg.Version)" } else { Write-Host '        not installed here (GitHub''s server may have no Store access)' }
}
else { Write-Host '        no winget on this machine' }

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
Check 'your Glow data kept' (Test-Path (Join-Path $env:LOCALAPPDATA 'Glow'))

if ($script:Failed) { Write-Host "$script:Failed check(s) failed"; exit 1 }
Write-Host 'All install checks passed'

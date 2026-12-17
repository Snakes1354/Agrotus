# Uses Glow for real on a throwaway Windows machine (GitHub Actions): the
# command line, the glass dock starting and stopping, old Glow leftovers
# being cleared, live lyrics and background updates. Changes the PC, so
# never run it on yours.
#
#   powershell -NoProfile -STA -File glow\tests\Real.Test.ps1

$ErrorActionPreference = 'Stop'
if (-not $env:GITHUB_ACTIONS) { Write-Host 'Only runs on a throwaway GitHub machine.'; exit 1 }

$glowFile = (Resolve-Path (Join-Path $PSScriptRoot '..\Glow.ps1')).Path
. $glowFile -NoGui
$script:GlowPath = $glowFile
$script:DataDir = Join-Path ([IO.Path]::GetTempPath()) ('glow-real-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null

$script:Failed = 0
$script:Count = 0
function Check([string]$Name, [bool]$Ok, [string]$Detail = '') {
    $script:Count++
    if ($Ok) { Write-Host "  ok    $Name" }
    else { $script:Failed++; Write-Host "  FAIL  $Name $Detail"; Write-Host "::error::$Name $Detail" }
}
function Show-Screen([string]$Name) {
    Add-Type -AssemblyName System.Drawing, System.Windows.Forms
    $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
    [Drawing.Graphics]::FromImage($bmp).CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size)
    $mem = New-Object IO.MemoryStream
    $bmp.Save($mem, [Drawing.Imaging.ImageFormat]::Jpeg)
    $text = [Convert]::ToBase64String($mem.ToArray())
    Write-Host "GLOWPIC-BEGIN $Name"
    for ($i = 0; $i -lt $text.Length; $i += 4000) { Write-Host ('GLOWPIC ' + $text.Substring($i, [Math]::Min(4000, $text.Length - $i))) }
    Write-Host "GLOWPIC-END $Name"
}
function Invoke-Glow([string[]]$Arguments) {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $glowFile @Arguments 2>&1
    [pscustomobject]@{ Code = $LASTEXITCODE; Text = ($out | Out-String) }
}

$build = Get-WindowsBuild
Write-Host "Windows build $build, admin: $(Test-IsAdmin)"
$isWin11 = $build -ge 22000

# === Real: leftovers of older Glow ===
Write-Host 'Leftovers of older Glow are cleared'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Set-RegValue $runKey 'Glow quick search' 'old' 'String'
$oldLnk = Join-Path ([Environment]::GetFolderPath('Programs')) 'Glow - Gaming on or off.lnk'
Set-Content -LiteralPath $oldLnk -Value 'old'
$r = Invoke-Glow @('-Keep', 'now')
Check 'an old option (-Keep now) is accepted' ($r.Code -eq 0) "exit $($r.Code): $($r.Text)"
Check 'the old quick search start is gone' (-not (Get-RegValue $runKey 'Glow quick search').Exists)
Check 'the old shortcut is gone' (-not (Test-Path -LiteralPath $oldLnk))
Remove-Item -LiteralPath $oldLnk -Force -ErrorAction SilentlyContinue
$r = Invoke-Glow @('-Theme', 'night')
Check '-Theme night' ($r.Code -eq 0 -and $r.Text -match 'Night') $r.Text
$r = Invoke-Glow @('-Theme', 'sunset')
Check '-Theme sunset' ($r.Code -eq 0 -and $r.Text -match 'Sunset') $r.Text
# === End real: leftovers of older Glow ===

# === Real: volume and brightness ===

$sndRes = Invoke-Glow @('-Volume', 'status')
Check '-Volume status' (($sndRes.Code -eq 0 -and $sndRes.Text -match 'Volume: (muted \()?\d+%') -or ($sndRes.Code -eq 1 -and $sndRes.Text -match 'No sound device')) $sndRes.Text
if ($sndRes.Code -eq 0) {
    $sndWas = [int]([regex]::Match($sndRes.Text, '(\d+)%').Groups[1].Value)
    $sndSet = Invoke-Glow @('-Volume', '30')
    Check '-Volume 30 reads back' ($sndSet.Code -eq 0 -and $sndSet.Text -match '30%') $sndSet.Text
    [void](Invoke-Glow @('-Volume', "$sndWas"))
}
$sndBad = Invoke-Glow @('-Volume', 'loud')
Check '-Volume with nonsense is a friendly error' ($sndBad.Code -eq 1 -and $sndBad.Text -match 'Use -Volume') $sndBad.Text
$sndBri = Invoke-Glow @('-Brightness', 'status')
Check '-Brightness status' (($sndBri.Code -eq 0 -and $sndBri.Text -match 'Brightness: \d+%') -or ($sndBri.Code -eq 1 -and $sndBri.Text -match "doesn't let Windows")) $sndBri.Text

# === End real: volume and brightness ===
#
#
#
# === Real: now playing ===

$npRes = Invoke-Glow @('-Media', 'status')
Check '-Media status' ($npRes.Code -eq 0 -and $npRes.Text -match 'Nothing is playing\.|Playing:|Paused:') $npRes.Text
$npBad = Invoke-Glow @('-Media', 'dance')
Check '-Media with a bad action fails cleanly' ($npBad.Code -eq 1) $npBad.Text
# === End real: now playing ===
#
#
#
# === Real: calendar and timer ===

# === End real: calendar and timer ===
#
#
#
# === Real: app launcher ===
$lnRes = Invoke-Glow @('-ListApps')
Check 'launcher: -ListApps works' ($lnRes.Code -eq 0) "code $($lnRes.Code)"
Check 'launcher: -ListApps lists something' ($lnRes.Text -match '\((app|game)\)' -or $lnRes.Text -match 'No apps found') $lnRes.Text
$lnRes = Invoke-Glow @('-Launch', 'zzzzqqqq')
Check 'launcher: -Launch with no match says so' ($lnRes.Code -eq 1 -and $lnRes.Text -match 'No app called') "code $($lnRes.Code): $($lnRes.Text)"

# === End real: app launcher ===
#
#
#
# === Real: network and bluetooth ===

Write-Host 'Network and Bluetooth'
$netRes = Invoke-Glow @('-Bluetooth', 'status')
Check 'network: -Bluetooth status answers' (($netRes.Code -eq 0 -or $netRes.Code -eq 1) -and $netRes.Text -match 'Wi-Fi:' -and $netRes.Text -match 'Bluetooth:') "code $($netRes.Code): $($netRes.Text)"

# === End real: network and bluetooth ===
#
#
#
# === Real: quick actions ===
$qaRes = Invoke-Glow @('-Power', 'dance')
Check 'quick actions: a bad action fails' ($qaRes.Code -eq 1) "code $($qaRes.Code)"


# === End real: quick actions ===
#
#
#
# === Real: microphone ===

$micRes = Invoke-Glow @('-Mic', 'status')
Check 'microphone: -Mic status answers' ($micRes.Code -in 0, 1 -and $micRes.Text -match 'Microphone|No microphone') $micRes.Text
$micRes = Invoke-Glow @('-Mic', 'loud')
Check 'microphone: a bad -Mic value is refused' ($micRes.Code -eq 1) $micRes.Text


# === End real: microphone ===

# === Real: glass dock ===

Write-Host 'The glass dock, as the taskbar'
Add-Type -AssemblyName PresentationFramework
[void](Initialize-DockBar)
$autoHideBefore = [GlowBar.Native]::GetAutoHide()
$workBefore = [Windows.SystemParameters]::WorkArea.Bottom
# An app with a tray icon, started before the dock: the dock has to ask for it.
$trayApp = Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList @('-NoProfile', '-Command',
    'Add-Type -AssemblyName System.Windows.Forms, System.Drawing; $n = New-Object Windows.Forms.NotifyIcon; $n.Icon = [Drawing.SystemIcons]::Information; $n.Text = ''Glow tray test''; $n.Visible = $true; [Windows.Forms.Application]::Run()')
Start-Sleep -Seconds 3
$dockOn = Invoke-Glow @('-Dock', 'on')
Check 'dock: -Dock on works' ($dockOn.Code -eq 0) $dockOn.Text
Start-Sleep -Seconds 8
$dockProc = @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*-Dock start*' -and $_.ProcessId -ne $PID })
Check 'dock: its process is running' ($dockProc.Count -gt 0) 'no process with -Dock start'
$dockRun = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow glass dock'
Check 'dock: starts at sign-in' ($dockRun.Exists -and "$($dockRun.Value)" -like '*-Dock start*') "$($dockRun.Value)"
$dockStatus = Invoke-Glow @('-Dock', 'status')
Check 'dock: status says on' ($dockStatus.Text -like '*glass dock is on*') $dockStatus.Text
$tbState = Join-Path $env:LOCALAPPDATA 'Glow\taskbar.json'
Check 'dock: the Windows taskbar is hidden' (-not [GlowBar.Native]::TaskbarVisible())
Check 'dock: it remembers how the taskbar was' (Test-Path -LiteralPath $tbState)
$workNow = [Windows.SystemParameters]::WorkArea.Bottom
Write-Host "        work area bottom: before $workBefore, with the dock $workNow, screen $([Windows.SystemParameters]::PrimaryScreenHeight)"
Check 'dock: it keeps the bottom of the screen' ($workNow -lt [Windows.SystemParameters]::PrimaryScreenHeight - 40) "work area bottom $workNow"
Start-Process notepad.exe
Start-Sleep -Seconds 4
Show-Screen 'real-8-dock'
$dockOff = Invoke-Glow @('-Dock', 'off')
Check 'dock: -Dock off works' ($dockOff.Code -eq 0) $dockOff.Text
Start-Sleep -Seconds 3
$dockProc = @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*-Dock start*' -and $_.ProcessId -ne $PID })
Check 'dock: the process is gone' ($dockProc.Count -eq 0) "$($dockProc.Count) left"
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
if ($trayApp) { Stop-Process -Id $trayApp.Id -Force -ErrorAction SilentlyContinue }
Check 'dock: the Windows taskbar is back' ([GlowBar.Native]::TaskbarVisible())
Check 'dock: auto-hide is as it was' ([GlowBar.Native]::GetAutoHide() -eq $autoHideBefore) "auto-hide: $([GlowBar.Native]::GetAutoHide()), before: $autoHideBefore"
Check 'dock: the saved taskbar state is used up' (-not (Test-Path -LiteralPath $tbState))
$dockRun = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow glass dock'
Check 'dock: no longer starts at sign-in' (-not $dockRun.Exists) ''

# === End real: glass dock ===

# === Real: dock panel: lyrics ===
try {
    $r = Get-DockLyricsFetch 'Queen' 'Bohemian Rhapsody' 'A Night at the Opera' 355
    if ($r.Status -eq 'ok') {
        $l = @(ConvertFrom-DockLyricsLrc $r.Synced)
        Check 'lyrics: a well-known song has synced lines' ($l.Count -gt 10) "lines: $($l.Count)"
    }
    else { Check 'lyrics: the lookup fails gracefully' ($r.Status -in @('none', 'error')) $r.Status }
}
catch { Check 'lyrics: the lookup does not throw' $false $_.Exception.Message }
# === End real: dock panel: lyrics ===

Write-Host 'Updates in the background, for real (last: it may replace Glow.ps1)'
$updData = Join-Path $env:LOCALAPPDATA 'Glow'
Remove-Item -LiteralPath (Join-Path $updData 'update-task') -Force -ErrorAction SilentlyContinue
$script:DataDir = $updData
Sync-UpdateTask
$task = Get-ScheduledTask -TaskPath '\Glow\' -TaskName 'Glow updates' -ErrorAction SilentlyContinue
Check 'the update task is there' ([bool]$task)
if ($task) {
    Remove-Item -LiteralPath (Join-Path $updData 'updates.json') -Force -ErrorAction SilentlyContinue
    Start-ScheduledTask -TaskPath '\Glow\' -TaskName 'Glow updates'
    Start-Sleep 3
    for ($i = 0; $i -lt 60 -and (Get-ScheduledTask -TaskPath '\Glow\' -TaskName 'Glow updates').State -eq 'Running'; $i++) { Start-Sleep 2 }
    $info = Get-ScheduledTaskInfo -TaskPath '\Glow\' -TaskName 'Glow updates'
    $prefs = Get-Content -LiteralPath (Join-Path $updData 'updates.json') -Raw -ErrorAction SilentlyContinue | ConvertFrom-Json
    Check 'the update task runs and checks GitHub' ($info.LastTaskResult -eq 0 -and $prefs -and $prefs.result -in 'current', 'updated') "result $($info.LastTaskResult), check: $($prefs.result) $($prefs.message)"
    Write-Host "        background check said: $($prefs.result)"
}

Write-Host ''
if ($script:Failed) { Write-Host "$script:Failed of $script:Count real checks failed"; exit 1 }
Write-Host "All $script:Count real checks passed"
exit 0

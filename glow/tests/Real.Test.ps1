# Uses Glow for real on a throwaway Windows machine (GitHub Actions): every
# option on and off in the real registry, Undo all back to exactly how it
# was, the command line, Play with Max FPS, and TranslucentTB from the
# Microsoft Store. Changes the PC, so never run it on yours.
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
function Get-Snapshot {
    $snap = @{}
    foreach ($t in Get-StaticTweaks) {
        foreach ($s in $t.Settings) {
            $raw = Get-SettingRaw $s
            $value = if ($raw.Value -is [byte[]]) { [BitConverter]::ToString($raw.Value) } else { [string]$raw.Value }
            $snap["$($s.Path)|$($s.Name)"] = "$($raw.Exists)|$($raw.Kind)|$value"
        }
    }
    $snap
}
function Invoke-Glow([string[]]$Arguments) {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $glowFile @Arguments 2>&1
    [pscustomobject]@{ Code = $LASTEXITCODE; Text = ($out | Out-String) }
}

$build = Get-WindowsBuild
Write-Host "Windows build $build, admin: $(Test-IsAdmin)"
$isWin11 = $build -ge 22000

Write-Host 'Every option, on and off, in the real registry'
$before = Get-Snapshot
foreach ($t in Get-StaticTweaks) {
    $why = Get-Availability $t $isWin11 $true
    if ($why) { Write-Host "  skip  $($t.Id): $why"; continue }
    try {
        $resOn = @(Invoke-Changes -Desired @{ $t.Id = $true } -IsWin11 $isWin11 -IsAdmin $true)
        $isOn = Get-TweakState $t
        $resOff = @(Invoke-Changes -Desired @{ $t.Id = $false } -IsWin11 $isWin11 -IsAdmin $true)
        # Some options (Game Mode) only make sure a Windows default is on: off is 'leave it as Windows has it'.
        $offIsDefault = -not @($t.Settings | Where-Object { $_.Type -eq 'PowerPlan' -or $null -ne $_.OffValue -or "$($_.On)" -ne "$($_.Default)" })
        $isOff = $offIsDefault -or -not (Get-TweakState $t)
        $extra = @(@($resOn) + @($resOff) | Where-Object { -not ($_ -is [pscustomobject] -and $_.PSObject.Properties['Errors']) })
        $errs = @(@($resOn) + @($resOff) | Where-Object { $_.PSObject.Properties['Errors'] } | ForEach-Object { $_.Errors })
        Check "$($t.Id) on and off" ($isOn -and $isOff -and -not $errs -and -not $extra) "on=$isOn off=$isOff errors=$($errs -join '; ') extra output=$(($extra | ForEach-Object { "[$($_.GetType().Name)] $_" }) -join ' | ')"
    }
    catch { Check "$($t.Id) on and off" $false "threw: $($_.Exception.Message) at $($_.InvocationInfo.PositionMessage)" }
}
Write-Host 'Undo all puts every value back exactly'
$errors = @(Restore-Backup)
$after = Get-Snapshot
$diff = @($before.Keys | Where-Object { $before[$_] -ne $after[$_] } | ForEach-Object { "$_ was $($before[$_]) now $($after[$_])" })
Check 'undo all restores every value' (-not $errors -and -not $diff) (($errors + $diff) -join ' || ')

Write-Host 'Looks'
foreach ($lk in Get-Looks) {
    $r = Invoke-Changes -Desired $lk.Switches -IsWin11 $isWin11 -IsAdmin $true -Accent $lk.Accent
    $wrong = @($lk.Switches.Keys | Where-Object {
            $t = Get-Tweak $_
            -not (Get-Availability $t $isWin11 $true) -and (Get-TweakState $t) -ne [bool]$lk.Switches[$_]
        })
    Check "look $($lk.Id) applies" (-not $r.Errors -and -not $wrong) "errors=$($r.Errors -join '; ') wrong=$($wrong -join ', ')"
}
$errors = @(Restore-Backup)
$after = Get-Snapshot
$diff = @($before.Keys | Where-Object { $before[$_] -ne $after[$_] })
Check 'undo after the looks restores every value' (-not $errors -and -not $diff) ($diff -join ', ')

Write-Host 'The command line, as a separate Windows PowerShell'
$r = Invoke-Glow @('-List')
Check '-List' ($r.Code -eq 0 -and $r.Text -match 'dark-mode') "exit $($r.Code)"
$r = Invoke-Glow @('-Checkup')
Check '-Checkup' ($r.Code -eq 0 -and $r.Text -match '\[(ok|i|!)\]') "exit $($r.Code): $($r.Text)"
Write-Host $r.Text
$r = Invoke-Glow @('-On', 'clock-seconds', '-NoRestart')
Check '-On clock-seconds' ($r.Code -eq 0 -and (Get-TweakState (Get-Tweak 'clock-seconds'))) "exit $($r.Code): $($r.Text)"
$r = Invoke-Glow @('-Share')
$code = ($r.Text -split "`r?`n" | Where-Object { $_ -like 'GLOW1-*' } | Select-Object -First 1)
Check '-Share prints a code' ($r.Code -eq 0 -and $code) $r.Text
$r = Invoke-Glow @('-Off', 'clock-seconds', '-NoRestart')
$r = Invoke-Glow @('-Load', $code, '-NoRestart')
Check '-Load with the code puts clock seconds back on' ($r.Code -eq 0 -and (Get-TweakState (Get-Tweak 'clock-seconds'))) "exit $($r.Code): $($r.Text)"
$r = Invoke-Glow @('-SaveLook', 'Real test', '-NoRestart')
Check '-SaveLook' ($r.Code -eq 0) $r.Text
$r = Invoke-Glow @('-Toggle', 'dark-mode', '-NoRestart')
Check '-Toggle dark-mode' ($r.Code -eq 0) $r.Text
$r = Invoke-Glow @('-GameSession', 'toggle')
$r2 = Invoke-Glow @('-GameSession', 'toggle')
Check '-GameSession toggle twice' ($r.Code -eq 0 -and $r2.Code -eq 0 -and $r.Text -match 'started' -and $r2.Text -match 'ended') "$($r.Text) / $($r2.Text)"
$r = Invoke-Glow @('-Undo', '-NoRestart')
Check '-Undo' ($r.Code -eq 0) $r.Text

Write-Host 'Play with Max FPS, with Notepad as the game'
$notepad = Join-Path $env:WINDIR 'System32\notepad.exe'
Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-NoProfile', '-Command', 'Start-Sleep 25; Stop-Process -Name notepad -Force'
$playProc = Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$glowFile`"", '-Play', "`"$notepad`""
$sessionPath = Join-Path (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Glow') 'game-session.json'
$sawSession = $false
for ($i = 0; $i -lt 20 -and -not $sawSession; $i++) { Start-Sleep 1; $sawSession = Test-Path $sessionPath }
Check 'game session is on while the game runs' $sawSession
$ended = $playProc.WaitForExit(90000)
Check 'Play waits for the game, then ends' ($ended -and $playProc.ExitCode -eq 0) "exit $($playProc.ExitCode)"
Check 'game session is off after the game closed' (-not (Test-Path $sessionPath))
[void](Invoke-Glow @('-Undo', '-NoRestart'))

Write-Host 'See-through taskbar with TranslucentTB'
Show-Screen 'real-1-taskbar-before'
$winget = Get-Command winget.exe -ErrorAction SilentlyContinue
if (-not $winget) { Check 'winget is there' $false }
else {
    $w = Start-TranslucentTBInstall
    $done = $w.WaitForExit(300000)
    $ttb = Get-TranslucentTB
    Check 'TranslucentTB installs from the Microsoft Store' ($done -and $ttb) "finished=$done"
    if ($ttb) {
        Write-Host "        $($ttb.Family) app $($ttb.AppId)"
        $r = Set-GlassStrength 'clear' -IsWin11 $true -IsAdmin $true
        $running = $false
        for ($i = 0; $i -lt 30 -and -not $running; $i++) { Start-Sleep 1; $running = [bool](Get-Process -Name TranslucentTB -ErrorAction SilentlyContinue) }
        Check 'TranslucentTB starts' $running
        Start-Sleep 8
        Show-Screen 'real-2-ttb-clear'
        foreach ($s in 'frosted', 'milky', 'clear') {
            [void](Set-GlassStrength $s -IsWin11 $true -IsAdmin $true)
            Start-Sleep 6
            $json = Get-Content -LiteralPath $ttb.Settings -Raw | ConvertFrom-Json
            $want = $script:TtbStyles[$s].Accent
            Check "TranslucentTB keeps the $s style" ($json.desktop_appearance.accent -eq $want) "accent is $($json.desktop_appearance.accent)"
            if ($s -eq 'frosted') { Show-Screen 'real-3-ttb-frosted' }
        }
        Write-Host (Get-Content -LiteralPath $ttb.Settings -Raw)
        Check 'TranslucentTB runs after every style change' (Test-TranslucentTBRunning)
        $json = Get-Content -LiteralPath $ttb.Settings -Raw | ConvertFrom-Json
        Check 'see-through with windows open and maximized' ($json.maximized_window_appearance.enabled -and $json.maximized_window_appearance.accent -eq 'clear' -and $json.visible_window_appearance.accent -eq 'clear')
        $np = Start-Process notepad.exe -WindowStyle Maximized -PassThru
        Start-Sleep 6
        Show-Screen 'real-5-ttb-maximized'
        $np | Stop-Process -Force -ErrorAction SilentlyContinue
        $run = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow see-through taskbar'
        Check 'TranslucentTB starts at sign-in' ($run.Exists -and "$($run.Value)" -like '*-Glass start*') "$($run.Value)"
        Start-Process notepad.exe -WindowStyle Maximized
        Start-Process notepad.exe -WindowStyle Maximized
        Start-Sleep 3
        $r = Invoke-Glow @('-Glass', 'frosted')
        Check '-Glass frosted with windows open' ($r.Code -eq 0 -and (Test-TranslucentTBRunning)) "exit $($r.Code): $($r.Text)"
        Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
        Stop-TranslucentTB
        Check 'TranslucentTB closes' (-not (Test-TranslucentTBRunning))
        $r = Invoke-Glow @('-Glass', 'start')
        Check 'sign-in command starts TranslucentTB again' ($r.Code -eq 0 -and (Test-TranslucentTBRunning)) "exit $($r.Code): $($r.Text)"
        [void](Set-GlassStrength 'clear' -IsWin11 $true -IsAdmin $true)
        Check 'TranslucentTB still running' (Test-TranslucentTBRunning)
    }
}

Write-Host 'Use less, for real'
$r = Invoke-Glow @('-UseLess', 'on', '-NoRestart')
Check '-UseLess on' ($r.Code -eq 0) "exit $($r.Code): $($r.Text)"
Write-Host $r.Text
foreach ($id in $script:UseLessIds) {
    $t = Get-Tweak $id
    if (Get-Availability $t $isWin11 $true) { continue }
    Check "Use less switched on $id" (Get-TweakState $t)
}
Check 'the telemetry service is stopped' ((Get-Service DiagTrack -ErrorAction SilentlyContinue).Status -ne 'Running') "$((Get-Service DiagTrack -ErrorAction SilentlyContinue).Status)"
Check 'Widgets is not running' (-not (Get-Process -Name Widgets -ErrorAction SilentlyContinue))
$r = Invoke-Glow @('-UseLess', 'status')
Check '-UseLess status shows the meter and the before' ($r.Code -eq 0 -and $r.Text -match 'Windows is using' -and $r.Text -match 'Before Use less') $r.Text
Write-Host $r.Text
$useLessState = Get-Content -LiteralPath (Join-Path $env:LOCALAPPDATA 'Glow\use-less.json') -Raw | ConvertFrom-Json
$r = Invoke-Glow @('-UseLess', 'off', '-NoRestart')
Check '-UseLess off' ($r.Code -eq 0) "exit $($r.Code): $($r.Text)"
foreach ($id in @($useLessState.Changed)) {
    Check "-UseLess off put back $id" (-not (Get-TweakState (Get-Tweak $id)))
}
foreach ($id in $script:UseLessIds | Where-Object { @($useLessState.Changed) -notcontains $_ }) {
    Write-Host "        $id was already on before Use less, so it stays on"
}
Start-Service DiagTrack -ErrorAction SilentlyContinue

Write-Host 'Pause Windows Update, weekly clean-up and games, for real'
$r = Invoke-Glow @('-PauseUpdates', '1')
$exp = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' -ErrorAction SilentlyContinue).PauseUpdatesExpiryTime
Check '-PauseUpdates 1 pauses Windows Update for a week' ($r.Code -eq 0 -and $r.Text -match 'paused until' -and $exp) "exit $($r.Code): $($r.Text) expiry=$exp"
Write-Host $r.Text
$r = Invoke-Glow @('-PauseUpdates', 'off')
Check '-PauseUpdates off resumes' ($r.Code -eq 0 -and $r.Text -match 'not paused') "exit $($r.Code): $($r.Text)"
$r = Invoke-Glow @('-WeeklyClean', 'on')
$task = Get-ScheduledTask -TaskPath '\Glow\' -TaskName 'Glow weekly clean-up' -ErrorAction SilentlyContinue
Check '-WeeklyClean on makes a weekly task' ($r.Code -eq 0 -and $task) "exit $($r.Code): $($r.Text)"
if ($task) {
    $run = Start-ScheduledTask -TaskPath '\Glow\' -TaskName 'Glow weekly clean-up'
    for ($i = 0; $i -lt 60 -and (Get-ScheduledTask -TaskPath '\Glow\' -TaskName 'Glow weekly clean-up').State -eq 'Running'; $i++) { Start-Sleep 2 }
    Start-Sleep 2
    $info = Get-ScheduledTaskInfo -TaskPath '\Glow\' -TaskName 'Glow weekly clean-up'
    Check 'the weekly clean-up task runs' ($info.LastTaskResult -eq 0) "result $($info.LastTaskResult)"
}
$r = Invoke-Glow @('-WeeklyClean', 'off')
Check '-WeeklyClean off removes it' ($r.Code -eq 0 -and -not (Get-ScheduledTask -TaskPath '\Glow\' -TaskName 'Glow weekly clean-up' -ErrorAction SilentlyContinue)) "exit $($r.Code): $($r.Text)"
$r = Invoke-Glow @('-Games')
Check '-Games' ($r.Code -eq 0) "exit $($r.Code): $($r.Text)"
Write-Host $r.Text
$r = Invoke-Glow @('-Checkup')
Check '-Checkup still works with the battery check' ($r.Code -eq 0) "exit $($r.Code)"

Write-Host 'Tidy up, for real'
$junkDir = Join-Path ([IO.Path]::GetTempPath()) 'glow-real-junk'
New-Item -ItemType Directory -Path $junkDir -Force | Out-Null
$junkFile = Join-Path $junkDir 'old.tmp'
[IO.File]::WriteAllBytes($junkFile, (New-Object byte[] 3MB))
(Get-Item -LiteralPath $junkFile).LastWriteTime = (Get-Date).AddDays(-5)
$r = Invoke-Glow @('-Clean')
Check '-Clean frees space and deletes old temp files' ($r.Code -eq 0 -and $r.Text -match 'Freed' -and -not (Test-Path -LiteralPath $junkFile)) "exit $($r.Code): $($r.Text)"
Write-Host $r.Text
$r = Invoke-Glow @('-RemoveApps', 'list')
Check '-RemoveApps list' ($r.Code -eq 0) "exit $($r.Code): $($r.Text)"
Write-Host $r.Text
$apps = @(Get-InstalledRemovableApps)
if ($apps) {
    $r = Invoke-Glow @('-RemoveApps', $apps[0].Name)
    Check "-RemoveApps removes $($apps[0].Title)" ($r.Code -eq 0 -and -not (Get-AppxPackage -Name $apps[0].Name)) "exit $($r.Code): $($r.Text)"
}
else { Write-Host '        (none of the apps are on this machine)' }
$r = Invoke-Glow @('-RestorePoint')
$serverOs = (Get-CimInstance Win32_OperatingSystem).ProductType -ne 1
if ($serverOs) {
    # Windows Server has no System Restore: Glow must say so cleanly.
    Check '-RestorePoint explains itself where Windows has none' ($r.Code -eq 1 -and $r.Text.Trim()) "exit $($r.Code): $($r.Text)"
}
else { Check '-RestorePoint' ($r.Code -eq 0) "exit $($r.Code): $($r.Text)" }
Write-Host $r.Text

Write-Host 'Transparency not working? Break it, then let Glow fix it'
if (Get-TranslucentTB) {
    Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0
    Stop-TranslucentTB
    $r = Invoke-Glow @('-FixGlass')
    Write-Host $r.Text
    Check '-FixGlass turns transparency back on' (Get-TweakState (Get-Tweak 'transparency')) $r.Text
    Check '-FixGlass starts TranslucentTB again' (Test-TranslucentTBRunning) $r.Text
    Check '-FixGlass leaves nothing for Glow to fix' ($r.Code -eq 0 -and $r.Text -notmatch '\[fix\]') "exit $($r.Code)"
}

Write-Host "Glow's glass window"
Add-Type -AssemblyName PresentationFramework
$personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$keepTransparency = Get-RegValue $personalize 'EnableTransparency'
foreach ($tr in 1, 0) {
    Set-RegValue $personalize 'EnableTransparency' $tr
    $script:How = 'not run'
    $win = [Windows.Markup.XamlReader]::Parse((Get-WindowXaml -Glass))
    $win.Add_SourceInitialized({ param($src, $e) Enable-DarkTitleBar $src; $script:How = Enable-GlassBackdrop $src })
    $win.Show()
    for ($i = 0; $i -lt 20; $i++) { $win.Dispatcher.Invoke([Action] {}, 'Background'); Start-Sleep -Milliseconds 100 }
    $want = if ($tr -eq 1 -and $build -ge 22621) { 'acrylic' } else { 'blur' }
    Check "glass window with transparency effects $(if ($tr) { 'on' } else { 'off' })" ($script:How -eq $want) "got '$($script:How)', want '$want'"
    Show-Screen "real-6-glass-window-transparency-$tr"
    $win.Close()
}
if ($keepTransparency.Exists) { Set-RegValue $personalize 'EnableTransparency' $keepTransparency.Value }

Write-Host "Glow's window in Sunset glass and Night, for real"
foreach ($th in 'sunset', 'night') {
    $env:GLOW_THEME = $th
    $gp = Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$glowFile`"" -PassThru
    Start-Sleep 25
    Check "Glow opens in the $th theme" (-not $gp.HasExited) "exit $(if ($gp.HasExited) { $gp.ExitCode })"
    Show-Screen "real-7-window-$th"
    if (-not $gp.HasExited) { Stop-Process -Id $gp.Id -Force }
}
Remove-Item env:GLOW_THEME -ErrorAction SilentlyContinue

Write-Host 'Taskbar options, for real, after the taskbar restarts'
[void](Invoke-Changes -Desired @{ 'taskbar-left' = $true; 'clock-seconds' = $true; 'hide-search' = $true; 'hide-taskview' = $true; 'dark-mode' = $true } -IsWin11 $isWin11 -IsAdmin $true)
Restart-Explorer
Start-Sleep 12
Show-Screen 'real-4-taskbar-tweaked'
[void](Restore-Backup)
Restart-Explorer
Start-Sleep 8

Write-Host "What's slowing me down, overlays, app updates, disk and startup speed, for real"
$r = Invoke-Glow @('-Hogs')
Check '-Hogs lists busy apps' ($r.Code -eq 0 -and $r.Text -match '% CPU' -and $r.Text -notmatch '(?m)^(svchost|csrss|dwm|explorer)\s') $r.Text
$r = Invoke-Glow @('-SteamOverlay', 'status')
Check '-SteamOverlay status' ($r.Code -eq 0 -and $r.Text -match 'Steam (is not installed|overlay is (on|off))') $r.Text
$jf = Join-Path $env:TEMP 'glow-real-apps.json'
$r = Invoke-Glow @('-UpdateApps', 'list', '-OutFile', $jf)
$apps = $null
try { $apps = Get-Content -LiteralPath $jf -Raw | ConvertFrom-Json } catch { }
Check '-UpdateApps list reads winget' ($r.Code -eq 0 -and $apps -and $null -ne $apps.PSObject.Properties['Apps']) "$($r.Text)"
Write-Host "        winget: $(@($apps.Apps).Count) apps with a newer version"
$jf = Join-Path $env:TEMP 'glow-real-disk.json'
$clock = [Diagnostics.Stopwatch]::StartNew()
$r = Invoke-Glow @('-DiskUsage', '-OutFile', $jf)
$disk = $null
try { $disk = Get-Content -LiteralPath $jf -Raw | ConvertFrom-Json } catch { }
Check '-DiskUsage finds the biggest folders' ($r.Code -eq 0 -and @($disk.Folders).Count -gt 0 -and $disk.Free -like '* free of *') $r.Text
Write-Host "        disk took $([int]$clock.Elapsed.TotalSeconds) s; biggest: $(@($disk.Folders)[0].Path)"
$r = Invoke-Glow @('-StartupReport')
Check '-StartupReport (admin)' (($r.Code -eq 0 -and $r.Text -match 'Windows took [\d.]+ seconds') -or ($r.Code -eq 1 -and $r.Text -match "hasn't recorded")) $r.Text
Write-Host "        $($r.Text.Trim())"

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
#
#
#
# === Real: glass dock ===

Write-Host 'The glass dock'
$dockOn = Invoke-Glow @('-Dock', 'on')
Check 'dock: -Dock on works' ($dockOn.Code -eq 0) $dockOn.Text
Start-Sleep -Seconds 8
$dockProc = @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*-Dock start*' -and $_.ProcessId -ne $PID })
Check 'dock: its process is running' ($dockProc.Count -gt 0) 'no process with -Dock start'
$dockRun = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow glass dock'
Check 'dock: starts at sign-in' ($dockRun.Exists -and "$($dockRun.Value)" -like '*-Dock start*') "$($dockRun.Value)"
$dockStatus = Invoke-Glow @('-Dock', 'status')
Check 'dock: status says on' ($dockStatus.Text -like '*glass dock is on*') $dockStatus.Text
Show-Screen 'real-8-dock'
$dockOff = Invoke-Glow @('-Dock', 'off')
Check 'dock: -Dock off works' ($dockOff.Code -eq 0) $dockOff.Text
Start-Sleep -Seconds 3
$dockProc = @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*-Dock start*' -and $_.ProcessId -ne $PID })
Check 'dock: the process is gone' ($dockProc.Count -eq 0) "$($dockProc.Count) left"
$dockRun = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow glass dock'
Check 'dock: no longer starts at sign-in' (-not $dockRun.Exists) ''

# === End real: glass dock ===
#
#
#
# === Real: desktop widgets ===

Write-Host 'Desktop widgets (with the glass dock)'
$deskOn = Invoke-Glow @('-Widgets', 'on')
Check 'widgets: -Widgets on works' ($deskOn.Code -eq 0) $deskOn.Text
[void](Invoke-Glow @('-Dock', 'on'))
Start-Sleep -Seconds 12
$deskProc = @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*-Widgets start*' -and $_.ProcessId -ne $PID })
Check 'widgets: their process is running' ($deskProc.Count -gt 0) 'no process with -Widgets start'
$deskRun = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow desktop widgets'
Check 'widgets: start at sign-in' ($deskRun.Exists -and "$($deskRun.Value)" -like '*-Widgets start*') "$($deskRun.Value)"
$deskStatus = Invoke-Glow @('-Widgets', 'status')
Check 'widgets: status says on and running' ($deskStatus.Text -like '*widgets are on (running)*') $deskStatus.Text
# The widgets sit under other windows, like a desktop picture: show the desktop first.
try { (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 2 } catch { }
Show-Screen 'real-9-widgets-and-dock'
try { (New-Object -ComObject Shell.Application).UndoMinimizeALL() } catch { }
$deskOff = Invoke-Glow @('-Widgets', 'off')
Check 'widgets: -Widgets off works' ($deskOff.Code -eq 0) $deskOff.Text
[void](Invoke-Glow @('-Dock', 'off'))
Start-Sleep -Seconds 3
$deskProc = @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*-Widgets start*' -and $_.ProcessId -ne $PID })
Check 'widgets: the process is gone' ($deskProc.Count -eq 0) "$($deskProc.Count) left"
$deskRun = Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Glow desktop widgets'
Check 'widgets: no longer start at sign-in' (-not $deskRun.Exists) ''
# === End real: desktop widgets ===
#
#
#
# === Real: dock panel: apps ===
# === End real: dock panel: apps ===
#
#
#
# === Real: dock panel: control centre ===
# === End real: dock panel: control centre ===
#
#
#
# === Real: dock panel: music ===
# === End real: dock panel: music ===
#
#
#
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
#
#
#
# === Real: dock panel: calendar ===
# === End real: dock panel: calendar ===
#
#
#
# === Real: dock panel: discord ===
# === End real: dock panel: discord ===
#
#
#
# === Real: dock panel: phone ===
# === End real: dock panel: phone ===
#
#
#
# === Real: status tiles ===

Write-Host 'Status: night light command'
$nlRes = Invoke-Glow @('-NightLight', 'status')
Check 'night light status answers' ($nlRes.Code -in 0, 1 -and $nlRes.Text -match 'Night light') $nlRes.Text.Trim()
$nlBad = Invoke-Glow @('-NightLight', 'maybe')
Check 'night light rejects a bad word' ($nlBad.Code -eq 1) $nlBad.Text.Trim()
# === End real: status tiles ===
#
#
#
# === Real: focus ===
$focusPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'
$focusName = 'NOC_GLOBAL_SETTING_TOASTS_ENABLED'
$focusBefore = Get-RegValue $focusPath $focusName
$focusOn = Invoke-Glow @('-Focus', 'on')
Check 'focus on' ($focusOn.Code -eq 0) $focusOn.Text
$focusNow = Get-RegValue $focusPath $focusName
Check 'focus on writes 0' ($focusNow.Exists -and [int]$focusNow.Value -eq 0) "value: $($focusNow.Value)"
$focusSt = Invoke-Glow @('-Focus', 'status')
Check 'focus status says on' ($focusSt.Code -eq 0 -and $focusSt.Text -match 'on') $focusSt.Text
$focusOff = Invoke-Glow @('-Focus', 'off')
Check 'focus off' ($focusOff.Code -eq 0) $focusOff.Text
$focusBack = Get-RegValue $focusPath $focusName
Check 'focus off restores the old value' ($focusBack.Exists -eq $focusBefore.Exists -and (-not $focusBack.Exists -or $focusBack.Value -eq $focusBefore.Value)) "value: $($focusBack.Value)"
$focusBad = Invoke-Glow @('-Focus', 'banana')
Check 'focus with a bad word fails politely' ($focusBad.Code -eq 1) $focusBad.Text

# === End real: focus ===
#
#
#
# === Real: lighter glow ===

Write-Host 'Glow itself: memory, for real'
$gmProc = Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$glowFile`"" -PassThru
Start-Sleep 25
Check 'Glow window stays open for the memory check' (-not $gmProc.HasExited) "exit $(if ($gmProc.HasExited) { $gmProc.ExitCode })"
if (-not $gmProc.HasExited) {
    $gmProc.Refresh()
    $gmWs = [Math]::Round($gmProc.WorkingSet64 / 1MB)
    $gmPriv = $null
    try { $gmPriv = [Math]::Round((Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Filter "IDProcess=$($gmProc.Id)").WorkingSetPrivate / 1MB) } catch { }
    Write-Host "  Glow window memory: private working set $gmPriv MB, working set $gmWs MB"
    $gmVal = if ($null -ne $gmPriv) { $gmPriv } else { $gmWs }
    Check 'Glow window uses under 400 MB' ($gmVal -lt 400) "$gmVal MB"
    Stop-Process -Id $gmProc.Id -Force
}

# === End real: lighter glow ===
#
#
#
# === Real: glass bubbles ===

# === End real: glass bubbles ===
#
#
#
# === Real: quick search ===
Write-Host 'Quick search'
$qsRun = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
function Get-QsProcess { @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*-QuickSearch start*' -and $_.ProcessId -ne $PID }) }
$qsRes = Invoke-Glow @('-QuickSearch', 'status')
Check 'quick search status' ($qsRes.Code -eq 0 -and $qsRes.Text -like '*Quick search is*') $qsRes.Text
$qsRes = Invoke-Glow @('-QuickSearch', 'on')
Check 'quick search on' ($qsRes.Code -eq 0 -and $qsRes.Text -like '*Quick search is on*') $qsRes.Text
Check 'quick search starts at sign-in' ((Get-RegValue $qsRun 'Glow quick search').Exists -and (Get-RegValue $qsRun 'Glow quick search').Value -like '*-QuickSearch start*')
$qsFound = @()
for ($qsI = 0; $qsI -lt 16 -and -not $qsFound.Count; $qsI++) { Start-Sleep -Milliseconds 500; $qsFound = @(Get-QsProcess) }
Check 'quick search process runs' ($qsFound.Count -ge 1) 'no process with -QuickSearch start'
$qsRes = Invoke-Glow @('-QuickSearch', 'off')
Check 'quick search off' ($qsRes.Code -eq 0 -and $qsRes.Text -like '*off*') $qsRes.Text
Check 'quick search sign-in entry removed' (-not (Get-RegValue $qsRun 'Glow quick search').Exists)
$qsGone = $false
for ($qsI = 0; $qsI -lt 12 -and -not $qsGone; $qsI++) { Start-Sleep -Milliseconds 500; $qsGone = (@(Get-QsProcess).Count -eq 0) }
Check 'quick search process stops' $qsGone 'still running'

# === End real: quick search ===
#
#
#
# === Real: home layout ===
Check 'home layout: the layout file functions read the default when there is none' ((@((Read-HomeLayout (Join-Path ([IO.Path]::GetTempPath()) 'glow-none-home.json')).Order)).Count -eq 0) 'no home.json means the default layout'

# === End real: home layout ===
#
#
#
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

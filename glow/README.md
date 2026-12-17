# Glow

A glass dock for Windows 10 and 11. It sits at the bottom of your screen in warm amber glass, and its buttons open glass panels for what you use most: your apps, a control centre, music with live lyrics, the calendar, your Discord call and your phone.

Glow never touches your wallpaper, so it works alongside Wallpaper Engine.

## Install

1. Download **[Glow-Setup.exe](https://github.com/Snakes1354/Agrotus/releases/download/glow-latest/Glow-Setup.exe)** and open it.
2. If Windows shows "Windows protected your PC", click **More info → Run anyway**. Glow isn't signed with a paid certificate, so Windows doesn't know it yet.
3. Click through the setup. It installs just for you, so it doesn't ask for administrator rights.
4. The glass dock starts at the end of the setup, and again each time you sign in.

Opening **Glow** from the Start menu again shows a small settings window (see below). Glow is in **Settings → Apps → Installed apps**, where you can uninstall it. Uninstalling puts Windows back to default:

- the dock stops and the Windows taskbar comes back as it was;
- every Windows setting an older Glow changed (taskbar, Start, effects, privacy, power plan and so on) goes back to how it was before you first used Glow, and Explorer restarts so you see it straight away;
- Glow's start at sign-in, its update task, its shortcuts and its data folder (`%LOCALAPPDATA%\Glow`) are removed.

### Without installing

Download this repository (**Code → Download ZIP**), unzip it, open the `glow` folder and double-click **`Glow.cmd`**.

## The dock is your taskbar

While the dock runs, it takes over from the Windows taskbar:

- The Windows taskbar is hidden, and the dock keeps the bottom of the screen for itself, so maximized windows stop above it.
- It shows what the taskbar shows: the apps pinned to your Windows taskbar (in the same order), then any apps you pinned on the dock, then every other app with a window open.
- A dot under an app means it's open; a wider bar means it's the app you're using.
- Click an app to bring it forward, click it again to minimize it. With several windows open, clicks go through them in turn. Right-click for its windows, **New window**, **Close window**, and **Pin to dock** / **Remove from dock** / **Hide from dock**.
- The apps' tray icons (the little ones that sit by the clock) show on the dock, next to Wi-Fi and Sound. Click, double-click or right-click one just as on the Windows taskbar; hover for its tooltip. Windows' own volume, network and battery icons aren't among them: the dock's Wi-Fi and Sound buttons do that job.
- Full-screen games and videos get the whole screen: the dock steps aside until they close.

When the dock closes, the Windows taskbar comes back exactly as it was. If the dock ever stops without closing, opening Glow puts the taskbar back. Don't want it? Untick **Use the dock as the taskbar** in Glow's settings.

## The dock

From left to right:

- **Apps**: a glass panel with a **Search apps** box and a grid of all your apps and games with their icons. Type to find one; Enter opens the first match. At the bottom: **Link a phone**, Wi-Fi, Settings and a power menu. Right-click the button to open Glow's settings.
- **Your apps**: your pins and open apps (see above). **Discord** and **Spotify** open their own panels while they're running.
- **Tray icons**: the apps' tray icons, while the dock is the taskbar.
- **Wi-Fi and volume**: open the **control centre**:
  - a Wi-Fi card and a mini player,
  - tall brightness and volume sliders (drag or scroll them),
  - Capture (screenshot), Mute, Bluetooth and Settings,
  - a timer with 1, 5, 10, 15, 30 and 60 minute buttons,
  - Lock, Sleep, Restart and Shut down (the last three ask first).
- **Clock**: the **calendar**: a big clock, the date, and the month with today marked. Arrows move between months.

The other panels:

- **Music** (Spotify on the dock): cover art, the title and artist, previous / play-pause / next, the song's progress, volume, and **Lyrics**.
- **Live lyrics**: a small glass overlay that shows the current line of the song and the next one, timed to the music. Lyrics come from [LRCLIB](https://lrclib.net) and are kept on your PC once found.
- **Discord** (Discord on the dock): how long you've been in the call, **Mute mic** / **Mic muted**, **Back to call**, and the microphone level in Windows.
- **My phone** (Link a phone): whether Phone Link is set up, buttons for Messages, Calls, Photos and Files, and the latest photos and files from your phone.

Click anywhere outside a panel to close it. While no panel is open, the dock gives memory back to Windows every minute, so it stays light.

## Settings

Open **Glow** from the Start menu while the dock is running:

- **Glass dock**: switch the dock on or off, use it as the taskbar or not, see the apps on it, remove one, or add any app from the Start menu.
- **Look**: **Sunset glass** (warm amber glass, the default) or **Night** (dark purple). The dock starts again in the new look.
- **Updates**: which version you have, when Glow last checked, **Check now**, and automatic updates on or off.

## Updates

Glow updates itself: a background task checks GitHub a few minutes after you sign in and once a day. When there's a new version, Glow makes sure the download is complete and runs, keeps the old one as `Glow.ps1.bak`, and puts the new one in its place. The dock notices and starts again with the new version by itself.

Updates come from `glow/Glow.ps1` on the `main` branch of this repository, so anything pushed there reaches your PC. If you edit Glow.ps1 yourself, turn automatic updates off, or your changes will be replaced.

Updating from an older Glow (the one with tweak pages, desktop widgets and quick search) clears what that version left behind: its scheduled tasks, its start-at-sign-in entries and its `Glow - ...` shortcuts. Windows settings that the old version changed stay as they are.

## Command line

```bash
.\Glow.ps1 -Dock on            # on, off, start or status
.\Glow.ps1 -Settings           # open the settings window
.\Glow.ps1 -Theme night        # sunset or night
.\Glow.ps1 -Volume 40          # 0 to 100, mute, unmute or status
.\Glow.ps1 -Brightness 70      # 0 to 100 or status
.\Glow.ps1 -Media playpause    # playpause, next, previous or status
.\Glow.ps1 -ListApps
.\Glow.ps1 -Launch spotify     # opens the best match
.\Glow.ps1 -Bluetooth status   # on, off or status (also shows the Wi-Fi network)
.\Glow.ps1 -Mic toggle         # mute, unmute, toggle, 0 to 100 or status
.\Glow.ps1 -Power lock         # screenshot, lock, sleep, restart or shutdown
.\Glow.ps1 -Update
.\Glow.ps1 -Cleanup            # put Windows back to default and remove Glow's data (the uninstaller runs this)
```

`Glow.exe` takes the same options and passes back the exit code.

## Tests

The unit tests run Glow's logic with a fake registry, so they work on any machine with PowerShell 7:

```bash
pwsh -NoProfile -File glow/tests/Glow.Tests.ps1
```

Every push also runs on real Windows machines on GitHub (**Actions > Glow on Windows**):

- the same tests on Windows PowerShell 5.1,
- `tests/Window.Smoke.ps1`, which builds the settings window, the dock and every panel, clicks through them and saves a picture of each (**glow-screenshots**),
- `tests/Real.Test.ps1`, which uses the command line and the dock for real,
- `tests/Install.Test.ps1`, which installs Glow-Setup.exe, checks the dock starts and the settings window opens, then uninstalls it.

## Building the app

`glow/app` holds the app's parts: `GlowLauncher.cs` is `Glow.exe`, which starts Glow.ps1 without a console window, and `Glow.iss` is the Inno Setup script for `Glow-Setup.exe`. On Windows with [Inno Setup 6](https://jrsoftware.org/isdl.php), run `glow\app\Build.ps1`; the files land in `glow\app\out`. GitHub Actions builds them on every push and publishes Glow-Setup.exe at the download link above.

# Glow

A small app that tidies and restyles Windows 10 and 11: a cleaner taskbar and Start menu, nicer window effects, and less clutter. Every change is a switch you can flip, and **Undo all** puts everything back the way it was.

Glow never touches your wallpaper, so it works alongside Wallpaper Engine.

## Install

1. Download **[Glow-Setup.exe](https://github.com/Snakes1354/Agrotus/releases/download/glow-latest/Glow-Setup.exe)** and open it.
2. If Windows shows "Windows protected your PC", click **More info → Run anyway**. Glow isn't signed with a paid certificate, so Windows doesn't know it yet.
3. Click through the setup. It installs just for you, so it doesn't ask for administrator rights.
4. Open **Glow** from the Start menu (or the desktop, if you ticked that box). Pick a look on the **Looks** tab, or flip the switches you want (or click **Recommended**), then click **Apply**.

Glow is a normal app: it has its own icon on the taskbar (right-click it → **Pin to taskbar**), and it's in **Settings → Apps → Installed apps**, where you can uninstall it. Right-click Glow on the taskbar or in Start for quick actions: **Dark mode on or off**, **Glass look**, **Start gaming**, **Stop gaming** and **Restart the taskbar**, without opening the window. When you uninstall, Glow asks whether to put Windows back the way it was first; either way it removes its scheduled tasks and shortcuts. Your backup and history stay in `%LOCALAPPDATA%\Glow`, so you can still undo later if you reinstall.

Glow needs no administrator rights except for the few options marked **Needs admin**; for those, click **Run as admin** in Glow.

### Without installing

You can also run it straight from this repository: download it (**Code → Download ZIP**), unzip it, open the `glow` folder and double-click **`Glow.cmd`**.

Some changes need the taskbar to restart for a moment, which closes any open File Explorer windows. Glow warns you above the buttons when that's going to happen. Changes like dark mode, transparency and title bar colors apply straight away without a restart.

## Looks

One click sets several options at once. You still review them and click **Apply**:

- **Clean & light:** everything from Recommended, in light mode.
- **Sunset glass:** warm amber glass, like a sunset: an amber see-through taskbar, orange title bars and Start, and dark mode, over your own wallpaper.
- **Midnight:** dark mode, see-through glass and a purple accent on title bars, Start and the taskbar.
- **Glass:** clear frosted glass, like a phone: a see-through taskbar and Start that let your wallpaper shine through, dark mode and no colored tints. Glow's own window turns to glass too.
- **Wallpaper first:** made for Wallpaper Engine: no desktop icons, an auto-hiding taskbar, dark see-through menus.
- **Sunrise:** light mode, see-through glass and warm orange title bars, on a tidy taskbar.
- **Max FPS:** the gaming options below that help frame rate, without changing how Windows looks.
- **Classic:** icons on the left, labelled taskbar buttons, the full right-click menu and blue title bars.

## Glow's theme and Home

Glow itself comes in **Sunset glass**: warm amber glass panels with rounded corners, over your own wallpaper blurred behind the window. Prefer the old dark purple look? Pick **Night** under **Glow's theme** at the bottom of Looks (or run `-Theme night`); Glow opens again in it.

Glow opens on **Home**: big tiles for what you use most. Dark mode, Transparency, Hide taskbar and Use less switch on and off with one click (straight away, no Apply). The memory tile shows how much memory is in use. Clean up, Update apps, What's busy, FPS check-up and Restart taskbar jump straight to the right place.

Glow's own window is frosted glass too, on every Windows 10 and 11: you see your wallpaper blurred behind it, and its cards have bright glassy edges. Windows 11 2022 Update or newer with transparency effects on gets the richer acrylic glass; everything else gets a clean blur.

**Widgets on Home** (like the glass control centre in the video):

- **Volume and brightness**: two tall glass sliders. Drag them, or scroll on them; click the speaker to mute. Screens that don't let Windows change brightness say so.
- **Now playing**: the song from Spotify, your browser or any player that shows in Windows' media controls, with play, pause, next and previous.
- **Calendar and timer**: this month with today marked, and a timer with 1 to 60 minute buttons that rings and flashes Glow when it's done.
- **App launcher**: all your apps and games with their icons. Type to find one, Enter opens it. The ones you open most come first.
- **Wi-Fi and Bluetooth**, **microphone** (mute), **battery** (on laptops), **storage**, **night light**, **focus** (do not disturb for a while) and **quick actions** (screenshot, lock, sleep, restart, shut down).
- **Quick search**: switch it on and press **Ctrl+Alt+Space** anywhere to open apps and games.
- **Glass dock**: your favourite apps in a glass bar at the bottom of the screen, in warm amber glass with Sunset glass.
- **Desktop widgets**: the clock, Wi-Fi and Bluetooth, music, volume and brightness, calendar and timer, and quick actions in one glass panel that floats on your desktop, under your windows. Drag its top bar to move it; right-click the top bar to keep it on top. Switch it on with the Home tile.
- **Make Home yours**: right-click a tile to move it or hide it. Show hidden tiles, or put Home back as it was, from the card at the bottom of Home.

**Make your own look:** set things up the way you like, type a name at the bottom of the Looks page and click **Save as my look**. It appears with the other looks, with a **Delete** button. From the command line: `-SaveLook 'My look'`, then `-Look 'My look'`.

A look only changes the options it's about and leaves the rest as they are. Each look says how many things it would change on your PC.

## What it can change

**Taskbar & Start**
- Auto-hide the taskbar
- Move taskbar icons to the left *(Windows 11)*
- Show labels, never combine taskbar buttons
- Show seconds on the clock
- End task from the taskbar right-click menu *(11)*
- No show-desktop corner: clicking the far right end of the taskbar no longer hides every window *(11)*
- Hide the search box, Task View, Widgets *(11)*, Chat *(11)* and Copilot *(11)* buttons
- Hide badges (unread counts and dots) on taskbar apps *(11)*
- Show more pinned apps in Start *(11)*
- No most used apps in Start
- Taskbar only on the main screen, when you have more than one
- Hide recommendations in Start *(11)*
- No web results in Start search: needs administrator; click **Run as admin** in Glow

**Window effects**
- Dark mode
- Transparency effects
- Faster taskbar previews: window previews pop up as soon as you point at a taskbar button
- Classic Alt+Tab: a small row of app icons instead of big previews
- Skip the lock screen: straight to the sign-in box *(needs administrator)*
- Clear glass taskbar *(Windows 10)*: a clearer, frosted taskbar that shows more of your wallpaper (needs transparency effects)
- Accent color on title bars and window borders
- Accent color on Start and taskbar (needs dark mode)
- Snappier menus (after you sign out and back in)
- Fewer animations: windows minimize and restore straight away (fully after you sign out and back in)
- Always show scrollbars full size *(11)*
- Sharp sign-in screen: no blur behind the password box (needs administrator)
- **Dark mode schedule:** dark mode from an evening time, light mode from a morning time, switched automatically. Windows Task Scheduler runs Glow at those times (and catches up if your PC was off), so keep the Glow folder where it is. A PowerShell window may flash for a moment when it switches.
- **See-through taskbar:** pick **Crystal clear**, **Frosted** or **Milky**. It applies straight away. On Windows 11 the taskbar can't be made see-through with a Windows setting, so Glow uses [TranslucentTB](https://github.com/TranslucentTB/TranslucentTB), a small free app from the Microsoft Store: click **Install TranslucentTB (free)** and Glow installs it (with winget) and sets the style for you. Glow keeps the taskbar see-through all the time: with windows open or maximized, and with Start, Search or battery saver on, and it starts TranslucentTB each time you sign in. If TranslucentTB shows a welcome window the first time, click **Continue**. To remove it, uninstall TranslucentTB in Settings → Apps. A tick box there turns Glow's own glass window on or off.
- **Dark mode key:** adds "Glow - Dark mode on or off" to the Start menu with the shortcut **Ctrl+Alt+D**, so you can switch between dark and light from anywhere.
- **Accent color picker:** 12 preset colors, or type any hex code like `#7C6CF2`. Picking a color stops Windows choosing one from your wallpaper, and switches on "Accent color on title bars and borders" so you can see it.

**Declutter**
- Hide desktop icons (good with Wallpaper Engine; your files stay in the Desktop folder)
- Stop suggestions and ads in Start, Settings and tips, including the "Get even more out of Windows" screen
- No tips on the lock screen
- No doodles, trending searches or highlights in the search box
- Hide the Spotlight "Learn about this picture" desktop icon *(11)*
- Silent notifications: they still pop up, without the sound
- No OneDrive and Microsoft 365 ads at the top of File Explorer
- Hide recent files and frequent folders in File Explorer
- Compact File Explorer, with tighter spacing *(11)*
- Show hidden files, such as AppData where many games keep saves
- No " - Shortcut" on the end of new shortcuts
- No snap layouts pop-up on the maximize button (snapping still works) *(11)*
- This PC on the desktop
- No Recycle Bin on the desktop
- Open File Explorer to This PC
- No Gallery and no Home on the left side of File Explorer *(11)*
- No OneDrive on the left side of File Explorer (it keeps syncing)
- No account reminders ("back up your PC") next to your name in Start *(11)*
- Show file extensions
- No Sticky Keys pop-up when you press Shift five times (after you sign out and back in)
- Full right-click menu, without "Show more options" *(11)*

**Privacy**
- No advertising ID for apps
- No tips and ads based on your diagnostic data
- Websites can't read your language list
- Keep your typing and handwriting to yourself (suggestions still work)
- No Recall snapshots of your screen on Copilot+ PCs *(11, needs administrator)*

**Handy**
- No update restarts from 8:00 to 2:00, so Windows doesn't restart mid-game (needs administrator)
- Clipboard history: Windows+V pastes anything you copied recently
- Alt+Tab shows only windows, without Edge browser tabs mixed in
- **Keyboard shortcuts:** a card listing Glow's keys; press **F1** anywhere in Glow to see it
- No snap bar dropping down when you drag a window to the top of the screen *(11)*
- Drive letters first in File Explorer: "C: Windows" instead of "Windows (C:)"
- **Windows settings:** buttons that open Display, Colors, Taskbar, Sound, Startup apps, Graphics, Game Mode, Storage and Windows Update
- **Restart the taskbar:** fixes a stuck taskbar or Start menu (also in the taskbar right-click menu, and `-RestartTaskbar`)
- **Clean up junk files:** click **Find junk** to see how much space temporary files, old Windows Update downloads, crash dumps, error reports and the Recycle Bin take, then **Clean up**. Only files older than a day go, files in use stay, and your documents, downloads and games are never touched. Windows' own folders need **Run as admin**. Tick **Clean up by itself every Sunday** and Glow does it weekly (temporary files and crash dumps, never the Recycle Bin). Also `-Clean`, `-Clean -KeepRecycleBin` and `-WeeklyClean on` / `off`.
- **Remove preinstalled apps:** **Find preinstalled apps** lists the ones on your PC from a fixed list (News, Weather, Tips, Get Help, Feedback Hub, Solitaire, Candy Crush, Clipchamp, Microsoft 365 app, To Do, Power Automate, People, Maps, Movies & TV, Cortana, Teams (free), Dev Home and a few old ones). Untick any you want to keep and click **Remove the ticked apps**. Each can be installed again from the Microsoft Store. The Store, Xbox apps, Photos, Calculator, Spotify and everything else are never touched. Also `-RemoveApps list`, `-RemoveApps Clipchamp,News` or `-RemoveApps all`.
- **Make a restore point:** a Windows restore point, so the whole PC can go back to how it is now (search *Create a restore point* in Start to use it). Needs **Run as admin**; turns on System Protection for your Windows drive if it's off. Also `-RestorePoint`.
- Num Lock on when you sign in
- Print Screen opens the snipping tool, so you can pick part of the screen
- Faster key repeat when you hold a key (after you sign out and back in)

**Gaming**
- Game Mode (on by default; this makes sure it is)
- No background game recording by Xbox Game Bar
- Don't upload updates to other PCs over the internet, so your upload is free while you play online (needs administrator)
- The controller's Xbox button doesn't open Game Bar over your game
- Optimizations for windowed games: less lag and often more FPS in older DirectX games in windowed or borderless mode *(11)*
- Auto HDR: older games look brighter and richer on an HDR screen *(11)*
- Variable refresh rate for more games, on G-SYNC and FreeSync screens *(11)*
- High performance power plan (more power use and heat on laptops)
- Hardware-accelerated GPU scheduling: needs administrator and a PC restart; helps some games, does nothing for others
- Stop apps running in the background
- No mouse acceleration (steadier aim, not more FPS; after you sign out and back in)

The Gaming tab also has:
- **FPS check-up:** looks for what slows games down on your PC: running on battery, Wallpaper Engine running, background recording, Game Mode, the power plan, old or basic graphics drivers, low free memory, a screen running below its best refresh rate (a 144 Hz screen left at 60 Hz shows at most 60 FPS, whatever the game does), a nearly full Windows drive, apps using a lot of the processor right now, overlays and recorders that are running (MSI Afterburner, RivaTuner, Overwolf, the NVIDIA overlay, Medal, OBS), mouse acceleration, hardware-accelerated GPU scheduling being off, Windows updates waiting for a restart, Windows installed on a hard disk instead of an SSD, memory running below its rated speed (XMP or EXPO turned off in the BIOS; Windows can't always see the rated speed, so no tip doesn't prove it's on), (it watches for a second, adding up apps like browsers that run as many processes). **Copy results** puts what it found on the clipboard, to paste wherever you ask for help. Where Glow can fix something, there's a **Fix** button; where it's a Windows setting Glow doesn't change, **Open** takes you to the right page in Settings.
- **Graphics card for a game:** on PCs with two graphics cards, like most gaming laptops, choose a game's .exe to always run it on the fast one (the same setting as Settings > System > Display > Graphics). The check-up mentions it when it sees two cards. Undo all takes these away again.
- **Play with Max FPS:** pick a game and Glow adds "Glow - Play" and the game's name to your Start menu. Start the game from there: the Max FPS options switch on, and go back when you close the game (also through Steam or another launcher). From the command line: `-Play 'C:\Games\Game.exe'`.
- **Game session:** switches on the Max FPS options while you play, then puts back exactly what was there before, power plan included. **Add Start menu shortcuts** adds "Glow - Start gaming" and "Glow - Stop gaming", so you can do it without opening Glow. **Add the Ctrl+Alt+G key** lets you start a game session with Ctrl+Alt+G anywhere, and end it with the same key.

It also shows how to make **Wallpaper Engine pause while you play**, which usually gives back more FPS than any Windows setting.

None of the gaming options change any looks, and none of them restart the taskbar.

**Startup**

The Startup tab lists the apps that open by themselves when you sign in to your account (Steam, Discord, Spotify and the like), including anything in your Startup folder. Switch one off and it stops opening by itself; it isn't uninstalled, and you can still open it whenever you like. This is the same switch as Task Manager's Startup apps page, so the two always agree. Apps set up for everyone on the PC only show in Task Manager. Fewer apps running in the background helps games too, so the FPS check-up tells you when six or more start with Windows.

**Add an app to startup** lets you pick any app to open when you sign in; it shows up in the list, where you can switch it off again.

**Open startup apps sooner** skips the roughly ten-second wait Windows adds after you sign in before it opens them.

Setup files, looks and **Recommended** never touch your startup apps: they differ from PC to PC.

Options marked *(11)* are greyed out on Windows 10.

### Transparency not working?

In **Window effects**, **Transparency not working?** → **Check and fix** looks at everything that can stop transparency and the see-through taskbar from showing, and fixes what Glow can:

- **Glow fixes:** transparency effects switched off; TranslucentTB missing (it installs it), not running, or on a different style than you picked; the Windows 10 glass taskbar off; Glow's own window set to solid.
- **Glow tells you:**
  - battery saver / Energy saver is on (Windows turns transparency off while it is)
  - a contrast theme is on (Glow opens its settings)
  - there's no graphics driver yet (Microsoft Basic Display Adapter can't draw transparency)
  - you're on Remote Desktop
  - Windows isn't activated

**Copy report** copies what it found, to paste when asking for help. From the command line: `-FixGlass`.

### Find my games, and pause Windows Update

**Play with Max FPS** has a **Find my games** button: it lists the games Steam and Epic have installed (every Steam library folder), each with **Add Play shortcut**. The shortcut starts the game through Steam or Epic, switches the Max FPS options on, and puts them back when the game closes. **Pick a game...** is still there for anything else.

**Pause Windows Update** stops updates for **1 week**, **2 weeks** or **5 weeks**, so a big update can't slow a game down or restart the PC during one. **Resume updates** ends it early. It's the same pause as Settings > Windows Update, and needs **Run as admin**. From the command line: `-PauseUpdates 2`, `-PauseUpdates off`, `-PauseUpdates status`.

On laptops the **FPS check-up** also shows battery health: how much the battery holds now compared with new, from Windows' own battery report.

### Use less memory and CPU

The **Use less memory and CPU** card in Gaming has a live meter: how much memory Windows is using, out of how much, and how many programs are running. Click **Use less** and Glow switches off what Windows keeps running in the background:

- Edge preloading at sign-in, and Edge staying in the background after you close it
- Widgets (button and the panel itself), and Copilot
- the telemetry service
- background Store apps, background game recording and uploading updates to other PCs

Widgets and the telemetry service need **Run as admin**. The meter then shows how it compares with before. Some of the saving only shows after a restart, and memory use always goes up and down with what you have open. **Put it back** (or **Undo all**) switches back on exactly what Use less switched off. Each of these is also an option of its own that you can switch on and off. From the command line: `-UseLess on`, `-UseLess off`, `-UseLess status`.

### What's slowing me down, and in-game overlays

**What's slowing me down** (Gaming) lists the apps using the most memory and CPU right now. All of an app's windows and helpers are counted together (all the Chrome parts as one Chrome). **Close** closes an app the normal way first, so it can save. Parts of Windows that must keep running are never listed.

**In-game overlays** (Gaming) switches the Steam overlay off or on in every Steam account on the PC. Steam closes while it changes and opens again afterwards. The card also switches off the Xbox Game Bar and closes overlay apps that are running, such as MSI Afterburner, RivaTuner and Overwolf. Discord's overlay can only be switched off inside Discord: User Settings > Game Overlay.

### What to expect from the gaming options

Windows settings can't add much speed to a game that's already limited by your graphics card. They help most when something is taking resources in the background (recording, a moving wallpaper, background apps) or when the PC is saving power. Glow leaves out popular "FPS boost" tweaks that don't work on current Windows or that trade away security.

## Handy extras

- **Add to Start** puts Glow in your Start menu, so you can open it without finding the folder.
- **Search** (top of the sidebar) finds any option across all the sections.
- Options you've changed but not applied yet get a purple outline, and each section in the sidebar shows how many are waiting.
- Labels on options show what's special about them: **Recommended**, **Windows 11**, **Needs admin**, **Restarts taskbar**.
- **Right-click** an option to put just that one back the way it was before Glow, or to copy its id for the command line.
- Glow remembers its size, position and the section you had open.
- Keyboard shortcuts: **Ctrl+1** to **Ctrl+9** open the sections, **Ctrl+Enter** apply, **Ctrl+S** save setup, **Ctrl+O** load setup, **Ctrl+F** search, **Esc** clears the search.

- **Update all my apps** finds newer versions of the apps on your PC (Discord, Chrome, Steam, 7-Zip and many more) through Windows' own winget, and updates the ones you tick, in the background.
- **What's using my disk** lists the biggest folders: your own folders, app data, programs and Steam games. **Open** shows a folder.
- **How fast Windows starts** (Startup) shows how long Windows took to start, the average of the last few starts, and which apps or drivers slowed it down most. It needs **Run as admin**.

## Updates

Glow updates itself, even when it isn't open: a background task checks GitHub a few minutes after you sign in and once a day, and Glow also checks when you open it (at most once an hour). If there's a newer version, it makes sure the download is complete and runs, keeps the old version next to it as `Glow.ps1.bak`, and puts the new one in its place. If Glow is open with no changes waiting, it switches to the new version by itself. Otherwise click **Restart to update** in the sidebar once you've applied or undone your changes. Your settings, backup and history aren't touched.

The **Updates** card on the History page shows which version you have and when Glow last checked, has **Check now**, and can turn automatic updates off. From the command line: `-Update`.

The installed app updates the same way, so you don't need to download Glow-Setup.exe again. Updates come from `glow/Glow.ps1` on the `main` branch of this repository, so anything pushed there reaches your PC. If you edit Glow.ps1 yourself, turn automatic updates off, or your changes will be replaced.

## History

**What's new in Glow** lists the newest features. After Glow updates itself, the next time you open it the bottom line tells you what's new.

The **History** tab lists what Glow changed and when, newest first: from the window, the command line, the dark mode schedule or a game session. It keeps the last 200 entries.

**Keep my settings** (also on the History tab): big Windows updates sometimes put settings back to Windows' own. Turn this on and Glow checks each time you sign in, about a minute after, and puts back anything that changed. It remembers changes you apply later, leaves dark mode alone while the dark mode schedule is on, and waits while a game session is running. It's a Task Scheduler task, "Glow keep my settings", in the Glow folder. Undo all turns it off.

## Save and load your setup

Click **Save setup** to save your switches and accent color to a `.glow.json` file. Click **Load setup** to load one, on this PC or another, then click **Apply**. Options that don't exist on that PC (for example, Windows 11 options on Windows 10) are skipped, and Glow tells you which.

To share with a friend, use **Share your setup** on the History page: **Copy my setup code** puts a code starting with `GLOW1-` on the clipboard to paste in a chat. Your friend clicks **Paste a setup code**, checks the switches and clicks **Apply**.

## Command line

Everything also works without the window, from PowerShell in the `glow` folder (or in `%LOCALAPPDATA%\Programs\Glow` for the installed app, where `.\Glow.exe -List` works too):

```powershell
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -List
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Recommended
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Accent '#7C6CF2'
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Look wallpaper
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -On dark-mode,clock-seconds -Off taskbar-left
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Schedule 19:00-07:00
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Checkup
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Keep on
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -GameSession start
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Save my-setup.glow.json
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Load my-setup.glow.json
powershell -ExecutionPolicy Bypass -File .\Glow.ps1 -Undo
```

- `-List` shows every option and whether it's on.
- `-Recommended` and `-Load` switch options on (and `-Load` switches them off too, to match the file).
- `-Checkup` runs the FPS check-up and prints what it finds.
- `-GameSession start` / `-GameSession stop` start and end a game session.
- `-Keep on` / `-Keep off` turn Keep my settings on and off; `-Keep now` puts your setup back straight away.
- `-Glass clear`, `-Glass frosted` or `-Glass milky` sets the glass taskbar's strength and switches it on.
- `-RestartTaskbar` restarts the taskbar.
- `-UseLess on` / `-UseLess off` switch Use less memory and CPU on and off; `-UseLess status` shows the memory meter.
- `-FixGlass` checks why transparency or the see-through taskbar isn't showing, fixes what it can and prints a report.
- `-Games` lists the Steam and Epic games Glow finds; `-Play 'steam://rungameid/620'` plays one with Max FPS.
- `-PauseUpdates 1` to `5` pauses Windows Update for that many weeks; `-PauseUpdates off` resumes (run as administrator).
- `-WeeklyClean on` / `off` turns the Sunday clean-up on and off.
- `-Theme sunset` or `-Theme night` picks Glow's own theme.
- `-Hogs` lists the busiest apps; `-SteamOverlay on|off|status` switches the Steam overlay.
- `-UpdateApps list` shows apps with a newer version; `-UpdateApps all` (or ids, comma-separated) updates them.
- `-DiskUsage` lists the biggest folders; `-StartupReport` shows how fast Windows starts (run as administrator).
- `-Clean` cleans up junk files and prints how much space it freed.
- `-RemoveApps list` shows the preinstalled apps Glow can remove; `-RemoveApps Clipchamp,News` or `-RemoveApps all` removes them.
- `-RestorePoint` makes a Windows restore point (run as administrator).
- `-Share` prints a setup code for your current setup; `-Load GLOW1-...` applies one.
- `-GameSession toggle` starts a game session, or ends the one that's running.
- `-FastGpu 'C:\Games\Game.exe'` runs a game on the fast graphics card; `-NormalGpu` with the same path lets Windows choose again.
- `-Update` checks for a new version and installs it.
- `-Cleanup` removes Glow's scheduled tasks and the Start menu shortcuts it made, and leaves your settings alone. The uninstaller runs it.
- `-Reset taskbar-left` puts one option back the way it was before Glow.
- `-Toggle dark-mode` switches an option to the opposite of how it is now.
- `-On` and `-Off` switch single options by the ids `-List` shows. Startup apps have ids like `startup:Steam`.
- `-Schedule 19:00-07:00` turns on the dark mode schedule (dark from, light from); `-Schedule off` turns it off.
- `-Look` applies a look: `clean`, `midnight`, `wallpaper`, `sunrise`, `max-fps` or `classic`.
- `-Accent` sets the accent color. It can be combined with `-Recommended` or `-Load`, and wins over the color in a setup file or look.
- `-Volume 0..100|mute|unmute|status` and `-Brightness 0..100|status` set or show the volume and screen brightness.
- `-Media playpause|play|pause|next|previous|status` controls whatever is playing.
- `-ListApps` lists your apps and games; `-Launch spotify` opens the best match.
- `-Bluetooth on|off|status` switches Bluetooth (and shows your Wi-Fi network); `-Mic mute|unmute|toggle|status` or a level 0 to 100 for the microphone.
- `-Power screenshot|lock|sleep|restart|shutdown`.
- `-NightLight on|off|status`; `-Focus on|off|status` or a number of minutes of do not disturb.
- `-QuickSearch on|off|status` switches quick search (Ctrl+Alt+Space); `-Dock on|off|status` switches the glass dock.
- `-Widgets on|off|status` switches the desktop widgets.
- Add `-NoRestart` to skip restarting the taskbar.

## Undo

Before Glow changes a setting for the first time, it saves the original value to `%LOCALAPPDATA%\Glow\backup.json`. **Undo all** restores those originals, even if you've applied changes several times since, turns off the dark mode schedule and Keep my settings, and ends any game session.

Glow changes settings for your own Windows account (the `HKEY_CURRENT_USER` part of the registry), with three exceptions:
- "No web results" writes a per-user policy, which needs administrator rights.
- GPU scheduling is a setting for the whole PC, which also needs administrator rights.
- The power plan is switched with Windows' own `powercfg` tool. Undo all switches back to the plan you had.

If Windows refuses a change (newer Windows 11 versions lock the Widgets setting, for example), Glow tells you, with a tip on where to change it in Settings instead.

## Speed

- Glow compiles a little native code (for the dark title bar and color refresh) the first time it runs and keeps it in `%LOCALAPPDATA%\Glow`, so later starts skip that step.
- Flipping switches, picking a look or loading a setup updates the window once, not once per switch.
- The taskbar only restarts when a change needs it.

## Tests

The tests run Glow's logic against a fake registry and stand-in window controls, so they work on any machine with PowerShell 7. They read JSON the way Windows PowerShell 5.1 does, since that's what Glow runs on:

```bash
pwsh -NoProfile -File glow/tests/Glow.Tests.ps1
```

## Building the app

`glow/app` holds the app's parts: `GlowLauncher.cs` is `Glow.exe`, which starts Glow.ps1 without a console window, and `Glow.iss` is the Inno Setup script for `Glow-Setup.exe`. On Windows with [Inno Setup 6](https://jrsoftware.org/isdl.php), run `glow\app\Build.ps1`; the files land in `glow\app\out`. GitHub Actions builds them on every push, installs and uninstalls the app on a Windows machine to check it works, and publishes Glow-Setup.exe at the download link above.

Every push that changes Glow also runs on a real Windows machine on GitHub (**Actions > Glow on Windows**): the same tests on Windows PowerShell 5.1, then `tests/Window.Smoke.ps1`, which builds the actual window, clicks through every tab, picks each look, searches, applies and undoes, all with a stand-in registry so nothing on that machine changes. Pictures of each tab are saved with the run as **glow-screenshots**.

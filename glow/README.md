# Glow

A small app that tidies and restyles Windows 10 and 11: a cleaner taskbar and Start menu, nicer window effects, and less clutter. Every change is a switch you can flip, and **Undo all** puts everything back the way it was.

Glow never touches your wallpaper, so it works alongside Wallpaper Engine.

## Run it

1. Download this repository (on GitHub: **Code → Download ZIP**) and unzip it.
2. Open the `glow` folder and double-click **`Glow.cmd`**.
3. Flip the switches you want, or click **Recommended**, then click **Apply**.

Nothing to install, and it doesn't need administrator rights except for one option (see below).

If Windows shows "Windows protected your PC", click **More info → Run anyway**. That appears for any downloaded script.

When you click **Apply**, the taskbar restarts for a moment so the changes show up. Any open File Explorer windows will close.

## What it can change

**Taskbar & Start**
- Move taskbar icons to the left *(Windows 11)*
- Hide the search box, Task View, Widgets *(11)*, Chat *(11)* and Copilot *(11)* buttons
- Show more pinned apps in Start *(11)*
- Hide recommendations in Start *(11)*
- No web results in Start search: needs administrator; click **Run as admin** in Glow

**Window effects**
- Dark mode
- Transparency effects
- Accent color on title bars and window borders
- Accent color on Start and taskbar (needs dark mode)

**Declutter**
- Hide desktop icons (good with Wallpaper Engine; your files stay in the Desktop folder)
- Stop suggestions and ads in Start, Settings and tips
- No tips on the lock screen
- Hide recent files and frequent folders in File Explorer
- Open File Explorer to This PC
- Full right-click menu, without "Show more options" *(11)*

Options marked *(11)* are greyed out on Windows 10.

## Undo

Before Glow changes a setting for the first time, it saves the original value to `%LOCALAPPDATA%\Glow\backup.json`. **Undo all** restores those originals, even if you've applied changes several times since.

Glow only changes settings for your own Windows account (the `HKEY_CURRENT_USER` part of the registry). The "no web results" option writes a per-user policy, which is why it needs administrator rights.

If Windows refuses a change (newer Windows 11 versions lock the Widgets setting, for example), Glow tells you, with a tip on where to change it in Settings instead.

## Tests

The tests run Glow's logic against a fake registry, so they work on any machine with PowerShell 7:

```bash
pwsh -NoProfile -File glow/tests/Glow.Tests.ps1
```

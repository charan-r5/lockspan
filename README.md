<h1 align="center">🔒 LockSpan</h1>

<p align="center">
  <b>Show the Windows lock screen on <i>all</i> your monitors — not just the main one.</b><br>
  No more black second screen when you press <code>Win + L</code>.
</p>

<p align="center">
  <img alt="Windows 10 | 11" src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?logo=windows&logoColor=white">
  <img alt="PowerShell 5.1+" src="https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white">
  <img alt="No dependencies" src="https://img.shields.io/badge/dependencies-none-brightgreen">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue">
</p>

---

## The problem

On a multi-monitor Windows 10 or 11 setup with **Extend** mode, the lock screen only appears on your **main display**. Every other monitor goes **black** until you sign in. There's no setting to change this.

## The fix

**LockSpan** makes the lock screen span every connected display, automatically:

- 🖥️🖥️ **Lock screen on every monitor** the moment you press `Win + L`
- 🪟 **Your windows stay put.** Window positions are saved on lock and restored on unlock
- 🎨 **Per-monitor wallpapers survive.** Different wallpaper on each screen? They're put back on unlock and after a restart
- 💻 **Laptop-friendly.** Does nothing when only one display is connected
- 📦 **Zero dependencies.** Pure PowerShell plus built-in Windows APIs. No .NET SDK, no Visual Studio, no build step, nothing to download
- 🧹 **Clean uninstall.** One command removes everything

## Quick start

1. **Download** this repo (Code → Download ZIP) and extract it, or clone it:
   ```powershell
   git clone https://github.com/charan2711/lockspan.git
   cd lockspan
   ```
2. Open **Terminal (Admin)** (right-click the Start button) in that folder.
3. **Install:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```
4. Press **`Win + L`**. Your lock screen is now on every monitor. 🎉

## How it works

Windows only draws the lock screen on the primary display in **Extend** mode, but in **Duplicate** mode it mirrors it to every screen. LockSpan switches between the two at exactly the right moments:

```
 Win + L ──► [Lock task]   save window positions + per-monitor wallpapers
                           switch displays: Extend ──► Duplicate
                           ⇒ lock screen shows on every monitor

 Sign in ──► [Unlock task] switch displays: Duplicate ──► Extend
                           restore window positions + wallpapers
```

| Piece | What it does |
|---|---|
| `install.ps1` | Copies `switch.ps1` to `%LOCALAPPDATA%\LockSpan\` and registers two Task Scheduler tasks under `\LockSpan\`, triggered on **session lock** and **session unlock / sign-in** |
| `switch.ps1` | Does the actual work with Win32 APIs: `SetDisplayConfig` (topology), `Get/SetWindowPlacement` (windows), `IDesktopWallpaper` (per-monitor wallpapers) |
| `uninstall.ps1` | Removes both tasks and the `%LOCALAPPDATA%\LockSpan` folder |

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

## Known limitations

- **One image on all screens.** Duplicate mode mirrors the main display, so every monitor shows the same lock screen picture.
- **A brief flicker on unlock.** Switching Duplicate ↔ Extend makes monitors re-sync for a second, same as pressing `Win + P`. Unavoidable with this approach.
- **Lower resolution while locked.** If your monitors have different resolutions, Windows picks a common one while duplicated. Back to normal on unlock.
- **Some Windows 11 24H2 builds** have a bug where Duplicate mode flips back and forth. If you see that, uninstall and wait for a Windows update.

## Troubleshooting

| Symptom | Try this |
|---|---|
| Nothing happens on lock | Check that both tasks exist in **Task Scheduler → LockSpan**, then look at the log: `%LOCALAPPDATA%\LockSpan\log.txt` |
| Windows land on the wrong screen | Make sure **Settings → System → Display → Multiple displays → Remember window locations** is on |
| Install fails with "access denied" | Run the terminal **as administrator** |
| Lock screen is blank / black | Turn on **Settings → Personalization → Lock screen → Show the lock screen background picture on the sign-in screen** |

## FAQ

**Is it safe?**  
It's ~200 lines of readable PowerShell with no network access and nothing downloaded. Admin rights are only needed once, to register the tasks. Read `switch.ps1` before you run it.

**Does it work with 3+ monitors?**  
It should. Duplicate mode mirrors to every connected display. Reports welcome!

**Can each monitor show a *different* lock screen image?**  
Not with Windows' built-in lock screen. It only supports one picture.

## Contributing

Issues and pull requests are welcome, especially reports from different GPUs, docks, and 3+ monitor setups.

## Credits

Inspired by [Wintermelon](https://github.com/arun-goud/Wintermelon) by **arun-goud**, which pioneered the Duplicate-on-lock idea. LockSpan is a from-scratch PowerShell rewrite that needs no build step or extra runtime, and adds per-monitor wallpaper restore.

## License

[MIT](LICENSE) © 2026 Charan R

<sub>Keywords: windows lock screen multiple monitors, lock screen on second monitor, dual monitor lock screen, second monitor black when locked, Windows 11 lockscreen all displays, multi-monitor lockscreen.</sub>

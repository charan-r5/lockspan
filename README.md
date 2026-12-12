# LockScreenBoth

Show the Windows lock screen on **every** display, not just the main one.

Windows 10 and 11 only draw the lock screen on the main display; every other screen goes black when you press `Windows + L`. LockScreenBoth works around that with nothing but built-in Windows features — no downloads, no compiling.

## How it works

1. Two scheduled tasks watch for your session being **locked** and **unlocked**.
2. **On lock**, `switch.ps1` saves where your open windows are and which wallpaper each screen has, then switches the displays from *Extend* to *Duplicate* (the same thing `Windows + P` does). Duplicated screens all show the lock screen.
3. **On unlock**, it switches back to *Extend*, waits about 1.5 seconds for the second screen to come back, and puts your windows and each screen's wallpaper back where they were. (Switching to Duplicate makes Windows forget per-screen wallpapers, so they're re-applied.)
4. **At sign-in after a restart**, the same restore step runs, so per-screen wallpapers survive a reboot too.

It does nothing if only one display is connected.

## Install

1. Download or clone this repo.
2. Open **Terminal (Admin)** (right-click Start).
3. `cd` into the folder and run:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```

4. Press `Windows + L` to try it.

The script is copied to `%LOCALAPPDATA%\LockScreenBoth\`, and the tasks are created under `\LockScreenBoth\` in Task Scheduler. A log is written to `%LOCALAPPDATA%\LockScreenBoth\log.txt`.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

## Known limitations

- **One picture.** Duplicate mode means every screen shows the same lock screen.
- **Flicker on unlock.** Switching Duplicate ↔ Extend makes the screens re-sync, so they blink for a second. This is the same as pressing `Windows + P`.
- **Lower resolution while locked.** If your screens have different resolutions, Windows picks a common one while duplicated. It goes back to normal on unlock.
- Some Windows 11 24H2 builds have a bug where Duplicate mode flips back and forth. If you hit that, uninstall.

## Credits

Same idea as [Wintermelon](https://github.com/arun-goud/Wintermelon) by arun-goud, rewritten as plain PowerShell so it needs no build step or extra runtime.

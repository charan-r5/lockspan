# LockScreenBoth - shows the Windows lock screen on every display.
# On lock: remembers where your windows are and each screen's wallpaper, then switches displays to Duplicate.
# On unlock (and at sign-in): switches back to Extend, then puts your windows and per-screen wallpapers back.
# Uses only built-in Windows APIs (SetDisplayConfig, Get/SetWindowPlacement, IDesktopWallpaper).

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('lock', 'unlock')]
    [string]$Mode
)

$ErrorActionPreference = 'Stop'
$dataDir = Join-Path $env:LOCALAPPDATA 'LockScreenBoth'
$posFile = Join-Path $dataDir 'winpos.txt'
$wallFile = Join-Path $dataDir 'wallpapers.txt'
$logFile = Join-Path $dataDir 'log.txt'
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null

function Log($msg) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $Mode  $msg" | Add-Content -Path $logFile
}

if (-not ('LockScreenBoth.Native' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

namespace LockScreenBoth {
    [ComImport, Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IDesktopWallpaper {
        void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorID, [MarshalAs(UnmanagedType.LPWStr)] string wallpaper);
        [return: MarshalAs(UnmanagedType.LPWStr)] string GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorID);
        [return: MarshalAs(UnmanagedType.LPWStr)] string GetMonitorDevicePathAt(uint monitorIndex);
        uint GetMonitorDevicePathCount();
    }
    [ComImport, Guid("C2CF3110-460E-4fc1-B9D0-8A1C0C9CC4BD")]
    public class DesktopWallpaperClass { }

    public static class Native {
        public const uint SDC_TOPOLOGY_CLONE  = 0x00000002;
        public const uint SDC_TOPOLOGY_EXTEND = 0x00000004;
        public const uint SDC_APPLY           = 0x00000080;

        [DllImport("user32.dll")]
        public static extern int SetDisplayConfig(uint numPathArrayElements, IntPtr pathArray,
            uint numModeInfoArrayElements, IntPtr modeInfoArray, uint flags);

        [StructLayout(LayoutKind.Sequential)]
        public struct POINT { public int X; public int Y; }
        [StructLayout(LayoutKind.Sequential)]
        public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
        [StructLayout(LayoutKind.Sequential)]
        public struct WINDOWPLACEMENT {
            public int length; public int flags; public int showCmd;
            public POINT ptMinPosition; public POINT ptMaxPosition; public RECT rcNormalPosition;
        }

        public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
        [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hWnd, uint cmd);
        [DllImport("user32.dll")] public static extern bool GetWindowPlacement(IntPtr hWnd, ref WINDOWPLACEMENT wp);
        [DllImport("user32.dll")] public static extern bool SetWindowPlacement(IntPtr hWnd, ref WINDOWPLACEMENT wp);

        public static int SetTopology(uint topology) {
            return SetDisplayConfig(0, IntPtr.Zero, 0, IntPtr.Zero, topology | SDC_APPLY);
        }

        public static List<string> SaveWindows() {
            var lines = new List<string>();
            EnumWindows((h, l) => {
                // visible, titled, top-level (no owner) windows only
                if (!IsWindowVisible(h) || GetWindowTextLength(h) == 0 || GetWindow(h, 4) != IntPtr.Zero) return true;
                var wp = new WINDOWPLACEMENT();
                wp.length = Marshal.SizeOf(typeof(WINDOWPLACEMENT));
                if (GetWindowPlacement(h, ref wp)) {
                    lines.Add(string.Join(",", new long[] {
                        h.ToInt64(), wp.flags, wp.showCmd,
                        wp.ptMinPosition.X, wp.ptMinPosition.Y, wp.ptMaxPosition.X, wp.ptMaxPosition.Y,
                        wp.rcNormalPosition.Left, wp.rcNormalPosition.Top, wp.rcNormalPosition.Right, wp.rcNormalPosition.Bottom }));
                }
                return true;
            }, IntPtr.Zero);
            return lines;
        }

        public static List<string> SaveWallpapers() {
            var lines = new List<string>();
            var dw = (IDesktopWallpaper)new DesktopWallpaperClass();
            uint n = dw.GetMonitorDevicePathCount();
            for (uint i = 0; i < n; i++) {
                string id = null, path = null;
                try { id = dw.GetMonitorDevicePathAt(i); path = dw.GetWallpaper(id); } catch { continue; }
                if (!string.IsNullOrEmpty(id) && !string.IsNullOrEmpty(path)) lines.Add(id + "\t" + path);
            }
            return lines;
        }

        public static int RestoreWallpapers(string[] lines) {
            var dw = (IDesktopWallpaper)new DesktopWallpaperClass();
            int n = 0;
            foreach (var line in lines) {
                var p = line.Split('\t');
                if (p.Length != 2) continue;
                try { dw.SetWallpaper(p[0], p[1]); n++; } catch { }
            }
            return n;
        }

        public static int RestoreWindows(string[] lines) {
            int n = 0;
            foreach (var line in lines) {
                var p = line.Split(',');
                if (p.Length != 11) continue;
                var h = new IntPtr(long.Parse(p[0]));
                if (!IsWindow(h)) continue;
                var wp = new WINDOWPLACEMENT();
                wp.length = Marshal.SizeOf(typeof(WINDOWPLACEMENT));
                wp.flags = int.Parse(p[1]); wp.showCmd = int.Parse(p[2]);
                wp.ptMinPosition.X = int.Parse(p[3]); wp.ptMinPosition.Y = int.Parse(p[4]);
                wp.ptMaxPosition.X = int.Parse(p[5]); wp.ptMaxPosition.Y = int.Parse(p[6]);
                wp.rcNormalPosition.Left = int.Parse(p[7]); wp.rcNormalPosition.Top = int.Parse(p[8]);
                wp.rcNormalPosition.Right = int.Parse(p[9]); wp.rcNormalPosition.Bottom = int.Parse(p[10]);
                if (SetWindowPlacement(h, ref wp)) n++;
            }
            return n;
        }
    }
}
'@
}

try {
    $monitors = @(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBasicDisplayParams -ErrorAction SilentlyContinue | Where-Object Active).Count
    if ($Mode -eq 'lock') {
        if ($monitors -lt 2) { Log "only $monitors display(s) active, nothing to do"; return }
        $walls = @([LockScreenBoth.Native]::SaveWallpapers())
        if ($walls.Count -ge 2) { $walls | Set-Content -Path $wallFile -Encoding UTF8 }
        [LockScreenBoth.Native]::SaveWindows() | Set-Content -Path $posFile
        $r = [LockScreenBoth.Native]::SetTopology([LockScreenBoth.Native]::SDC_TOPOLOGY_CLONE)
        Log "switched to Duplicate (result $r)"
    }
    else {
        if ($monitors -lt 2) { Log "only $monitors display(s) active, nothing to do"; return }
        if (Test-Path $posFile) {
            $r = [LockScreenBoth.Native]::SetTopology([LockScreenBoth.Native]::SDC_TOPOLOGY_EXTEND)
            Log "switched to Extend (result $r)"
            Start-Sleep -Milliseconds 1500   # give Windows time to bring the second screen back
            $n = [LockScreenBoth.Native]::RestoreWindows((Get-Content -Path $posFile))
            Remove-Item -Path $posFile -Force
            Log "restored $n window(s)"
        }
        if (Test-Path $wallFile) {
            Start-Sleep -Milliseconds 500
            $w = [LockScreenBoth.Native]::RestoreWallpapers((Get-Content -Path $wallFile -Encoding UTF8))
            Log "restored $w per-screen wallpaper(s)"
        }
    }
}
catch {
    Log "error: $($_.Exception.Message)"
}

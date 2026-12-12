# Removes LockScreenBoth's scheduled tasks and files.
# Run from this folder:  powershell -ExecutionPolicy Bypass -File .\uninstall.ps1

foreach ($n in 'Lock', 'Unlock') {
    Unregister-ScheduledTask -TaskPath '\LockScreenBoth\' -TaskName $n -Confirm:$false -ErrorAction SilentlyContinue
}
Remove-Item -Path (Join-Path $env:LOCALAPPDATA 'LockScreenBoth') -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'LockScreenBoth has been removed.' -ForegroundColor Green

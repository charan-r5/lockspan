# Installs LockScreenBoth: two scheduled tasks that run switch.ps1 when you lock and unlock.
# Run from this folder:  powershell -ExecutionPolicy Bypass -File .\install.ps1

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$dest = Join-Path $env:LOCALAPPDATA 'LockScreenBoth'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item -Path (Join-Path $here 'switch.ps1') -Destination $dest -Force
$script = Join-Path $dest 'switch.ps1'

$user = "$env:USERDOMAIN\$env:USERNAME"
$cls = Get-CimClass -Namespace Root/Microsoft/Windows/TaskScheduler -ClassName MSFT_TaskSessionStateChangeTrigger
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 2) -MultipleInstances IgnoreNew

foreach ($t in @(@{ Name = 'Lock'; State = 7; Arg = 'lock' }, @{ Name = 'Unlock'; State = 8; Arg = 'unlock' })) {
    $trigger = New-CimInstance -CimClass $cls -ClientOnly
    $trigger.StateChange = $t.State          # 7 = session lock, 8 = session unlock
    $trigger.UserId = $user
    $trigger.Enabled = $true
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
        -Argument "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$script`" $($t.Arg)"
    $triggers = @($trigger)
    if ($t.Arg -eq 'unlock') { $triggers += New-ScheduledTaskTrigger -AtLogOn -User $user }   # also fix things up after a restart
    Register-ScheduledTask -TaskPath '\LockScreenBoth\' -TaskName $t.Name -Trigger $triggers -Action $action `
        -Principal $principal -Settings $settings -Force | Out-Null
}

Write-Host ''
Write-Host 'LockScreenBoth is installed.' -ForegroundColor Green
Write-Host 'Press Windows + L to try it. The lock screen should appear on both screens.'
Write-Host "A log is kept at $dest\log.txt"
Write-Host 'To remove it, run uninstall.ps1 the same way.'

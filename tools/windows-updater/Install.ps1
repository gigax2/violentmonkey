# Fork: installs the Violentmonkey GitHub updater for the current Windows user.
# Copies the updater to %LOCALAPPDATA%\Violentmonkey-GitHub-updater and registers a
# scheduled task that runs it hidden every 6 hours. Run again to update it.
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'Violentmonkey-GitHub-updater'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Copy-Item -Force (Join-Path $PSScriptRoot 'Update-Violentmonkey.ps1') $dir
$script = Join-Path $dir 'Update-Violentmonkey.ps1'

# wscript runs PowerShell without a console window flashing up
$vbs = Join-Path $dir 'run-hidden.vbs'
@"
CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -File ""$script""", 0, True
"@ | Set-Content -Path $vbs -Encoding ASCII

$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument "`"$vbs`""
# No logon trigger: that can need admin rights. StartWhenAvailable catches up runs missed while the PC was off.
$repeat = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(5) `
  -RepetitionInterval (New-TimeSpan -Hours 6)
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
Register-ScheduledTask -TaskName 'Violentmonkey GitHub updater' -Action $action `
  -Trigger $repeat -Settings $settings -Force `
  -Description 'Updates the unpacked Violentmonkey (gigax2/violentmonkey) from GitHub releases' | Out-Null

Write-Host 'Scheduled task "Violentmonkey GitHub updater" installed. Checking for an update now...'
& $script
Write-Host "Log: $(Join-Path $env:LOCALAPPDATA 'Violentmonkey-GitHub-update.log')"

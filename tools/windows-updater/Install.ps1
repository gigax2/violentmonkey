# Fork: installs the Violentmonkey GitHub updater for the current Windows user.
# Finds the folder Brave/Edge/Chrome loads the unpacked Violentmonkey from (moving it would give the
# extension a new ID and lose its scripts), copies the updater to
# %LOCALAPPDATA%\Violentmonkey-GitHub-updater and registers a scheduled task that updates that
# folder every 6 hours. Run again to update it. Optional: -Target <folder> to skip the search.
param([string]$Target)
$ErrorActionPreference = 'Stop'

function Find-UnpackedViolentmonkey {
  $roots = @(
    'BraveSoftware\Brave-Browser\User Data',
    'Microsoft\Edge\User Data',
    'Google\Chrome\User Data',
    'Chromium\User Data',
    'Vivaldi\User Data'
  ) | ForEach-Object { Join-Path $env:LOCALAPPDATA $_ } | Where-Object { Test-Path $_ }
  $found = @()
  foreach ($root in $roots) {
    $prefs = Get-ChildItem -Path $root -Recurse -Depth 1 -File -ErrorAction SilentlyContinue |
      Where-Object { $_.Name -eq 'Secure Preferences' -or $_.Name -eq 'Preferences' }
    foreach ($file in $prefs) {
      try { $text = [IO.File]::ReadAllText($file.FullName) } catch { continue }
      # unpacked extensions are stored with an absolute "path"; store installs use a relative one
      foreach ($m in [regex]::Matches($text, '"path":"([A-Za-z]:\\\\(?:[^"\\]|\\.)*)"')) {
        $path = [regex]::Unescape($m.Groups[1].Value)
        $manifest = Join-Path $path 'manifest.json'
        if ((Test-Path -LiteralPath $manifest) -and
            (Get-Content -LiteralPath $manifest -Raw) -match '"name":\s*"Violentmonkey') {
          $found += (Get-Item -LiteralPath $path).FullName
        }
      }
    }
  }
  $found | Select-Object -Unique
}

if (-not $Target) {
  $candidates = @(Find-UnpackedViolentmonkey)
  if ($candidates.Count -eq 0) {
    throw ("No unpacked Violentmonkey found in Brave, Edge, Chrome, Chromium or Vivaldi. " +
      "Load it via 'Load unpacked' first, or run: Install.ps1 -Target <folder>")
  }
  if ($candidates.Count -gt 1) {
    Write-Host 'Several unpacked Violentmonkey folders are loaded:'
    $candidates | ForEach-Object { Write-Host "  $_" }
    Write-Host 'Using the first. To pick another, run: .\Install.ps1 -Target "<folder>"'
  }
  $Target = $candidates[0]
}
if (-not (Test-Path -LiteralPath (Join-Path $Target 'manifest.json'))) {
  throw "No extension in $Target"
}
Write-Host "Violentmonkey folder: $Target"

$dir = Join-Path $env:LOCALAPPDATA 'Violentmonkey-GitHub-updater'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Copy-Item -Force (Join-Path $PSScriptRoot 'Update-Violentmonkey.ps1') $dir
$script = Join-Path $dir 'Update-Violentmonkey.ps1'

# wscript runs PowerShell without a console window flashing up
$vbs = Join-Path $dir 'run-hidden.vbs'
@"
CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -File ""$script"" -Target ""$Target""", 0, True
"@ | Set-Content -Path $vbs -Encoding Unicode

$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument "`"$vbs`""
# No logon trigger: that can need admin rights. StartWhenAvailable catches up runs missed while the PC was off.
$repeat = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(5) `
  -RepetitionInterval (New-TimeSpan -Hours 6)
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
Register-ScheduledTask -TaskName 'Violentmonkey GitHub updater' -Action $action `
  -Trigger $repeat -Settings $settings -Force `
  -Description "Updates the unpacked Violentmonkey in $Target from gigax2/violentmonkey releases" | Out-Null

Write-Host 'Scheduled task "Violentmonkey GitHub updater" installed. Checking for an update now...'
& $script -Target $Target
Write-Host "Log: $(Join-Path $env:LOCALAPPDATA 'Violentmonkey-GitHub-update.log')"

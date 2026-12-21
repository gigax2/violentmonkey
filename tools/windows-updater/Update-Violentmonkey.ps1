# Fork: updates the unpacked Violentmonkey (GitHub token fork) from the latest GitHub release.
# Run by the "Violentmonkey GitHub updater" scheduled task (see Install.cmd).
# The running extension notices the new fork-release.txt within 10 minutes and reloads itself.
param(
  [string]$Target = (Join-Path $env:LOCALAPPDATA 'Violentmonkey-GitHub'),
  [string]$Repo = 'gigax2/violentmonkey'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Windows PowerShell 5.1 may default to TLS 1.0, which GitHub refuses
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$log = Join-Path (Split-Path $Target) 'Violentmonkey-GitHub-update.log'
function Log($msg) {
  $line = '{0:yyyy-MM-dd HH:mm:ss} {1}' -f (Get-Date), $msg
  Add-Content -Path $log -Value $line
  Write-Output $line
}
$stage = $null
try {
  if (-not (Test-Path (Join-Path $Target 'manifest.json'))) {
    throw "No extension in $Target. Load Violentmonkey from that folder first."
  }
  $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" `
    -Headers @{ 'User-Agent' = 'violentmonkey-updater'; Accept = 'application/vnd.github+json' }
  $tag = $release.tag_name
  $txt = Join-Path $Target 'fork-release.txt'
  $current = if (Test-Path $txt) { (Get-Content $txt -Raw).Trim() } else { '' }
  if ($current -eq $tag) { exit 0 }  # up to date, no log line
  $asset = $release.assets | Where-Object { $_.name -like '*-chrome-edge.zip' } | Select-Object -First 1
  if (-not $asset) { throw "Release $tag has no chrome-edge zip" }

  $stage = Join-Path ([IO.Path]::GetTempPath()) ('vm-update-' + [guid]::NewGuid())
  New-Item -ItemType Directory -Path $stage | Out-Null
  $zip = Join-Path $stage 'vm.zip'
  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing `
    -Headers @{ 'User-Agent' = 'violentmonkey-updater' }
  $new = Join-Path $stage 'ext'
  Expand-Archive -Path $zip -DestinationPath $new
  $newTxt = Join-Path $new 'fork-release.txt'
  if (-not (Test-Path (Join-Path $new 'manifest.json')) -or -not (Test-Path $newTxt) `
      -or (Get-Content $newTxt -Raw).Trim() -ne $tag) {
    throw "Downloaded zip for $tag looks wrong, nothing changed"
  }

  # 1. copy every file except fork-release.txt, so the extension doesn't reload mid-copy
  # (Get-Item).FullName matches the children's FullName even for 8.3 short TEMP paths
  $newRoot = (Get-Item -LiteralPath $new).FullName
  Get-ChildItem -LiteralPath $new -Recurse -File | ForEach-Object {
    $relPath = $_.FullName.Substring($newRoot.Length).TrimStart('\', '/')
    if ($relPath -eq 'fork-release.txt') { return }
    $dest = Join-Path $Target $relPath
    $dir = Split-Path $dest
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Copy-Item -LiteralPath $_.FullName -Destination $dest -Force
  }
  # 2. remove files the new version no longer has
  $targetRoot = (Get-Item -LiteralPath $Target).FullName
  Get-ChildItem -LiteralPath $Target -Recurse -File | ForEach-Object {
    $relPath = $_.FullName.Substring($targetRoot.Length).TrimStart('\', '/')
    if (-not (Test-Path -LiteralPath (Join-Path $new $relPath))) { Remove-Item -LiteralPath $_.FullName -Force }
  }
  # 3. last: the release marker, which makes the running extension reload itself
  Copy-Item -LiteralPath $newTxt -Destination $txt -Force
  Log "Updated $(if ($current) { $current } else { 'unknown version' }) -> $tag"
} catch {
  Log "ERROR: $($_.Exception.Message)"
  exit 1
} finally {
  if ($stage -and (Test-Path $stage)) { Remove-Item -LiteralPath $stage -Recurse -Force }
}

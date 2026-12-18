# Incubator installer for Windows (per-user, no administrator needed).
#   irm https://raw.githubusercontent.com/VinceVibeCoding/incubator-app/main/install.ps1 | iex
# Downloads the latest release, checks its SHA-256, then runs the installer (Start menu entry included).
$ErrorActionPreference = "Stop"
$Repo = if ($env:INCUBATOR_RELEASES_REPO) { $env:INCUBATOR_RELEASES_REPO } else { "VinceVibeCoding/incubator-app" }
$Api  = if ($env:INCUBATOR_API) { $env:INCUBATOR_API } else { "https://api.github.com" }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "Looking up the latest Incubator release..."
try { $rel = Invoke-RestMethod -Headers @{ Accept = "application/vnd.github+json" } "$Api/repos/$Repo/releases/latest" }
catch { throw "Could not reach the releases page for $Repo (is there a release yet?)" }

$setup = $rel.assets | Where-Object { $_.name -eq "Incubator-Setup.exe" } | Select-Object -First 1
if (-not $setup) { throw "This release has no Windows installer." }
$sum = $rel.assets | Where-Object { $_.name -eq "Incubator-Setup.exe.sha256" } | Select-Object -First 1
if (-not $sum) { throw "The release has no checksum for the installer: refusing to install." }

$dir = Join-Path ([IO.Path]::GetTempPath()) ("incubator-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $dir | Out-Null
try {
    $file = Join-Path $dir "Incubator-Setup.exe"
    Write-Host "Downloading Incubator-Setup.exe..."
    Invoke-WebRequest -UseBasicParsing -Uri $setup.browser_download_url -OutFile $file
    $want = ((Invoke-RestMethod -Uri $sum.browser_download_url) -split "\s+")[0].ToLower()
    $got = (Get-FileHash -Algorithm SHA256 $file).Hash.ToLower()
    if ($want -ne $got) { throw "Checksum mismatch: the download is damaged or was tampered with. Nothing was installed." }
    Write-Host "Checksum OK. Installing..."
    if ($env:INCUBATOR_DRY_RUN) { Write-Host "dry run: would run the installer"; return }
    Start-Process -FilePath $file -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART" -Wait
    Write-Host "Installed. Open Incubator from the Start menu."
}
finally { Remove-Item -Recurse -Force $dir -ErrorAction SilentlyContinue }

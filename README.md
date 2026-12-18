# Incubator: downloads

Personal finance in one place, with your data encrypted on your own devices.

## Install

**Windows** (PowerShell) — or download `Incubator-Setup.exe` from the latest release:
```powershell
irm https://raw.githubusercontent.com/VinceVibeCoding/incubator-app/main/install.ps1 | iex
```

**macOS**:
```bash
curl -fsSL https://raw.githubusercontent.com/VinceVibeCoding/incubator-app/main/install.sh | sh
```

**Linux / WSL** (the `incubator` command; needs [uv](https://docs.astral.sh/uv/) or pipx). The app window is
Windows/macOS only, so on WSL install the Windows app with the PowerShell command above and use this for the terminal:
```bash
curl -fsSL https://raw.githubusercontent.com/VinceVibeCoding/incubator-app/main/install.sh | sh
```

Every download is checked against the SHA-256 published next to it before anything is installed. The apps are not
code-signed yet, so Windows SmartScreen or macOS may warn on first start ("More info" > "Run anyway").

This repository holds only builds and these scripts.

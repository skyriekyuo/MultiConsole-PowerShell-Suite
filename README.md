# MultiConsole-PowerShell-Suite

Open-source PowerShell automation, zero-data local console streaming, PC-speed SD/USB batch loading, and wireless OTA firmware updating maintained by **[skyriekyuo](https://github.com/skyriekyuo)**.

- **Live Website & QR Code Hub:** [https://skyriekyuo.github.io/MultiConsole-PowerShell-Suite/](https://skyriekyuo.github.io/MultiConsole-PowerShell-Suite/)
- **Verified Release Bundles & SHA-256 Checksums:** [https://github.com/skyriekyuo/MultiConsole-PowerShell-Suite/releases/latest](https://github.com/skyriekyuo/MultiConsole-PowerShell-Suite/releases/latest)
- **Legal & DMCA Safe-Harbor Policy:** [DMCA_AND_LEGAL_NOTICE.md](DMCA_AND_LEGAL_NOTICE.md)

## Verified Scripts Included in This Repository
- **`.\bootstrap.ps1`** — Verified PowerShell automation script
- **`.\Build-NativeExes.ps1`** — Verified PowerShell automation script
- **`.\Clean-Workspace.ps1`** — Verified PowerShell automation script
- **`.\Console-Toolkit.ps1`** — Verified PowerShell automation script
- **`.\Daemon-Worker.ps1`** — Verified PowerShell automation script
- **`.\Extended-Devices.ps1`** — Verified PowerShell automation script
- **`.\Fast-BatchLoader.ps1`** — Verified PowerShell automation script
- **`.\Fleet-Orchestrator.ps1`** — Verified PowerShell automation script
- **`.\Heal-GitHubFleet.ps1`** — Verified PowerShell automation script
- **`.\Native-GitHubEngine.ps1`** — Verified PowerShell automation script
- **`.\New-RepoScript.ps1`** — Verified PowerShell automation script
- **`.\Niche-Retro-Handhelds.ps1`** — Verified PowerShell automation script
- **`.\Omni-Hub.ps1`** — Verified PowerShell automation script
- **`.\SelfHeal-AllRepos.ps1`** — Verified PowerShell automation script
- **`.\Send-3dsFbiZeroData.ps1`** — Verified PowerShell automation script
- **`.\Setup-Device.ps1`** — Verified PowerShell automation script
- **`.\Start-AutoGuardians.ps1`** — Verified PowerShell automation script
- **`.\Sync-ConsoleSaves.ps1`** — Verified PowerShell automation script
- **`.\Update-AllConsoles.ps1`** — Verified PowerShell automation script
- **`.\ZeroData-Universal-Streamer.ps1`** — Verified PowerShell automation script

## Step-by-Step Quick Start Guide

### 1. One-Line Windows Installation
```powershell
irm https://raw.githubusercontent.com/skyriekyuo/MultiConsole-PowerShell-Suite/master/bootstrap.ps1 | iex
```

### 2. Fast PC-Speed Batch Loading (`fastload` — ~30–100+ MB/s)
1. Insert your console's microSD card or external USB drive into your Windows PC.
2. Run `fastload` (or `fastload -Platform 3DS`, `Switch`, `Xbox`, `PlayStation`, `VitaPSP`, `RetroSD`, or `niche` for Dreamcast/Saturn/PS1 ODE/Flipper Zero).
3. For Nintendo 3DS, `fastload` uses `custom-install` + **3DSBank** (bypassing the 300-title Home Menu cap)—run `custom-install-finalize` in the Homebrew Launcher afterward.

### 3. Zero-Data Local Wi-Fi Streaming (`stream` & `fbi3ds` — `0 MB` Cellular Data)
1. Turn on Windows **Mobile hotspot** (set **Network band** to **2.4 GHz** for 3DS) and connect your console (`192.168.137.x`).
2. Open **FBI -> Remote Install -> Receive URLs** on 3DS (keep lid open), **DBI -> Install from HTTP** on Switch, or **VitaShell** on Vita.
3. Run `fbi3ds` or `stream` in PowerShell to stream SHA-256 deduplicated files without Admin rights.

### 4. Wireless OTA Firmware & Homebrew Updates (`update`)
1. Open **ftpd** on 3DS (`5000`), **DBI FTP** on Switch (`6000`), or **VitaShell FTP** on Vita (`1337`).
2. Run `update` in PowerShell to pull the latest official CFW release and install it without overwriting games or saves.

### 5. Complete Global Command Reference
| Command | Function |
| :--- | :--- |
| `omni` | Launch the Master Control Center menu. |
| `fastload` | Batch-install games at full PC SD/USB speed (~30–100+ MB/s). |
| `stream` / `fbi3ds` | Stream deduplicated files over local Wi-Fi with `0 MB` mobile data. |
| `update` / `tune` | Wirelessly update CFW (`update`) or stage overclock/resolution profiles (`tune`). |
| `console` / `ps5` / `devices` / `alldevices` / `niche` | Target specific modern, retro, VR, FPGA, or ODE hardware. |
| `setup` / `saves` / `newscript` / `clean` | Stage CFW, back up saves, scaffold new scripts, or clean duplicates. |
| `heal` / `status` / `ghnative` | Self-heal repos, inspect CI runs, and query GitHub natively. |
| `both` / `banish` | Start or pause background GitHub sync guardians. |

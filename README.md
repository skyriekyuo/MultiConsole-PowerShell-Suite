![Anime-Toon 3D Banner](https://githubusercontent.com)

# MultiConsole-PowerShell-Suite — Anime-Toon 3D & devkitPro Native One-Time Boot Edition

[![Release](https://shields.io)](https://github.com)
[![Theme](https://shields.io)](https://github.com)
[![Zero DIY](https://shields.io)](https://github.com)

## How to See Your New Anime-Toon 3D Suite Immediately (Zero Terminal / Zero DIY)
1. **Download the Latest One-Time Boot Bundle:** Open **[Releases -> Latest](https://github.com)** and download the **OneTimeBoot.zip** archive.
2. **One-Click Install to SD/USB:** Extract the ZIP and double-click **Install-To-SD.bat** (or copy SD_ROOT\ directly onto your console's SD/USB drive).
3. **Power On & Boot:** Every native configuration file, cel-shaded 3D boot splash, Home Menu theme & badge pack, compiled devkitPro 3D binary, and JRPG boot/shutdown chime activates automatically on first boot.

---
<p align="center"><img src="assets/banner.svg" alt="MultiConsole-PowerShell-Suite Banner" width="100%"/></p>

# MultiConsole-PowerShell-Suite

> **Master PowerShell multi-console automation hub with universal network streaming and self-healing CI.**

- **Live Multi-Theme Web Portal:** [https://skyriekyuo.github.io/MultiConsole-PowerShell-Suite/](https://skyriekyuo.github.io/MultiConsole-PowerShell-Suite/)
- **Step-by-Step Setup Guide:** [STEP_BY_STEP_GUIDE.md](./STEP_BY_STEP_GUIDE.md)
- **Included UI Themes:** iOS Dark Glass | Sunset Aqua | J.A.R.V.I.S. Spatial | Ubuntu Linux | AquaBlue 3DS

---

# MultiConsole-PowerShell-Suite

Open-source PowerShell automation, zero-data local console streaming, PC-speed SD/USB batch loading, and wireless OTA firmware updating maintained by **[skyriekyuo](https://github.com/skyriekyuo)**.

- **Live Website & QR Code Hub:** [https://skyriekyuo.github.io/MultiConsole-PowerShell-Suite/](https://skyriekyuo.github.io/MultiConsole-PowerShell-Suite/)
- **Verified Release Bundles & SHA-256 Checksums:** [https://github.com/skyriekyuo/MultiConsole-PowerShell-Suite/releases/latest](https://github.com/skyriekyuo/MultiConsole-PowerShell-Suite/releases/latest)
- **Legal & DMCA Safe-Harbor Policy:** [DMCA_AND_LEGAL_NOTICE.md](DMCA_AND_LEGAL_NOTICE.md)

## Verified Scripts Included in This Repository
- **`.\bootstrap.ps1`** â€” Verified PowerShell automation script
- **`.\Build-NativeExes.ps1`** â€” Verified PowerShell automation script
- **`.\Clean-Workspace.ps1`** â€” Verified PowerShell automation script
- **`.\Console-Toolkit.ps1`** â€” Verified PowerShell automation script
- **`.\Daemon-Worker.ps1`** â€” Verified PowerShell automation script
- **`.\Extended-Devices.ps1`** â€” Verified PowerShell automation script
- **`.\Fast-BatchLoader.ps1`** â€” Verified PowerShell automation script
- **`.\Fleet-Orchestrator.ps1`** â€” Verified PowerShell automation script
- **`.\Heal-GitHubFleet.ps1`** â€” Verified PowerShell automation script
- **`.\Native-GitHubEngine.ps1`** â€” Verified PowerShell automation script
- **`.\New-RepoScript.ps1`** â€” Verified PowerShell automation script
- **`.\Niche-Retro-Handhelds.ps1`** â€” Verified PowerShell automation script
- **`.\Omni-Hub.ps1`** â€” Verified PowerShell automation script
- **`.\SelfHeal-AllRepos.ps1`** â€” Verified PowerShell automation script
- **`.\Send-3dsFbiZeroData.ps1`** â€” Verified PowerShell automation script
- **`.\Setup-Device.ps1`** â€” Verified PowerShell automation script
- **`.\Start-AutoGuardians.ps1`** â€” Verified PowerShell automation script
- **`.\Sync-ConsoleSaves.ps1`** â€” Verified PowerShell automation script
- **`.\Update-AllConsoles.ps1`** â€” Verified PowerShell automation script
- **`.\ZeroData-Universal-Streamer.ps1`** â€” Verified PowerShell automation script

## Step-by-Step Quick Start Guide

### 1. One-Line Windows Installation
```powershell
irm https://githubusercontent.combootstrap.ps1 | iex
```

### 2. Fast PC-Speed Batch Loading (`fastload` â€” ~30â€“100+ MB/s)
1. Insert your console's microSD card or external USB drive into your Windows PC.
2. Run `fastload` (or `fastload -Platform 3DS`, `Switch`, `Xbox`, `PlayStation`, `VitaPSP`, `RetroSD`, or `niche` for Dreamcast/Saturn/PS1 ODE/Flipper Zero).
3. For Nintendo 3DS, `fastload` uses `custom-install` + **3DSBank** (bypassing the 300-title Home Menu cap)â€”run `custom-install-finalize` in the Homebrew Launcher afterward.

### 3. Zero-Data Local Wi-Fi Streaming (`stream` & `fbi3ds` â€” `0 MB` Cellular Data)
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
| `fastload` | Batch-install games at full PC SD/USB speed (~30â€“100+ MB/s). |
| `stream` / `fbi3ds` | Stream deduplicated files over local Wi-Fi with `0 MB` mobile data. |
| `update` / `tune` | Wirelessly update CFW (`update`) or stage overclock/resolution profiles (`tune`). |
| `console` / `ps5` / `devices` / `alldevices` / `niche` | Target specific modern, retro, VR, FPGA, or ODE hardware. |
| `setup` / `saves` / `newscript` / `clean` | Stage CFW, back up saves, scaffold new scripts, or clean duplicates. |
| `heal` / `status` / `ghnative` | Self-heal repos, inspect CI runs, and query GitHub natively. |
| `both` / `banish` | Start or pause background GitHub sync guardians. |

### Per-Console Key & BIOS Prerequisites for `fastload`
| Console | Required Console Keys / BIOS | How to Obtain on Device |
| :--- | :--- | :--- |
| **Nintendo 3DS / 2DS** | `boot9.bin` + `movable.sed` (or `essentials.exefs`) | Boot **GodMode9** (Hold Start+Power) -> Home -> Scripts -> GM9Megascript -> Dump Options -> **Dump boot9.bin & boot11.bin** + **Dump essentials.exefs**. |
| **Nintendo Switch** | `prod.keys` (optional for XCI/NSZ conversion) | Boot **Hekate** -> Payloads -> **Lockpick_RCM** (saves to `SD:/switch/prod.keys`). Standard `.nsp` installs via DBI require no keys. |
| **Xbox Series X\|S** | `ALL APPLICATION PACKAGES` (`S-1-15-2-1`) ACL | Applied automatically via `icacls` when running `fastload -Platform Xbox`. |
| **PS5 / PS4 / Vita / PSP** | None required on PC | Uses `etaHEN`/`GoldHEN` (PS5/PS4) or `NoNpDrm`/`0syscall6` (Vita) directly. |
| **PS1 / PS2 / Saturn / Dreamcast** | Console BIOS dumps (`scph*.bin`, `dc_boot.bin`, etc.) | Place your legally dumped BIOS files in `BIOS/` on your SD/USB drive. |


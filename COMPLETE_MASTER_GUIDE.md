# Complete Master Deployment, Fail-Safe & Bypass Guide

Covers all three execution paths across MultiConsole-PowerShell-Suite, SAGA-CT-Ubuntu-iOS, Classic-ODE-Flashcart-Suite, Home-Console-Sunset-Aqua-Suite, Switch-Sunset-Aqua-Suite, PSVita-Sunset-Aqua-Suite, PSP-Sunset-Aqua-Suite, Universal-Retro-Modern-Suite, and skyriekyuo.

---

## Pre-Flight Storage Requirements (Path A)

| Platform | Required Filesystem | Partition & Cluster Rules |
| :--- | :--- | :--- |
| 3DS | FAT32 | MBR partition table; 32 KB cluster size (64 KB for 128 GB+ cards). |
| Switch | FAT32 or exFAT | MBR; FAT32 caps single files at 4 GB (use DBI MTP/HTTP for larger titles). |
| Xbox | NTFS | Grants ALL APPLICATION PACKAGES (S-1-15-2-1) read/execute via icacls. |
| PlayStation | exFAT (PS2 OPL 1.2.0+ / PS4 / PS5) | MBR, single primary partition. PS4/PS5 cannot mount NTFS. |
| VitaPSP | exFAT (SD2Vita) / FAT32 (PSP) | Flash zzBlank.img before formatting SD2Vita microSD cards to exFAT. |
| RetroSD | FAT32 or exFAT | ROM partition (TF2 on dual-card handhelds, EASYROMS/ROMS on single-card). |
| niche | FAT32 | MBR required for Dreamcast GDEMU, Saturn SAROO/Fenrir, PS1 xStation, Flipper Zero. |

---

## Path A: Standard SD Card / USB Drive Transfer (Windows fastload)

1. Insert your console microSD card or external USB drive into your Windows PC and confirm the drive letter.
2. Run fastload (or fastload -Platform 3DS, Switch, Xbox, PlayStation, VitaPSP, RetroSD, or niche) in PowerShell (Admin for Xbox).
3. Safely eject the drive and complete the console-side finalization step:
   - **3DS:** Run custom-install-finalize in Homebrew Launcher to install tickets/seeds and consume cifinish.bin (3DSBank manages 300-title slots).
   - **Switch:** Boot Atmosphere via hekate, open DBI -> Browse SD Card, mark files with X, and press A -> Start install.
   - **Xbox:** Plug NTFS USB drive into Xbox (choose Media if prompted) and point RetroArch / XBSX2 / Dolphin to E:\Games\.
   - **PlayStation:** Set BDM Start Mode to Auto and Default Menu to BDM Games in OPL (Save Changes) on PS2, or install root .pkg files (Base -> Update -> DLC) via GoldHEN / etaHEN Package Installer on PS4/PS5.
   - **VitaPSP:** In VitaShell, press Triangle -> Refresh livearea and Refresh license database for NoNpDrm titles in ux0:app/ (or press Cross on .vpk files); PSP .iso/.cso files in ms0:/ISO/ load immediately on XMB.
   - **RetroSD:** Boot your handheld and run Start -> Game Settings -> Update Games Lists (ArkOS/Batocera/Knulli) or Select -> Refresh all roms (OnionOS).
   - **niche (ODEs & Flipper Zero):** Run GDMENUCardManager (Save Changes) before ejecting for GDEMU; SAROO / Fenrir, xStation, and Flipper Zero index staged files on boot (use Settings -> Storage -> Unmount SD Card on Flipper Zero).

---

## Path B: Fail-Safe Bypass (When USB Drives, SD Readers, or Partitions Fail)

When a console rejects a USB drive, an SD reader breaks, a file exceeds 4 GB on FAT32, or Windows cannot read a Linux EXT4 SD partition, deploy over Wi-Fi hotspot or USB-C OTG via SAGA-CT-Ubuntu-iOS (HTTP :8080 / FTP :2121):

- **3DS (Broken SD Reader):** Push .cia files over Wi-Fi via ftpd (port 5000) to sdmc:/cias/ or stream via FBI Remote Install (http://PHONE_IP:8080/3ds/) and install in FBI.
- **Switch (FAT32 > 4 GB or Unreadable SD):** Stream over USB-C via DBI -> Run MTP Responder or push over Wi-Fi via DBI HTTP Server; inject hekate/fusee over USB-C OTG WebUSB.
- **Xbox (Unreadable USB or UWP Apps):** Upload .appx/.msixvc packages via Xbox Device Portal (https://XBOX_IP:11443 in Dev Mode) and transfer ROMs over Durango FTP (port 21) or Windows SMB.
- **PlayStation (Unreadable USB / Slow PS2 USB 1.1):** Stream PS2 ISOs over Ethernet via OPL ETH/SMB, or host WebKit exploits on Ubuntu-iOS (port 8080), inject goldhen.bin/etaHEN.bin via netcat (port 9090/9021), and push PS4/PS5 .pkg files via Remote Package Installer (port 12800) or GoldHEN FTP (port 2121).
- **VitaPSP (Broken SD2Vita / No PC):** Host offline HENlo / VitaDeploy on Ubuntu-iOS (port 8080), and press Select in VitaShell for direct USB or FTP (port 1337) transfers followed by Refresh livearea.
- **RetroSD (Locked Linux EXT4 SD Partition):** Push ROMs over Wi-Fi from Ubuntu-iOS via Samba or SFTP (port 22), then run Update Games Lists.
- **niche (Flipper Zero Without SD Reader):** Push .sub/.nfc/.ir/.txt assets over USB-C OTG or Bluetooth via the Flipper mobile app.

---

## Path C: Patched & Unjailbreakable Console Bypasses (When a Console Refuses Jailbreaks)

When a console is on patched firmware or hardware that refuses standard jailbreaks, use these alternate entry points:

- **Xbox Series X|S & One (No Retail Jailbreak):** Activate official Xbox Dev Mode, open Xbox Device Portal (https://XBOX_IP:11443), and deploy RetroArch / XBSX2 / Dolphin (.appx/.msixvc) + Durango FTP over Wi-Fi.
- **Patched Switch (Mariko V2 / Lite / OLED):** Use a hardware Picofly RP2040 glitch chip for Atmosphere CFW, or stage verified XCI + certificate sets onto a microSD card for a MIG Switch game-card emulator.
- **PS4 & PS5 (Browser / WebKit Patched):** Burn a signed BD-JB (Blu-ray Java) disc to trigger userland/kernel chains without WebKit or USB drives, or use a resigned Lua save-game entry point.
- **Unmodded PS2 (No Modchip / No FMCB Card):** Boot FreeDVDBoot from a burned DVD-R to launch uLaunchELF, install FreeMcBoot / FunTuna to a memory card, and stream ISOs over OPL SMB.
- **3DS & PS Vita (Blocked Browser / PSN Nag):** Use MSET9 via System Settings -> Data Management on 3DS (11.17.0-50), or host HENlo + VitaDeploy locally on SAGA-CT Ubuntu-iOS (port 8080) for Vita 3.65-3.74.
- **iOS Jailbreak & Sideload Mesh:**
  - **A7-A11 (iPhone 5s - X):** Forward USB via usbipd (Windows) or USB-C OTG (Ubuntu-iOS), bootstrap palera1n, install OpenSSH, and push .deb tweaks/ROMs over Wi-Fi SSH.
  - **A12-A16 (iOS 15.0 - 16.6.1):** Persist TrollStore + Dopamine, enable OpenSSH, and push .deb packages or ROMs over SSH/HTTP.
  - **iPhone 15 / 16 / 17 (iOS 17.0+):** Sideload RetroArch / DolphiniOS / Folium over Wi-Fi via SideStore + Ubuntu-iOS local anisette daemon and enable JIT via local loopback VPN.
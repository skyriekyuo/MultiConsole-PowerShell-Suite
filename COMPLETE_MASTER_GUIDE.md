# Complete Step-by-Step Master Guide: SAGA-CT Tri-OS & Multi-Console Suite

Zero Wrapper Apps. Zero APKs. Zero IPAs. Zero Termux.
Built directly on the native hardware components, OS partitions, WSL2/Ubuntu Linux bridge (127.0.0.1:8765), and custom PowerShell automation across all 9 repositories.

---

## Step 1: Start the SAGA-CT Native Core & Live HUD (127.0.0.1:8765)

1. Open Windows PowerShell inside any suite folder (or C:\Users\Adiako\).
2. Probe all connected storage drives, Android ADB devices, and USB buses:
   .\SAGA-CT-Native-Core.ps1 -Mode ProbeAll
3. Start the native bridge (http://127.0.0) and console HTTP staging server (http://127.0.0):
   .\SAGA-CT-Native-Core.ps1 -Mode StartDaemon
4. WSL2 / Ubuntu Linux Sync:
   - Open Ubuntu in Windows Terminal or File Explorer (Linux sidebar icon) to share ~/SAGA-CT-Stage/ directly between Windows PowerShell and Ubuntu Linux.

---

## Step 2: Provision Any Phone Model (All Phone Models in One)

### A. Any Android Phone or Tablet (Android 8 - 16+, Zero Root / Zero Termux)
1. Enable USB Debugging (Settings -> About phone -> tap Build number 7 times -> Developer options -> USB debugging) and connect via USB-C.
2. Run PowerShell provisioning:
   .\SAGA-CT-Native-Core.ps1 -Mode ProvisionAndroid
3. PowerShell configures native system flags (max_phantom_processes), creates /sdcard/SAGA-CT-Stage, binds adb reverse tunnels (:8765 and :8080), and opens the Angel iOS / Sunset-Aqua HUD natively in the device browser.

### B. Any iPhone or iPad (from checkm8 iPhone 7 up to iPhone 17 Pro Max)
- Tier 1 (checkm8 A7-A11 / palera1n & Dopamine A12-A16 on iOS 15.0-16.6.1):
  1. Put the iPhone into DFU mode (on iPhone 7: hold Volume Down + Side button for 8 seconds, release Side button while holding Volume Down for 5 seconds; screen stays black).
  2. Attach the Apple USB bus (05ac:) into WSL2/Ubuntu:
     .\SAGA-CT-Native-Core.ps1 -Mode AttachUsbBus
  3. Inside WSL2/Ubuntu, run palera1n -l, install Sileo + OpenSSH, then deploy the native ARM64 Ubuntu chroot & daemon over Wi-Fi SSH:
     .\SAGA-CT-Native-Core.ps1 -Mode ProvisionIOS -IosHost <IPHONE_IP>
- Tier 3 (Modern Unjailbroken iOS 17.0+ / iPhone 15-17+):
  1. Enable Settings -> Privacy & Security -> Developer Mode.
  2. Open http://<PC_LAN_IP>:8765/ in Safari and tap Share -> Add to Home Screen for full-screen native HUD control, WebDAV/SMB Files mounting, and SideStore + local anisette + loopback VPN JIT emulator acceleration.

---

## Step 3: Console & Handheld Deployment (3 Complete Execution Paths)

### Path A: Standard SD Card / USB Drive Transfer (fastload Copy-Only Safe Mode)
1. Verify Filesystem Before Copying:
   - FAT32 (MBR, 32 KB / 64 KB clusters): 3DS, RetroSD, niche (GDEMU, SAROO/Fenrir, xStation, Flipper Zero).
   - exFAT (MBR): Switch, VitaPSP (flash zzBlank.img first), PS2 (OPL 1.2.0+), PS4, PS5.
   - NTFS: Xbox (fastload automatically applies ALL APPLICATION PACKAGES S-1-15-2-1 permissions via icacls).
2. Run fastload (Copy-Only Safe Mode - Never Deletes Source Files):
   fastload -Platform 3DS | Switch | Xbox | PlayStation | VitaPSP | RetroSD | niche
3. Safely Eject & Complete Console Finalization:
   - Nintendo 3DS: Open Homebrew Launcher -> run custom-install-finalize to install tickets/seeds and consume cifinish.bin (3DSBank rotates 300-title Home Menu slots).
   - Nintendo Switch: Boot Atmosphere via hekate -> open DBI -> Browse SD Card -> mark .nsp/.xci/.nsz/.xcz files with X -> press A -> Start install.
   - Xbox Series X|S & One: Plug NTFS USB drive into Xbox (select Media if prompted - never Format for Games & Apps) -> open RetroArch / XBSX2 / Dolphin -> load E:\Games\.
   - PlayStation 2 / PS4 / PS5:
     - PS2: In Open PS2 Loader (OPL) -> Settings, set BDM Start Mode = Auto and Default Menu = BDM Games, select OK -> Save Changes, and press Circle.
     - PS4 / PS5: Enable GoldHEN or etaHEN -> Settings -> GoldHEN -> Debug Settings -> Package Installer -> install root .pkg files in strict order: Base Game -> Update -> DLC.
   - PS Vita & PSP:
     - PS Vita: Open VitaShell, navigate to the top-level partition list (ux0:, ur0:), and press Triangle -> Refresh livearea followed by Triangle -> Refresh license database for NoNpDrm games in ux0:app/ (or press Cross on .vpk files in ux0:vpk/).
     - PSP: .iso and .cso files in ms0:/ISO/ appear immediately under Game -> Memory Stick on XMB.
   - Retro Handhelds (RetroSD): Boot device and run Start -> Game Settings -> Update Games Lists (ArkOS / Batocera / Knulli) or Select -> Refresh all roms (OnionOS).
   - Niche ODEs & Flipper Zero (niche):
     - Dreamcast (GDEMU): Run GDMENUCardManager (Save Changes) on Windows before ejecting so 01/disc.gdi (MENU.GDI) indexes folders 02/, 03/, etc.
     - Saturn (SAROO / Fenrir), PS1 (xStation) & Flipper Zero: Index staged files automatically on boot (always use Settings -> Storage -> Unmount SD Card on Flipper Zero).

### Path B: Fail-Safe Bypass (When USB Drives, SD Readers, or Partitions Fail)
Stream directly over Wi-Fi hotspot or USB-C OTG from your SAGA-CT Daemon (http://<LAN_IP>:8080/<platform>/ or http://<LAN_IP>:8765/):
- 3DS: Push .cia files over Wi-Fi via ftpd (port 5000) to sdmc:/cias/ or stream via FBI Remote Install (port 8080).
- Switch: Stream files > 4 GB over USB-C via DBI -> Run MTP Responder or Wi-Fi DBI HTTP Server; inject hekate/fusee over USB-C OTG WebUSB.
- Xbox: Upload UWP .appx/.msixvc packages + dependencies via Xbox Device Portal (https://<XBOX_IP>:11443 in Dev Mode) and transfer ROMs over Durango FTP (port 21) or Windows SMB.
- PlayStation: Stream PS2 ISOs over Ethernet via OPL ETH/SMB, or inject goldhen.bin/etaHEN.bin via HUD (port 9090/9021) and push PS4/PS5 .pkg files via Remote Package Installer (port 12800) or GoldHEN FTP (port 2121).
- VitaPSP: Host offline HENlo / VitaDeploy (port 8080) and transfer games via VitaShell USB / FTP (port 1337).
- RetroSD: Push ROMs to locked Linux EXT4 SD partitions over Wi-Fi via Samba or SFTP (port 22).
- niche: Push Flipper Zero assets over USB-C OTG or Bluetooth.

### Path C: Patched & Unjailbreakable Console Bypasses (When a Console Refuses Jailbreaks)
- Xbox Series X|S & One (No Retail Jailbreak): Enable official Xbox Dev Mode, open Xbox Device Portal (https://<XBOX_IP>:11443), and deploy RetroArch / XBSX2 / Dolphin + Durango FTP over Wi-Fi.
- Patched Switch (Mariko V2 / Lite / OLED): Install a hardware Picofly RP2040 glitch chip for Atmosphere CFW, or stage verified XCI + certificate sets onto a microSD card for a MIG Switch slot emulator.
- PS4 & PS5 (Browser / WebKit Patched): Burn a signed BD-JB (Blu-ray Java) disc to trigger userland/kernel chains without WebKit or USB drives, or use a resigned Lua save-game entry point.
- Unmodded PS2 (No Modchip / No FMCB Card): Boot FreeDVDBoot from a burned DVD-R to launch uLaunchELF, install FreeMcBoot / FunTuna to a memory card, and stream ISOs over OPL SMB.
- 3DS & PS Vita (Blocked Browser / PSN Nag): Use MSET9 via System Settings -> Data Management on 3DS (11.17.0-50), or host local HENlo + VitaDeploy (port 8080) on Vita 3.65-3.74.
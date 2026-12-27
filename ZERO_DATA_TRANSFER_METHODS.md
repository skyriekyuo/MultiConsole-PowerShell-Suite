# Complete Zero-Data, Zero-Admin Console Transfer & Streaming Methods

All transfer workflows in this repository operate **without Windows Administrator rights**, **without duplicate files (SHA-256 deduplicated)**, and **without consuming mobile/cellular data (`0 MB`)**.

## 1. Zero-Data Offline Hotspot Setup (All Wi-Fi Consoles)
1. Turn **ON** Personal Hotspot on your phone (set to **2.4 GHz / Maximize Compatibility** when connecting a Nintendo 3DS).
2. Turn **OFF** Cellular / Mobile Data on your phone while leaving the Hotspot ON—turning your phone into a strictly local router (`0 MB` internet data used).
3. Connect both your Windows PC and console to the hotspot.

## 2. All Supported Transfer Methods (`stream` & `fbi3ds`)

### Method 1: Nintendo 3DS — Direct FBI `.cia` Streamer (`fbi3ds` / `stream -Mode 3DS-FBI`)
- **3DS Setup:** Open **FBI** -> **Remote Install** -> **Receive URLs over the network**.
- **PC Command:** Run `fbi3ds` (or `stream -Mode 3DS-FBI`). Uses a user-space `.NET TcpListener` (`port 8089`) to bypass Windows `HTTP.sys` `Access is denied` errors without Admin privileges and streams SHA-256 deduplicated `.cia` files directly to FBI.

### Method 2: Nintendo 3DS — Wireless Scripts, Homebrew & ROMs (`stream -Mode 3DS-FTP`)
- **3DS Setup:** Open **ftpd** (or Luma3DS Rosalina -> *Miscellaneous options* -> *Start FTP Server* on `port 5000`).
- **PC Command:** Run `stream -Mode 3DS-FTP` to push `.gm9` scripts to `/gm9/scripts/`, `.c` PKSM scripts to `/3ds/PKSM/scripts/universal/`, `.3dsx` to `/3ds/`, and `.nds`/`.gba` ROMs to `/roms/`.

### Method 3: Nintendo Switch & Universal Zero-Admin HTTP Server (`stream -Mode Switch-HTTP`)
- **Console Setup:** Open **DBI** (*Install from HTTP*) on Switch, or open the web browser on PS Vita, 3DS, or PS4.
- **PC Command:** Run `stream -Mode Switch-HTTP` to start a user-space HTTP file server (`port 8090`) listing SHA-256 deduplicated `.nsp`, `.nsz`, `.xci`, `.nro`, `.vpk`, `.cia`, and `.pkg` files over local LAN.

### Method 4: PS Vita & PS4 GoldHEN Direct Push (`stream -Mode Vita-FTP` / `stream -Mode PS4-GoldHEN`)
- **PS Vita:** Press **Select** in **VitaShell** (`port 1337`) and run `stream -Mode Vita-FTP` to push deduplicated `.vpk` packages to `ux0:/vpk/`.
- **PS4 (GoldHEN):** Enable **FTP Server** (`port 2121`) in **GoldHEN** and run `stream -Mode PS4-GoldHEN` to push `.pkg` packages to `/data/pkg/`.

### Method 5: Xbox Series X|S Dev Mode (`console`)
- **Xbox Setup:** Open **Dev Home** -> **Remote Access** (`port 11443`) and set App Type to **Game** for full RAM/CPU/GPU allocation.
- **PC Command:** Run `console -XboxIP "<IP>" -XboxUser "admin" -XboxPass "<PASS>"` to push `.msixbundle`/`.appx` packages over local LAN, or `console -UsbDrive "E"` to unlock external NVMe/USB storage via `icacls` (`S-1-15-2-1`).

### Method 6: PS2 OPL SMB Streaming & Direct SD/FlashCart Sync
- **PS2 OPL:** Run `console -SetupPs2Smb` to host `\\<PC-IP>\PS2SMB` for zero-storage `.iso` streaming over Ethernet/Wi-Fi.
- **SD / FlashCarts:** Insert any 3DS, Switch, PSP, Analogue Pocket, EverDrive, or EZ-Flash SD card and run `fleet -Deploy3dsScripts` or `devices -SyncFlashCarts` for ~25 MB/s offline copying.







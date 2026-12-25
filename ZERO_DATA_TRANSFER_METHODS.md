# Universal Zero-Data, Zero-Admin Console Transfer Guide

Every transfer method in this repository runs **without Windows Administrator rights**, **without duplicate files**, and **without consuming cellular/mobile data (`0 MB`)**.

## 1. Zero-Data Hotspot Setup (All Wi-Fi Consoles)
1. Enable **Personal Hotspot** on your phone (set to **2.4 GHz / Maximize Compatibility** for Nintendo 3DS).
2. Toggle **Cellular / Mobile Data OFF** on your phone while keeping the Hotspot ON so Windows background services use `0 MB` of mobile data.
3. Connect both your Windows PC and your console to the hotspot.

## 2. All Supported Transfer Methods (`stream` / `ZeroData-Universal-Streamer.ps1`)
- **Nintendo 3DS Direct FBI (`fbi3ds` / `stream -Mode 3DS-FBI`):** Open **FBI -> Remote Install -> Receive URLs over the network**. Streams SHA-256 deduplicated `.cia` files over a user-space `.NET TcpListener` (`port 8089`) with zero `Access is denied` errors.
- **Nintendo 3DS Wireless Scripts & ROMs (`stream -Mode 3DS-FTP`):** Open **ftpd** (or Luma3DS Rosalina -> *Start FTP Server*) to push `.gm9`, `.c`, `.3dsx`, `.nds`, and `.gba` files.
- **Switch / Universal Zero-Admin HTTP Server (`stream -Mode Switch-HTTP`):** Opens a local directory at `http://<PC-IP>:8090/` for Switch **DBI** (*Install from HTTP*), Vita, or 3DS browsers.
- **PS Vita & PS4 GoldHEN (`stream -Mode Vita-FTP` / `stream -Mode PS4-GoldHEN`):** Pushes deduplicated `.vpk` files to `ux0:/vpk/` (`port 1337`) or `.pkg` files to `/data/pkg/` (`port 2121`).

# Step-by-Step Visual Themes, Banners & Custom Console Art Guide

This guide covers customizing visual themes across SAGA-CT-Ubuntu-iOS (Angel iOS HUD, 3D J.A.R.V.I.S. theme, Dynamic Island, Control Center) and all Sunset-Aqua / Multi-Console Suites (3DS, Switch, Xbox, PS2/PS4/PS5, PS Vita, PSP, RetroSD, and ODEs).

---

## 1. SAGA-CT Tri-OS Visual Themes (127.0.0.1:8765)

1. Launch the Native Bridge:
   - Open PowerShell and run: .\SAGA-CT-Native-Core.ps1 -Mode StartDaemon
   - Open http://127.0.0 in Microsoft Edge, Google Chrome (Android), or Apple Safari (iPhone/iPad).
2. Switch Between Visual Themes (Angel iOS / Sunset-Aqua / J.A.R.V.I.S. 3D):
   - Sunset-Aqua Theme: Deep ocean-teal gradient (#0f2027 -> #203a43 -> #2c5364) with warm coral-gold accents (#ff7e5f -> #feb47b) matching the Sunset-Aqua repository banners.
   - Angel iOS Native HUD: Frosted-glass Control Center, Dynamic Island live status pill, SpringBoard squircle icon grid, and iOS boot/shutdown animations.
   - Full-Screen PWA Mode (Zero App Install): On Android Chrome or iOS Safari, tap Share / Menu -> Add to Home Screen to launch the HUD edge-to-edge without browser address bars.

---

## 2. Regenerating Repository Banners & Console Box Art

Each suite repository includes a dedicated Python artwork builder inside scripts/ (build_classic_art.py, build_console_art.py, build_psp_assets.py, build_vita_assets.py, build_switch_assets.py, build_universal_art.py) plus assets/banner.svg.

1. Regenerate Suite Banners & Console Assets:
   - Navigate to any suite folder and run its Python art builder (for example: python .\scripts\build_console_art.py).
   - All banners render at 1280 x 320 (4:1) in static UTF-8 SVG (assets/banner.svg) so GitHub displays them crisply without broken links.
2. Customizing Console Frontend Themes & Box Art:
   - Nintendo 3DS (CHMM2 / Anemone3DS): Place custom theme .zip folders into sdmc:/Themes/ and install via Anemone3DS or CHMM2.3dsx.
   - Nintendo Switch (NXThemesInstaller): Stage .nxtheme files into sdmc:/themes/ and apply via NXThemesInstaller under Atmosphere CFW.
   - PS Vita (Custom Themes Manager): Stage theme folders into ux0:customtheme/ and register via Settings -> Theme & Background after running VitaShell -> Refresh livearea.
   - PSP (CXMB CTF Themes): Place .ctf themes into ms0:/PSP/THEME/ with cxmb.prx enabled in seplugins/vsh.txt.
   - PlayStation 2 (OPL Themes): Place thm_<Name> folders into mass:/THM/ and select the theme under OPL -> Display Settings.
   - Retro Handhelds (ArkOS / OnionOS / Batocera / MuOS): Place EmulationStation themes into /roms/themes/ and box art PNGs into /roms/<system>/images/.
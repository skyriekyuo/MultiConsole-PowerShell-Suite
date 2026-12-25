Clear-Host
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "      SKYRIKYUO OMNICONSOLE MASTER CONTROL CENTER         " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  [1] Core Consoles (Xbox Series X|S, Switch, 3DS, Vita, PS2)"
Write-Host "  [2] Zero-Data Console Streamer (3DS FBI, Switch HTTP, Vita, PS4)"
Write-Host "  [3] Extended Devices (Steam Deck, Android, PS4, MiSTer, Pocket)"
Write-Host "  [4] Cross-Repo Script Orchestrator (Run/Chain Repo Scripts)"
Write-Host "  [5] Self-Heal & Repair All GitHub Repos + Websites (Heal)"
Write-Host "  [6] Fleet Health & CI Watchdog (Status)"
Write-Host "  [7] Start Background Guardians (Angel-Watch + Daemon-Worker)"
Write-Host "  [8] Stop Background Guardians (Banish)"
Write-Host "  [9] Open Live Web Hub (https://github.io)"
Write-Host "  [0] Exit"

$Choice = Read-Host "`nSelect a module [0-9]"
switch ($Choice) {
    "1" { console }
    "2" { stream }
    "3" {
        devices -ScanExtendedNetwork
        devices -SyncFlashCarts
    }
    "4" { fleet }
    "5" { heal }
    "6" { status -RetryFailed }
    "7" { both }
    "8" { banish }
    "9" { Start-Process "https://github.io" }
}

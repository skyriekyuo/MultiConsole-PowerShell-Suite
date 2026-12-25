Clear-Host
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "      SKYRIKYUO OMNICONSOLE MASTER CONTROL CENTER         " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  [1] Core Consoles (Xbox Series X|S, Switch, 3DS, Vita, PS2)"
Write-Host "  [2] Extended Devices (Steam Deck, Android, PS4, MiSTer, Pocket)"
Write-Host "  [3] Cross-Repo Script Orchestrator (Run/Chain Repo Scripts)"
Write-Host "  [4] Fleet Health & CI Watchdog (Check & Heal GitHub Repos)"
Write-Host "  [5] Start Background Guardians (Angel-Watch + Daemon-Worker)"
Write-Host "  [6] Stop Background Guardians (Banish)"
Write-Host "  [7] Create Offline Full-History Git Vault Backup"
Write-Host "  [0] Exit"

$Choice = Read-Host "`nSelect a module [0-7]"
switch ($Choice) {
    "1" { console }
    "2" {
        devices -ScanExtendedNetwork
        devices -SyncFlashCarts
    }
    "3" { fleet }
    "4" { status -RetryFailed }
    "5" { both }
    "6" { banish }
    "7" { & "$PSScriptRoot\Backup-ReposVault.ps1" }
}

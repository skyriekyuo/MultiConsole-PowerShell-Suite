Clear-Host
$HostIP = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.InterfaceAlias -match "Wi-Fi|Ethernet" -and $_.IPAddress -notmatch "^127\.|^169\.254\." } | Select-Object -First 1).IPAddress
$Hotspot = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -like "192.168.137.*" } | Select-Object -First 1).IPAddress
$BgCount = @(Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match "Angel-Watch|Daemon-Worker" }).Count
$HostDisp = if ($HostIP) { $HostIP } else { "Offline" }
$HotDisp  = if ($Hotspot) { $Hotspot } else { "Off" }

Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "         SKYRIKYUO OMNICONSOLE MASTER CONTROL CENTER v3.1         " -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host ("  Host LAN IP : {0,-18} | Hotspot (2.4GHz) : {1}" -f $HostDisp, $HotDisp) -ForegroundColor Gray
Write-Host ("  Guardians   : {0} Active          | Workspace        : MultiConsole-PowerShell-Suite" -f $BgCount) -ForegroundColor Gray
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "  [1] Core Consoles      (Xbox Series X|S, Switch, 3DS, Vita, PS2)"
Write-Host "  [2] PlayStation 5      (etaHEN / kstuff Payloads & FTP)"
Write-Host "  [3] Extended & VR      (Steam Deck, Android, PS4, MiSTer, Quest, Xbox 360, PS3)"
Write-Host "  [4] Niche & ODEs       (Dreamcast GDEMU, Saturn/PS1 ODE, Flipper Zero)"
Write-Host "  [5] Fast Batch Loader  (PC SD/USB @ ~30-100+ MB/s + 3DSBank)"
Write-Host "  [6] Zero-Data Stream   (Local Wi-Fi HTTP/FTP Streamer - 0 MB Data)"
Write-Host "  [7] Wireless OTA Update & Tuning (CFW Updater + Overclock Profiles)"
Write-Host "  [8] Setup & Save Vault (CFW SD Preparer + Cross-Console Save Backup)"
Write-Host "  [9] Fleet Self-Heal, CI Status & Cleanup (heal / status / clean)"
Write-Host "  [G] Guardians & Web    (Start/Stop Guardians or Open Live Web Hub)"
Write-Host "  [0] Exit"

$Choice = Read-Host "`nSelect an option [0-9 / G]"
switch ($Choice) {
    "1" { console }
    "2" { ps5 }
    "3" { devices -ScanExtendedNetwork; alldevices -ScanAndSync }
    "4" { niche }
    "5" { fastload }
    "6" { stream }
    "7" { update; tune -Target All }
    "8" { setup; saves }
    "9" { heal; status -RetryFailed; clean }
    { $_ -match "^[Gg]$" } {
        $Sub = Read-Host "Type [B] to start guardians, [X] to banish, or [W] to open Web Hub"
        if ($Sub -match "^[Bb]$") { both }
        elseif ($Sub -match "^[Xx]$") { banish }
        elseif ($Sub -match "^[Ww]$") { Start-Process "https://github.io" }
    }
}

function Invoke-3DSLibrarySync {
    param([string]$SdDrive = "D:")
    & (Join-Path $PSScriptRoot "scripts\Patch-DGS2.ps1") -SdDrive $SdDrive
    & (Join-Path $PSScriptRoot "scripts\Sync-3DSLibrary.ps1") -SdDrive $SdDrive
}

function Invoke-OmniAutoIngest {
    param(
        [string]$Platform = "All",
        [string]$SdDrive = "D:",
        [switch]$Watch
    )
    $script = Join-Path $PSScriptRoot "scripts\Auto-IngestAllConsoles.ps1"
    if ($Watch) {
        & $script -Platform $Platform -SdDrive $SdDrive -Watch
    } else {
        & $script -Platform $Platform -SdDrive $SdDrive
    }
}


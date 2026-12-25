# OmniConsole & GitHub Fleet Master Architecture Manual (`skyriekyuo`)

Complete technical reference covering every terminal command, background guardian, zero-data console transfer engine, legal safe-harbor policy, and GitHub Actions automation workflow.

## 1. Global PowerShell Command Reference (`$PROFILE`)
| Command | Backing Script | Purpose |
| :--- | :--- | :--- |
| `omni` | `Omni-Hub.ps1` | Master interactive menu uniting all console tools, streamers, healers, and web portals. |
| `console` | `Console-Toolkit.ps1` | Core deployer for Xbox Series X\|S Dev Mode (`11443`), Switch DBI (`6000`), 3DS (`5000`), Vita (`1337`), and PS2 SMB. |
| `devices` | `Extended-Devices.ps1` | Scanner and deployer for Steam Deck (`SSH/SCP`), Android (`ADB`), PS4 GoldHEN (`9090`/`2121`), Original Xbox, MiSTer FPGA, and FlashCarts. |
| `stream` | `ZeroData-Universal-Streamer.ps1` | User-space `.NET TcpListener` (`8090`) and FTP router with SHA-256 deduplication (`0 MB` cellular data). |
| `fbi3ds` | `Send-3dsFbiZeroData.ps1` | Dedicated zero-admin, SHA-256 deduplicated `.cia` direct batch streamer for Nintendo 3DS FBI (`port 8089` -> `5000`). |
| `fleet` | `Fleet-Orchestrator.ps1` | Cross-repo script catalog (`SCRIPTS_CATALOG.md`), sequential pipeline chainer, and `.gm9`/`.c` 3DS script deployer. |
| `heal` | `SelfHeal-AllRepos.ps1` | End-to-end repair engine: restores compliance docs, purges blocked binaries, AST-checks scripts, and syncs all repos. |
| `status` | `Heal-GitHubFleet.ps1` | Live fleet watchdog inspecting local guardians and remote GitHub Actions CI runs (`status -RetryFailed`). |
| `angel` | `Angel-Watch.ps1` | System tray halo monitor providing right-click GitHub sync and live desktop file notifications. |
| `daemon` | `Daemon-Worker.ps1` | Headless background worker auto-rebasing and pushing repository updates every 5 minutes. |
| `both` | `angel` + `daemon` | Launches both the visual tray guardian and headless background sync worker simultaneously. |
| `banish` | Process cleanup | Immediately terminates background `Angel-Watch` and `Daemon-Worker` processes to conserve battery or mobile data. |

## 2. Zero-Data Local Transfer Architecture (`0 MB` Cellular Data)
1. **Offline 2.4 GHz Windows Mobile Hotspot (`192.168.137.x`):** Avoids phone carrier AP isolation and keeps all traffic strictly on the local LAN between PC and console.
2. **User-Space `.NET TcpListener` (`ports 8089 / 8090`):** Bypasses Windows `HTTP.sys` `Access is denied` errors without requiring Administrator elevation.
3. **SHA-256 File Hash Deduplication:** Computes `Get-FileHash -Algorithm SHA256` across `GitHub`, `Downloads`, and `Documents` so identical files are never transferred twice.

## 3. Repository Security, Legal Hardening & Cloud CI
- **DMCA Safe Harbor:** `.gitignore` and `SelfHeal-AllRepos.ps1` block all proprietary ROMs, ISOs, game packages, BIOS dumps, and keys (`prod.keys`, `title.keys`, `boot9.bin`).
- **Cryptographic Commit Signing:** All commits use SSH signing (`gpg.format = ssh`, `commit.gpgsign = true`) for GitHub's **Verified** badge.
- **Automated Cloud CI & Releases (`omniconsole-ci.yml`):** Validates PowerShell AST syntax on every push/PR, builds `.zip` release archives with `SHA256SUMS.txt` checksums, and updates GitHub Pages (`/docs/index.html`).
- **One-Line PC Restore (`bootstrap.ps1`):**
  ```powershell
  irm https://githubusercontent.com | iex
irm https://githubusercontent.com | iex
irm https://githubusercontent.com | iex

\
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

$Workspace = "$env:USERPROFILE\Documents\GitHub"
$SuiteDir  = Join-Path $Workspace "MultiConsole-PowerShell-Suite"
$GhUser    = "skyriekyuo"

# 1. Verify OmniConsole PowerShell Module Manifest
if (Test-Path "$SuiteDir\OmniConsole.psd1") {
    Test-ModuleManifest -Path "$SuiteDir\OmniConsole.psd1" | Out-Null
    Write-Host "[PASS] OmniConsole.psd1 module manifest verified." -ForegroundColor Green
}

# 2. Patch any shortened placeholder URLs across all README.md and Manual files
Get-ChildItem -Path $Workspace -Directory | Where-Object { Test-Path (Join-Path $_.FullName ".git") } | ForEach-Object {
    $RepoDir  = $_.FullName
    $RepoName = $_.Name
    $Branch   = (git -C $RepoDir rev-parse --abbrev-ref HEAD 2>$null).Trim()
    if ([string]::IsNullOrWhiteSpace($Branch)) { $Branch = "master" }

    Get-ChildItem -Path $RepoDir -Filter *.md -Recurse | Where-Object { $_.FullName -notmatch "\\\.git\\" } | ForEach-Object {
        $Text = Get-Content $_.FullName -Raw
        $Text = $Text -replace 'https://githubusercontent\.com', "https://githubusercontent.com"
        $Text = $Text -replace '\[Latest Releases\]\(https://github\.com\)', "[Latest Releases](https://github.com)"
        $Text = $Text -replace '\[License: MIT\]\(https://shields\.io\)', "[License: MIT](https://shields.io)"
        $Text = $Text -replace '\[Live Web Hub\]\(https://shields\.io\)', "[Live Web Hub](https://shields.io)"
        $Text = $Text -replace "\*\*\[$GhUser\]\(https://github\.com\)\*\*", "**[$GhUser](https://github.com)**"
        $Text | Set-Content -Path $_.FullName -Encoding UTF8
    }

    Set-Location $RepoDir
    git add *.md
    git commit -S -m "Polish full direct URLs across markdown documentation" 2>$null
    if (Test-Connection -ComputerName "github.com" -Count 1 -Quiet -ErrorAction SilentlyContinue) {
        git push -u origin $Branch 2>$null
        Write-Host "[POLISHED & PUSHED] $RepoName" -ForegroundColor Green
    } else {
        Write-Host "[POLISHED OFFLINE] $RepoName" -ForegroundColor Yellow
    }
}

Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

$Workspace = "$env:USERPROFILE\Documents\GitHub"
$SuiteDir  = Join-Path $Workspace "MultiConsole-PowerShell-Suite"
$GhUser    = "skyriekyuo"

New-Item -ItemType Directory -Force -Path $SuiteDir, (Split-Path $PROFILE) | Out-Null

Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "   FINAL OMNICONSOLE UPGRADE, HARDENING & GITHUB FLEET LAUNCH     " -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

# ==============================================================================
# 1. UPGRADE OMNI-HUB.PS1 WITH REAL-TIME LIVE SYSTEM & NETWORK TELEMETRY HEADER
# ==============================================================================
@'
Clear-Host
$HostIP = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.InterfaceAlias -match "Wi-Fi|Ethernet" -and $_.IPAddress -notmatch "^127\.|^169\.254\." } | Select-Object -First 1).IPAddress
$Hotspot = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -like "192.168.137.*" } | Select-Object -First 1).IPAddress
$BgCount = @(Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match "Angel-Watch|Daemon-Worker" }).Count

Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "         SKYRIKYUO OMNICONSOLE MASTER CONTROL CENTER v3.0         " -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host ("  Host LAN IP : {0,-18} | Hotspot (2.4GHz) : {1}" -f $(if ($HostIP) { $HostIP } else { "Offline" }), $(if ($Hotspot) { $Hotspot } else { "Off" })) -ForegroundColor Gray
Write-Host ("  Guardians   : {0} Active          | Workspace        : MultiConsole-PowerShell-Suite" -f $BgCount) -ForegroundColor Gray
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "  [1] Core Consoles (Xbox Series X|S, Switch, 3DS, Vita, PS2)"
Write-Host "  [2] Zero-Data Console Streamer (3DS FBI, Switch HTTP, Vita, PS4)"
Write-Host "  [3] Extended Devices (Steam Deck, Android, PS4, MiSTer, Pocket)"
Write-Host "  [4] Cross-Repo Script Orchestrator (Run/Chain Repo Scripts)"
Write-Host "  [5] Self-Heal & Repair All GitHub Repos + Websites (Heal)"
Write-Host "  [6] Fleet Health & CI Watchdog (Status)"
Write-Host "  [7] Start Background Guardians (Angel-Watch + Daemon-Worker)"
Write-Host "  [8] Stop Background Guardians (Banish)"
Write-Host "  [9] Create Offline Full-History Git Vault Backup"
Write-Host "  [W] Open Live Web Hub (https://github.io)"
Write-Host "  [0] Exit"

$Choice = Read-Host "`nSelect a module [0-9 / W]"
switch ($Choice) {
    "1" { console }
    "2" { stream }
    "3" { devices -ScanExtendedNetwork; devices -SyncFlashCarts }
    "4" { fleet }
    "5" { heal }
    "6" { status -RetryFailed }
    "7" { both }
    "8" { banish }
    "9" { & "$PSScriptRoot\Backup-ReposVault.ps1" }
    { $_ -match "^[Ww]$" } { Start-Process "https://github.io" }
}

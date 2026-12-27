param(
    [ValidateSet("Menu","3DS","Switch","Vita","Xbox","PS2","PSP")]
    [string]$Device = "Menu"
)

$ErrorActionPreference = "SilentlyContinue"

function Get-GitHubAsset($Repo, $Pattern, $OutDir) {
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $Rel = Invoke-RestMethod -Uri "https://github.com" -Headers @{ "User-Agent" = "OmniConsole-Setup" }
    $Asset = $Rel.assets | Where-Object { $_.name -match $Pattern } | Select-Object -First 1
    if ($Asset) {
        $Dest = Join-Path $OutDir $Asset.name
        Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $Dest
        if ($Dest -match "\.zip$") { Expand-Archive -Path $Dest -DestinationPath $OutDir -Force }
        Write-Host "  [READY] Staged $($Asset.name) -> $OutDir" -ForegroundColor Green
    }
}

if ($Device -eq "Menu") {
    Clear-Host
    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host "      OMNICONSOLE DEVICE READINESS & CFW BOOTSTRAPPER     " -ForegroundColor Cyan
    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host "  [1] Nintendo 3DS     (Stage Luma3DS + FBI + ftpd onto SD)"
    Write-Host "  [2] Nintendo Switch  (Stage Atmosphere + Hekate + DBI onto SD)"
    Write-Host "  [3] PS Vita          (Guided HENlo Browser + VitaDeploy Setup)"
    Write-Host "  [4] Xbox Series X|S  (Auto-Unlock USB Drive + Dev Mode Guide)"
    Write-Host "  [5] PlayStation 2    (Create PS2SMB Share + OPL Config Guide)"
    Write-Host "  [6] PSP              (Stage ARK-4 Permanent CFW onto Memory Stick)"
    $Pick = Read-Host "`nSelect device to prepare [1-6]"
    $Device = switch ($Pick) { "1" { "3DS" } "2" { "Switch" } "3" { "Vita" } "4" { "Xbox" } "5" { "PS2" } "6" { "PSP" } default { exit } }
}

$Removable = Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq "Removable" } | Select-Object -First 1
$DriveRoot = if ($Removable) { "$($Removable.DriveLetter):\" } else { "$env:USERPROFILE\Downloads\OmniConsole_Staged_$Device" }

switch ($Device) {
    "3DS" {
        Write-Host "`n[3DS Setup] Staging Luma3DS, FBI & ftpd to $DriveRoot..." -ForegroundColor Cyan
        Get-GitHubAsset "LumaTeam/Luma3DS" "Luma3DS.*\.zip$" $DriveRoot
        Get-GitHubAsset "Steveice10/FBI" "FBI\.3dsx$" "$DriveRoot\3ds"
        Get-GitHubAsset "Steveice10/FBI" "FBI\.cia$" "$DriveRoot\cias"
        Get-GitHubAsset "mtheall/ftpd" "ftpd\.cia$" "$DriveRoot\cias"
        Write-Host "`n=== ON-DEVICE STEPS (NINTENDO 3DS) ===" -ForegroundColor Yellow
        Write-Host "  1. Insert SD card into 3DS and power on (if unmodded, follow 3ds.hacks.guide first)."
        Write-Host "  2. Connect 3DS to your 2.4 GHz Windows Mobile Hotspot."
        Write-Host "  3. Open FBI -> Remote Install -> Receive URLs (or launch ftpd), then run 'fbi3ds' or 'stream' on PC."
    }
    "Switch" {
        Write-Host "`n[Switch Setup] Staging Atmosphere, Hekate & DBI to $DriveRoot..." -ForegroundColor Cyan
        Get-GitHubAsset "Atmosphere-NX/Atmosphere" "atmosphere-.*\.zip$" $DriveRoot
        Get-GitHubAsset "CTCaer/hekate" "hekate_ctcaer_.*\.zip$" $DriveRoot
        Get-GitHubAsset "rashevskyv/dbi" "DBI\.nro$" "$DriveRoot\switch\DBI"
        Write-Host "`n=== ON-DEVICE STEPS (NINTENDO SWITCH) ===" -ForegroundColor Yellow
        Write-Host "  1. Insert microSD into Switch and boot Atmosphere via Hekate (RCM jig on unpatched V1, or Picofly chip)."
        Write-Host "  2. Open Album (Homebrew Menu) -> launch DBI -> select 'Install from HTTP' (or 'Run FTP server')."
        Write-Host "  3. Run 'stream -Mode Switch-HTTP' on PC to stream packages over local Wi-Fi."
    }
    "Vita" {
        Write-Host "`n=== ON-DEVICE STEPS (PS VITA — NO PC REQUIRED FOR JAILBREAK) ===" -ForegroundColor Yellow
        Write-Host "  1. Connect PS Vita to Wi-Fi and open the built-in Web Browser."
        Write-Host "  2. Navigate to: http://psp2.dev"
        Write-Host "  3. Tap 'Unlock my Vita' -> install VitaDeploy -> open VitaDeploy -> 'Install a different OS' -> Quick 3.65 Install."
        Write-Host "  4. Once VitaShell is installed, press SELECT inside VitaShell and run 'stream -Mode Vita-FTP' on PC."
    }
    "Xbox" {
        if ($Removable) {
            Write-Host "`n[Xbox Series X|S] Unlocking NTFS permissions on $DriveRoot..." -ForegroundColor Cyan
            icacls $DriveRoot /grant "*S-1-15-2-1:(OI)(CI)F" /T /C /Q
            Write-Host "  [UNLOCKED] $DriveRoot now has full UWP read/write permissions!" -ForegroundColor Green
        }
        Write-Host "`n=== ON-DEVICE STEPS (XBOX SERIES X|S DEV MODE) ===" -ForegroundColor Yellow
        Write-Host "  1. Install 'Xbox Dev Mode' from the retail Microsoft Store and activate your console."
        Write-Host "  2. In Dev Home, open Remote Access -> enable Device Portal and set a username/password."
        Write-Host "  3. Highlight installed apps -> View details -> change App Type to 'Game' for full RAM/CPU/GPU."
        Write-Host "  4. Run 'console -XboxIP <IP> -XboxUser admin -XboxPass <PASS>' on PC."
    }
    "PS2" {
        & "$PSScriptRoot\Console-Toolkit.ps1" -SetupPs2Smb
        Write-Host "`n=== ON-DEVICE STEPS (PLAYSTATION 2 OPL) ===" -ForegroundColor Yellow
        Write-Host "  1. Boot PS2 with a FreeMcBoot memory card and launch Open PS2 Loader (OPL)."
        Write-Host "  2. Press Start -> Network Config -> set SMB Server IP to your PC IP and Share to 'PS2SMB'."
        Write-Host "  3. Drop PS2 .iso files into Documents\GitHub\MultiConsole-PowerShell-Suite\PS2_SMB\DVD."
    }
    "PSP" {
        Write-Host "`n[PSP Setup] Staging ARK-4 Permanent CFW to $DriveRoot..." -ForegroundColor Cyan
        Get-GitHubAsset "PSP-Archive/ARK-4" "ARK4\.zip$" $DriveRoot
        Write-Host "`n=== ON-DEVICE STEPS (PSP) ===" -ForegroundColor Yellow
        Write-Host "  1. Move ARK_01234 into PSP/SAVEDATA/ and ARK_Loader into PSP/GAME/ on your Memory Stick."
        Write-Host "  2. Run ARK Loader from Game -> Memory Stick, then run ARK cIPL Flasher for permanent CFW."
    }
}




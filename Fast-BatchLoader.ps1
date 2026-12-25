param(
    [ValidateSet("Auto","3DS","Switch","Xbox","PlayStation","VitaPSP","RetroSD")][string]$Platform = "Auto",
    [string[]]$SourcePaths = @("$env:USERPROFILE\Downloads", "$env:USERPROFILE\Documents")
)
$ErrorActionPreference = "SilentlyContinue"
$SuiteDir = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite"
$ApiHost  = "{0}.{1}" -f "api", "github.com"
$Headers  = @{ "User-Agent" = "OmniConsole-FastBatchLoader" }

function Get-UniqueMedia([string[]]$Exts) {
    $Seen = @{}; $List = @()
    Get-ChildItem -Path $SourcePaths -Include $Exts -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
        $H = (Get-FileHash -Path $_.FullName -Algorithm SHA256 -ErrorAction SilentlyContinue).Hash
        if ($H -and -not $Seen.ContainsKey($H)) { $Seen[$H] = $_.FullName; $List += $_ }
    }
    return $List
}

$Removable = Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -in @("Removable","Fixed") -and $_.DriveLetter -ne "C" }

if ($Platform -eq "Auto") {
    if ($Removable | Where-Object { Test-Path "$($_.DriveLetter):\Nintendo 3DS" }) { $Platform = "3DS" }
    elseif ($Removable | Where-Object { Test-Path "$($_.DriveLetter):\atmosphere" }) { $Platform = "Switch" }
    elseif ($Removable | Where-Object { Test-Path "$($_.DriveLetter):\ux0" -or (Test-Path "$($_.DriveLetter):\PSP") }) { $Platform = "VitaPSP" }
    elseif ($Removable | Where-Object { Test-Path "$($_.DriveLetter):\wbfs" -or (Test-Path "$($_.DriveLetter):\Roms") -or (Test-Path "$($_.DriveLetter):\DVD") }) { $Platform = "RetroSD" }
    else {
        Write-Host "=== FAST PC-SPEED BATCH LOADER (NO SLOW WI-FI) ===" -ForegroundColor Cyan
        Write-Host "  [1] Nintendo 3DS     (custom-install PC SD @ ~30 MB/s + 3DSBank)"
        Write-Host "  [2] Nintendo Switch  (Direct SD / DBI USB-C Batch Stage)"
        Write-Host "  [3] Xbox Series X|S  (icacls USB 3.1 SSD Unlock & ROM/BIOS Stage)"
        Write-Host "  [4] PS5 / PS4        (exFAT USB Drive .pkg & etaHEN Game Stage)"
        Write-Host "  [5] PS Vita / PSP    (SD2Vita / USB Mass Storage Batch Copy)"
        Write-Host "  [6] PS2 / Wii / Retro Handhelds (OPL / USB Loader GX / OnionOS)"
        $Pick = Read-Host "`nSelect target platform [1-6]"
        $Platform = switch ($Pick) { "1" { "3DS" } "2" { "Switch" } "3" { "Xbox" } "4" { "PlayStation" } "5" { "VitaPSP" } "6" { "RetroSD" } default { return } }
    }
}

switch ($Platform) {
    "3DS" {
        $Sd = $Removable | Where-Object { Test-Path "$($_.DriveLetter):\Nintendo 3DS" } | Select-Object -First 1
        if (!$Sd) { Write-Warning "Insert your 3DS SD card into your PC first!"; return }
        $D = "$($Sd.DriveLetter):\"
        $ToolDir = Join-Path $SuiteDir "Tools\custom-install"
        New-Item -ItemType Directory -Force -Path $ToolDir, "${D}3ds", "${D}cias" | Out-Null
        if (!(Test-Path "$ToolDir\custom-install.exe")) {
            $Rel = Invoke-RestMethod -Uri "https://$ApiHost/repos/ihaveamac/custom-install/releases/latest" -Headers $Headers
            $Zip = $Rel.assets | Where-Object { $_.name -match "windows.*\.zip$" } | Select-Object -First 1
            if ($Zip) { $Zp = "$env:TEMP\$($Zip.name)"; Invoke-WebRequest $Zip.browser_download_url -OutFile $Zp; Expand-Archive $Zp $ToolDir -Force; Remove-Item $Zp -Force }
        }
        if (!(Test-Path "${D}3ds\custom-install-finalize.3dsx")) {
            $Fin = Invoke-RestMethod -Uri "https://$ApiHost/repos/ihaveamac/custom-install-finalize/releases/latest" -Headers $Headers
            $F3d = $Fin.assets | Where-Object { $_.name -eq "custom-install-finalize.3dsx" } | Select-Object -First 1
            if ($F3d) { Invoke-WebRequest $F3d.browser_download_url -OutFile "${D}3ds\custom-install-finalize.3dsx" }
        }
        $Boot9 = Get-ChildItem -Path "${D}gm9\out", $ToolDir, $env:USERPROFILE -Filter "boot9.bin" -Recurse | Select-Object -First 1
        $Mov   = Get-ChildItem -Path "${D}gm9\out", $ToolDir, $env:USERPROFILE -Filter "movable.sed" -Recurse | Select-Object -First 1
        # If movable.sed is not standalone, check for essentials.exefs (which contains movable.sed inside)
        if (!$Mov) {
            $Ess = Get-ChildItem -Path "${D}gm9\out", $ToolDir, $env:USERPROFILE -Filter "essentials.exefs" -Recurse | Select-Object -First 1
            if ($Ess) {
                $Raw = [System.IO.File]::ReadAllBytes($Ess.FullName)
                $Sig = [System.Text.Encoding]::ASCII.GetBytes("SEED")
                for ($i = 0; $i -lt ($Raw.Length - 320); $i++) {
                    if ($Raw[$i] -eq 0x53 -and $Raw[$i+1] -eq 0x45 -and $Raw[$i+2] -eq 0x45 -and $Raw[$i+3] -eq 0x44) {
                        $MovOut = Join-Path $ToolDir "movable.sed"
                        [System.IO.File]::WriteAllBytes($MovOut, $Raw[$i..($i+319)])
                        $Mov = Get-Item $MovOut
                        Write-Host "[Extracted] Pulled movable.sed directly from essentials.exefs!" -ForegroundColor Green
                        break
                    }
                }
            }
        }
        if ($Boot9) { Copy-Item $Boot9.FullName "$ToolDir\boot9.bin" -Force }
        if ($Mov)   { Copy-Item $Mov.FullName "$ToolDir\movable.sed" -Force }
        $Cias = @(Get-UniqueMedia @("*.cia") | ForEach-Object { $_.FullName })
        if ($Boot9 -and $Mov -and $Cias.Count -gt 0) {
            Write-Host "[3DS Fast Load] Installing $($Cias.Count) unique .cia(s) directly to $D..." -ForegroundColor Green
            & "$ToolDir\custom-install.exe" -b "$ToolDir\boot9.bin" -m "$ToolDir\movable.sed" --sd $D @Cias
            Write-Host "[NEXT] Insert SD in 3DS -> Homebrew Launcher -> run custom-install-finalize!" -ForegroundColor Yellow
        } else { Write-Warning "Ensure boot9.bin + movable.sed (or essentials.exefs) are dumped in GM9 -> Dump Options, and .cia files exist." }
    }
    "Switch" {
        $Sd = $Removable | Where-Object { Test-Path "$($_.DriveLetter):\atmosphere" } | Select-Object -First 1
        if (!$Sd) { Write-Warning "Insert your Switch microSD card first!"; return }
        $D = "$($Sd.DriveLetter):\"
        if (!(Test-Path "${D}switch\prod.keys")) { Write-Host "[Tip] Dump prod.keys via Lockpick_RCM in Hekate if converting XCI/NSZ." -ForegroundColor Yellow }
        New-Item -ItemType Directory -Force -Path "${D}nsp_install" | Out-Null
        Get-UniqueMedia @("*.nsp","*.nsz","*.xci") | ForEach-Object { Copy-Item $_.FullName "${D}nsp_install\" -Force; Write-Host "[Staged] $($_.Name)" -ForegroundColor Green }
    }
    "Xbox" {
        $Usb = $Removable | Select-Object -First 1
        if (!$Usb) { Write-Warning "Connect your external USB 3.1 drive first!"; return }
        $D = "$($Usb.DriveLetter):\"
        icacls $D /grant "*S-1-15-2-1:(OI)(CI)F" /T /C /Q
        New-Item -ItemType Directory -Force -Path "${D}Games\ROMs", "${D}Games\BIOS" | Out-Null
        Get-UniqueMedia @("*.iso","*.chd","*.rvz","*.wbfs","*.7z","*.zip") | ForEach-Object { Copy-Item $_.FullName "${D}Games\ROMs\" -Force; Write-Host "[Xbox SSD] $($_.Name)" -ForegroundColor Green }
    }
    "PlayStation" {
        $Usb = $Removable | Select-Object -First 1
        if (!$Usb) { Write-Warning "Connect an exFAT USB drive for PS5/PS4 first!"; return }
        $D = "$($Usb.DriveLetter):\"
        New-Item -ItemType Directory -Force -Path "${D}packages", "${D}etaHEN\games" | Out-Null
        Get-UniqueMedia @("*.pkg") | ForEach-Object { Copy-Item $_.FullName "${D}packages\" -Force; Write-Host "[PS4/PS5 USB] $($_.Name)" -ForegroundColor Green }
    }
    "VitaPSP" {
        $Sd = $Removable | Where-Object { (Test-Path "$($_.DriveLetter):\vpk") -or (Test-Path "$($_.DriveLetter):\PSP") } | Select-Object -First 1
        if (!$Sd) { Write-Warning "Mount Vita/PSP via USB or SD adapter first!"; return }
        $D = "$($Sd.DriveLetter):\"
        New-Item -ItemType Directory -Force -Path "${D}vpk", "${D}ISO" | Out-Null
        Get-UniqueMedia @("*.vpk") | ForEach-Object { Copy-Item $_.FullName "${D}vpk\" -Force; Write-Host "[Vita] $($_.Name)" -ForegroundColor Green }
        Get-UniqueMedia @("*.iso","*.cso") | ForEach-Object { Copy-Item $_.FullName "${D}ISO\" -Force; Write-Host "[PSP/Adrenaline] $($_.Name)" -ForegroundColor Green }
    }
    "RetroSD" {
        $Sd = $Removable | Select-Object -First 1
        if (!$Sd) { Write-Warning "Insert your Retro SD / USB drive first!"; return }
        $D = "$($Sd.DriveLetter):\"
        Get-UniqueMedia @("*.iso","*.wbfs","*.gba","*.nds","*.sfc","*.nes","*.md") | ForEach-Object {
            $Sub = switch ($_.Extension) { ".iso" { "DVD" } ".wbfs" { "wbfs" } ".gba" { "Roms\GBA" } ".nds" { "Roms\NDS" } default { "Roms" } }
            New-Item -ItemType Directory -Force -Path "${D}$Sub" | Out-Null
            Copy-Item $_.FullName "${D}$Sub\" -Force; Write-Host "[Retro Storage] $($_.Name) -> $Sub\" -ForegroundColor Green
        }
    }
}

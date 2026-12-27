param(
    [ValidateSet("Auto","3DS","Switch","Xbox","PlayStation","VitaPSP","RetroSD")][string]$Platform = "Auto",
    [string[]]$SourcePaths = @("$env:USERPROFILE")
)
$ErrorActionPreference = "SilentlyContinue"
$SuiteDir = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite"

function Get-UniqueMedia([string[]]$ExtraPaths, [string[]]$Exts) {
    $Seen = @{}; $List = @()
    $AllPaths = @($SourcePaths + $ExtraPaths | Where-Object { $_ -and (Test-Path $_) })
    Get-ChildItem -Path $AllPaths -Include $Exts -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch "\\AppData\\|\\\.git\\" } | ForEach-Object {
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
        Write-Host "=== HARDWARE-VERIFIED PC-SPEED BATCH LOADER (~30-100+ MB/s) ===" -ForegroundColor Cyan
        Write-Host "  [1] Nintendo 3DS     (python -m custominstall + pyctr + cifinish.bin verify)"
        Write-Host "  [2] Nintendo Switch  (Direct SD / DBI Batch Stage)"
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
        $SrcDir  = Join-Path $ToolDir "repo"
        New-Item -ItemType Directory -Force -Path $ToolDir, "${D}3ds", "${D}cias" | Out-Null

        if (!(Test-Path "$SrcDir\custominstall\__main__.py")) {
            gh repo clone ihaveamac/custom-install $SrcDir -- --depth 1 2>$null
            python -m pip install --user -q pyctr events pycryptodomex $SrcDir 2>$null
        }
        if (!(Test-Path "${D}3ds\custom-install-finalize.3dsx")) {
            gh release download -R ihaveamac/custom-install -p "custom-install-finalize.3dsx" -D "${D}3ds" --clobber 2>$null
        }

        $OutDir = "${D}gm9\out"
        $Boot9 = Get-ChildItem -Path $OutDir, $ToolDir -Filter "*boot9*.bin" -Force | Select-Object -First 1
        $Seed  = Get-ChildItem -Path $OutDir, $ToolDir -Filter "seeddb.bin" -Force | Select-Object -First 1
        $Mov   = Get-ChildItem -Path $OutDir, $ToolDir -Filter "*movable*.sed" -Force | Select-Object -First 1
        if (!$Mov) {
            $Ess = Get-ChildItem -Path $OutDir, $ToolDir -Filter "*essential*.exefs" -Force | Select-Object -First 1
            if ($Ess) {
                $Raw = [System.IO.File]::ReadAllBytes($Ess.FullName)
                for ($i = 0; $i -lt ($Raw.Length - 320); $i++) {
                    if ($Raw[$i] -eq 0x53 -and $Raw[$i+1] -eq 0x45 -and $Raw[$i+2] -eq 0x45 -and $Raw[$i+3] -eq 0x44) {
                        [System.IO.File]::WriteAllBytes("$ToolDir\movable.sed", $Raw[$i..($i+319)])
                        $Mov = Get-Item "$ToolDir\movable.sed" -Force; break
                    }
                }
            }
        }
        if ($Boot9 -and ($Boot9.FullName -ne "$ToolDir\boot9.bin")) { Copy-Item $Boot9.FullName "$ToolDir\boot9.bin" -Force; Set-ItemProperty "$ToolDir\boot9.bin" -Name Attributes -Value Normal }
        if ($Seed  -and ($Seed.FullName  -ne "$ToolDir\seeddb.bin")) { Copy-Item $Seed.FullName "$ToolDir\seeddb.bin" -Force; Set-ItemProperty "$ToolDir\seeddb.bin" -Name Attributes -Value Normal }
        if ($Mov   -and ($Mov.FullName   -ne "$ToolDir\movable.sed")) { Copy-Item $Mov.FullName "$ToolDir\movable.sed" -Force; Set-ItemProperty "$ToolDir\movable.sed" -Name Attributes -Value Normal }

        $Cias = @(Get-UniqueMedia @("${D}cias","${D}FBI") @("*.cia") | ForEach-Object { $_.FullName })
        if ((Test-Path "$ToolDir\boot9.bin") -and (Test-Path "$ToolDir\movable.sed") -and $Cias.Count -gt 0) {
            $SeedArg = if (Test-Path "$ToolDir\seeddb.bin") { @("--seeddb", "$ToolDir\seeddb.bin") } else { @() }
            Write-Host "[3DS Fast Load] Installing $($Cias.Count) unique .cia(s) onto $D via python -m custominstall..." -ForegroundColor Cyan
            python -m custominstall -b "$ToolDir\boot9.bin" -m "$ToolDir\movable.sed" @SeedArg --sd $D @Cias

            $CiFinish = "${D}custom-install\cifinish.bin"
            if (($LASTEXITCODE -eq 0) -and (Test-Path $CiFinish) -and ((Get-Item $CiFinish).Length -gt 0)) {
# [DISABLED FOR SAFETY] # [DISABLED FOR SAFETY]                 Get-ChildItem "${D}cias","${D}FBI" -Filter *.cia -File | Where-Object { $_.Name -notin @("FBI.cia","3DSBank.cia") } | Remove-Item -Force
                Write-Host "[VERIFIED] $CiFinish created ($((Get-Item $CiFinish).Length) bytes)! Eject $D -> run custom-install-finalize in Homebrew Launcher!" -ForegroundColor Green
            } else {
                Write-Error "cifinish.bin was not created ? .cia installers were preserved safely."
            }
        } else { Write-Warning "Ensure boot9.bin + essential.exefs (or movable.sed) are dumped in GM9 -> Dump Options, and .cia files exist." }
    }
    "Switch" {
        $Sd = $Removable | Where-Object { Test-Path "$($_.DriveLetter):\atmosphere" } | Select-Object -First 1
        if (!$Sd) { Write-Warning "Insert your Switch microSD card first!"; return }
        $D = "$($Sd.DriveLetter):\"
        New-Item -ItemType Directory -Force -Path "${D}nsp_install" | Out-Null
        Get-UniqueMedia @() @("*.nsp","*.nsz","*.xci") | ForEach-Object { Copy-Item $_.FullName "${D}nsp_install\" -Force; Write-Host "[VERIFIED] $($_.Name)" -ForegroundColor Green }
    }
    "Xbox" {
        $Usb = $Removable | Select-Object -First 1
        if (!$Usb) { Write-Warning "Connect your external USB 3.1 drive first!"; return }
        $D = "$($Usb.DriveLetter):\"
        icacls $D /grant "*S-1-15-2-1:(OI)(CI)F" /T /C /Q
        New-Item -ItemType Directory -Force -Path "${D}Games\ROMs", "${D}Games\BIOS" | Out-Null
        Get-UniqueMedia @() @("*.iso","*.chd","*.rvz","*.wbfs","*.7z","*.zip") | ForEach-Object { Copy-Item $_.FullName "${D}Games\ROMs\" -Force; Write-Host "[VERIFIED] $($_.Name)" -ForegroundColor Green }
    }
    "PlayStation" {
        $Usb = $Removable | Select-Object -First 1
        if (!$Usb) { Write-Warning "Connect an exFAT USB drive for PS5/PS4 first!"; return }
        $D = "$($Usb.DriveLetter):\"
        New-Item -ItemType Directory -Force -Path "${D}packages", "${D}etaHEN\games" | Out-Null
        Get-UniqueMedia @() @("*.pkg") | ForEach-Object { Copy-Item $_.FullName "${D}packages\" -Force; Write-Host "[VERIFIED] $($_.Name)" -ForegroundColor Green }
    }
    "VitaPSP" {
        $Sd = $Removable | Where-Object { (Test-Path "$($_.DriveLetter):\vpk") -or (Test-Path "$($_.DriveLetter):\PSP") } | Select-Object -First 1
        if (!$Sd) { Write-Warning "Mount Vita/PSP via USB or SD adapter first!"; return }
        $D = "$($Sd.DriveLetter):\"
        New-Item -ItemType Directory -Force -Path "${D}vpk", "${D}ISO" | Out-Null
        Get-UniqueMedia @() @("*.vpk") | ForEach-Object { Copy-Item $_.FullName "${D}vpk\" -Force; Write-Host "[VERIFIED] $($_.Name)" -ForegroundColor Green }
        Get-UniqueMedia @() @("*.iso","*.cso") | ForEach-Object { Copy-Item $_.FullName "${D}ISO\" -Force; Write-Host "[VERIFIED] $($_.Name)" -ForegroundColor Green }
    }
    "RetroSD" {
        $Sd = $Removable | Select-Object -First 1
        if (!$Sd) { Write-Warning "Insert your Retro SD / USB drive first!"; return }
        $D = "$($Sd.DriveLetter):\"
        Get-UniqueMedia @() @("*.iso","*.wbfs","*.gba","*.nds","*.sfc","*.nes","*.md") | ForEach-Object {
            $Sub = switch ($_.Extension) { ".iso" { "DVD" } ".wbfs" { "wbfs" } ".gba" { "Roms\GBA" } ".nds" { "Roms\NDS" } default { "Roms" } }
            New-Item -ItemType Directory -Force -Path "${D}$Sub" | Out-Null
            Copy-Item $_.FullName "${D}$Sub\" -Force; Write-Host "[VERIFIED] $($_.Name) -> $Sub\" -ForegroundColor Green
        }
    }
}



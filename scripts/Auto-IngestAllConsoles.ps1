<#
.SYNOPSIS
    Fleet-wide local auto-ingestion & watch pipeline covering every console repository:
    3DS, Switch, Vita, PSP, PS2/PS3/PS4/PS5, Wii/GC/WiiU, Xbox, Classic ODE/Flashcarts, MiSTer FPGA & Handhelds.
#>
param(
    [ValidateSet("All", "3DS", "Switch", "Vita", "PSP", "PS2PS3", "PS4PS5", "WiiGC", "Xbox", "ODE", "MiSTer", "Retro")]
    [string]$Platform = "All",
    [string]$SdDrive = "D:",
    [switch]$Watch
)

$SdDrive   = $SdDrive.TrimEnd('\')
$downloads = "$HOME\Downloads"
$ghRoot    = "C:\Users\Adiako\Documents\GitHub"
$repo      = Join-Path $ghRoot "MultiConsole-PowerShell-Suite"
$7z        = @("C:\Program Files\7-Zip\7z.exe", "C:\Program Files (x86)\7-Zip\7z.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1

function Route-ConsoleFile {
    param([System.IO.FileInfo]$File, [string]$DestDir, [string]$Tag)
    New-Item -ItemType Directory -Path $DestDir -Force | Out-Null
    $target = Join-Path $DestDir $File.Name
    if (-not (Test-Path $target)) {
        Move-Item -Path $File.FullName -Destination $target -Force
        Write-Host "[$Tag] $($File.Name) -> $DestDir" -ForegroundColor Green
    } else {
        Write-Host "[SKIP DUPE] $($File.Name) already exists in $DestDir" -ForegroundColor DarkGray
        Remove-Item -Path $File.FullName -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-UniversalIngestPass {
    $stage = Join-Path $env:TEMP "omni_fleet_ingest"
    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue

    # 1. Extract archives in Downloads that contain any supported console extension
    $archives = Get-ChildItem $downloads -Include *.zip,*.7z -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch "custom-install|TWiLightMenu|AddOn-|NSUI|mGBA" }

    if ($archives -and $7z) {
        New-Item -ItemType Directory -Path $stage -Force | Out-Null
        foreach ($arc in $archives) {
            $listing = & $7z l $arc.FullName 2>$null
            if ($listing -match "\.(cia|nds|dsi|gba|gb|gbc|sfc|smc|nes|nsp|xci|nsz|xcz|vpk|iso|cso|wbfs|rvz|gcm|wux|chd|pbp|pkg|gdi|cdi|z64|n64|v64|md|gen|sms|gg|pce|ngp|ws|rbf|mra|fap|msixvc|xvc|xex)\b") {
                Write-Host "[EXTRACTING] $($arc.Name)..." -ForegroundColor Cyan
                & $7z x $arc.FullName "-o$stage" -y | Out-Null
            }
        }
    }

    $scanRoots = @($downloads)
    if (Test-Path $stage) { $scanRoots += $stage }

    # 2. Nintendo 3DS (delegates to Auto-Ingest3DS.ps1)
    if ($Platform -in @("All", "3DS")) {
        $auto3ds = Join-Path $repo "scripts\Auto-Ingest3DS.ps1"
        if ((Test-Path $auto3ds) -and (Test-Path "$SdDrive\_nds")) {
            & $auto3ds -SdDrive $SdDrive
        }
    }

    # 3. Nintendo Switch (Switch-Sunset-Aqua-Suite / Switch_SD)
    if ($Platform -in @("All", "Switch")) {
        $swDir = if (Test-Path "$SdDrive\atmosphere") { "$SdDrive\install" } else { Join-Path $repo "Switch_SD" }
        Get-ChildItem $scanRoots -Include *.nsp,*.xci,*.nsz,*.xcz -Recurse -File -ErrorAction SilentlyContinue |
            ForEach-Object { Route-ConsoleFile $_ $swDir "SWITCH" }
    }

    # 4. PS Vita & PSP (PSVita-Sunset-Aqua-Suite / PSP-Sunset-Aqua-Suite)
    if ($Platform -in @("All", "Vita")) {
        $vitaDir = if (Test-Path "$SdDrive\ux0") { "$SdDrive\ux0\vpk" } else { Join-Path $repo "Vita_VPK" }
        Get-ChildItem $scanRoots -Filter "*.vpk" -Recurse -File -ErrorAction SilentlyContinue |
            ForEach-Object { Route-ConsoleFile $_ $vitaDir "VITA" }
    }
    if ($Platform -in @("All", "PSP")) {
        $pspDir = if (Test-Path "$SdDrive\PSP") { "$SdDrive\ISO" } else { Join-Path $repo "PSP_ISO" }
        Get-ChildItem $scanRoots -Filter "*.cso" -Recurse -File -ErrorAction SilentlyContinue |
            ForEach-Object { Route-ConsoleFile $_ $pspDir "PSP" }
    }

    # 5. Wii, GameCube & Wii U (Wii_GC_WiiU)
    if ($Platform -in @("All", "WiiGC")) {
        $wiiBase = if (Test-Path "$SdDrive\wbfs") { $SdDrive } else { Join-Path $repo "Wii_GC_WiiU" }
        Get-ChildItem $scanRoots -Include *.wbfs,*.rvz,*.gcm,*.wux -Recurse -File -ErrorAction SilentlyContinue |
            ForEach-Object {
                $sub = if ($_.Extension -eq ".wbfs") { "wbfs" } else { "games" }
                Route-ConsoleFile $_ (Join-Path $wiiBase $sub) "WII/GC/WIIU"
            }
    }

    # 6. PS2, PS3, PS4 & PS5 (Home-Console-Sunset-Aqua-Suite / PS2_PS3)
    if ($Platform -in @("All", "PS2PS3", "PS4PS5")) {
        $ps4Dir = if (Test-Path "$SdDrive\etaHEN") { "$SdDrive\etaHEN\games" } else { Join-Path $repo "PS2_PS3\packages" }
        Get-ChildItem $scanRoots -Filter "*.pkg" -Recurse -File -ErrorAction SilentlyContinue |
            ForEach-Object { Route-ConsoleFile $_ $ps4Dir "PS3/PS4/PS5" }

        $ps2Dir = if (Test-Path "$SdDrive\DVD") { "$SdDrive\DVD" } else { Join-Path $repo "PS2_PS3\DVD" }
        Get-ChildItem $scanRoots -Filter "*.iso" -Recurse -File -ErrorAction SilentlyContinue |
            ForEach-Object { Route-ConsoleFile $_ $ps2Dir "PS2/PSP-ISO" }
    }

    # 7. Xbox Series X|S & Xbox 360 (Xbox_UWP / Home-Console-Sunset-Aqua-Suite)
    if ($Platform -in @("All", "Xbox")) {
        $xboxDir = if (Test-Path "$SdDrive\XboxGames") { "$SdDrive\XboxGames" } else { Join-Path $repo "Xbox_UWP" }
        Get-ChildItem $scanRoots -Include *.msixvc,*.xvc,*.xex -Recurse -File -ErrorAction SilentlyContinue |
            ForEach-Object { Route-ConsoleFile $_ $xboxDir "XBOX" }
    }

    # 8. Classic ODEs & Flashcarts (Classic-ODE-Flashcart-Suite: Dreamcast, Saturn, N64, Flipper Zero)
    if ($Platform -in @("All", "ODE")) {
        $odeMap = @{
            ".gdi" = "Dreamcast"; ".cdi" = "Dreamcast"
            ".z64" = "N64"; ".n64" = "N64"; ".v64" = "N64"
            ".fap" = "FlipperZero"
        }
        $odeBase = Join-Path $repo "ODE_Flashcarts"
        Get-ChildItem $scanRoots -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $odeMap.ContainsKey($_.Extension.ToLower()) } |
            ForEach-Object { Route-ConsoleFile $_ (Join-Path $odeBase $odeMap[$_.Extension.ToLower()]) "ODE/FLASHCART" }
    }

    # 9. MiSTer FPGA & Universal Retro Handhelds (Universal-Retro-Modern-Suite)
    if ($Platform -in @("All", "MiSTer", "Retro")) {
        $retroMap = @{
            ".rbf" = "MiSTer\_Arcade\cores"; ".mra" = "MiSTer\_Arcade"
            ".chd" = "roms\psx"; ".pbp" = "roms\psx"
            ".md"  = "roms\gen"; ".gen" = "roms\gen"
            ".sms" = "roms\sms"; ".gg"  = "roms\gg"
            ".pce" = "roms\tg16"; ".ngp" = "roms\ngp"; ".ws" = "roms\ws"
        }
        $retroBase = if (Test-Path "$SdDrive\roms") { $SdDrive } else { Join-Path $repo "Retro_Staging" }
        Get-ChildItem $scanRoots -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $retroMap.ContainsKey($_.Extension.ToLower()) } |
            ForEach-Object { Route-ConsoleFile $_ (Join-Path $retroBase $retroMap[$_.Extension.ToLower()]) "RETRO/MISTER" }
    }

    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
}

if ($Watch) {
    Write-Host "Fleet Auto-Ingest watching $downloads [Platform: $Platform | Target: $SdDrive] (Ctrl+C to stop)..." -ForegroundColor Magenta
    while ($true) {
        Invoke-UniversalIngestPass
        Start-Sleep -Seconds 10
    }
} else {
    Invoke-UniversalIngestPass
}

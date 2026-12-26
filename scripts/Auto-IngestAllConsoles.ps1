<#
.SYNOPSIS
    Universal multi-console local ingestion & watch pipeline across all platforms
    in MultiConsole-PowerShell-Suite (3DS, Switch, Vita, PSP, PS2/PS3, Wii/GC/WiiU, Xbox, RetroSD).
#>
param(
    [ValidateSet("All", "3DS", "Switch", "Vita", "PSP", "PS2PS3", "WiiGC", "Xbox", "Retro")]
    [string]$Platform = "All",
    [string]$SdDrive = "D:",
    [switch]$Watch
)

$SdDrive   = $SdDrive.TrimEnd('\')
$downloads = "$HOME\Downloads"
$repo      = "C:\Users\Adiako\Documents\GitHub\MultiConsole-PowerShell-Suite"
$7z        = @("C:\Program Files\7-Zip\7z.exe", "C:\Program Files (x86)\7-Zip\7z.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1

function Invoke-UniversalIngestPass {
    $stage = Join-Path $env:TEMP "omni_auto_ingest"
    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue

    # 1. Extract archives in Downloads that contain console backups
    $archives = Get-ChildItem $downloads -Include *.zip,*.7z -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch "custom-install|TWiLightMenu|AddOn-|NSUI|mGBA" }

    if ($archives -and $7z) {
        New-Item -ItemType Directory -Path $stage -Force | Out-Null
        foreach ($arc in $archives) {
            # Peek inside archive before extracting to verify it holds console game files
            $listing = & $7z l $arc.FullName 2>$null
            if ($listing -match "\.(cia|nds|dsi|gba|gb|gbc|sfc|smc|nes|nsp|xci|nsz|vpk|iso|cso|wbfs|rvz|chd|pbp|pkg)\b") {
                Write-Host "[EXTRACTING] $($arc.Name)..." -ForegroundColor Cyan
                & $7z x $arc.FullName "-o$stage" -y | Out-Null
            }
        }
    }

    $scanRoots = @($downloads)
    if (Test-Path $stage) { $scanRoots += $stage }

    # 2. Nintendo 3DS Pipeline (delegates to Auto-Ingest3DS.ps1 when 3DS SD is present)
    if ($Platform -in @("All", "3DS")) {
        $auto3ds = Join-Path $repo "scripts\Auto-Ingest3DS.ps1"
        if ((Test-Path $auto3ds) -and (Test-Path "$SdDrive\_nds")) {
            & $auto3ds -SdDrive $SdDrive
        }
    }

    # 3. Nintendo Switch (.nsp, .xci, .nsz, .xcz)
    if ($Platform -in @("All", "Switch")) {
        $swDir = if (Test-Path "$SdDrive\atmosphere") { "$SdDrive\install" } else { Join-Path $repo "Switch_SD" }
        Get-ChildItem $scanRoots -Include *.nsp,*.xci,*.nsz,*.xcz -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            New-Item -ItemType Directory -Path $swDir -Force | Out-Null
            Move-Item $_.FullName -Destination (Join-Path $swDir $_.Name) -Force
            Write-Host "[SWITCH] $($_.Name) -> $swDir" -ForegroundColor Green
        }
    }

    # 4. PS Vita (.vpk) & PSP (.iso, .cso)
    if ($Platform -in @("All", "Vita")) {
        $vitaDir = if (Test-Path "$SdDrive\ux0") { "$SdDrive\ux0\vpk" } else { Join-Path $repo "Vita_VPK" }
        Get-ChildItem $scanRoots -Filter "*.vpk" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            New-Item -ItemType Directory -Path $vitaDir -Force | Out-Null
            Move-Item $_.FullName -Destination (Join-Path $vitaDir $_.Name) -Force
            Write-Host "[VITA] $($_.Name) -> $vitaDir" -ForegroundColor Green
        }
    }
    if ($Platform -in @("All", "PSP")) {
        $pspDir = if (Test-Path "$SdDrive\PSP") { "$SdDrive\ISO" } else { Join-Path $repo "PSP_ISO" }
        Get-ChildItem $scanRoots -Filter "*.cso" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            New-Item -ItemType Directory -Path $pspDir -Force | Out-Null
            Move-Item $_.FullName -Destination (Join-Path $pspDir $_.Name) -Force
            Write-Host "[PSP] $($_.Name) -> $pspDir" -ForegroundColor Green
        }
    }

    # 5. Wii / GameCube / Wii U (.wbfs, .rvz, .gcm, .wux)
    if ($Platform -in @("All", "WiiGC")) {
        $wiiBase = if (Test-Path "$SdDrive\wbfs") { $SdDrive } else { Join-Path $repo "Wii_GC_WiiU" }
        Get-ChildItem $scanRoots -Include *.wbfs,*.rvz,*.gcm,*.wux -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            $sub = if ($_.Extension -eq ".wbfs") { "wbfs" } else { "games" }
            $dest = Join-Path $wiiBase $sub
            New-Item -ItemType Directory -Path $dest -Force | Out-Null
            Move-Item $_.FullName -Destination (Join-Path $dest $_.Name) -Force
            Write-Host "[WII/GC] $($_.Name) -> $dest" -ForegroundColor Green
        }
    }

    # 6. PS2 / PS3 (.pkg, .iso)
    if ($Platform -in @("All", "PS2PS3")) {
        $psDir = if (Test-Path "$SdDrive\DVD") { "$SdDrive\DVD" } else { Join-Path $repo "PS2_PS3" }
        Get-ChildItem $scanRoots -Include *.pkg,*.iso -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            New-Item -ItemType Directory -Path $psDir -Force | Out-Null
            Move-Item $_.FullName -Destination (Join-Path $psDir $_.Name) -Force
            Write-Host "[PS2/PS3] $($_.Name) -> $psDir" -ForegroundColor Green
        }
    }

    # 7. Retro Handhelds & ODEs (.chd, .pbp, .md, .gen, .sms, .gg, .pce, .ngp, .ws)
    if ($Platform -in @("All", "Retro")) {
        $retroMap = @{
            ".chd" = "psx"; ".pbp" = "psx"
            ".md"  = "gen"; ".gen" = "gen"
            ".sms" = "sms"; ".gg"  = "gg"
            ".pce" = "tg16"; ".ngp" = "ngp"; ".ws" = "ws"
        }
        Get-ChildItem $scanRoots -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $retroMap.ContainsKey($_.Extension.ToLower()) } |
            ForEach-Object {
                $dest = Join-Path "$SdDrive\roms" $retroMap[$_.Extension.ToLower()]
                New-Item -ItemType Directory -Path $dest -Force | Out-Null
                Move-Item $_.FullName -Destination (Join-Path $dest $_.Name) -Force
                Write-Host "[RETRO] $($_.Name) -> $dest" -ForegroundColor Green
            }
    }

    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
}

if ($Watch) {
    Write-Host "Omni Auto-Ingest watching $downloads [Platform: $Platform | Target: $SdDrive] (Ctrl+C to stop)..." -ForegroundColor Magenta
    while ($true) {
        Invoke-UniversalIngestPass
        Start-Sleep -Seconds 10
    }
} else {
    Invoke-UniversalIngestPass
}

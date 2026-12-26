<#
.SYNOPSIS
    End-to-end 3DS local ingestion pipeline:
    1. Extracts any .zip/.7z archives in Downloads containing .cia/.nds/.dsi/.gba/.sfc/.nes/.gb/.gbc
    2. Runs Patch-DGS2.ps1 if a DGS2 base dump is staged in _hold_until_base_game
    3. Routes DSiWare and retro ROMs to D:\roms\<system>\
    4. Deduplicates and installs new .cia files via custom-install + seeddb.bin
    5. Archives processed files and updates MISSING_3DS_TITLES.md on GitHub
#>
param(
    [string]$SdDrive = "D:",
    [switch]$Watch
)

$SdDrive   = $SdDrive.TrimEnd('\')
$downloads = "$HOME\Downloads"
$repo      = "C:\Users\Adiako\Documents\GitHub\MultiConsole-PowerShell-Suite"
$7z        = @("C:\Program Files\7-Zip\7z.exe", "C:\Program Files (x86)\7-Zip\7z.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1

function Invoke-OnePass {
    if (-not (Test-Path "$SdDrive\")) {
        Write-Warning "SD card $SdDrive\ not connected. Waiting..."
        return
    }

    # 1. Extract any new game archives in Downloads into a temp staging folder
    $stage = Join-Path $env:TEMP "3ds_auto_extract"
    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
    $archives = Get-ChildItem $downloads -Include *.zip,*.7z -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match "000400|CIA|NDS|DSi|GBA|SNES|NES|Ace Attorney|Fire Emblem|Megami|Etrian|Radiant|Dragon Quest|Bravely|Kirby|Cave Story|Shovel Knight|Zero Escape|Pushmo|Pocket Card|Tetris|Picross|X-Scape|Dark Void|Shantae|Art Style|Mighty|Chrono|Faint Shadows" }

    if ($archives -and $7z) {
        New-Item -ItemType Directory -Path $stage -Force | Out-Null
        foreach ($arc in $archives) {
            Write-Host "[EXTRACTING] $($arc.Name)..." -ForegroundColor Cyan
            & $7z x $arc.FullName "-o$stage" -y | Out-Null
        }
    }

    # 2. Route extracted or downloaded ROMs/DSiWare directly to D:\roms\
    $romMap = @{
        ".gba" = "$SdDrive\roms\gba"; ".agb" = "$SdDrive\roms\gba"
        ".gb"  = "$SdDrive\roms\gb";  ".gbc" = "$SdDrive\roms\gbc"
        ".sfc" = "$SdDrive\roms\snes"; ".smc" = "$SdDrive\roms\snes"
        ".nes" = "$SdDrive\roms\nes"
        ".nds" = "$SdDrive\roms\nds"; ".dsi" = "$SdDrive\roms\dsi"
    }
    $scanSources = @($downloads)
    if (Test-Path $stage) { $scanSources += $stage }

    Get-ChildItem $scanSources -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $romMap.ContainsKey($_.Extension.ToLower()) } |
        ForEach-Object {
            # Route DSiWare titles to D:\roms\dsi\ even if they have a .nds extension
            $destDir = if ($_.Name -match "X-Scape|Dark Void|Shantae|Cave Story|Earthworm Jim|Boxlife|Pictobits|Mighty Flip|Mighty Milky|DSiWare") {
                "$SdDrive\roms\dsi"
            } else {
                $romMap[$_.Extension.ToLower()]
            }
            New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            Copy-Item $_.FullName -Destination (Join-Path $destDir $_.Name) -Force
            Write-Host "[SORTED ROM] $($_.Name) -> $destDir" -ForegroundColor Green
        }

    # 3. Move any new .cia files from Downloads/staging into D:\cias\ (or _hold_until_base_game for DGS2)
    Get-ChildItem $scanSources -Filter "*.cia" -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.BaseName -notmatch '\(\d+\)$' } |
        ForEach-Object {
            if ($_.Name -match "0004000000197100|Dai Gyakuten Saiban 2|Great Ace Attorney 2") {
                New-Item -ItemType Directory -Path "$SdDrive\cias\_hold_until_base_game" -Force | Out-Null
                Move-Item $_.FullName -Destination "$SdDrive\cias\_hold_until_base_game\" -Force
            } else {
                New-Item -ItemType Directory -Path "$SdDrive\cias" -Force | Out-Null
                Move-Item $_.FullName -Destination "$SdDrive\cias\" -Force
            }
        }

    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue

    # 4. Run DGS2 patcher if base dump arrived, then run Sync-3DSLibrary.ps1
    & (Join-Path $repo "scripts\Patch-DGS2.ps1") -SdDrive $SdDrive
    & (Join-Path $repo "scripts\Sync-3DSLibrary.ps1") -SdDrive $SdDrive
}

if ($Watch) {
    Write-Host "Watching $downloads and $SdDrive\ for new 3DS/DSiWare/ROM backups (Press Ctrl+C to stop)..." -ForegroundColor Magenta
    while ($true) {
        Invoke-OnePass
        Start-Sleep -Seconds 10
    }
} else {
    Invoke-OnePass
}

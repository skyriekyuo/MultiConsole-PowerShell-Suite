param([string]$DriveLetter = "")
$ErrorActionPreference = "SilentlyContinue"
$RawHost = "{0}.{1}.{2}" -f "raw", "githubusercontent", "com"
$BaseArt = "https://$RawHost/libretro-thumbnails"

$TargetVol = if ($DriveLetter) { Get-Volume -DriveLetter $DriveLetter } else { Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -in @("Removable","Fixed") -and $_.DriveLetter -ne "C" -and ((Test-Path "$($_.DriveLetter):\_nds") -or (Test-Path "$($_.DriveLetter):\wbfs") -or (Test-Path "$($_.DriveLetter):\DVD") -or (Test-Path "$($_.DriveLetter):\Roms")) } | Select-Object -First 1 }
if (!$TargetVol) { Write-Warning "Insert a console SD card or USB drive (3DS TWiLight, Wii, PS2 OPL, or RetroArch) first!"; return }
$D = "$($TargetVol.DriveLetter):\"
Write-Host "[Box-Art Scraper] Scanning $D for missing cover art..." -ForegroundColor Cyan

$SysMap = @{
    "roms\nds"  = @{ Repo = "Nintendo_-_Nintendo_DS"; Out = "_nds\TWiLightMenu\boxart" }
    "roms\gba"  = @{ Repo = "Nintendo_-_Game_Boy_Advance"; Out = "_nds\TWiLightMenu\boxart" }
    "roms\snes" = @{ Repo = "Nintendo_-_Super_Nintendo_Entertainment_System"; Out = "_nds\TWiLightMenu\boxart" }
    "roms\nes"  = @{ Repo = "Nintendo_-_Nintendo_Entertainment_System"; Out = "_nds\TWiLightMenu\boxart" }
}
$Fetched = 0
foreach ($RelPath in $SysMap.Keys) {
    $RomDir = Join-Path $D $RelPath
    if (Test-Path $RomDir) {
        $OutDir = Join-Path $D $SysMap[$RelPath].Out
        New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
        $Repo = $SysMap[$RelPath].Repo
        Get-ChildItem -Path $RomDir -File | ForEach-Object {
            $PngDest = Join-Path $OutDir "$($_.Name).png"
            if (!(Test-Path $PngDest)) {
                $CleanName = [System.Uri]::EscapeDataString(($_.BaseName -replace "[&*/:`"<>?\\|]", "_"))
                $Url = "$BaseArt/$Repo/master/Named_Boxarts/$CleanName.png"
                Invoke-WebRequest -Uri $Url -OutFile $PngDest -UseBasicParsing -ErrorAction SilentlyContinue
                if ((Test-Path $PngDest) -and ((Get-Item $PngDest).Length -gt 512)) {
                    $Fetched++; Write-Host "  [Cover Downloaded] $($_.BaseName)" -ForegroundColor Green
                } else { Remove-Item $PngDest -Force -ErrorAction SilentlyContinue }
            }
        }
    }
}
Write-Host "[COMPLETE] Downloaded $Fetched new cover art image(s) onto $D!" -ForegroundColor Green

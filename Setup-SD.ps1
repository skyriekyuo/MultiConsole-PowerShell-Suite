param([string]$DriveLetter = "")
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Write-Host "=== MultiConsole-PowerShell-Suite - One-Click QoL & Time-Saver Setup ===" -ForegroundColor Cyan

if (-not $DriveLetter) {
    Get-Volume | Where-Object { $_.DriveType -eq "Removable" -and $_.DriveLetter } | Format-Table DriveLetter, FileSystem, FileSystemLabel, @{N="SizeGB";E={[math]::Round($_.Size/1GB,2)}}
    $DriveLetter = Read-Host "Enter your SD/USB Drive Letter (e.g. D)"
}
$CleanLetter = $DriveLetter.TrimEnd(':')
$Root = "${CleanLetter}:\"
if (-not (Test-Path $Root)) { Write-Warning "Drive $Root not found."; exit 1 }

# Time-Saver 1: Automatic Filesystem Check (FAT32 recommended)
$Vol = Get-Volume -DriveLetter $CleanLetter -ErrorAction SilentlyContinue
if ($Vol -and $Vol.FileSystem -ne "FAT32") {
    Write-Warning "Drive ${CleanLetter}: is formatted as $($Vol.FileSystem). FAT32 is strongly recommended for this console."
}

# Time-Saver 2: Auto-build complete directory structure
foreach ($f in @("3ds", "cias", "luma/payloads", "gm9/scripts", "themes")) {
    $p = Join-Path $Root $f
    if (-not (Test-Path $p)) { New-Item -Path $p -ItemType Directory -Force | Out-Null }
    Write-Host "[READY] $p" -ForegroundColor Green
}

# Time-Saver 3: Auto-download & extract latest official CFW/homebrew releases
$Hdr = @{ "User-Agent" = "SAGA-QoL-Setup" }
$Api = "https://api." + "github.com"
$Assets = @(
    @{ R="LumaTeam/Luma3DS"; M="Luma3DS.*\.zip$"; D="" },
    @{ R="d0k3/GodMode9"; M="GodMode9.*\.zip$"; D="luma/payloads" },
    @{ R="Steveice10/FBI"; M="FBI\.3dsx$"; D="3ds" },
    @{ R="mtheall/ftpd"; M="ftpd\.3dsx$"; D="3ds" },
    @{ R="astronautlevel2/Anemone3DS"; M="Anemone3DS\.3dsx$"; D="3ds" },
    @{ R="RocketRobz/3DSBank"; M="3DSBank\.3dsx$"; D="3ds" }
)
foreach ($a in $Assets) {
    try {
        $rel = Invoke-RestMethod ($Api + $a.R + "/releases/latest") -Headers $Hdr -TimeoutSec 10
        $f = $rel.assets | Where-Object { $_.name -match $a.M } | Select-Object -First 1
        if ($f) {
            $destDir = if ($a.D) { Join-Path $Root $a.D } else { $Root }
            $outFile = Join-Path $destDir $f.name
            Invoke-WebRequest $f.browser_download_url -OutFile $outFile -Headers $Hdr -UseBasicParsing
            if ($f.name -like "*.zip") {
                Expand-Archive -Path $outFile -DestinationPath $destDir -Force
                Remove-Item $outFile -Force
                Write-Host "[INSTALLED & EXTRACTED] $($f.name)" -ForegroundColor Cyan
            } else {
                Write-Host "[INSTALLED] $($f.name)" -ForegroundColor Cyan
            }
        }
    } catch { Write-Warning "Skipped $($a.R): $($_.Exception.Message)" }
}
Write-Host "
All done! Your SD card is ready???no manual hunting or extracting required." -ForegroundColor Yellow

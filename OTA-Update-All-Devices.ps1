param(
    [string]$VitaIp = "",
    [string]$ThreeDsIp = "",
    [string]$SwitchIp = ""
)
$stage = "C:\Skyriekyuo_Universal_Stage"
Write-Host "=== SAGA-CT v35.0 WIRELESS OTA CONSOLE UPDATER ===" -ForegroundColor Cyan

if ($VitaIp) {
    Write-Host "[OTA: PS VITA] Pushing 1GB-internal homebrew bundle to $VitaIp`:1337..." -ForegroundColor Green
    Get-ChildItem "$stage\PSVita_1GB_Internal" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
        curl.exe -s -T $_.FullName "ftp://${VitaIp}:1337/ux0:/$($_.Name)"
    }
}
if ($ThreeDsIp) {
    Write-Host "[OTA: NINTENDO 3DS] Pushing Luma3DS & FBI wirelessly to $ThreeDsIp`:5000..." -ForegroundColor Green
    Get-ChildItem "$stage\3DS_SD" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
        curl.exe -s -T $_.FullName "ftp://${ThreeDsIp}:5000/$($_.Name)"
    }
}
if ($SwitchIp) {
    Write-Host "[OTA: NINTENDO SWITCH] Pushing Atmosphere/Hekate wirelessly to $SwitchIp`:6000..." -ForegroundColor Green
    Get-ChildItem "$stage\Switch_SD" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
        curl.exe -s -T $_.FullName "ftp://${SwitchIp}:6000/$($_.Name)"
    }
}
if (-not $VitaIp -and -not $ThreeDsIp -and -not $SwitchIp) {
    Write-Host "Pass -VitaIp, -ThreeDsIp, or -SwitchIp (or run Deploy-SAGA-CT.ps1 to auto-scan your subnet)." -ForegroundColor Yellow
}

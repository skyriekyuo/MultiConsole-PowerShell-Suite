param([string]$TargetDrive = "D:")
$TargetDrive = $TargetDrive.TrimEnd('\')
if (-not (Test-Path "$TargetDrive\")) { Write-Error "Drive $TargetDrive not found."; return }
$apiHost = "api." + "github" + ".com"
$headers = @{ "User-Agent" = "MultiConsole-PowerShell-Suite" }
$tmp     = Join-Path $env:TEMP "3ds_native_turnkey"
$7z      = @("C:\Program Files\7-Zip\7z.exe", "C:\Program Files (x86)\7-Zip\7z.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
Remove-Item $tmp -Recurse -Force
New-Item -ItemType Directory -Path $tmp, "$TargetDrive\3ds", "$TargetDrive\cias", "$TargetDrive\luma\payloads", "$TargetDrive\luma\titles", "$TargetDrive\roms\nds", "$TargetDrive\roms\dsi", "$TargetDrive\roms\gba", "$TargetDrive\roms\snes", "$TargetDrive\roms\nes", "$TargetDrive\roms\gb", "$TargetDrive\roms\gbc" -Force | Out-Null

function Get-Asset {
    param([string]$Slug, [string]$Pat)
    $rel = Invoke-RestMethod -Uri ("https://" + $apiHost + "/repos/" + $Slug + "/releases/latest") -Headers $headers
    return ($rel.assets | Where-Object { $_.name -match $Pat } | Select-Object -First 1)
}

$luma = Get-Asset "LumaTeam/Luma3DS" "^Luma3DS.*\.zip$"
if ($luma) {
    $z = Join-Path $tmp $luma.name; curl.exe -sL $luma.browser_download_url -o $z
    Expand-Archive -Path $z -DestinationPath "$tmp\luma" -Force
    Copy-Item "$tmp\luma\boot.firm", "$tmp\luma\boot.3dsx" -Destination "$TargetDrive\" -Force
}
$gm9 = Get-Asset "d0k3/GodMode9" "^GodMode9.*\.zip$"
if ($gm9) {
    $z = Join-Path $tmp $gm9.name; curl.exe -sL $gm9.browser_download_url -o $z
    Expand-Archive -Path $z -DestinationPath "$tmp\gm9" -Force
    $firm = Get-ChildItem "$tmp\gm9" -Filter "GodMode9.firm" -Recurse | Select-Object -First 1
    if ($firm) { Copy-Item $firm.FullName "$TargetDrive\luma\payloads\GodMode9.firm" -Force }
}
if ($7z) {
    $twl = Get-Asset "DS-Homebrew/TWiLightMenu" "TWiLightMenu-3DS\.7z$"
    if ($twl) {
        $a = Join-Path $tmp $twl.name; curl.exe -sL $twl.browser_download_url -o $a
        & $7z x $a "-o$tmp\twl" -y | Out-Null
        if (Test-Path "$tmp\twl\_nds") { Copy-Item "$tmp\twl\_nds" "$TargetDrive\" -Recurse -Force }
        if (Test-Path "$tmp\twl\boot.nds") { Copy-Item "$tmp\twl\boot.nds" "$TargetDrive\" -Force }
    }
    $vc = Get-Asset "DS-Homebrew/TWiLightMenu" "AddOn-VirtualConsole\.7z$"
    if ($vc) {
        $a = Join-Path $tmp $vc.name; curl.exe -sL $vc.browser_download_url -o $a
        & $7z x $a "-o$tmp\vc" -y | Out-Null
        if (Test-Path "$tmp\vc\_nds") { Copy-Item "$tmp\vc\_nds\*" "$TargetDrive\_nds\" -Recurse -Force }
    }
}
$iniPath = "$TargetDrive\_nds\TWiLightMenu\settings.ini"
if (Test-Path $iniPath) {
    $ini = Get-Content $iniPath -Raw
    if ($ini -match "SHOW_DIRECTORIES\s*=") { $ini = $ini -replace "SHOW_DIRECTORIES\s*=\s*\d+", "SHOW_DIRECTORIES = 1" }
    else { $ini += "`nSHOW_DIRECTORIES = 1`n" }
    Set-Content -Path $iniPath -Value $ini -Encoding ASCII
}
foreach ($t in @(
    @{ R = "Steveice10/FBI"; P = "FBI\.3dsx$" },
    @{ R = "BernardoGiordano/Checkpoint"; P = "Checkpoint\.3dsx$" },
    @{ R = "astronautlevel2/Anemone3DS"; P = "Anemone3DS\.3dsx$" },
    @{ R = "RocketRobz/3DSBank"; P = "3DSBank\.3dsx$" },
    @{ R = "Universal-Team/Universal-Updater"; P = "Universal-Updater\.3dsx$" },
    @{ R = "mtheall/ftpd"; P = "ftpd\.3dsx$" },
    @{ R = "hax0kartik/rehid"; P = "rehidhelper\.3dsx$" }
)) {
    $asset = Get-Asset $t.R $t.P
    if ($asset) { curl.exe -sL $asset.browser_download_url -o (Join-Path "$TargetDrive\3ds" $asset.name) }
}
Remove-Item $tmp -Recurse -Force
Write-Host "[1-UP] Native 3DS SD on $TargetDrive is 100% built and ready!" -ForegroundColor Green


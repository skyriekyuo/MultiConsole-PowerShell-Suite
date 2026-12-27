param(
    [string]$SdDrive = "D:"
)

$SdDrive   = $SdDrive.TrimEnd('\')
$holdDir   = "$SdDrive\cias\_hold_until_base_game"
$patchRoot = "$SdDrive\_staged_patches\DGS2-3DS-English-v2.1.0"
$outCiaDir = "$SdDrive\cias"

if (-not (Test-Path $patchRoot)) {
    Write-Error "Staged patch folder not found at $patchRoot"
    exit 1
}

$baseFile = Get-ChildItem $holdDir -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match "197100|Dai Gyakuten Saiban 2|Great Ace Attorney 2|DGS2" -and @(".cia", ".3ds") -contains $_.Extension.ToLower() } |
    Select-Object -First 1

if (-not $baseFile) {
    Write-Warning "No DGS2 base .cia/.3ds found in $holdDir. Drop your Japanese base dump (0004000000197100) there and re-run."
    exit 0
}

Write-Host "Found base dump: $($baseFile.FullName)" -ForegroundColor Cyan

# Locate patcher binary/script inside D:\_staged_patches\DGS2-3DS-English-v2.1.0
$patcherExe = Get-ChildItem $patchRoot -Filter "*.exe" -Recurse -File | Where-Object { $_.Name -match "patch|dgs2|build|xdelta" } | Select-Object -First 1
$patcherBat = Get-ChildItem $patchRoot -Filter "*.bat" -Recurse -File | Select-Object -First 1
$patcherPy  = Get-ChildItem $patchRoot -Filter "*.py"  -Recurse -File | Select-Object -First 1

if ($patcherExe) {
    Write-Host "Launching DGS2 patcher: $($patcherExe.Name)..." -ForegroundColor Green
    & $patcherExe.FullName $baseFile.FullName
} elseif ($patcherBat) {
    Write-Host "Running DGS2 batch patcher: $($patcherBat.Name)..." -ForegroundColor Green
    Push-Location $patcherBat.DirectoryName
    & cmd.exe /c $patcherBat.Name $baseFile.FullName
    Pop-Location
} elseif ($patcherPy) {
    Write-Host "Running DGS2 Python patcher: $($patcherPy.Name)..." -ForegroundColor Green
    python $patcherPy.FullName $baseFile.FullName
} else {
    Write-Host "Patcher contents in ${patchRoot}:" -ForegroundColor Yellow
    Get-ChildItem $patchRoot -Recurse -File | Select-Object Name, DirectoryName | Format-Table -AutoSize
}

# Move any newly built patched .cia into D:\cias\
Get-ChildItem $patchRoot, $holdDir -Filter "*English*.cia" -Recurse -File -ErrorAction SilentlyContinue |
    Copy-Item -Destination "$outCiaDir\" -Force


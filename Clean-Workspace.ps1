$Workspace = "$env:USERPROFILE\Documents\GitHub"
$FreedBytes = 0

Write-Host "=== 1. CLEANING STRAY ROOT SCRIPTS & TEMP ARCHIVES ===" -ForegroundColor Cyan
# Remove old loose .ps1 scripts in C:\Users\Adiako (now permanently organized inside MultiConsole-PowerShell-Suite)
$StrayScripts = @("Deploy-AllConsoles.ps1","Console-Master.ps1","OmniConsole-Max.ps1","Universal-RepoDeploy.ps1","Xbox-MaxControl.ps1","Console-Toolkit.ps1")
foreach ($Name in $StrayScripts) {
    $Path = Join-Path $env:USERPROFILE $Name
    if (Test-Path $Path) {
        $FreedBytes += (Get-Item $Path).Length
        Remove-Item $Path -Force -ErrorAction SilentlyContinue
        Write-Host "  [Removed Stray] $Path" -ForegroundColor Gray
    }
}

# Clean temporary CFW/homebrew zips in $env:TEMP
Get-ChildItem -Path $env:TEMP -Include "Luma3DS*.zip","atmosphere-*.zip","hekate_*.zip","sys-clk-*.zip","ARK4.zip","ftpd.cia" -ErrorAction SilentlyContinue | ForEach-Object {
    $FreedBytes += $_.Length
    Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
}

Write-Host "`n=== 2. DEDUPLICATING CONSOLE FILES IN DOWNLOADS ===" -ForegroundColor Cyan
$SeenHashes = @{}
Get-ChildItem -Path "$env:USERPROFILE\Downloads" -Include *.cia,*.nsp,*.nsz,*.xci,*.iso,*.cso,*.vpk,*.msix,*.msixbundle -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
    $Hash = (Get-FileHash -Path $_.FullName -Algorithm SHA256).Hash
    if ($SeenHashes.ContainsKey($Hash)) {
        $FreedBytes += $_.Length
        Write-Host "  [Deleted Duplicate] $($_.Name)" -ForegroundColor Yellow
        Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
    } else {
        $SeenHashes[$Hash] = $_.FullName
    }
}

Write-Host "`n=== 3. COMPACTING GIT REPOSITORIES & PRUNING LFS CACHE ===" -ForegroundColor Cyan
Get-ChildItem -Path $Workspace -Directory | Where-Object { Test-Path (Join-Path $_.FullName ".git") } | ForEach-Object {
    Set-Location $_.FullName
    git gc --prune=now --quiet 2>$null
    git lfs prune 2>$null
    Write-Host "  [Compacted] $($_.Name)" -ForegroundColor Green
}

$FreedMB = [math]::Round($FreedBytes / 1MB, 2)
Write-Host "`n[CLEANUP COMPLETE] Freed $FreedMB MB and optimized all repositories!" -ForegroundColor Green


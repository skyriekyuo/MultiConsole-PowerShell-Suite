$Root = "$env:USERPROFILE\Documents\GitHub"
while ($true) {
    Get-ChildItem -Path $Root -Directory | Where-Object { Test-Path "$($_.FullName)\.git" } | ForEach-Object {
        Set-Location $_.FullName
        if (git status --porcelain) {
            git lfs track "*.msix" "*.msixbundle" "*.cia" "*.nsp" "*.nsz" "*.iso" "*.cso" 2>$null
            git add .
            git commit -m "Fleet daemon auto-sync ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))" 2>$null
        }
        git pull --rebase origin HEAD 2>$null
        git push -u origin HEAD 2>$null
    }
    Start-Sleep -Seconds 300
}

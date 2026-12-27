$Workspace = "$env:USERPROFILE\Documents\GitHub"
Add-Type -AssemblyName Windows.Networking
while ($true) {
    try {
        $Profile = [Windows.Networking.Connectivity.NetworkInformation,Windows.Networking.Connectivity,ContentType=WindowsRuntime]::GetInternetConnectionProfile()
        $Cost    = if ($Profile) { $Profile.GetConnectionCost().NetworkCostType } else { "Unknown" }
        # Only sync to GitHub when on Unrestricted (unlimited Wi-Fi/Ethernet) — uses 0 MB on cellular/metered data!
        if ($Cost -eq "Unrestricted") {
            Get-ChildItem -Path $Workspace -Directory | Where-Object { Test-Path "$($_.FullName)\.git" } | ForEach-Object {
                $Dirty = @(git -C $_.FullName status --porcelain 2>$null)
                if ($Dirty.Count -gt 0) {
                    git -C $_.FullName add .
                    git -C $_.FullName commit -S -m "Auto-sync local changes ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))" 2>$null
                    git -C $_.FullName pull --rebase 2>$null
                    git -C $_.FullName push 2>$null
                }
            }
        }
    } catch { }
    Start-Sleep -Seconds 300
}

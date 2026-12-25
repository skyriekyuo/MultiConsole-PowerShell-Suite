param([switch]$RetryFailed)

$GhUser = "skyriekyuo"
Write-Host "=== SKYRIKYUO FLEET HEALTH & CI WATCHDOG ===" -ForegroundColor Cyan

# Check local background processes (Angel-Watch & Daemon-Worker)
$BgProcs = @(Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match "Angel-Watch|Daemon-Worker" })
Write-Host "[Local Guardians] Active background processes: $($BgProcs.Count) (Run 'both' if 0)" -ForegroundColor Yellow

# Audit all remote repos and latest CI workflow status
$Raw = gh repo list $GhUser --limit 100 --json name,visibility,updatedAt | Out-String
$Repos = @($Raw | ConvertFrom-Json)

foreach ($R in $Repos) {
    $Name = [string]$R.name
    if ([string]::IsNullOrWhiteSpace($Name)) { continue }

    $RunRaw = gh run list --repo "$GhUser/$Name" --limit 1 --json databaseId,conclusion,status,name | Out-String
    $Run = ($RunRaw | ConvertFrom-Json) | Select-Object -First 1

    if ($Run) {
        $State = if ($Run.conclusion) { $Run.conclusion } else { $Run.status }
        $Color = switch ($State) { "success" { "Green" } "failure" { "Red" } default { "Yellow" } }
        Write-Host ("  {0,-35} | CI: {1,-10} ({2})" -f $Name, $State.ToUpper(), $Run.name) -ForegroundColor $Color

        if ($RetryFailed -and $Run.conclusion -eq "failure") {
            Write-Host "    -> Re-running failed workflow ID $($Run.databaseId)..." -ForegroundColor Cyan
            gh run rerun $Run.databaseId --repo "$GhUser/$Name" --failed 2>$null
        }
    } else {
        Write-Host ("  {0,-35} | CI: NO RUNS" -f $Name) -ForegroundColor DarkGray
    }
}

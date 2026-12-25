param(
    [string]$User = "skyriekyuo",
    [switch]$CheckAll,
    [switch]$DownloadLatestRelease,
    [string]$TargetRepo = "MultiConsole-PowerShell-Suite",
    [string]$OutDir = "$env:USERPROFILE\Downloads\OmniConsole-Releases"
)

$Headers = @{ "User-Agent" = "OmniConsole-Native-PowerShell"; "Accept" = "application/vnd.github+json" }

# Authenticate natively using stored Git Credential Manager token if available
$CredInput = "protocol=https`nhost=github.com`n`n"
$CredOut = $CredInput | git credential fill 2>$null
if ($CredOut -match "password=([^\r\n]+)") {
    $Headers["Authorization"] = "Bearer $($Matches[1])"
}

if ($CheckAll) {
    Write-Host "=== NATIVE .NET GITHUB FLEET AUDIT ($User) ===" -ForegroundColor Cyan
    $Repos = Invoke-RestMethod -Uri "https://github.com" -Headers $Headers
    foreach ($R in $Repos) {
        $Runs = Invoke-RestMethod -Uri "https://github.com" -Headers $Headers -ErrorAction SilentlyContinue
        $Latest = $Runs.workflow_runs | Select-Object -First 1
        $CiState = if ($Latest) { "$($Latest.name): $($Latest.conclusion ?? $Latest.status)" } else { "No CI runs" }
        $Site = if ($R.has_pages) { "https://$User.github.io/$($R.name)/" } else { "Disabled" }
        Write-Host ("  {0,-34} | CI: {1,-28} | Web: {2}" -f $R.name, $CiState, $Site) -ForegroundColor Green
    }
}

if ($DownloadLatestRelease) {
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $Rel = Invoke-RestMethod -Uri "https://github.com" -Headers $Headers
    foreach ($Asset in $Rel.assets) {
        $Dest = Join-Path $OutDir $Asset.name
        Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $Dest
        Write-Host "[Downloaded] $($Asset.name) -> $Dest" -ForegroundColor Green
    }
}

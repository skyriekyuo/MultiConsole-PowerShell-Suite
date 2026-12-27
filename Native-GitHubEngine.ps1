param(
    [string]$User = "skyriekyuo",
    [switch]$CheckAll,
    [switch]$DownloadLatestRelease,
    [string]$TargetRepo = "MultiConsole-PowerShell-Suite",
    [string]$OutDir = "$env:USERPROFILE\Downloads\OmniConsole-Releases"
)

$ApiBase = "https://" + "github.com"
$Headers = @{ "User-Agent" = "OmniConsole-Native-PowerShell"; "Accept" = "application/vnd.github+json" }

$CredText = ("protocol=https`nhost=github.com`n`n" | git credential fill 2>$null) -join "`n"
if ($CredText -match "password=([^\r\n]+)") {
    $Headers["Authorization"] = "Bearer $($Matches[1])"
}

if ($CheckAll) {
    Write-Host "=== NATIVE .NET GITHUB FLEET AUDIT ($User) ===" -ForegroundColor Cyan
    $Repos = Invoke-RestMethod -Uri "$ApiBase/users/$User/repos?per_page=100" -Headers $Headers
    foreach ($R in $Repos) {
        $Runs = Invoke-RestMethod -Uri "$ApiBase/repos/$User/$($R.name)/actions/runs?per_page=1" -Headers $Headers -ErrorAction SilentlyContinue
        $Latest = $Runs.workflow_runs | Select-Object -First 1
        $CiState = if ($Latest) { "$($Latest.name): $(if ($Latest.conclusion) { $Latest.conclusion } else { $Latest.status })" } else { "No CI runs" }
        $Site = if ($R.has_pages) { "https://$User.github.io/$($R.name)/" } else { "Disabled" }
        Write-Host ("  {0,-34} | CI: {1,-28} | Web: {2}" -f $R.name, $CiState, $Site) -ForegroundColor Green
    }
}

if ($DownloadLatestRelease) {
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $Rel = Invoke-RestMethod -Uri "$ApiBase/repos/$User/$TargetRepo/releases/latest" -Headers $Headers
    foreach ($Asset in $Rel.assets) {
        $Dest = Join-Path $OutDir $Asset.name
        Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $Dest
        Write-Host "[Downloaded] $($Asset.name) -> $Dest" -ForegroundColor Green
    }
}



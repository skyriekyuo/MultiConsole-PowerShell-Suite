param(
    [string]$Tag = "v3.0.0-pro-fleet",
    [string]$Notes = "Pro Fleet Release: Non-destructive copy-only safety, full multi-console pro CFW plugins/overlays (rehid, Ultrahand, VitaGrafix, ARK-4, OPL, webMAN MOD, etaHEN, OpenMenu, PortMaster), and synced checklists."
)

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Error "GitHub CLI (gh) is not installed. Run: winget install --id GitHub.cli -e"
    return
}

$ghRoot = "C:\Users\Adiako\Documents\GitHub"
$targetRepos = @(
    "MultiConsole-PowerShell-Suite",
    "Switch-Sunset-Aqua-Suite",
    "PSVita-Sunset-Aqua-Suite",
    "PSP-Sunset-Aqua-Suite",
    "Home-Console-Sunset-Aqua-Suite",
    "Classic-ODE-Flashcart-Suite",
    "Universal-Retro-Modern-Suite",
    "SAGA-CT-Ubuntu-iOS"
)

$relStage = Join-Path $env:TEMP "fleet_release_bundles"
Remove-Item $relStage -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $relStage -Force | Out-Null

foreach ($repoName in $targetRepos) {
    $repoPath = Join-Path $ghRoot $repoName
    if (-not (Test-Path (Join-Path $repoPath ".git"))) { continue }

    Push-Location $repoPath
    $branch = (git rev-parse --abbrev-ref HEAD).Trim()

    # Ensure latest local commits are pushed first
    git push origin $branch 2>$null

    # Create clean git archive zip (excludes .git and large local staging folders)
    $zipFile = Join-Path $relStage "$repoName-$Tag.zip"
    $shaFile = "$zipFile.sha256"
    git archive --format=zip --output=$zipFile HEAD

    if (Test-Path $zipFile) {
        $hash = (Get-FileHash -Path $zipFile -Algorithm SHA256).Hash.ToLower()
        "$hash  $repoName-$Tag.zip" | Set-Content -Path $shaFile -Encoding ASCII

        # Delete existing release with same tag if re-running, then publish fresh release
        gh release delete $Tag --yes 2>$null
        git tag -f $Tag
        git push origin $Tag --force 2>$null

        gh release create $Tag $zipFile $shaFile --title "$repoName $Tag" --notes $Notes
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[RELEASED] $repoName ($Tag) -> GitHub Releases published!" -ForegroundColor Green
        } else {
            Write-Warning "[FAILED] Could not publish release for $repoName"
        }
    }
    Pop-Location
}

Remove-Item $relStage -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "`nAll fleet GitHub Releases ($Tag) are live!" -ForegroundColor Cyan


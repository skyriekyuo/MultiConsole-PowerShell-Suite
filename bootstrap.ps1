Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
foreach ($Pkg in @("Git.Git", "GitHub.cli", "GitHub.GitLFS")) {
    winget install --id $Pkg -e --source winget --accept-package-agreements --accept-source-agreements 2>$null
}
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
if (!(gh auth status 2>$null)) { gh auth login -p https -w }
gh auth setup-git

$Root = "$env:USERPROFILE\Documents\GitHub"
New-Item -ItemType Directory -Force -Path $Root | Out-Null
gh repo list skyriekyuo --limit 100 --json name,nameWithOwner | ConvertFrom-Json | ForEach-Object {
    $Dest = Join-Path $Root $_.name
    if (!(Test-Path $Dest)) { gh repo clone $_.nameWithOwner $Dest } else { git -C $Dest pull --rebase 2>$null }
}

$Suite = Join-Path $Root "MultiConsole-PowerShell-Suite"
$ProfileDir = Split-Path $PROFILE
New-Item -ItemType Directory -Force -Path $ProfileDir | Out-Null
@"
Set-Alias -Name console -Value "$Suite\Console-Toolkit.ps1"
function angel  { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-ExecutionPolicy Bypass -File "$Suite\Angel-Watch.ps1"' }
function daemon { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-ExecutionPolicy Bypass -File "$Suite\Daemon-Worker.ps1"' }
function both   { angel; daemon }
function banish { Get-Process powershell | Where-Object { `$_.Id -ne `$PID } | Stop-Process -Force }
"@ | Set-Content -Path $PROFILE -Encoding UTF8
Write-Host "[BOOTSTRAP COMPLETE] All skyriekyuo repos cloned & 'console', 'angel', 'daemon', 'both', 'banish' active!" -ForegroundColor Green

# Ensure OmniConsole module (including fastload, stream, update, and ingest) auto-loads in PowerShell
$modPath = Join-Path $PSScriptRoot "OmniConsole.psm1"
if ((Test-Path $modPath) -and ($PROFILE)) {
    $profDir = Split-Path $PROFILE -Parent
    if (-not (Test-Path $profDir)) { New-Item -ItemType Directory -Path $profDir -Force | Out-Null }
    if (-not (Test-Path $PROFILE)) { New-Item -ItemType File -Path $PROFILE -Force | Out-Null }
    if ((Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue) -notmatch "OmniConsole\.psm1") {
        Add-Content -Path $PROFILE -Value "`nImport-Module `"$modPath`" -Force" -Encoding UTF8
    }
}


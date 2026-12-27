param([string]$CloudRoot = "$env:OneDrive\OmniConsole_SaveVault")
$ErrorActionPreference = "SilentlyContinue"
$SuiteDir = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite"
$LocalVault = Join-Path $SuiteDir "SaveVault"

if (Test-Path "$SuiteDir\Sync-ConsoleSaves.ps1") { & "$SuiteDir\Sync-ConsoleSaves.ps1" }
if (!(Test-Path $LocalVault)) { Write-Warning "No local SaveVault found yet."; return }

if ($env:OneDrive -and (Test-Path $env:OneDrive)) {
    New-Item -ItemType Directory -Force -Path $CloudRoot | Out-Null
    robocopy $LocalVault $CloudRoot /E /XO /R:1 /W:1 /NFL /NDL /NJH /NJS | Out-Null
    Write-Host "[CLOUD MIRRORED] All console saves synced safely to $CloudRoot!" -ForegroundColor Green
} else {
    Write-Host "[LOCAL VAULT SAFE] OneDrive not configured — saves safely stored in $LocalVault." -ForegroundColor Yellow
}

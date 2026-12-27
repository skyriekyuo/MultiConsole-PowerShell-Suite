$ModuleRoot = $PSScriptRoot
function Start-OmniHub          { & "$ModuleRoot\Omni-Hub.ps1" @args }
function Start-ConsoleCenter    { & "$ModuleRoot\Console-Toolkit.ps1" @args }
function Start-ExtendedDevices  { & "$ModuleRoot\Extended-Devices.ps1" @args }
function Start-ZeroDataStream   { & "$ModuleRoot\ZeroData-Universal-Streamer.ps1" @args }
function Send-3dsFbiDirect      { & "$ModuleRoot\Send-3dsFbiZeroData.ps1" @args }
function Invoke-FleetSync       { & "$ModuleRoot\Fleet-Orchestrator.ps1" @args }
function Repair-GitHubFleet     { & "$ModuleRoot\SelfHeal-AllRepos.ps1" @args }
function Test-FleetHealth       { & "$ModuleRoot\Heal-GitHubFleet.ps1" @args }
function Backup-OfflineVault    { & "$ModuleRoot\Backup-ReposVault.ps1" @args }
function Start-AngelWatch       { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-ExecutionPolicy Bypass -File `"$ModuleRoot\Angel-Watch.ps1`"" }
function Start-DaemonWorker     { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-ExecutionPolicy Bypass -File `"$ModuleRoot\Daemon-Worker.ps1`"" }

Export-ModuleMember -Function Start-OmniHub, Start-ConsoleCenter, Start-ExtendedDevices, Start-ZeroDataStream, Send-3dsFbiDirect, Invoke-FleetSync, Repair-GitHubFleet, Test-FleetHealth, Backup-OfflineVault, Start-AngelWatch, Start-DaemonWorker

function Invoke-OmniAutoIngest {
    param(
        [string]$Platform = "All",
        [string]$SdDrive = "D:",
        [switch]$Watch
    )
    $script = Join-Path $PSScriptRoot "scripts\Auto-IngestAllConsoles.ps1"
    if ($Watch) {
        & $script -Platform $Platform -SdDrive $SdDrive -Watch
    } else {
        & $script -Platform $Platform -SdDrive $SdDrive
    }
}
Set-Alias -Name ingest -Value Invoke-OmniAutoIngest
Export-ModuleMember -Function * -Alias *

function Get-Missing3DSTitles {
    param([switch]$CopyNames)
    $checklist = Join-Path $PSScriptRoot "MISSING_3DS_TITLES.md"
    if (-not (Test-Path $checklist)) { Write-Warning "Checklist not found at $checklist"; return }

    Get-Content $checklist | Where-Object { $_ -match "^## |^\- \[ \]" } | ForEach-Object {
        if ($_ -match "^## ") { Write-Host "`n$_" -ForegroundColor Cyan }
        else { Write-Host "  $_" }
    }

    if ($CopyNames) {
        $names = Get-Content $checklist | Where-Object { $_ -match "^\- \[ \]" } | ForEach-Object {
            ($_ -replace "^\- \[ \]\s*", "" -replace "\s*\([0-9A-Fa-f]{16}\).*$", "").Trim()
        }
        $names | Set-Clipboard
        Write-Host "`nCopied $($names.Count) remaining game names to clipboard!" -ForegroundColor Green
    }
}
Set-Alias -Name list-missing -Value Get-Missing3DSTitles
Export-ModuleMember -Function * -Alias *


function Publish-FleetReleases {
    param(
        [string]$Tag = "v3.0.0-pro-fleet",
        [string]$Notes = "Pro Fleet Release: Non-destructive safety and full multi-console pro CFW plugins/overlays."
    )
    & (Join-Path $PSScriptRoot "scripts\Publish-FleetReleases.ps1") -Tag $Tag -Notes $Notes
}
Set-Alias -Name publish-releases -Value Publish-FleetReleases
Export-ModuleMember -Function * -Alias *


function Start-OmniQRServer {
    param([string]$Folder = "$HOME\Downloads", [int]$Port = 8080)
    & (Join-Path $PSScriptRoot "scripts\Serve-ConsoleHub.ps1") -Folder $Folder -Port $Port
}
Set-Alias -Name qr-serve -Value Start-OmniQRServer
Export-ModuleMember -Function * -Alias *

function Invoke-SaveSync {
    param([string]$InputSave = "", [string]$Mode = "BackupEmulators")
    & (Join-Path $PSScriptRoot "scripts\Convert-ConsoleSaves.ps1") -InputSave $InputSave -Mode $Mode
}
function Invoke-VerifyRoms {
    param([string]$Folder = "$HOME\Downloads")
    & (Join-Path $PSScriptRoot "scripts\Verify-RomHashes.ps1") -Folder $Folder
}
function Start-3DSWirelessStream {
    $exe = Get-ChildItem "$HOME\ConsoleTools\Snickerstream" -Filter "Snickerstream*.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($exe) { Start-Process $exe.FullName } else { Write-Warning "Snickerstream executable not found in $HOME\ConsoleTools\Snickerstream" }
}
function Start-SagaMobileHub {
    $srv = "C:\Users\Adiako\Documents\GitHub\SAGA-CT-Ubuntu-iOS\saga_ubuntu_server.py"
    if (Test-Path $srv) { python $srv } else { Write-Warning "saga_ubuntu_server.py not found." }
}

Set-Alias -Name save-sync   -Value Invoke-SaveSync
Set-Alias -Name verify-roms -Value Invoke-VerifyRoms
Set-Alias -Name stream-3ds  -Value Start-3DSWirelessStream
Set-Alias -Name saga-hub    -Value Start-SagaMobileHub
Export-ModuleMember -Function * -Alias *

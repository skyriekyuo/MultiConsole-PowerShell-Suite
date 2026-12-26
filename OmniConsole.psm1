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

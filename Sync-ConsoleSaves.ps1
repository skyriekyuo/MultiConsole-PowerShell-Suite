param([ValidateSet("Backup","Restore")][string]$Action="Backup",[string]$VaultDir="$env:USERPROFILE\Documents\Console-Save-Vault")
$ErrorActionPreference = "SilentlyContinue"
New-Item -ItemType Directory -Force -Path "$VaultDir\3DS","$VaultDir\Switch","$VaultDir\PSP_Vita" | Out-Null
Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq "Removable" } | ForEach-Object {
    $D = "$($_.DriveLetter):\"
    if ($Action -eq "Backup") {
        if (Test-Path "${D}3ds\Checkpoint\saves") { Copy-Item "${D}3ds\Checkpoint\saves\*" "$VaultDir\3DS\" -Recurse -Force }
        if (Test-Path "${D}JKSV") { Copy-Item "${D}JKSV\*" "$VaultDir\Switch\" -Recurse -Force }
        if (Test-Path "${D}PSP\SAVEDATA") { Copy-Item "${D}PSP\SAVEDATA\*" "$VaultDir\PSP_Vita\" -Recurse -Force }
    } else {
        if (Test-Path "${D}3ds\Checkpoint\saves") { Copy-Item "$VaultDir\3DS\*" "${D}3ds\Checkpoint\saves\" -Recurse -Force }
        if (Test-Path "${D}JKSV") { Copy-Item "$VaultDir\Switch\*" "${D}JKSV\" -Recurse -Force }
        if (Test-Path "${D}PSP\SAVEDATA") { Copy-Item "$VaultDir\PSP\SAVEDATA\*" "${D}PSP\SAVEDATA\" -Recurse -Force }
    }
}
Write-Host "[Save Vault] $Action complete ($VaultDir)" -ForegroundColor Cyan

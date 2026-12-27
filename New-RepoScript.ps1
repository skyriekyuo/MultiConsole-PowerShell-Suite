param([Parameter(Mandatory=$true)][string]$Name,[string]$Repo="MultiConsole-PowerShell-Suite",[string]$Description="Custom console automation script")
$TargetDir = Join-Path "$env:USERPROFILE\Documents\GitHub" $Repo
if (!(Test-Path $TargetDir)) { Write-Warning "Repo $Repo not found"; return }
$FileName = if ($Name -match "\.ps1$") { $Name } else { "$Name.ps1" }
$FullPath = Join-Path $TargetDir $FileName
$Content = "<#`r`n.SYNOPSIS`r`n    $Description`r`n.NOTES`r`n    Author: skyriekyuo | License: MIT`r`n#>`r`nparam([string]`$TargetIP=`"`",[switch]`$DryRun)`r`nWrite-Host `"[Running $FileName] $Description`" -ForegroundColor Cyan"
Set-Content -Path $FullPath -Value $Content -Encoding UTF8
Write-Host "[CREATED] $FullPath" -ForegroundColor Green

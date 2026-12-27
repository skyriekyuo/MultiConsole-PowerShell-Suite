param([string]$Platform = "Auto")
$SuiteDir = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite"
& "$SuiteDir\Fast-BatchLoader.ps1" -Platform $Platform
Add-Type -AssemblyName System.Windows.Forms
$Notify = New-Object System.Windows.Forms.NotifyIcon
$Notify.Icon = [System.Drawing.SystemIcons]::Information
$Notify.BalloonTipTitle = "OmniConsole FastLoad Complete!"
$Notify.BalloonTipText  = "All games installed and SD/USB cleaned. Safe to eject!"
$Notify.Visible = $true
$Notify.ShowBalloonTip(8000)
Start-Sleep -Seconds 9
$Notify.Dispose()

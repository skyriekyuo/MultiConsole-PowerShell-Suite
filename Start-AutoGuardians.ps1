$Suite = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite"
Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-ExecutionPolicy Bypass -File `"$Suite\Angel-Watch.ps1`""
Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-ExecutionPolicy Bypass -File `"$Suite\Daemon-Worker.ps1`""

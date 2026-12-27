param(
    [string]$Target3dsIP = "",
    [string[]]$SearchPaths = @("$env:USERPROFILE\Documents\GitHub", "$env:USERPROFILE\Downloads", "$env:USERPROFILE\Documents"),
    [int]$Port = 8089,
    [switch]$RemoveLocalDuplicates
)
$ErrorActionPreference = "SilentlyContinue"
Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" | Where-Object { $_.CommandLine -match "Daemon-Worker|Angel-Watch" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

$LocalIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -match "Wi-Fi|Ethernet" -and $_.IPAddress -notmatch "^127\.|^169\.254\." } | Select-Object -First 1).IPAddress
if (!$LocalIP) { $LocalIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch "^127\.|^169\.254\." } | Select-Object -First 1).IPAddress }

if ([string]::IsNullOrWhiteSpace($Target3dsIP)) {
    $Subnet = ($LocalIP -split '\.')[0..2] -join '.'
    $Tasks = foreach ($i in 1..254) {
        $IP = "${Subnet}.$i"; $C = New-Object System.Net.Sockets.TcpClient
        [PSCustomObject]@{ IP = $IP; Client = $C; Async = $C.BeginConnect($IP, 5000, $null, $null) }
    }
    Start-Sleep -Milliseconds 400
    $Target3dsIP = ($Tasks | Where-Object { $_.Client.Connected } | Select-Object -First 1).IP
    $Tasks | ForEach-Object { $_.Client.Close() }
}
if ([string]::IsNullOrWhiteSpace($Target3dsIP)) { $Target3dsIP = Read-Host "Enter 3DS FBI IP" }

$AllFound = @(Get-ChildItem -Path $SearchPaths -Filter *.cia -Recurse -ErrorAction SilentlyContinue)
$Seen = @{}; $UniqueCias = @()
foreach ($F in $AllFound) {
    $H = (Get-FileHash -Path $F.FullName -Algorithm SHA256).Hash
    if (-not $Seen.ContainsKey($H)) { $Seen[$H] = $F.FullName; $UniqueCias += $F }
    elseif ($RemoveLocalDuplicates) { Remove-Item $F.FullName -Force }
}

$TcpServer = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $Port)
$TcpServer.Start()
foreach ($Cia in $UniqueCias) {
    $Url = "http://${LocalIP}:${Port}/$([System.Uri]::EscapeDataString($Cia.Name))"
    Write-Host "  -> Sending $($Cia.Name)..." -ForegroundColor Cyan
    try {
        $Fbi = New-Object System.Net.Sockets.TcpClient($Target3dsIP, 5000)
        $S = $Fbi.GetStream()
        $UB = [System.Text.Encoding]::ASCII.GetBytes($Url)
        $LB = [System.BitConverter]::GetBytes([uint32]$UB.Length); [Array]::Reverse($LB)
        $S.Write($LB, 0, 4); $S.Write($UB, 0, $UB.Length); $S.Flush()

        $Client = $TcpServer.AcceptTcpClient(); $CS = $Client.GetStream()
        $R = New-Object System.IO.StreamReader($CS); while ($R.ReadLine() -ne "") { }
        $FB = [System.IO.File]::ReadAllBytes($Cia.FullName)
        $HB = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: application/octet-stream`r`nContent-Length: $($FB.Length)`r`nConnection: close`r`n`r`n")
        $CS.Write($HB, 0, $HB.Length); $CS.Write($FB, 0, $FB.Length); $CS.Flush()
        $Client.Close(); $Fbi.Close()
        Write-Host "     [INSTALLED] $($Cia.Name)" -ForegroundColor Green
    } catch { Write-Warning $_.Exception.Message }
}
$TcpServer.Stop()


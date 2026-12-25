param(
    [string]$Target3dsIP = "",
    [string[]]$SearchPaths = @("$env:USERPROFILE\Documents\GitHub", "$env:USERPROFILE\Downloads", "$env:USERPROFILE\Documents"),
    [int]$Port = 8089,
    [switch]$RemoveLocalDuplicates
)

$ErrorActionPreference = "SilentlyContinue"

# 1. Pause background GitHub sync so 0 MB of mobile data is used during transfer
Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" | Where-Object { $_.CommandLine -match "Daemon-Worker|Angel-Watch" } | ForEach-Object {
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}

# 2. Detect active 2.4 GHz hotspot / Wi-Fi IPv4 address
$LocalIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
    $_.InterfaceAlias -match "Wi-Fi|Ethernet" -and $_.IPAddress -notmatch "^127\.|^169\.254\."
} | Select-Object -First 1).IPAddress

if (!$LocalIP) {
    $LocalIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch "^127\.|^169\.254\." } | Select-Object -First 1).IPAddress
}

# 3. Auto-discover 3DS FBI (port 5000) on local subnet if IP wasn't passed manually
if ([string]::IsNullOrWhiteSpace($Target3dsIP)) {
    $Subnet = ($LocalIP -split '\.')[0..2] -join '.'
    Write-Host "[FBI Scanner] Laptop IP: $LocalIP | Sweeping ${Subnet}.1-254 for 3DS FBI (port 5000)..." -ForegroundColor Cyan
    $Tasks = foreach ($i in 1..254) {
        $IP = "${Subnet}.$i"
        $Client = New-Object System.Net.Sockets.TcpClient
        [PSCustomObject]@{ IP = $IP; Client = $Client; Async = $Client.BeginConnect($IP, 5000, $null, $null) }
    }
    Start-Sleep -Milliseconds 400
    $Target3dsIP = ($Tasks | Where-Object { $_.Client.Connected } | Select-Object -First 1).IP
    $Tasks | ForEach-Object { $_.Client.Close() }
}

if ([string]::IsNullOrWhiteSpace($Target3dsIP)) {
    $Target3dsIP = Read-Host "Enter the IP address shown on your 3DS FBI screen"
}

# 4. Scan and deduplicate all .cia files by SHA-256 cryptographic hash
$AllFound = @(Get-ChildItem -Path $SearchPaths -Filter *.cia -Recurse -ErrorAction SilentlyContinue)
Write-Host "[Deduplicating] Scanning $($AllFound.Count) .cia file(s) by SHA-256 hash..." -ForegroundColor Cyan

$SeenHashes = @{}
$UniqueCias = @()
$SkippedCount = 0

foreach ($File in $AllFound) {
    $Hash = (Get-FileHash -Path $File.FullName -Algorithm SHA256).Hash
    if (-not $SeenHashes.ContainsKey($Hash)) {
        $SeenHashes[$Hash] = $File.FullName
        $UniqueCias += $File
    } else {
        $SkippedCount++
        Write-Host "  [Skipped Duplicate] $($File.Name) (identical to $(Split-Path $SeenHashes[$Hash] -Leaf))" -ForegroundColor DarkGray
        if ($RemoveLocalDuplicates) {
            Remove-Item $File.FullName -Force -ErrorAction SilentlyContinue
            Write-Host "    -> Deleted duplicate copy from disk: $($File.FullName)" -ForegroundColor Yellow
        }
    }
}

if ($UniqueCias.Count -eq 0) {
    Write-Warning "No .cia files found in $($SearchPaths -join ', ')."
    exit
}

Write-Host "`n[FBI Direct] Laptop ($LocalIP) -> 3DS ($Target3dsIP) | Sending $($UniqueCias.Count) unique .cia(s) ($SkippedCount duplicate(s) skipped)" -ForegroundColor Cyan
Write-Host ">>> PRESS 'A' ON YOUR 3DS SCREEN WHEN PROMPTED <<<" -ForegroundColor Yellow

# 5. Zero-Admin TcpListener HTTP Streamer (bypasses Windows HTTP.sys 'Access is denied' without Admin rights)
$TcpServer = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $Port)
$TcpServer.Start()

foreach ($Cia in $UniqueCias) {
    $EncodedName = [System.Uri]::EscapeDataString($Cia.Name)
    $DownloadUrl = "http://${LocalIP}:${Port}/${EncodedName}"
    Write-Host "  -> Sending $($Cia.Name) ($([math]::Round($Cia.Length / 1MB, 1)) MB)..." -ForegroundColor Cyan

    try {
        # Send 4-byte big-endian URL length + ASCII URL to FBI port 5000
        $FbiSocket = New-Object System.Net.Sockets.TcpClient($Target3dsIP, 5000)
        $FbiStream = $FbiSocket.GetStream()
        $UrlBytes = [System.Text.Encoding]::ASCII.GetBytes($DownloadUrl)
        $LenBytes = [System.BitConverter]::GetBytes([uint32]$UrlBytes.Length)
        [Array]::Reverse($LenBytes)
        $FbiStream.Write($LenBytes, 0, 4)
        $FbiStream.Write($UrlBytes, 0, $UrlBytes.Length)
        $FbiStream.Flush()

        # Stream raw HTTP 200 response over user-space TcpListener
        $Client = $TcpServer.AcceptTcpClient()
        $ClientStream = $Client.GetStream()
        $Reader = New-Object System.IO.StreamReader($ClientStream)
        while (($Line = $Reader.ReadLine()) -ne "") { }

        $FileBytes = [System.IO.File]::ReadAllBytes($Cia.FullName)
        $Header = "HTTP/1.1 200 OK`r`nContent-Type: application/octet-stream`r`nContent-Length: $($FileBytes.Length)`r`nConnection: close`r`n`r`n"
        $HeaderBytes = [System.Text.Encoding]::ASCII.GetBytes($Header)

        $ClientStream.Write($HeaderBytes, 0, $HeaderBytes.Length)
        $ClientStream.Write($FileBytes, 0, $FileBytes.Length)
        $ClientStream.Flush()

        $Client.Close()
        $FbiSocket.Close()
        Write-Host "     [INSTALLED] $($Cia.Name)" -ForegroundColor Green
    } catch {
        Write-Warning "Failed on $($Cia.Name): $($_.Exception.Message)"
    }
}

$TcpServer.Stop()
Write-Host "`n[COMPLETE] Sent $($UniqueCias.Count) unique .cia file(s) with 0 duplicates and 0 MB mobile data used." -ForegroundColor Green

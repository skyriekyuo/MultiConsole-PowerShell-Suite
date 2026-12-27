param(
    [ValidateSet("Auto","3DS-FBI","3DS-FTP","Switch-HTTP","Vita-FTP","PS4-GoldHEN")]
    [string]$Mode = "Auto",
    [string]$TargetIP = "",
    [string[]]$SearchPaths = @("$env:USERPROFILE\Documents\GitHub", "$env:USERPROFILE\Downloads", "$env:USERPROFILE\Documents"),
    [int]$HttpPort = 8090,
    [switch]$RemoveLocalDuplicates
)

$ErrorActionPreference = "SilentlyContinue"

Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" | Where-Object { $_.CommandLine -match "Daemon-Worker|Angel-Watch" } | ForEach-Object {
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}

function Get-LanIP {
    $Ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
        $_.InterfaceAlias -match "Wi-Fi|Ethernet" -and $_.IPAddress -notmatch "^127\.|^169\.254\."
    } | Select-Object -First 1).IPAddress
    if (!$Ip) {
        $Ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch "^127\.|^169\.254\." } | Select-Object -First 1).IPAddress
    }
    return $Ip
}

function Get-DeduplicatedFiles([string[]]$Extensions) {
    $Found = @(Get-ChildItem -Path $SearchPaths -Include $Extensions -Recurse -File -ErrorAction SilentlyContinue)
    $Seen = @{}
    $Unique = @()
    $Dupes = 0
    foreach ($F in $Found) {
        $Hash = (Get-FileHash -Path $F.FullName -Algorithm SHA256).Hash
        if (-not $Seen.ContainsKey($Hash)) {
            $Seen[$Hash] = $F.FullName
            $Unique += $F
        } else {
            $Dupes++
            if ($RemoveLocalDuplicates) { Remove-Item $F.FullName -Force -ErrorAction SilentlyContinue }
        }
    }
    Write-Host "[Deduplicator] $($Unique.Count) unique file(s) ready ($Dupes duplicate(s) skipped)." -ForegroundColor Cyan
    return $Unique
}

function Send-FtpBinary($LocalFile, $RemoteUrl) {
    $Req = [System.Net.FtpWebRequest]::Create($RemoteUrl)
    $Req.Method = [System.Net.WebRequestMethods+Ftp]::UploadFile
    $Req.UseBinary = $true
    $Bytes = [System.IO.File]::ReadAllBytes($LocalFile)
    $Req.ContentLength = $Bytes.Length
    $Stream = $Req.GetRequestStream()
    $Stream.Write($Bytes, 0, $Bytes.Length)
    $Stream.Close()
}

function Start-ZeroAdminHttpServer($Files, $ListenPort) {
    $LocalIP = Get-LanIP
    $FileMap = @{}
    foreach ($F in $Files) { $FileMap[$F.Name] = $F.FullName }

    $Listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $ListenPort)
    $Listener.Start()
    Write-Host "`n[Zero-Admin LAN Server] Live at http://${LocalIP}:${ListenPort}/ (0 MB mobile data used)" -ForegroundColor Green
    Write-Host "  -> Open that URL in Switch DBI (Install from HTTP), 3DS, or Vita browser. Press Ctrl+C to stop." -ForegroundColor Yellow

    try {
        while ($true) {
            $Client = $Listener.AcceptTcpClient()
            $Stream = $Client.GetStream()
            $Reader = New-Object System.IO.StreamReader($Stream)
            $RequestLine = $Reader.ReadLine()
            while (($Line = $Reader.ReadLine()) -ne "" -and $null -ne $Line) { }

            if ($RequestLine -match "^GET\s+/([^\s]*)") {
                $ReqPath = [System.Uri]::UnescapeDataString($Matches[1])
                if ([string]::IsNullOrEmpty($ReqPath)) {
                    $Links = ($FileMap.Keys | Sort-Object | ForEach-Object {
                        $Enc = [System.Uri]::EscapeDataString($_)
                        "<li><a href='/$Enc'>$_</a></li>"
                    }) -join "`n"
                    $Html = [System.Text.Encoding]::UTF8.GetBytes("<html><body><h2>Zero-Data Console Server</h2><ul>$Links</ul></body></html>")
                    $Hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: text/html`r`nContent-Length: $($Html.Length)`r`nConnection: close`r`n`r`n")
                    $Stream.Write($Hdr, 0, $Hdr.Length)
                    $Stream.Write($Html, 0, $Html.Length)
                } elseif ($FileMap.ContainsKey($ReqPath)) {
                    $FullPath = $FileMap[$ReqPath]
                    Write-Host "  -> Streaming $ReqPath to console..." -ForegroundColor Cyan
                    $Bytes = [System.IO.File]::ReadAllBytes($FullPath)
                    $Hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: application/octet-stream`r`nContent-Length: $($Bytes.Length)`r`nConnection: close`r`n`r`n")
                    $Stream.Write($Hdr, 0, $Hdr.Length)
                    $Stream.Write($Bytes, 0, $Bytes.Length)
                }
            }
            $Stream.Flush()
            $Client.Close()
        }
    } finally {
        $Listener.Stop()
    }
}

$LocalIP = Get-LanIP
$Subnet = ($LocalIP -split '\.')[0..2] -join '.'

if ($Mode -eq "Auto") {
    Write-Host "[Auto-Detect] Host LAN IP: $LocalIP | Scanning ${Subnet}.1-254..." -ForegroundColor Cyan
    $Ports = @(5000, 6000, 1337, 2121)
    $Tasks = foreach ($i in 1..254) {
        $IP = "${Subnet}.$i"
        foreach ($P in $Ports) {
            $C = New-Object System.Net.Sockets.TcpClient
            [PSCustomObject]@{ IP = $IP; Port = $P; Client = $C; Async = $C.BeginConnect($IP, $P, $null, $null) }
        }
    }
    Start-Sleep -Milliseconds 350
    $Hit = $Tasks | Where-Object { $_.Client.Connected } | Select-Object -First 1
    $Tasks | ForEach-Object { $_.Client.Close() }

    if ($Hit) {
        $TargetIP = $Hit.IP
        $Mode = switch ($Hit.Port) {
            5000 { "3DS-FBI" }
            6000 { "Switch-HTTP" }
            1337 { "Vita-FTP" }
            2121 { "PS4-GoldHEN" }
        }
        Write-Host "[Matched] Detected $Mode at $TargetIP" -ForegroundColor Green
    } else {
        Write-Host "[Fallback] Starting universal zero-admin HTTP server on port $HttpPort..." -ForegroundColor Yellow
        $Mode = "Switch-HTTP"
    }
}

switch ($Mode) {
    "3DS-FBI" {
        & "$PSScriptRoot\Send-3dsFbiZeroData.ps1" -Target3dsIP $TargetIP -SearchPaths $SearchPaths -RemoveLocalDuplicates:$RemoveLocalDuplicates
    }
    "3DS-FTP" {
        if (!$TargetIP) { $TargetIP = Read-Host "Enter 3DS ftpd IP" }
        $Files = Get-DeduplicatedFiles @("*.gm9","*.c","*.3dsx","*.nds","*.gba")
        foreach ($F in $Files) {
            $Dir = switch ($F.Extension) {
                ".gm9"  { "gm9/scripts" }
                ".c"    { "3ds/PKSM/scripts/universal" }
                ".3dsx" { "3ds" }
                ".nds"  { "roms/nds" }
                ".gba"  { "roms/gba" }
            }
            Send-FtpBinary $F.FullName "ftp://${TargetIP}:5000/${Dir}/$($F.Name)"
            Write-Host "  [3DS FTP] Sent $($F.Name) -> /$Dir/" -ForegroundColor Green
        }
    }
    "Switch-HTTP" {
        $Files = Get-DeduplicatedFiles @("*.nsp","*.nsz","*.xci","*.nro","*.cia","*.vpk","*.pkg")
        Start-ZeroAdminHttpServer $Files $HttpPort
    }
    "Vita-FTP" {
        if (!$TargetIP) { $TargetIP = Read-Host "Enter PS Vita VitaShell IP" }
        $Files = Get-DeduplicatedFiles @("*.vpk","*.psp","*.cso")
        foreach ($F in $Files) {
            Send-FtpBinary $F.FullName "ftp://${TargetIP}:1337/ux0:/vpk/$($F.Name)"
            Write-Host "  [Vita FTP] Sent $($F.Name) -> ux0:/vpk/" -ForegroundColor Green
        }
    }
    "PS4-GoldHEN" {
        if (!$TargetIP) { $TargetIP = Read-Host "Enter PS4 GoldHEN IP" }
        $Files = Get-DeduplicatedFiles @("*.pkg","*.bin")
        foreach ($F in $Files) {
            if ($F.Extension -eq ".pkg") {
                Send-FtpBinary $F.FullName "ftp://${TargetIP}:2121/data/pkg/$($F.Name)"
                Write-Host "  [PS4 FTP] Sent $($F.Name) -> /data/pkg/" -ForegroundColor Green
            }
        }
    }
}


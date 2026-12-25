param(
    [string]$Workspace = "$env:USERPROFILE\Documents\GitHub",
    [string]$XboxIP = "",
    [string]$XboxUser = "admin",
    [string]$XboxPass = "",
    [string]$UsbDrive = "",
    [switch]$AutoDiscover,
    [switch]$StartHttpServer,
    [int]$HttpPort = 8080
)

$ErrorActionPreference = "SilentlyContinue"

function Test-ConsolePort($IP, $Port) {
    $Tcp = New-Object System.Net.Sockets.TcpClient
    $Async = $Tcp.BeginConnect($IP, $Port, $null, $null)
    if ($Async.AsyncWaitHandle.WaitOne(75, $false) -and $Tcp.Connected) { $Tcp.Close(); return $true }
    $Tcp.Close(); return $false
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

# Feature 1: Unlock External USB/NVMe Drive for Xbox Series X|S Dev Mode
if ($UsbDrive -ne "") {
    $DriveRoot = "$($UsbDrive.TrimEnd(':')):\"
    if (Test-Path $DriveRoot) {
        Write-Host "[Xbox USB] Unlocking full UWP read/write permissions on $DriveRoot..." -ForegroundColor Cyan
        icacls $DriveRoot /grant "*S-1-15-2-1:(OI)(CI)F" /T /C /Q
    }
}

# Feature 2: Zero-Config Subnet Scan (Finds Switch:6000, 3DS:5000, Vita:1337, PS3/WiiU/360:21, Xbox:11443)
if ($AutoDiscover) {
    $LocalIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -match "^192\.168\.|^10\." } | Select-Object -First 1).IPAddress
    $Subnet = ($LocalIP -split '\.')[0..2] -join '.'
    Write-Host "[Scan] Sweeping ${Subnet}.1-254 for live consoles..." -ForegroundColor Cyan
    1..254 | ForEach-Object {
        $IP = "${Subnet}.$_"
        if (Test-ConsolePort $IP 6000)  { Write-Host "  -> Nintendo Switch (DBI) live at $IP`:6000" -ForegroundColor Green }
        if (Test-ConsolePort $IP 5000)  { Write-Host "  -> Nintendo 3DS (ftpd) live at $IP`:5000" -ForegroundColor Green }
        if (Test-ConsolePort $IP 1337)  { Write-Host "  -> PS Vita (VitaShell) live at $IP`:1337" -ForegroundColor Green }
        if (Test-ConsolePort $IP 11443) { Write-Host "  -> Xbox Series X|S Dev Mode live at $IP`:11443" -ForegroundColor Green }
    }
}

# Feature 3: Instant Local HTTP Server (Serve all repo ROMs/PKGs/NSPs over Wi-Fi to Switch DBI, Vita, or 3DS)
if ($StartHttpServer) {
    $LocalIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -match "^192\.168\.|^10\." } | Select-Object -First 1).IPAddress
    Write-Host "[HTTP Server] Serving $Workspace at http://${LocalIP}:${HttpPort}/ (Press Ctrl+C to stop)" -ForegroundColor Yellow
    $Listener = New-Object System.Net.HttpListener
    $Listener.Prefixes.Add("http://+:${HttpPort}/")
    $Listener.Start()
    while ($Listener.IsListening) {
        $Ctx = $Listener.GetContext()
        $RelPath = [System.Uri]::UnescapeDataString($Ctx.Request.Url.LocalPath.TrimStart('/'))
        $FullPath = Join-Path $Workspace $RelPath
        if (Test-Path $FullPath -PathType Container) {
            $Links = Get-ChildItem $FullPath | ForEach-Object {
                $Slash = if ($_.PSIsContainer) { "/" } else { "" }
                "<li><a href='$([System.Uri]::EscapeDataString($_.Name))$Slash'>$($_.Name)$Slash</a></li>"
            }
            $Html = [System.Text.Encoding]::UTF8.GetBytes("<html><body><h2>Console Repo Server</h2><ul>$($Links -join '')</ul></body></html>")
            $Ctx.Response.ContentType = "text/html"
            $Ctx.Response.OutputStream.Write($Html, 0, $Html.Length)
        } elseif (Test-Path $FullPath -PathType Leaf) {
            $Bytes = [System.IO.File]::ReadAllBytes($FullPath)
            $Ctx.Response.ContentLength64 = $Bytes.Length
            $Ctx.Response.OutputStream.Write($Bytes, 0, $Bytes.Length)
        }
        $Ctx.Response.Close()
    }
}

param(
    [string]$Workspace = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite",
    [string]$XboxIP = "",
    [string]$XboxUser = "admin",
    [string]$XboxPass = "",
    [string]$UsbDrive = "",
    [switch]$AutoDiscover,
    [switch]$FlashDrives,
    [switch]$StartHttpServer,
    [int]$HttpPort = 8080
)

$ErrorActionPreference = "SilentlyContinue"

function Get-PrimaryWiFiIP {
    $Adapter = Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
        $_.InterfaceAlias -match "Wi-Fi|Ethernet" -and $_.IPAddress -notmatch "^127\.|^169\.254\."
    } | Select-Object -First 1
    if (!$Adapter) {
        $Adapter = Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch "^127\.|^169\.254\." } | Select-Object -First 1
    }
    return $Adapter.IPAddress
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

# 1. Unlock External USB/NVMe Drive for Xbox Series X|S Dev Mode
if ($UsbDrive -ne "") {
    $DriveRoot = "$($UsbDrive.TrimEnd(':')):\"
    if (Test-Path $DriveRoot) {
        Write-Host "[Xbox USB] Granting full UWP permissions on $DriveRoot..." -ForegroundColor Cyan
        icacls $DriveRoot /grant "*S-1-15-2-1:(OI)(CI)F" /T /C /Q
    }
}

# 2. Deploy UWP Packages to Xbox Series X|S Dev Mode
if ($XboxIP -ne "") {
    add-type @"
    using System.Net;
    using System.Security.Cryptography.X509Certificates;
    public class TrustAllCertsPolicy : ICertificatePolicy {
        public bool CheckValidationResult(ServicePoint srvPoint, X509Certificate certificate, WebRequest request, int certificateProblem) { return true; }
    }
"@
    [System.Net.ServicePointManager]::CertificatePolicy = New-Object TrustAllCertsPolicy
    $Auth = [System.Convert]::ToBase64String([System.Text.Encoding]::ASCII.GetBytes("${XboxUser}:${XboxPass}"))
    $Headers = @{ Authorization = "Basic $Auth" }

    Get-ChildItem -Path $Workspace -Recurse -Include *.msix,*.msixbundle,*.appx,*.appxbundle | Where-Object { $_.Name -notlike "python-manager-*" -and $_.Directory.Name -ne "Dependencies" } | ForEach-Object {
        Write-Host "[Xbox] Deploying $($_.Name)..." -ForegroundColor Green
        $pkgName = [uri]::EscapeDataString($_.Name)
        $form = @{ package = Get-Item $_.FullName }
        $depDir = Join-Path $_.DirectoryName "Dependencies"
        if (Test-Path $depDir) {
            $i = 0
            Get-ChildItem -Path $depDir -Include *.appx,*.msix -File | ForEach-Object {
                $form["dependency$i"] = $_
                $i++
            }
        }
        Invoke-RestMethod -Uri "https://${XboxIP}:11443/api/app/packagemanager/package?package=$pkgName" -Method Post -Headers $Headers -Form $form -SkipCertificateCheck | Out-Null
    }
}

# 3. Auto-Copy Staged Files to Any Inserted SD Cards or USB Drives (3DS, Switch, PSP, Vita)
if ($FlashDrives) {
    Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq "Removable" } | ForEach-Object {
        $Drive = "$($_.DriveLetter):\"
        if (Test-Path "${Drive}Nintendo 3DS") {
            Copy-Item "$Workspace\3DS_SD\*" -Destination $Drive -Recurse -Force
            Write-Host "[3DS SD] Synced staged files to $Drive" -ForegroundColor Green
        }
        if (Test-Path "${Drive}Nintendo") {
            Copy-Item "$Workspace\Switch_SD\*" -Destination $Drive -Recurse -Force
            Write-Host "[Switch SD] Synced staged files to $Drive" -ForegroundColor Green
        }
        if (Test-Path "${Drive}PSP") {
            Copy-Item "$Workspace\PSP_ISO\*" -Destination "${Drive}ISO\" -Recurse -Force
            Write-Host "[PSP MS] Synced ISO/CSO files to ${Drive}ISO\" -ForegroundColor Green
        }
    }
}

# 4. Fast Parallel Async Subnet Scanner (~2 seconds for all 254 IPs)
if ($AutoDiscover) {
    $LocalIP = Get-PrimaryWiFiIP
    $Subnet = ($LocalIP -split '\.')[0..2] -join '.'
    Write-Host "[Fast Scan] Sweeping ${Subnet}.1-254 in parallel (Local IP: $LocalIP)..." -ForegroundColor Cyan

    $Ports = @(6000, 5000, 1337, 11443, 21)
    $Tasks = @()
    foreach ($i in 1..254) {
        $IP = "${Subnet}.$i"
        foreach ($Port in $Ports) {
            $Client = New-Object System.Net.Sockets.TcpClient
            $Tasks += [PSCustomObject]@{ IP = $IP; Port = $Port; Client = $Client; Async = $Client.BeginConnect($IP, $Port, $null, $null) }
        }
    }
    Start-Sleep -Milliseconds 350
    foreach ($T in $Tasks) {
        if ($T.Client.Connected) {
            switch ($T.Port) {
                6000  { Write-Host "  -> [Switch DBI] Live at $($T.IP):6000" -ForegroundColor Green }
                5000  { Write-Host "  -> [3DS ftpd] Live at $($T.IP):5000" -ForegroundColor Green }
                1337  { Write-Host "  -> [PS Vita] Live at $($T.IP):1337" -ForegroundColor Green }
                11443 { Write-Host "  -> [Xbox Series X|S Dev Mode] Live at $($T.IP):11443" -ForegroundColor Green }
                21    { Write-Host "  -> [FTP Console (PS3/WiiU/360)] Live at $($T.IP):21" -ForegroundColor Green }
            }
        }
        $T.Client.Close()
    }
    Write-Host "[Fast Scan] Complete." -ForegroundColor Cyan
}

# 5. Local Wi-Fi HTTP File Server (For Switch DBI HTTP Install / Vita / 3DS)
if ($StartHttpServer) {
    $LocalIP = Get-PrimaryWiFiIP
    Write-Host "[HTTP Server] Serving $Workspace at http://${LocalIP}:${HttpPort}/ (Ctrl+C to stop)" -ForegroundColor Yellow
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
            $Html = [System.Text.Encoding]::UTF8.GetBytes("<html><body><h2>MultiConsole Repo Server</h2><ul>$($Links -join '')</ul></body></html>")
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

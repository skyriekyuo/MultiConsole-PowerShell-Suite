param(
    [string]$Workspace = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite",
    [string]$XboxIP = "",
    [string]$XboxUser = "admin",
    [string]$XboxPass = "",
    [string]$UsbDrive = "",
    [string]$LaunchXboxApp = "",
    [switch]$RebootXbox,
    [switch]$FetchHomebrew,
    [switch]$BackupSaves,
    [string]$SwitchIP = "",
    [string]$3dsIP = "",
    [string]$VitaIP = "",
    [switch]$SetupPs2Smb,
    [switch]$AutoDiscover,
    [switch]$FlashDrives,
    [switch]$StartHttpServer,
    [int]$HttpPort = 8080,
    [switch]$PushGitHub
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

function Get-LatestReleaseAsset($Repo, $Pattern, $OutDir) {
    Write-Host "[Fetch] Checking latest $Repo..." -ForegroundColor Cyan
    $Rel = Invoke-RestMethod -Uri "https://github.com" -Headers @{ "User-Agent" = "PowerShell" }
    $Asset = $Rel.assets | Where-Object { $_.name -match $Pattern } | Select-Object -First 1
    if ($Asset) {
        $Dest = Join-Path $OutDir $Asset.name
        Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $Dest
        Write-Host "  -> Downloaded $($Asset.name)" -ForegroundColor Green
    }
}

function Download-FtpDirectory($FtpUrl, $LocalDir) {
    New-Item -ItemType Directory -Force -Path $LocalDir | Out-Null
    $ListReq = [System.Net.FtpWebRequest]::Create($FtpUrl)
    $ListReq.Method = [System.Net.WebRequestMethods+Ftp]::ListDirectory
    $Resp = $ListReq.GetResponse()
    $Reader = New-Object System.IO.StreamReader($Resp.GetResponseStream())
    $Items = ($Reader.ReadToEnd() -split "`r?`n") | Where-Object { $_ -ne "" }
    $Reader.Close(); $Resp.Close()

    foreach ($Item in $Items) {
        $FileUrl = "$($FtpUrl.TrimEnd('/'))/$Item"
        $LocalPath = Join-Path $LocalDir $Item
        try {
            $DlReq = [System.Net.FtpWebRequest]::Create($FileUrl)
            $DlReq.Method = [System.Net.WebRequestMethods+Ftp]::DownloadFile
            $DlReq.UseBinary = $true
            $DlResp = $DlReq.GetResponse()
            $InStream = $DlResp.GetResponseStream()
            $OutStream = [System.IO.File]::Create($LocalPath)
            $InStream.CopyTo($OutStream)
            $OutStream.Close(); $InStream.Close(); $DlResp.Close()
            Write-Host "  -> Saved $Item" -ForegroundColor Green
        } catch { }
    }
}

# MODULE 1: Automated Homebrew & Emulator Downloader (Xbox, Switch, 3DS, Vita)
if ($FetchHomebrew) {
    Write-Host "=== DOWNLOADING LATEST HOMEBREW & EMULATORS ===" -ForegroundColor Yellow
    Get-LatestReleaseAsset "DurangoFTP/DurangoFTP" "\.msixbundle$|\.appxbundle$" "$Workspace\Xbox_UWP"
    Get-LatestReleaseAsset "rashevskyv/dbi" "DBI\.nro$" "$Workspace\Switch_SD\switch"
    Get-LatestReleaseAsset "retronx-team/sys-clk" "sys-clk-.*\.zip$" "$Workspace\Switch_SD"
    Get-LatestReleaseAsset "mtheall/ftpd" "ftpd\.cia$" "$Workspace\3DS_SD\cias"
    Get-LatestReleaseAsset "FlagBrew/Checkpoint" "Checkpoint\.cia$" "$Workspace\3DS_SD\cias"
    Get-LatestReleaseAsset "TheOfficialFloW/VitaShell" "VitaShell\.vpk$" "$Workspace\Vita_VPK"
    Get-LatestReleaseAsset "SKGleba/VitaDeploy" "VitaDeploy\.vpk$" "$Workspace\Vita_VPK"
}

# MODULE 2: Xbox Series X|S Dev Mode (USB Unlock, Deploy, Remote App Launch, Reboot & Full Telemetry)
if ($UsbDrive -ne "") {
    $DriveRoot = "$($UsbDrive.TrimEnd(':')):\"
    if (Test-Path $DriveRoot) {
        Write-Host "[Xbox USB] Applying ALL APPLICATION PACKAGES permissions on $DriveRoot..." -ForegroundColor Cyan
        icacls $DriveRoot /grant "*S-1-15-2-1:(OI)(CI)F" /T /C /Q
    }
}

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
    $BaseUrl = "https://${XboxIP}:11443"

    Get-ChildItem -Path $Workspace -Recurse -Include *.msix,*.msixbundle,*.appx,*.appxbundle | ForEach-Object {
        Write-Host "[Xbox Deploy] Pushing $($_.Name)..." -ForegroundColor Green
        Invoke-RestMethod -Uri "$BaseUrl/api/app/packagemanager/package?package=$($_.Name)" -Method Post -Headers $Headers -Form @{ package = Get-Item $_.FullName } | Out-Null
    }

    if ($LaunchXboxApp -ne "") {
        $Pkgs = Invoke-RestMethod -Uri "$BaseUrl/api/app/packagemanager/packages" -Method Get -Headers $Headers
        $Target = $Pkgs.InstalledPackages | Where-Object { $_.Name -match $LaunchXboxApp -or $_.PackageFullName -match $LaunchXboxApp } | Select-Object -First 1
        if ($Target) {
            $AppId = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($Target.PackageRelativeId))
            $PkgName = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($Target.PackageFullName))
            Write-Host "[Xbox Launch] Starting $($Target.Name)..." -ForegroundColor Cyan
            Invoke-RestMethod -Uri "$BaseUrl/api/taskmanager/app?appid=$AppId&package=$PkgName" -Method Post -Headers $Headers | Out-Null
        }
    }

    $Perf = Invoke-RestMethod -Uri "$BaseUrl/api/resourcemanager/systemperf" -Method Get -Headers $Headers
    if ($Perf) {
        $FreeMB = [math]::Round($Perf.AvailablePages * 4 / 1024, 0)
        $TotalMB = [math]::Round($Perf.TotalPages * 4 / 1024, 0)
        Write-Host "[Xbox Telemetry] CPU: $($Perf.CpuLoad)% | Dev RAM Free: $FreeMB MB / $TotalMB MB" -ForegroundColor Magenta
    }

    if ($RebootXbox) {
        Write-Host "[Xbox Control] Rebooting Xbox Series X|S Dev Mode..." -ForegroundColor Yellow
        Invoke-RestMethod -Uri "$BaseUrl/api/control/restart" -Method Post -Headers $Headers | Out-Null
    }
}

# MODULE 3: Cross-Console Save Backup (3DS Checkpoint, Vita SaveData, Switch JKSV)
if ($BackupSaves) {
    $Stamp = Get-Date -Format "yyyy-MM-dd"
    if ($3dsIP -ne "") {
        Write-Host "[Save Backup] Pulling 3DS Checkpoint saves from $3dsIP..." -ForegroundColor Cyan
        Download-FtpDirectory "ftp://${3dsIP}:5000/3ds/Checkpoint/saves" "$Workspace\Saves_Backup\3DS_$Stamp"
    }
    if ($VitaIP -ne "") {
        Write-Host "[Save Backup] Pulling PS Vita savedata from $VitaIP..." -ForegroundColor Cyan
        Download-FtpDirectory "ftp://${VitaIP}:1337/ux0:/user/00/savedata" "$Workspace\Saves_Backup\Vita_$Stamp"
    }
    if ($SwitchIP -ne "") {
        Write-Host "[Save Backup] Pulling Switch JKSV saves from $SwitchIP..." -ForegroundColor Cyan
        Download-FtpDirectory "ftp://${SwitchIP}:5000/JKSV" "$Workspace\Saves_Backup\Switch_$Stamp"
    }
}

# MODULE 4: PS2 OPL SMB Network Share & Zero-Storage Streaming Setup
if ($SetupPs2Smb) {
    $Ps2Dir = "$Workspace\PS2_SMB"
    New-Item -ItemType Directory -Force -Path "$Ps2Dir\DVD", "$Ps2Dir\CD", "$Ps2Dir\ART", "$Ps2Dir\CFG", "$Ps2Dir\VMC" | Out-Null
    if (!(Get-SmbShare -Name "PS2SMB" -ErrorAction SilentlyContinue)) {
        New-SmbShare -Name "PS2SMB" -Path $Ps2Dir -FullAccess "Everyone" -ErrorAction SilentlyContinue | Out-Null
    }
    $LocalIP = Get-PrimaryWiFiIP
    Write-Host "[PS2 OPL SMB] Share 'PS2SMB' ready at \\$LocalIP\PS2SMB (Drop PS2 .iso files into $Ps2Dir\DVD)" -ForegroundColor Green
}

# MODULE 5: Fast Parallel Subnet Scanner & Local Wi-Fi HTTP Server
if ($AutoDiscover) {
    $LocalIP = Get-PrimaryWiFiIP
    $Subnet = ($LocalIP -split '\.')[0..2] -join '.'
    Write-Host "[Fast Scan] Sweeping ${Subnet}.1-254 (Local IP: $LocalIP)..." -ForegroundColor Cyan
    $Ports = @(6000, 5000, 1337, 11443, 21)
    $Tasks = foreach ($i in 1..254) {
        $IP = "${Subnet}.$i"
        foreach ($Port in $Ports) {
            $Client = New-Object System.Net.Sockets.TcpClient
            [PSCustomObject]@{ IP = $IP; Port = $Port; Client = $Client; Async = $Client.BeginConnect($IP, $Port, $null, $null) }
        }
    }
    Start-Sleep -Milliseconds 350
    foreach ($T in $Tasks) {
        if ($T.Client.Connected) {
            Write-Host "  -> Live Console at $($T.IP):$($T.Port)" -ForegroundColor Green
        }
        $T.Client.Close()
    }
}

if ($StartHttpServer) {
    $LocalIP = Get-PrimaryWiFiIP
    Write-Host "[HTTP Server] Streaming $Workspace at http://${LocalIP}:${HttpPort}/ (Ctrl+C to stop)" -ForegroundColor Yellow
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
            $Html = [System.Text.Encoding]::UTF8.GetBytes("<html><body><h2>MultiConsole Streaming Server</h2><ul>$($Links -join '')</ul></body></html>")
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

# MODULE 6: Sync & Push Everything to GitHub
if ($PushGitHub) {
    Set-Location $Workspace
    git lfs track "*.msix" "*.msixbundle" "*.cia" "*.nsp" "*.nsz" "*.iso" "*.cso" 2>$null
    git add .
    git commit -m "Sync homebrew, save backups, and console suite ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))" 2>$null
    git push -u origin HEAD
    Write-Host "[GitHub] All updates pushed to skyriekyuo!" -ForegroundColor Green
}

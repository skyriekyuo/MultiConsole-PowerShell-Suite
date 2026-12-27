param(
    [string]$Workspace = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite",
    [string]$SteamDeckIP = "",
    [string]$DeckUser = "deck",
    [string]$AndroidIP = "",
    [string]$Ps4IP = "",
    [string]$OrigXboxIP = "",
    [string]$MiSTerIP = "",
    [switch]$ScanExtendedNetwork,
    [switch]$SyncFlashCarts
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

function Send-FtpUpload($LocalFile, $RemoteUrl, $User = "anonymous", $Pass = "anonymous") {
    $Req = [System.Net.FtpWebRequest]::Create($RemoteUrl)
    $Req.Credentials = New-Object System.Net.NetworkCredential($User, $Pass)
    $Req.Method = [System.Net.WebRequestMethods+Ftp]::UploadFile
    $Req.UseBinary = $true
    $Bytes = [System.IO.File]::ReadAllBytes($LocalFile)
    $Req.ContentLength = $Bytes.Length
    $Stream = $Req.GetRequestStream()
    $Stream.Write($Bytes, 0, $Bytes.Length)
    $Stream.Close()
}

if ($ScanExtendedNetwork) {
    $LocalIP = Get-PrimaryWiFiIP
    $Subnet = ($LocalIP -split '\.')[0..2] -join '.'
    Write-Host "[Extended Scan] Sweeping ${Subnet}.1-254 (Host IP: $LocalIP)..." -ForegroundColor Cyan

    $Ports = @(22, 5555, 2121, 9090, 21)
    $Tasks = foreach ($i in 1..254) {
        $IP = "${Subnet}.$i"
        foreach ($Port in $Ports) {
            $Client = New-Object System.Net.Sockets.TcpClient
            [PSCustomObject]@{ IP = $IP; Port = $Port; Client = $Client; Async = $Client.BeginConnect($IP, $Port, $null, $null) }
        }
    }
    Start-Sleep -Milliseconds 350
    $Found = 0
    foreach ($T in $Tasks) {
        if ($T.Client.Connected) {
            $Found++
            $Label = switch ($T.Port) {
                22   { "Steam Deck / Linux Handheld / MiSTer FPGA (SSH)" }
                5555 { "Android Handheld (ADB Wi-Fi: Retroid/Odin/Anbernic)" }
                2121 { "PS4 GoldHEN FTP Server" }
                9090 { "PS4 GoldHEN BinLoader Payload Port" }
                21   { "Original Xbox / MiSTer / Legacy FTP" }
            }
            Write-Host "  -> [$Label] Online at $($T.IP):$($T.Port)" -ForegroundColor Green
        }
        $T.Client.Close()
    }
    if ($Found -eq 0) { Write-Host "  No extended devices currently listening on ${Subnet}.x" -ForegroundColor Yellow }
}

if ($SteamDeckIP -ne "") {
    scp -r "$Workspace\SteamDeck_Emu\*" "${DeckUser}@${SteamDeckIP}:~/Emulation/"
}

if ($AndroidIP -ne "" -or (Get-Command adb -ErrorAction SilentlyContinue)) {
    if ($AndroidIP -ne "") { adb connect "${AndroidIP}:5555" | Out-Null }
    Get-ChildItem "$Workspace\Android_APK\*.apk" | ForEach-Object {
        Write-Host "[Android ADB] Installing $($_.Name)..." -ForegroundColor Green
        adb install -r $_.FullName
    }
}

if ($Ps4IP -ne "") {
    Get-ChildItem "$Workspace\PS4_GoldHEN\*.bin" | ForEach-Object {
        Write-Host "[PS4 BinLoader] Sending payload $($_.Name) to ${Ps4IP}:9090..." -ForegroundColor Cyan
        $Tcp = New-Object System.Net.Sockets.TcpClient($Ps4IP, 9090)
        $Bytes = [System.IO.File]::ReadAllBytes($_.FullName)
        $Stream = $Tcp.GetStream()
        $Stream.Write($Bytes, 0, $Bytes.Length)
        $Stream.Close(); $Tcp.Close()
    }
    Get-ChildItem "$Workspace\PS4_GoldHEN\*.pkg" | ForEach-Object {
        Write-Host "[PS4 FTP] Uploading $($_.Name) to /data/pkg/..." -ForegroundColor Green
        Send-FtpUpload $_.FullName "ftp://${Ps4IP}:2121/data/pkg/$($_.Name)"
    }
}

if ($OrigXboxIP -ne "") {
    Get-ChildItem "$Workspace\OrigXbox_XBE\*" | ForEach-Object {
        Write-Host "[Original Xbox] Uploading $($_.Name) to E:\Apps\..." -ForegroundColor Green
        Send-FtpUpload $_.FullName "ftp://${OrigXboxIP}:21/E/Apps/$($_.Name)" "xbox" "xbox"
    }
}

if ($MiSTerIP -ne "") {
    Get-ChildItem "$Workspace\MiSTer_FPGA\*.rbf" | ForEach-Object {
        Write-Host "[MiSTer FPGA] Uploading core $($_.Name) to /media/fat/..." -ForegroundColor Green
        Send-FtpUpload $_.FullName "ftp://${MiSTerIP}:21/media/fat/$($_.Name)" "root" "1"
    }
}

if ($SyncFlashCarts) {
    $Drives = @(Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq "Removable" })
    if ($Drives.Count -eq 0) { Write-Host "[FlashCarts] No removable SD/USB drives detected right now." -ForegroundColor Yellow }
    foreach ($Vol in $Drives) {
        $Drive = "$($Vol.DriveLetter):\"
        if ((Test-Path "${Drive}Cores") -or (Test-Path "${Drive}ED64") -or (Test-Path "${Drive}SD2SNES") -or (Test-Path "${Drive}MEGA") -or (Test-Path "${Drive}SYSTEM") -or (Test-Path "${Drive}bleemsync") -or (Test-Path "${Drive}project_eris") -or (Test-Path "${Drive}hakchi")) {
            Write-Host "[FlashCart / Pocket ($Drive)] Syncing staged files..." -ForegroundColor Green
            Copy-Item "$Workspace\Pocket_FlashCarts\*" -Destination $Drive -Recurse -Force
        }
    }
}


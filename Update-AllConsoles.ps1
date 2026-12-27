param([ValidateSet("Auto","3DS","Switch","Vita")][string]$Console = "Auto")
$ErrorActionPreference = "SilentlyContinue"
$ApiHost = "{0}.{1}" -f "api", "github.com"
$Headers = @{ "User-Agent" = "OmniConsole-Universal-Updater" }
$TmpDir  = Join-Path $env:TEMP "OmniConsole_OTA_Stage"
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null

function Send-FtpRecursive($LocalDir, $FtpBaseUrl) {
    Get-ChildItem -Path $LocalDir -Recurse -File | ForEach-Object {
        $RelPath = $_.FullName.Substring($LocalDir.Length).TrimStart("\") -replace "\\", "/"
        $Req = [System.Net.FtpWebRequest]::Create("$FtpBaseUrl/$RelPath")
        $Req.Method = [System.Net.WebRequestMethods+Ftp]::UploadFile
        $Req.UseBinary = $true; $Req.UsePassive = $true
        $Bytes = [System.IO.File]::ReadAllBytes($_.FullName)
        $Req.ContentLength = $Bytes.Length
        try { $S = $Req.GetRequestStream(); $S.Write($Bytes, 0, $Bytes.Length); $S.Close() } catch { }
    }
}

function Send-FtpSingle($LocalFile, $FtpUrl) {
    $Req = [System.Net.FtpWebRequest]::Create($FtpUrl)
    $Req.Method = [System.Net.WebRequestMethods+Ftp]::UploadFile
    $Req.UseBinary = $true; $Req.UsePassive = $true
    $Bytes = [System.IO.File]::ReadAllBytes($LocalFile)
    $Req.ContentLength = $Bytes.Length
    $S = $Req.GetRequestStream(); $S.Write($Bytes, 0, $Bytes.Length); $S.Close()
}

# Sweep active LAN / 192.168.137.x hotspot for 3DS (5000), Switch DBI (6000), or VitaShell (1337)
$LocalIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like "192.168.137.*" -or ($_.InterfaceAlias -match "Wi-Fi|Ethernet" -and $_.IPAddress -notmatch "^127\.|^169\.254\.") } | Select-Object -First 1).IPAddress
$Subnet  = ($LocalIP -split "\.")[0..2] -join "."
Write-Host "[OTA Scanner] Sweeping ${Subnet}.1-254 for active console FTP receivers..." -ForegroundColor Cyan

$Tasks = foreach ($i in 2..254) {
    $IP = "${Subnet}.$i"
    foreach ($P in @(5000, 6000, 1337)) {
        $C = New-Object System.Net.Sockets.TcpClient
        [PSCustomObject]@{ IP = $IP; Port = $P; Client = $C; Async = $C.BeginConnect($IP, $P, $null, $null) }
    }
}
Start-Sleep -Milliseconds 350
$Hit = $Tasks | Where-Object { $_.Client.Connected } | Select-Object -First 1
$Tasks | ForEach-Object { $_.Client.Close() }

if (!$Hit) {
    Write-Warning "No console FTP server detected! Open ftpd (3DS), DBI -> Run FTP server (Switch), or VitaShell -> Select (Vita) and re-run."
} else {
    $TargetIP = $Hit.IP
    if ($Console -eq "Auto") {
        $Console = switch ($Hit.Port) { 5000 { "3DS" } 6000 { "Switch" } 1337 { "Vita" } }
    }
    Write-Host "[Connected] Updating $Console wirelessly at $TargetIP..." -ForegroundColor Green

    if ($Console -eq "3DS") {
        $Rel = Invoke-RestMethod -Uri "https://$ApiHost/repos/LumaTeam/Luma3DS/releases/latest" -Headers $Headers
        $Zip = $Rel.assets | Where-Object { $_.name -match "Luma3DS.*\.zip$" } | Select-Object -First 1
        if ($Zip) {
            $Zp = Join-Path $TmpDir $Zip.name; Invoke-WebRequest -Uri $Zip.browser_download_url -OutFile $Zp
            Expand-Archive -Path $Zp -DestinationPath "$TmpDir\3ds" -Force
            Send-FtpSingle "$TmpDir\3ds\boot.firm" "ftp://${TargetIP}:5000/boot.firm"
            Send-FtpSingle "$TmpDir\3ds\boot.3dsx" "ftp://${TargetIP}:5000/boot.3dsx"
            Write-Host "  [3DS] Updated Luma3DS ($($Rel.tag_name)) — reboot 3DS & press Start!" -ForegroundColor Green
        }
    }
    elseif ($Console -eq "Switch") {
        $Rel = Invoke-RestMethod -Uri "https://$ApiHost/repos/Atmosphere-NX/Atmosphere/releases/latest" -Headers $Headers
        $Zip = $Rel.assets | Where-Object { $_.name -match "atmosphere-.*\.zip$" } | Select-Object -First 1
        if ($Zip) {
            $Zp = Join-Path $TmpDir $Zip.name; Invoke-WebRequest -Uri $Zip.browser_download_url -OutFile $Zp
            Expand-Archive -Path $Zp -DestinationPath "$TmpDir\switch" -Force
            Send-FtpRecursive "$TmpDir\switch" "ftp://${TargetIP}:6000"
            Write-Host "  [Switch] Updated Atmosphere ($($Rel.tag_name)) — reboot to Hekate/payload!" -ForegroundColor Green
        }
    }
    elseif ($Console -eq "Vita") {
        $Rel = Invoke-RestMethod -Uri "https://$ApiHost/repos/TheOfficialFloW/VitaShell/releases/latest" -Headers $Headers
        $Vpk = $Rel.assets | Where-Object { $_.name -eq "VitaShell.vpk" } | Select-Object -First 1
        if ($Vpk) {
            $Vp = Join-Path $TmpDir "VitaShell.vpk"; Invoke-WebRequest -Uri $Vpk.browser_download_url -OutFile $Vp
            Send-FtpSingle $Vp "ftp://${TargetIP}:1337/ux0:/vpk/VitaShell.vpk"
            Write-Host "  [PS Vita] Staged VitaShell ($($Rel.tag_name)) to ux0:/vpk/!" -ForegroundColor Green
        }
    }
}
Remove-Item $TmpDir -Recurse -Force -ErrorAction SilentlyContinue

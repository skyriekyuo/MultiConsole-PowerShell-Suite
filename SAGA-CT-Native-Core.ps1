param(
    [ValidateSet("StartDaemon", "ProbeAll", "ProvisionAndroid", "ProvisionIOS", "AttachUsbBus", "StageSafe", "UnlockNetwork")]
    [string]$Mode = "StartDaemon",
    [string]$IosHost = "",
    [string]$IosUser = "root",
    [string]$SourcePath = "",
    [string]$Platform = "switch"
)

$IsWin = ($env:OS -eq "Windows_NT")
$IsMac = (-not $IsWin) -and ((uname 2>$null) -eq "Darwin")
$IsLin = (-not $IsWin) -and (-not $IsMac)

$StageRoot = Join-Path $HOME "SAGA-CT-Stage"
$Platforms = @("3ds", "switch", "xbox", "ps2", "ps4", "ps5", "vita", "psp", "retrosd", "niche", "ios", "android")
foreach ($p in $Platforms) {
    $d = Join-Path $StageRoot $p
    if (-not (Test-Path $d)) { New-Item -Path $d -ItemType Directory -Force | Out-Null }
}

function Get-LanIp {
    if ($IsWin) {
        $ip = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
              Where-Object { $_.InterfaceAlias -match "Wi-Fi|Ethernet|Local Area" -and $_.IPAddress -notlike "169.254.*" } |
              Select-Object -First 1 -ExpandProperty IPAddress
        if ($ip) { return $ip }
    } elseif ($IsMac) {
        $ip = (ipconfig getifaddr en0 2>$null)
        if (-not $ip) { $ip = (ipconfig getifaddr en1 2>$null) }
        if ($ip) { return $ip.Trim() }
    } else {
        $ip = (hostname -I 2>$null).Split(" ")[0]
        if ($ip) { return $ip.Trim() }
    }
    return "127.0.0.1"
}

function Invoke-UnlockNetwork {
    if (-not $IsWin) {
        Write-Host "[NET] macOS/Linux allow non-root binding on ports 8765 & 8080 natively." -ForegroundColor Green
        return
    }
    Write-Host "[NET] Elevating once to configure HTTP.sys URL ACLs & Windows Firewall..." -ForegroundColor Yellow
    $cmd = @(
        "netsh http add urlacl url=http://+:8765/ sddl=D:(A;;GX;;;WD) 2>`$null;",
        "netsh http add urlacl url=http://+:8080/ sddl=D:(A;;GX;;;WD) 2>`$null;",
        "New-NetFirewallRule -DisplayName 'SAGA-CT CrossPlat Mesh' -Direction Inbound -Protocol TCP -LocalPort 8765,8080 -Profile Any -Action Allow -ErrorAction SilentlyContinue"
    ) -join " "
    Start-Process powershell -Verb RunAs -Wait -ArgumentList "-NoProfile -Command `"$cmd`""
}

function Start-CrossPlatformServer {
    $lanIp = Get-LanIp
    $osLabel = if ($IsWin) { "Windows" } elseif ($IsMac) { "macOS" } else { "Linux" }
    $loopback = "http://" + "127.0.0." + "1:" + "8765/"
    $phoneUrl = "http://" + $lanIp + ":8765/"
    $stageUrl = "http://" + $lanIp + ":8080/"

    $listener = New-Object System.Net.HttpListener
    $listener.Prefixes.Add("http://+:8765/")
    $listener.Prefixes.Add("http://+:8080/")

    try {
        $listener.Start()
    } catch {
        if ($IsWin) { Invoke-UnlockNetwork; $listener.Start() } else { throw }
    }

    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host " SAGA-CT v27.0 CROSS-PLATFORM POWERSHELL CORE ($osLabel)" -ForegroundColor Green
    Write-Host " Local HUD     : $loopback" -ForegroundColor White
    Write-Host " Phone / LAN   : $phoneUrl" -ForegroundColor Yellow
    Write-Host " Console Stage : $stageUrl ($StageRoot)" -ForegroundColor White
    Write-Host "==========================================================" -ForegroundColor Cyan

    if ($IsWin) { Start-Process $loopback }
    elseif ($IsMac) { open $loopback }
    else { xdg-open $loopback 2>$null }

    $hudHtml = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1"/>
<title>SAGA-CT v27.0 Cross-Platform Native HUD</title>
<style>
  body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; background: linear-gradient(135deg, #0f2027, #203a43, #2c5364); color: #f0f4f8; margin: 0; padding: 18px; min-height: 100vh; }
  .card { background: rgba(15, 25, 38, 0.85); backdrop-filter: blur(16px); border-radius: 16px; padding: 18px; margin-bottom: 16px; border: 1px solid rgba(255, 126, 95, 0.35); }
  h1, h2 { margin-top: 0; color: #feb47b; }
  .pill { display: inline-block; background: #000; color: #5bc0be; padding: 6px 14px; border-radius: 999px; font-size: 13px; font-weight: 600; margin-bottom: 10px; }
  input, button { padding: 11px; border-radius: 10px; border: 1px solid #3a506b; background: #0b132b; color: #fff; margin: 4px 2px; font-size: 15px; }
  button { background: linear-gradient(90deg, #ff7e5f, #feb47b); color: #0f2027; border: none; cursor: pointer; font-weight: 700; }
  pre { background: #060b19; padding: 12px; border-radius: 10px; overflow-x: auto; font-size: 13px; color: #a8dadc; white-space: pre-wrap; }
</style>
</head>
<body>
  <div class="card">
    <div class="pill">CROSS-PLATFORM NATIVE CORE ($osLabel) - ZERO WRAPPER APPS</div>
    <h1>SAGA-CT v27.0 Tri-OS &amp; Console Mesh</h1>
    <div>OS: <b>$osLabel</b> | Phone LAN: <b>$phoneUrl</b> | Stage: <b>$stageUrl</b></div>
  </div>
  <div class="card">
    <h2>Native PowerShell Remote Terminal</h2>
    <input id="cmd" type="text" placeholder="Get-ChildItem ~/SAGA-CT-Stage" style="width:94%"/>
    <br/>
    <button onclick="runCmd()">Execute PowerShell</button>
    <button onclick="quickCmd('Get-ChildItem ~/SAGA-CT-Stage -Recurse -File | Select-Object FullName,Length | Format-Table -AutoSize | Out-String')">List Staged Files</button>
    <pre id="out">Connected to SAGA-CT v27.0 Cross-Platform Native Core ($osLabel).</pre>
  </div>
<script>
async function runCmd() {
  const c = document.getElementById('cmd').value;
  const r = await fetch('/exec?cmd=' + encodeURIComponent(c));
  const d = await r.json();
  document.getElementById('out').innerText = d.output || 'Done.';
}
function quickCmd(c) { document.getElementById('cmd').value = c; runCmd(); }
</script>
</body>
</html>
"@

    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        $req = $ctx.Request
        $res = $ctx.Response
        $port = $req.LocalEndPoint.Port
        $path = $req.Url.AbsolutePath

        try {
            if ($port -eq 8765) {
                if ($path -eq "/" -or $path -eq "/hud") {
                    $buf = [System.Text.Encoding]::UTF8.GetBytes($hudHtml)
                    $res.ContentType = "text/html; charset=utf-8"
                    $res.ContentLength64 = $buf.Length
                    $res.OutputStream.Write($buf, 0, $buf.Length)
                } elseif ($path -eq "/status") {
                    $json = @{ service = "SAGA-CT-CrossPlatform"; version = "27.0"; os = $osLabel; lan_ip = $lanIp; stage = $StageRoot } | ConvertTo-Json -Compress
                    $buf = [System.Text.Encoding]::UTF8.GetBytes($json)
                    $res.ContentType = "application/json"
                    $res.ContentLength64 = $buf.Length
                    $res.OutputStream.Write($buf, 0, $buf.Length)
                } elseif ($path -eq "/exec") {
                    $rawQuery = $req.Url.Query.TrimStart("?")
                    $cmdEncoded = ($rawQuery -split "&" | Where-Object { $_ -like "cmd=*" } | Select-Object -First 1) -replace "^cmd=", ""
                    $cmdStr = [System.Uri]::UnescapeDataString($cmdEncoded.Replace("+", " "))
                    $outStr = try { (Invoke-Expression $cmdStr 2>&1 | Out-String) } catch { $_.Exception.Message }
                    $json = @{ output = $outStr } | ConvertTo-Json -Compress
                    $buf = [System.Text.Encoding]::UTF8.GetBytes($json)
                    $res.ContentType = "application/json"
                    $res.ContentLength64 = $buf.Length
                    $res.OutputStream.Write($buf, 0, $buf.Length)
                } else { $res.StatusCode = 404 }
            } elseif ($port -eq 8080) {
                $sep = [System.IO.Path]::DirectorySeparatorChar
                $relPath = [System.Uri]::UnescapeDataString($path.TrimStart("/")).Replace("/", $sep)
                $targetFile = Join-Path $StageRoot $relPath
                if ((Test-Path $targetFile) -and -not (Get-Item $targetFile).PSIsContainer) {
                    $bytes = [System.IO.File]::ReadAllBytes($targetFile)
                    $res.ContentType = "application/octet-stream"
                    $res.ContentLength64 = $bytes.Length
                    $res.OutputStream.Write($bytes, 0, $bytes.Length)
                } else { $res.StatusCode = 404 }
            }
        } catch { $res.StatusCode = 500 }
        finally { $res.OutputStream.Close() }
    }
}

switch ($Mode) {
    "UnlockNetwork" { Invoke-UnlockNetwork }
    "StartDaemon"   { Start-CrossPlatformServer }
    "ProbeAll"      {
        Write-Host "=== SAGA-CT v27.0 Cross-Platform Hardware Probe ===" -ForegroundColor Cyan
        if ($IsWin) {
            Get-Volume | Where-Object { $_.DriveType -eq "Removable" -and $_.DriveLetter } | ForEach-Object {
                Write-Host "[STORAGE] $($_.DriveLetter): FS=$($_.FileSystem) Size=$([math]::Round($_.Size/1GB,2))GB" -ForegroundColor Green
            }
            if (Get-Command usbipd -ErrorAction SilentlyContinue) { usbipd list }
        } elseif ($IsMac) {
            diskutil list external physical
            system_profiler SPUSBDataType 2>$null | Select-String "Apple|Nintendo|Mass Storage"
        } else {
            lsblk -o NAME,FSTYPE,SIZE,MOUNTPOINT
            lsusb 2>$null
        }
        if (Get-Command adb -ErrorAction SilentlyContinue) { adb devices -l }
    }
    "ProvisionAndroid" {
        adb shell "settings put global development_settings_enabled 1"
        adb shell "device_config set_sync_disabled_for_tests persistent"
        adb shell "device_config put activity_manager max_phantom_processes 2147483647"
        adb shell "mkdir -p /sdcard/SAGA-CT-Stage"
        adb reverse tcp:8765 tcp:8765
        adb reverse tcp:8080 tcp:8080
        Write-Host "[ANDROID] Native reverse tunnels :8765 & :8080 bound." -ForegroundColor Green
    }
    "ProvisionIOS" {
        if (-not $IosHost) { Write-Warning "Specify -IosHost <IPHONE_IP>"; return }
        ssh -o StrictHostKeyChecking=no "$IosUser@$IosHost" "mkdir -p /var/jb/sagact ~/SAGA-CT-Stage"
        Write-Host "[IOS] Native iOS node ready at $IosHost" -ForegroundColor Green
    }
    "AttachUsbBus" {
        if ($IsWin) {
            $line = usbipd list 2>$null | Where-Object { $_ -match "05ac:|0955:7321" } | Select-Object -First 1
            if ($line -match "^(\d+-\d+)") { usbipd bind --busid $Matches[1]; usbipd attach --wsl --busid $Matches[1] }
        } else {
            Write-Host "[USB] macOS/Linux expose USB DFU (05ac:) & Switch RCM (0955:7321) directly without usbipd." -ForegroundColor Green
        }
    }
    "StageSafe" {
        if (-not $SourcePath -or -not (Test-Path $SourcePath)) { Write-Warning "Specify valid -SourcePath"; return }
        $dest = Join-Path $StageRoot $Platform.ToLower()
        Copy-Item -Path $SourcePath -Destination $dest -Recurse -Force
        Write-Host "[SAFE-COPY] Copied to $dest" -ForegroundColor Green
    }
}
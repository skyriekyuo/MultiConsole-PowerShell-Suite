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
        $ip = (ipconfig getifaddr en0 2>$null); if (-not $ip) { $ip = (ipconfig getifaddr en1 2>$null) }
        if ($ip) { return $ip.Trim() }
    } else {
        $ip = (hostname -I 2>$null).Split(" ")[0]
        if ($ip) { return $ip.Trim() }
    }
    return "127.0.0.1"
}

function Invoke-UnlockNetwork {
    if (-not $IsWin) { return }
    $cmd = @(
        "netsh http add urlacl url=http://+:8765/ sddl=D:(A;;GX;;;WD) 2>`$null;",
        "netsh http add urlacl url=http://+:8080/ sddl=D:(A;;GX;;;WD) 2>`$null;",
        "New-NetFirewallRule -DisplayName 'SAGA-CT AngelDaemon Mesh' -Direction Inbound -Protocol TCP -LocalPort 8765,8080 -Profile Any -Action Allow -ErrorAction SilentlyContinue"
    ) -join " "
    Start-Process powershell -Verb RunAs -Wait -ArgumentList "-NoProfile -Command `"$cmd`""
}

function Start-AngelDaemonCore {
    $lanIp = Get-LanIp
    $osLabel = if ($IsWin) { "Windows" } elseif ($IsMac) { "macOS" } else { "Linux" }
    $loopback = "http://" + "127.0.0." + "1:" + "8765/"
    $phoneUrl = "http://" + $lanIp + ":8765/"
    $stageUrl = "http://" + $lanIp + ":8080/"

    $listener = New-Object System.Net.HttpListener
    $listener.Prefixes.Add("http://+:8765/")
    $listener.Prefixes.Add("http://+:8080/")

    try { $listener.Start() } catch {
        if ($IsWin) { Invoke-UnlockNetwork; $listener.Start() } else { throw }
    }

    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host " SAGA-CT v28.0 ANGEL UI + DAEMON CORE ($osLabel)" -ForegroundColor Green
    Write-Host " Local Angel HUD : $loopback" -ForegroundColor White
    Write-Host " Phone / LAN HUD : $phoneUrl" -ForegroundColor Yellow
    Write-Host " Console Stage   : $stageUrl ($StageRoot)" -ForegroundColor White
    Write-Host "==========================================================" -ForegroundColor Cyan

    if ($IsWin) { Start-Process $loopback } elseif ($IsMac) { open $loopback } else { xdg-open $loopback 2>$null }

    $angelHtml = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no"/>
<meta name="apple-mobile-web-app-capable" content="yes"/>
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent"/>
<title>SAGA-CT Angel + Daemon</title>
<style>
  :root {
    --bg: radial-gradient(circle at 20% 15%, #1b2845 0%, #090d16 75%);
    --glass: rgba(25, 34, 54, 0.68);
    --border: rgba(255, 255, 255, 0.14);
    --accent: #38bdf8;
    --text: #f8fafc;
  }
  body.theme-sunset {
    --bg: linear-gradient(135deg, #0f2027 0%, #203a43 50%, #2c5364 100%);
    --glass: rgba(15, 25, 38, 0.72);
    --border: rgba(255, 126, 95, 0.35);
    --accent: #feb47b;
  }
  body.theme-jarvis {
    --bg: radial-gradient(circle at 50% 0%, #042f2e 0%, #020617 80%);
    --glass: rgba(6, 40, 45, 0.72);
    --border: rgba(45, 212, 191, 0.4);
    --accent: #2dd4bf;
  }
  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
  body {
    margin: 0; padding: 14px 16px 32px; min-height: 100vh;
    font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Segoe UI", sans-serif;
    background: var(--bg); color: var(--text); transition: all 0.35s ease;
  }
  .island-wrap { display: flex; justify-content: center; margin-bottom: 16px; position: sticky; top: 8px; z-index: 50; }
  .dynamic-island {
    background: #000; border: 1px solid rgba(255,255,255,0.16); border-radius: 999px;
    padding: 9px 20px; display: flex; align-items: center; gap: 12px;
    box-shadow: 0 10px 30px rgba(0,0,0,0.65); font-size: 13px; font-weight: 600;
  }
  .pulse { width: 9px; height: 9px; border-radius: 50%; background: #22c55e; box-shadow: 0 0 10px #22c55e; }
  .cc-bar {
    background: var(--glass); backdrop-filter: blur(22px); -webkit-backdrop-filter: blur(22px);
    border: 1px solid var(--border); border-radius: 22px; padding: 14px; margin-bottom: 18px;
    display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 10px;
  }
  .theme-btn {
    background: rgba(255,255,255,0.08); border: 1px solid var(--border); color: var(--text);
    padding: 7px 13px; border-radius: 12px; font-size: 12px; font-weight: 600; cursor: pointer;
  }
  .theme-btn.active { background: var(--accent); color: #090d16; border-color: var(--accent); }
  .springboard {
    display: grid; grid-template-columns: repeat(auto-fill, minmax(84px, 1fr)); gap: 16px; margin-bottom: 20px;
  }
  .app-tile { display: flex; flex-direction: column; align-items: center; text-align: center; cursor: pointer; }
  .squircle {
    width: 62px; height: 62px; border-radius: 16px; display: flex; align-items: center; justify-content: center;
    font-weight: 800; font-size: 14px; color: #fff; margin-bottom: 6px;
    box-shadow: 0 8px 18px rgba(0,0,0,0.35); border: 1px solid rgba(255,255,255,0.2);
    transition: transform 0.15s ease;
  }
  .app-tile:active .squircle { transform: scale(0.91); }
  .app-label { font-size: 11px; font-weight: 500; opacity: 0.92; }
  .panel {
    background: var(--glass); backdrop-filter: blur(22px); -webkit-backdrop-filter: blur(22px);
    border: 1px solid var(--border); border-radius: 22px; padding: 16px;
  }
  .cmd-row { display: flex; gap: 8px; margin-bottom: 10px; }
  input {
    flex: 1; padding: 11px 14px; border-radius: 12px; border: 1px solid var(--border);
    background: rgba(0,0,0,0.45); color: #fff; font-size: 14px;
  }
  .run-btn {
    padding: 11px 18px; border-radius: 12px; border: none; background: var(--accent);
    color: #090d16; font-weight: 700; cursor: pointer;
  }
  pre {
    background: rgba(0,0,0,0.55); border-radius: 12px; padding: 12px; margin: 0;
    font-size: 12px; color: #e2e8f0; overflow-x: auto; white-space: pre-wrap; max-height: 260px;
  }
</style>
</head>
<body>
  <div class="island-wrap">
    <div class="dynamic-island">
      <span class="pulse"></span>
      <span>Angel + Daemon ($osLabel)</span>
      <span style="color:var(--accent)">$lanIp</span>
    </div>
  </div>

  <div class="cc-bar">
    <div style="font-size:13px;"><b>Tri-OS Control Center</b> &bull; Stage: <code>$stageUrl</code></div>
    <div>
      <button class="theme-btn active" onclick="setTheme('', this)">Angel iOS</button>
      <button class="theme-btn" onclick="setTheme('theme-sunset', this)">Sunset-Aqua</button>
      <button class="theme-btn" onclick="setTheme('theme-jarvis', this)">J.A.R.V.I.S.</button>
    </div>
  </div>

  <div class="springboard">
    <div class="app-tile" onclick="runPreset('Get-Volume | Where-Object DriveLetter | Select-Object DriveLetter,FileSystem,FileSystemLabel | Format-Table -AutoSize | Out-String')">
      <div class="squircle" style="background:linear-gradient(135deg,#0ea5e9,#2563eb)">DRIVES</div>
      <div class="app-label">Storage</div>
    </div>
    <div class="app-tile" onclick="runPreset('Get-ChildItem ~/SAGA-CT-Stage/3ds -File | Select-Object Name,Length | Out-String')">
      <div class="squircle" style="background:linear-gradient(135deg,#ef4444,#b91c1c)">3DS</div>
      <div class="app-label">3DS Bank</div>
    </div>
    <div class="app-tile" onclick="runPreset('Get-ChildItem ~/SAGA-CT-Stage/switch -File | Select-Object Name,Length | Out-String')">
      <div class="squircle" style="background:linear-gradient(135deg,#f43f5e,#e11d48)">SWITCH</div>
      <div class="app-label">Switch DBI</div>
    </div>
    <div class="app-tile" onclick="runPreset('Get-ChildItem ~/SAGA-CT-Stage/xbox -File | Select-Object Name,Length | Out-String')">
      <div class="squircle" style="background:linear-gradient(135deg,#22c55e,#15803d)">XBOX</div>
      <div class="app-label">Xbox Dev</div>
    </div>
    <div class="app-tile" onclick="runPreset('Get-ChildItem ~/SAGA-CT-Stage/ps4,~/SAGA-CT-Stage/ps5,~/SAGA-CT-Stage/ps2 -File -ErrorAction SilentlyContinue | Select-Object Name,Length | Out-String')">
      <div class="squircle" style="background:linear-gradient(135deg,#3b82f6,#1d4ed8)">PSN</div>
      <div class="app-label">PS2/4/5</div>
    </div>
    <div class="app-tile" onclick="runPreset('Get-ChildItem ~/SAGA-CT-Stage/vita,~/SAGA-CT-Stage/psp -File -ErrorAction SilentlyContinue | Select-Object Name,Length | Out-String')">
      <div class="squircle" style="background:linear-gradient(135deg,#6366f1,#4338ca)">VITA</div>
      <div class="app-label">Vita / PSP</div>
    </div>
    <div class="app-tile" onclick="runPreset('Get-ChildItem ~/SAGA-CT-Stage/retrosd,~/SAGA-CT-Stage/niche -File -ErrorAction SilentlyContinue | Select-Object Name,Length | Out-String')">
      <div class="squircle" style="background:linear-gradient(135deg,#f59e0b,#b45309)">ODE</div>
      <div class="app-label">Retro / ODE</div>
    </div>
    <div class="app-tile" onclick="runPreset('if (Get-Command adb -ErrorAction SilentlyContinue) { adb devices -l } else { \"ADB ready when connected\" }')">
      <div class="squircle" style="background:linear-gradient(135deg,#14b8a6,#0f766e)">MESH</div>
      <div class="app-label">iOS / Droid</div>
    </div>
  </div>

  <div class="panel">
    <div class="cmd-row">
      <input id="cmd" type="text" placeholder="Daemon PowerShell command..."/>
      <button class="run-btn" onclick="runCmd()">Run</button>
    </div>
    <pre id="out">Angel UI synced with Daemon Core ($osLabel). Tap any squircle tile above.</pre>
  </div>

<script>
function setTheme(cls, btn) {
  document.body.className = cls;
  document.querySelectorAll('.theme-btn').forEach(b => b.classList.remove('active'));
  btn.classList.add('active');
}
async function runCmd() {
  const c = document.getElementById('cmd').value;
  if (!c) return;
  document.getElementById('out').innerText = 'Executing on Daemon...';
  const r = await fetch('/exec?cmd=' + encodeURIComponent(c));
  const d = await r.json();
  document.getElementById('out').innerText = (d.output && d.output.trim()) ? d.output : 'Completed (no text output).';
}
function runPreset(c) {
  document.getElementById('cmd').value = c;
  runCmd();
}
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
                    $buf = [System.Text.Encoding]::UTF8.GetBytes($angelHtml)
                    $res.ContentType = "text/html; charset=utf-8"
                    $res.ContentLength64 = $buf.Length
                    $res.OutputStream.Write($buf, 0, $buf.Length)
                } elseif ($path -eq "/status") {
                    $json = @{ service = "SAGA-CT-Angel-Daemon"; version = "28.0"; os = $osLabel; lan_ip = $lanIp; stage = $StageRoot } | ConvertTo-Json -Compress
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
    "StartDaemon"   { Start-AngelDaemonCore }
    "ProbeAll"      {
        if ($IsWin) {
            Get-Volume | Where-Object { $_.DriveType -eq "Removable" -and $_.DriveLetter } | ForEach-Object {
                Write-Host "[STORAGE] $($_.DriveLetter): FS=$($_.FileSystem) Size=$([math]::Round($_.Size/1GB,2))GB" -ForegroundColor Green
            }
            if (Get-Command usbipd -ErrorAction SilentlyContinue) { usbipd list }
        } elseif ($IsMac) { diskutil list external physical }
        else { lsblk -o NAME,FSTYPE,SIZE,MOUNTPOINT }
        if (Get-Command adb -ErrorAction SilentlyContinue) { adb devices -l }
    }
    "ProvisionAndroid" {
        adb shell "settings put global development_settings_enabled 1"
        adb shell "device_config set_sync_disabled_for_tests persistent"
        adb shell "device_config put activity_manager max_phantom_processes 2147483647"
        adb shell "mkdir -p /sdcard/SAGA-CT-Stage"
        adb reverse tcp:8765 tcp:8765
        adb reverse tcp:8080 tcp:8080
    }
    "ProvisionIOS" {
        if (-not $IosHost) { Write-Warning "Specify -IosHost <IPHONE_IP>"; return }
        ssh -o StrictHostKeyChecking=no "$IosUser@$IosHost" "mkdir -p /var/jb/sagact ~/SAGA-CT-Stage"
    }
    "AttachUsbBus" {
        if ($IsWin) {
            $line = usbipd list 2>$null | Where-Object { $_ -match "05ac:|0955:7321" } | Select-Object -First 1
            if ($line -match "^(\d+-\d+)") { usbipd bind --busid $Matches[1]; usbipd attach --wsl --busid $Matches[1] }
        }
    }
    "StageSafe" {
        if (-not $SourcePath -or -not (Test-Path $SourcePath)) { Write-Warning "Specify valid -SourcePath"; return }
        $dest = Join-Path $StageRoot $Platform.ToLower()
        Copy-Item -Path $SourcePath -Destination $dest -Recurse -Force
    }
}
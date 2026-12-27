param(
    [ValidateSet("StartDaemon", "ProbeAll", "ProvisionAndroid", "ProvisionIOS", "AttachUsbBus", "StageSafe")]
    [string]$Mode = "StartDaemon",
    [string]$IosHost = "",
    [string]$IosUser = "root",
    [string]$SourcePath = "",
    [string]$Platform = "switch"
)

$IsWin = ($env:OS -eq "Windows_NT")
$IsMac = (-not $IsWin) -and ((uname 2>$null) -eq "Darwin")
$StageRoot = Join-Path $HOME "SAGA-CT-Stage"
foreach ($p in @("3ds", "switch", "xbox", "ps2", "ps4", "ps5", "vita", "psp", "retrosd", "niche", "ios", "android")) {
    $d = Join-Path $StageRoot $p
    if (-not (Test-Path $d)) { New-Item -Path $d -ItemType Directory -Force | Out-Null }
}

function Get-MeshIp {
    if ($IsWin) {
        $all = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" }
        $ts = $all | Where-Object { $_.IPAddress -like "100.*" } | Select-Object -First 1 -ExpandProperty IPAddress
        if ($ts) { return $ts }
        $hs = $all | Where-Object { $_.IPAddress -like "192.168.137.*" -or $_.IPAddress -like "172.20.10.*" } | Select-Object -First 1 -ExpandProperty IPAddress
        if ($hs) { return $hs }
        $ip = $all | Where-Object { $_.InterfaceAlias -match "Wi-Fi|Ethernet" } | Select-Object -First 1 -ExpandProperty IPAddress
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

function Start-AngelDaemonCore {
    $meshIp = Get-MeshIp
    $osLabel = if ($IsWin) { "Windows" } elseif ($IsMac) { "macOS" } else { "Linux" }
    $localUrl = "http://" + "127.0.0." + "1:" + "8765/"
    $phoneUrl = "http://" + $meshIp + ":8765/"
    $stageUrl = "http://" + $meshIp + ":8080/"

    $tcp8765 = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, 8765)
    $tcp8080 = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, 8080)
    $tcp8765.Start()
    $tcp8080.Start()

    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host " SAGA-CT v31.0 ZERO-UAC TAILSCALE + ANGEL + DAEMON ($osLabel)" -ForegroundColor Green
    Write-Host " Local PC HUD  : $localUrl" -ForegroundColor White
    Write-Host " Tailscale URL : $phoneUrl" -ForegroundColor Yellow
    Write-Host " Console Stage : $stageUrl" -ForegroundColor White
    Write-Host "==========================================================" -ForegroundColor Cyan

    if ($IsWin) { Start-Process $localUrl }

    $angelHtml = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no"/>
<meta name="apple-mobile-web-app-capable" content="yes"/>
<meta name="mobile-web-app-capable" content="yes"/><link rel="manifest" href="data:application/manifest+json,{&quot;name&quot;:&quot;SAGA-CT Tri-OS&quot;,&quot;short_name&quot;:&quot;SAGA-CT&quot;,&quot;display&quot;:&quot;standalone&quot;,&quot;background_color&quot;:&quot;#0b1120&quot;,&quot;theme_color&quot;:&quot;#0b1120&quot;}"/>
<title>SAGA-CT v31.0</title>
<style>
  :root{--bg:#0b1120;--card:#151f32;--border:#26354d;--accent:#38bdf8;--text:#f8fafc}
  body.t-sunset{--bg:#0f2027;--card:#1b313c;--border:#ff7e5f55;--accent:#feb47b}
  body.t-jarvis{--bg:#020617;--card:#072629;--border:#2dd4bf55;--accent:#2dd4bf}
  *{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
  body{margin:0;padding:12px 14px 28px;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;background:var(--bg);color:var(--text)}
  .island{margin:0 auto 14px;width:fit-content;background:#000;border:1px solid #334155;border-radius:99px;padding:7px 18px;display:flex;align-items:center;gap:10px;font-size:12px;font-weight:600}
  .dot{width:8px;height:8px;border-radius:50%;background:#22c55e}
  .bar{background:var(--card);border:1px solid var(--border);border-radius:16px;padding:11px 14px;margin-bottom:14px;display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap}
  .tbtn{background:#ffffff12;border:1px solid var(--border);color:var(--text);padding:6px 11px;border-radius:10px;font-size:12px;font-weight:600}
  .tbtn.on{background:var(--accent);color:#090d16;border-color:var(--accent)}
  .grid{display:grid;grid-template-columns:repeat(4,1fr);gap:12px;margin-bottom:16px}
  .tile{display:flex;flex-direction:column;align-items:center;text-align:center;cursor:pointer}
  .sq{width:56px;height:56px;border-radius:14px;display:flex;align-items:center;justify-content:center;font-weight:800;font-size:13px;color:#fff;margin-bottom:5px}
  .tile:active .sq{transform:scale(.92)}
  .lbl{font-size:11px;opacity:.9}
  .box{background:var(--card);border:1px solid var(--border);border-radius:16px;padding:12px}
  .row{display:flex;gap:8px;margin-bottom:8px}
  input{flex:1;padding:10px 12px;border-radius:10px;border:1px solid var(--border);background:#060b14;color:#fff;font-size:14px}
  .go{padding:10px 16px;border-radius:10px;border:none;background:var(--accent);color:#090d16;font-weight:700}
  pre{background:#060b14;border-radius:10px;padding:10px;margin:0;font-size:12px;color:#e2e8f0;white-space:pre-wrap;max-height:220px;overflow-y:auto}
</style>
</head>
<body>
  <div class="island"><span class="dot"></span><span>Angel + Daemon ($osLabel)</span><span style="color:var(--accent)">$meshIp</span></div>
  <div class="bar">
    <span style="font-size:12px"><b>Tailscale Mesh HUD</b></span>
    <div>
      <button class="tbtn on" onclick="st('',this)">iOS</button>
      <button class="tbtn" onclick="st('t-sunset',this)">Sunset</button>
      <button class="tbtn" onclick="st('t-jarvis',this)">JARVIS</button>
    </div>
  </div>
  <div class="grid">
    <div class="tile" onclick="qp('Get-Volume | Where-Object DriveLetter | Select-Object DriveLetter,FileSystem,FileSystemLabel | Format-Table -AutoSize | Out-String')"><div class="sq" style="background:#0284c7">DRIVES</div><div class="lbl">Storage</div></div>
    <div class="tile" onclick="qp('Get-ChildItem ~/SAGA-CT-Stage/3ds -File | Select-Object Name,Length | Out-String')"><div class="sq" style="background:#dc2626">3DS</div><div class="lbl">3DS</div></div>
    <div class="tile" onclick="qp('Get-ChildItem ~/SAGA-CT-Stage/switch -File | Select-Object Name,Length | Out-String')"><div class="sq" style="background:#e11d48">NSW</div><div class="lbl">Switch</div></div>
    <div class="tile" onclick="qp('Get-ChildItem ~/SAGA-CT-Stage/xbox -File | Select-Object Name,Length | Out-String')"><div class="sq" style="background:#16a34a">XBOX</div><div class="lbl">Xbox</div></div>
    <div class="tile" onclick="qp('Get-ChildItem ~/SAGA-CT-Stage/ps4,~/SAGA-CT-Stage/ps5,~/SAGA-CT-Stage/ps2 -File -ErrorAction SilentlyContinue | Select-Object Name,Length | Out-String')"><div class="sq" style="background:#2563eb">PSN</div><div class="lbl">PS2/4/5</div></div>
    <div class="tile" onclick="qp('Get-ChildItem ~/SAGA-CT-Stage/vita,~/SAGA-CT-Stage/psp -File -ErrorAction SilentlyContinue | Select-Object Name,Length | Out-String')"><div class="sq" style="background:#4f46e5">VITA</div><div class="lbl">Vita/PSP</div></div>
    <div class="tile" onclick="qp('Get-ChildItem ~/SAGA-CT-Stage/retrosd,~/SAGA-CT-Stage/niche -File -ErrorAction SilentlyContinue | Select-Object Name,Length | Out-String')"><div class="sq" style="background:#d97706">ODE</div><div class="lbl">Retro/ODE</div></div>
    <div class="tile" onclick="qp('tailscale status | Out-String')"><div class="sq" style="background:#0d9488">MESH</div><div class="lbl">Tailscale</div></div>
  </div>
  <div class="box">
    <div class="row"><input id="c" placeholder="Command..."/><button class="go" onclick="rc()">Run</button></div>
    <pre id="o">Tailscale Mesh Active ($meshIp).</pre>
  </div>
<script>
function st(n,b){document.body.className=n;document.querySelectorAll('.tbtn').forEach(x=>x.classList.remove('on'));b.classList.add('on')}
async function rc(){const v=document.getElementById('c').value;if(!v)return;document.getElementById('o').innerText='Running...';const r=await fetch('/exec?cmd='+encodeURIComponent(v));const d=await r.json();document.getElementById('o').innerText=(d.output&&d.output.trim())?d.output:'Done.'}
function qp(v){document.getElementById('c').value=v;rc()}
</script>
</body>
</html>
"@

    $htmlBytes = [System.Text.Encoding]::UTF8.GetBytes($angelHtml)

    while ($true) {
        if ($tcp8765.Pending()) {
            $client = $tcp8765.AcceptTcpClient()
            try {
                $stream = $client.GetStream()
                $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
                $reqLine = $reader.ReadLine()
                while ($reader.Peek() -ge 0) {
                    $h = $reader.ReadLine()
                    if ([string]::IsNullOrEmpty($h)) { break }
                }
                if ($reqLine) {
                    $rawPath = ($reqLine -split " ")[1]
                    $qIdx = $rawPath.IndexOf("?")
                    $path = if ($qIdx -ge 0) { $rawPath.Substring(0, $qIdx) } else { $rawPath }
                    $query = if ($qIdx -ge 0) { $rawPath.Substring($qIdx + 1) } else { "" }

                    if ($path -eq "/favicon.ico") {
                        $hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 204 No Content`r`nConnection: close`r`n`r`n")
                        $stream.Write($hdr, 0, $hdr.Length)
                    } elseif ($path -eq "/" -or $path -eq "/hud") {
                        $hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nContent-Length: $($htmlBytes.Length)`r`nConnection: close`r`n`r`n")
                        $stream.Write($hdr, 0, $hdr.Length)
                        $stream.Write($htmlBytes, 0, $htmlBytes.Length)
                    } elseif ($path -eq "/status") {
                        $body = [System.Text.Encoding]::UTF8.GetBytes((@{ service = "SAGA-CT-v31"; os = $osLabel; mesh_ip = $meshIp } | ConvertTo-Json -Compress))
                        $hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: application/json`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n")
                        $stream.Write($hdr, 0, $hdr.Length)
                        $stream.Write($body, 0, $body.Length)
                    } elseif ($path -eq "/exec") {
                        $cmdEnc = ($query -split "&" | Where-Object { $_ -like "cmd=*" } | Select-Object -First 1) -replace "^cmd=", ""
                        $cmdStr = [System.Uri]::UnescapeDataString($cmdEnc.Replace("+", " "))
                        $outStr = try { (Invoke-Expression $cmdStr 2>&1 | Out-String) } catch { $_.Exception.Message }
                        $body = [System.Text.Encoding]::UTF8.GetBytes((@{ output = $outStr } | ConvertTo-Json -Compress))
                        $hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: application/json`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n")
                        $stream.Write($hdr, 0, $hdr.Length)
                        $stream.Write($body, 0, $body.Length)
                    } else {
                        $hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 404 Not Found`r`nContent-Length: 0`r`nConnection: close`r`n`r`n")
                        $stream.Write($hdr, 0, $hdr.Length)
                    }
                }
            } catch {} finally { $client.Close() }
        }

        if ($tcp8080.Pending()) {
            $client = $tcp8080.AcceptTcpClient()
            try {
                $stream = $client.GetStream()
                $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
                $reqLine = $reader.ReadLine()
                while ($reader.Peek() -ge 0) {
                    $h = $reader.ReadLine()
                    if ([string]::IsNullOrEmpty($h)) { break }
                }
                if ($reqLine) {
                    $rawPath = ($reqLine -split " ")[1].Split("?")[0]
                    $sep = [System.IO.Path]::DirectorySeparatorChar
                    $rel = [System.Uri]::UnescapeDataString($rawPath.TrimStart("/")).Replace("/", $sep)
                    $target = Join-Path $StageRoot $rel
                    if ((Test-Path $target) -and -not (Get-Item $target).PSIsContainer) {
                        $bytes = [System.IO.File]::ReadAllBytes($target)
                        $hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: application/octet-stream`r`nContent-Length: $($bytes.Length)`r`nConnection: close`r`n`r`n")
                        $stream.Write($hdr, 0, $hdr.Length)
                        $stream.Write($bytes, 0, $bytes.Length)
                    } else {
                        $hdr = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 404 Not Found`r`nContent-Length: 0`r`nConnection: close`r`n`r`n")
                        $stream.Write($hdr, 0, $hdr.Length)
                    }
                }
            } catch {} finally { $client.Close() }
        }

        Start-Sleep -Milliseconds 15
    }
}

switch ($Mode) {
    "StartDaemon"      { Start-AngelDaemonCore }
    "ProbeAll"         { if ($IsWin) { Get-Volume | Where-Object { $_.DriveType -eq "Removable" -and $_.DriveLetter } } }
    "ProvisionAndroid" { adb reverse tcp:8765 tcp:8765; adb reverse tcp:8080 tcp:8080 }
    "ProvisionIOS"     { if ($IosHost) { ssh -o StrictHostKeyChecking=no "$IosUser@$IosHost" "mkdir -p /var/jb/sagact ~/SAGA-CT-Stage" } }
    "AttachUsbBus"     { if ($IsWin) { $l = usbipd list 2>$null | Where-Object { $_ -match "05ac:|0955:7321" } | Select-Object -First 1; if ($l -match "^(\d+-\d+)") { usbipd bind --busid $Matches[1]; usbipd attach --wsl --busid $Matches[1] } } }
    "StageSafe"        { if ($SourcePath -and (Test-Path $SourcePath)) { Copy-Item -Path $SourcePath -Destination (Join-Path $StageRoot $Platform.ToLower()) -Recurse -Force } }
}
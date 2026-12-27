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

function Invoke-UnlockNetwork {
    if (-not $IsWin) { return }
    $cmd = "netsh http add urlacl url=http://+:8765/ sddl=D:(A;;GX;;;WD) 2>`$null; netsh http add urlacl url=http://+:8080/ sddl=D:(A;;GX;;;WD) 2>`$null; New-NetFirewallRule -DisplayName 'SAGA-CT Mesh v30' -Direction Inbound -Protocol TCP -LocalPort 8765,8080 -Profile Any -Action Allow -ErrorAction SilentlyContinue"
    Start-Process powershell -Verb RunAs -Wait -ArgumentList "-NoProfile -Command `"$cmd`""
}

function Start-AngelDaemonCore {
    $meshIp = Get-MeshIp
    $osLabel = if ($IsWin) { "Windows" } elseif ($IsMac) { "macOS" } else { "Linux" }
    $localUrl = "http://" + "127.0.0." + "1:" + "8765/"
    $phoneUrl = "http://" + $meshIp + ":8765/"
    $stageUrl = "http://" + $meshIp + ":8080/"

    $listener = New-Object System.Net.HttpListener
    $listener.Prefixes.Add("http://+:8765/")
    $listener.Prefixes.Add("http://+:8080/")

    try { $listener.Start() } catch {
        if ($IsWin) {
            Invoke-UnlockNetwork
            $listener = New-Object System.Net.HttpListener
            $listener.Prefixes.Add("http://+:8765/")
            $listener.Prefixes.Add("http://+:8080/")
            $listener.Start()
        } else { throw }
    }

    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host " SAGA-CT v30.0 TAILSCALE + ANGEL + DAEMON ($osLabel)" -ForegroundColor Green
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
<title>SAGA-CT v30.0</title>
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

    while ($listener.IsListening) {
        $task = $listener.GetContextAsync()
        while (-not $task.AsyncWaitHandle.WaitOne(100)) { }
        $ctx = $task.GetAwaiter().GetResult()
        $req = $ctx.Request
        $res = $ctx.Response
        $port = $req.LocalEndPoint.Port
        $path = $req.Url.AbsolutePath

        try {
            if ($path -eq "/favicon.ico") {
                $res.StatusCode = 204
            } elseif ($port -eq 8765) {
                if ($path -eq "/" -or $path -eq "/hud") {
                    $res.ContentType = "text/html; charset=utf-8"
                    $res.Headers.Add("Cache-Control", "no-cache")
                    $res.ContentLength64 = $htmlBytes.Length
                    $res.OutputStream.Write($htmlBytes, 0, $htmlBytes.Length)
                } elseif ($path -eq "/status") {
                    $json = @{ service = "SAGA-CT-Tailscale-Mesh"; version = "30.0"; os = $osLabel; mesh_ip = $meshIp } | ConvertTo-Json -Compress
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
    "UnlockNetwork"    { Invoke-UnlockNetwork }
    "StartDaemon"      { Start-AngelDaemonCore }
    "ProbeAll"         { if ($IsWin) { Get-Volume | Where-Object { $_.DriveType -eq "Removable" -and $_.DriveLetter } } }
    "ProvisionAndroid" { adb reverse tcp:8765 tcp:8765; adb reverse tcp:8080 tcp:8080 }
    "ProvisionIOS"     { if ($IosHost) { ssh -o StrictHostKeyChecking=no "$IosUser@$IosHost" "mkdir -p /var/jb/sagact ~/SAGA-CT-Stage" } }
    "AttachUsbBus"     { if ($IsWin) { $l = usbipd list 2>$null | Where-Object { $_ -match "05ac:|0955:7321" } | Select-Object -First 1; if ($l -match "^(\d+-\d+)") { usbipd bind --busid $Matches[1]; usbipd attach --wsl --busid $Matches[1] } } }
    "StageSafe"        { if ($SourcePath -and (Test-Path $SourcePath)) { Copy-Item -Path $SourcePath -Destination (Join-Path $StageRoot $Platform.ToLower()) -Recurse -Force } }
}
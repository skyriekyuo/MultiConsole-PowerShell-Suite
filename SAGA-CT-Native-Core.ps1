[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
param(
    [ValidateSet("StartDaemon", "ProbeAll", "ProvisionAndroid", "ProvisionIOS", "AttachUsbBus", "StageSafe", "FetchPayloads", "SortDrop", "StartDnsBlocker")]
    [string]$Mode = "StartDaemon",
    [string]$IosHost = "", [string]$IosUser = "root", [string]$SourcePath = "", [string]$Platform = "switch"
)
$IsWin = ($env:OS -eq "Windows_NT")
$StageRoot = Join-Path $HOME "SAGA-CT-Stage"
$DropRoot  = Join-Path $HOME "SAGA-CT-Drop"
@("3ds","switch","xbox","ps2","ps4","ps5","vita","psp","retrosd","niche","ios","android") | ForEach-Object {
    $d = Join-Path $StageRoot $_; if (-not (Test-Path $d)) { New-Item $d -ItemType Directory -Force | Out-Null }
}
if (-not (Test-Path $DropRoot)) { New-Item $DropRoot -ItemType Directory -Force | Out-Null }

function Get-MeshIp {
    if ($IsWin) {
        $all = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" }
        $ts = $all | Where-Object { $_.IPAddress -like "100.*" } | Select-Object -First 1 -ExpandProperty IPAddress
        if ($ts) { return $ts }
        $ip = $all | Where-Object { $_.InterfaceAlias -match "Wi-Fi|Ethernet|Local Area" } | Select-Object -First 1 -ExpandProperty IPAddress
        if ($ip) { return $ip }
    }
    return "127.0.0.1"
}

function Invoke-SortDrop {
    $map = @{ ".cia"="3ds";".3dsx"="3ds";".nsp"="switch";".xci"="switch";".nsz"="switch";".nro"="switch";".pkg"="ps4";".bin"="ps4";".iso"="ps2";".cso"="psp";".vpk"="vita";".appx"="xbox";".gdi"="niche";".ipa"="ios";".apk"="android" }
    $out = @()
    Get-ChildItem $DropRoot -File -ErrorAction SilentlyContinue | ForEach-Object {
        $p = if ($map.ContainsKey($_.Extension.ToLower())) { $map[$_.Extension.ToLower()] } else { "retrosd" }
        $h = (Get-FileHash $_.FullName -Algorithm SHA256).Hash.Substring(0,12)
        Copy-Item $_.FullName (Join-Path (Join-Path $StageRoot $p) $_.Name) -Force
        $out += "[SORTED] $($_.Name) -> $p/ (SHA256: $h)"
    }
    if ($out.Count -eq 0) { return "Drop folder empty: $DropRoot" }
    return ($out -join "`r`n")
}

function Invoke-FetchPayloads {
    $hdr = @{ "User-Agent" = "SAGA-CT-v36" }
    $apiBase = "https://github.com"
    $list = @(
        @{ R="Steveice10/FBI"; P="3ds"; M="FBI\.3dsx$" },
        @{ R="mtheall/ftpd"; P="3ds"; M="ftpd\.3dsx$" },
        @{ R="astronautlevel2/Anemone3DS"; P="3ds"; M="Anemone3DS\.3dsx$" },
        @{ R="RocketRobz/3DSBank"; P="3ds"; M="3DSBank\.3dsx$" },
        @{ R="Atmosphere-NX/Atmosphere"; P="switch"; M="fusee\.bin$" },
        @{ R="SKGleba/VitaDeploy"; P="vita"; M="VitaDeploy\.vpk$" },
        @{ R="TheOfficialFloW/VitaShell"; P="vita"; M="VitaShell\.vpk$" },
        @{ R="PSP-Archive/ARK-4"; P="psp"; M="ARK_01234\.zip$" }
    )
    foreach ($t in $list) {
        try {
            $rel = Invoke-RestMethod ($apiBase + $t.R + "/releases/latest") -Headers $hdr -TimeoutSec 10
            $a = $rel.assets | Where-Object { $_.name -match $t.M } | Select-Object -First 1
            if ($a) {
                $dst = Join-Path (Join-Path $StageRoot $t.P) $a.name
                Invoke-WebRequest $a.browser_download_url -OutFile $dst -Headers $hdr -UseBasicParsing
                Write-Host "[FETCHED] $($t.R) -> $($t.P)/$($a.name)" -ForegroundColor Green
            }
        } catch { Write-Warning "Skip $($t.R): $($_.Exception.Message)" }
    }
}

function Start-DnsBlocker {
    $blocked = @("nintendo.net","nintendo.com","playstation.net","playstation.com","sonyentertainmentnetwork.com")
    $udp = New-Object System.Net.Sockets.UdpClient(53)
    Write-Host "[DNS] Update-Blocker active on UDP :53" -ForegroundColor Yellow
    while ($true) {
        $ep = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
        $req = $udp.Receive([ref]$ep)
        if ($req.Length -gt 12) {
            $i = 12; $lbls = @()
            while ($i -lt $req.Length -and $req[$i] -ne 0) { $l = $req[$i]; $i++; if ($i+$l -le $req.Length) { $lbls += [System.Text.Encoding]::ASCII.GetString($req,$i,$l); $i += $l } else { break } }
            $dom = ($lbls -join ".").ToLower()
            if ($blocked | Where-Object { $dom -like "*$_" }) {
                $r = New-Object System.Collections.Generic.List[byte]
                $r.Add($req[0]); $r.Add($req[1]); $r.Add(0x81); $r.Add(0x80); $r.Add($req[4]); $r.Add($req[5]); $r.Add(0x00); $r.Add(0x01); $r.Add(0x00); $r.Add(0x00); $r.Add(0x00); $r.Add(0x00)
                for ($k=12; $k -le ($i+4) -and $k -lt $req.Length; $k++) { $r.Add($req[$k]) }
                $r.AddRange([byte[]]@(0xc0,0x0c,0x00,0x01,0x00,0x01,0x00,0x00,0x00,0x3c,0x00,0x04,0x00,0x00,0x00,0x00))
                $b = $r.ToArray(); $udp.Send($b, $b.Length, $ep) | Out-Null
            }
        }
    }
}

function Start-Daemon {
    $ip = Get-MeshIp
    $t8765 = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, 8765); $t8765.Start()
    $t8080 = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, 8080); $t8080.Start()
    $html = "<!DOCTYPE html><html><head><meta charset='utf-8'/><meta name='viewport' content='width=device-width,initial-scale=1'/><title>SAGA-CT v36</title><style>body{background:#090d16;color:#f8fafc;font-family:sans-serif;padding:14px}.pill{background:#000;border:1px solid #334155;border-radius:99px;padding:7px 16px;display:inline-block;margin-bottom:12px;font-size:12px;font-weight:700}.grid{display:grid;grid-template-columns:repeat(4,1fr);gap:10px;margin-bottom:14px}.btn{background:#131c2e;border:1px solid #25344d;color:#38bdf8;padding:12px 6px;border-radius:12px;font-weight:700;font-size:12px;text-align:center;cursor:pointer}.row{display:flex;gap:8px;margin-bottom:10px}input{flex:1;padding:10px;border-radius:10px;border:1px solid #25344d;background:#050811;color:#fff}button.go{padding:10px 16px;border-radius:10px;border:none;background:#38bdf8;color:#090d16;font-weight:700}pre{background:#050811;padding:10px;border-radius:10px;font-size:12px;white-space:pre-wrap;max-height:260px;overflow-y:auto}</style></head><body><div class='pill'>SAGA-CT v36.0 Total Hub &bull; $ip</div><div class='grid'><div class='btn' onclick=""q('Get-Volume | Where-Object DriveLetter | Format-Table -AutoSize | Out-String')"">DRIVES</div><div class='btn' onclick=""q('& `"`$HOME\SAGA-CT-Native-Core.ps1`" -Mode FetchPayloads')"">FETCH</div><div class='btn' onclick=""q('& `"`$HOME\SAGA-CT-Native-Core.ps1`" -Mode SortDrop')"">SORT DROP</div><div class='btn' onclick=""q('tailscale status | Out-String')"">MESH</div></div><div class='row'><input id='c' placeholder='PowerShell command...' onkeydown=""if(event.key==='Enter')r()""><button class='go' onclick='r()'>Run</button></div><pre id='o'>SAGA-CT v36.0 Ready ($ip)</pre><script>async function r(){const v=document.getElementById('c').value;if(!v)return;document.getElementById('o').innerText='Running...';const res=await fetch('/exec?cmd='+encodeURIComponent(v));const d=await res.json();document.getElementById('o').innerText=d.output||'Done.'}function q(v){document.getElementById('c').value=v;r()}</script></body></html>"
    $hb = [System.Text.Encoding]::UTF8.GetBytes($html)
    while ($true) {
        if ($t8765.Pending()) {
            $cl = $t8765.AcceptTcpClient()
            try {
                $st = $cl.GetStream(); $rd = New-Object System.IO.StreamReader($st,[System.Text.Encoding]::ASCII,$false,1024,$true)
                $rl = $rd.ReadLine(); while ($rd.Peek() -ge 0) { if ([string]::IsNullOrEmpty($rd.ReadLine())) { break } }
                if ($rl) {
                    $u = ($rl -split " ")[1]; $p = $u.Split("?")[0]; $q = if ($u.Contains("?")) { $u.Split("?")[1] } else { "" }
                    if ($p -eq "/favicon.ico") { $h = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 204 No Content`r`nConnection: close`r`n`r`n"); $st.Write($h,0,$h.Length) }
                    elseif ($p -eq "/" -or $p -eq "/hud") { $h = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nContent-Length: $($hb.Length)`r`nConnection: close`r`n`r`n"); $st.Write($h,0,$h.Length); $st.Write($hb,0,$hb.Length) }
                    elseif ($p -eq "/status") { $b = [System.Text.Encoding]::UTF8.GetBytes((@{service="SAGA-CT-v36";mesh_ip=$ip;drop=$DropRoot}|ConvertTo-Json -Compress)); $h = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: application/json`r`nContent-Length: $($b.Length)`r`nConnection: close`r`n`r`n"); $st.Write($h,0,$h.Length); $st.Write($b,0,$b.Length) }
                    elseif ($p -eq "/exec") { $ce = ($q -split "&" | Where-Object {$_ -like "cmd=*"} | Select-Object -First 1) -replace "^cmd=",""; $cs = [System.Uri]::UnescapeDataString($ce.Replace("+"," ")); $os = try{(Invoke-Expression $cs 2>&1|Out-String)}catch{$_.Exception.Message}; $b = [System.Text.Encoding]::UTF8.GetBytes((@{output=$os}|ConvertTo-Json -Compress)); $h = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: application/json`r`nContent-Length: $($b.Length)`r`nConnection: close`r`n`r`n"); $st.Write($h,0,$h.Length); $st.Write($b,0,$b.Length) }
                }
            } catch {} finally { $cl.Close() }
        }
        if ($t8080.Pending()) {
            $cl = $t8080.AcceptTcpClient()
            try {
                $st = $cl.GetStream(); $rd = New-Object System.IO.StreamReader($st,[System.Text.Encoding]::ASCII,$false,1024,$true)
                $rl = $rd.ReadLine(); while ($rd.Peek() -ge 0) { if ([string]::IsNullOrEmpty($rd.ReadLine())) { break } }
                if ($rl) {
                    $rel = [System.Uri]::UnescapeDataString(($rl -split " ")[1].Split("?")[0].TrimStart("/")).Replace("/","\")
                    $tf = Join-Path $StageRoot $rel
                    if ((Test-Path $tf) -and -not (Get-Item $tf).PSIsContainer) { $b = [System.IO.File]::ReadAllBytes($tf); $h = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: application/octet-stream`r`nContent-Length: $($b.Length)`r`nConnection: close`r`n`r`n"); $st.Write($h,0,$h.Length); $st.Write($b,0,$b.Length) }
                }
            } catch {} finally { $cl.Close() }
        }
        Start-Sleep -Milliseconds 15
    }
}

switch ($Mode) {
    "StartDaemon"      { Start-Daemon }
    "FetchPayloads"    { Invoke-FetchPayloads }
    "SortDrop"         { Invoke-SortDrop }
    "StartDnsBlocker"  { Start-DnsBlocker }
    "ProbeAll"         { if ($IsWin) { Get-Volume | Where-Object { $_.DriveType -eq "Removable" -and $_.DriveLetter } } }
    "ProvisionAndroid" { adb reverse tcp:8765 tcp:8765; adb reverse tcp:8080 tcp:8080 }
    "ProvisionIOS"     { if ($IosHost) { ssh -o StrictHostKeyChecking=no "$IosUser@$IosHost" "mkdir -p /var/jb/sagact ~/SAGA-CT-Stage" } }
    "AttachUsbBus"     { if ($IsWin) { $l = usbipd list 2>$null | Where-Object { $_ -match "05ac:|0955:7321" } | Select-Object -First 1; if ($l -match "^(\d+-\d+)") { usbipd bind --busid $Matches[1]; usbipd attach --wsl --busid $Matches[1] } } }
    "StageSafe"        { if ($SourcePath -and (Test-Path $SourcePath)) { Copy-Item $SourcePath (Join-Path $StageRoot $Platform.ToLower()) -Recurse -Force } }
}

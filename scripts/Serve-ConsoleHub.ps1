param(
    [string]$Folder = "$HOME\Downloads",
    [int]$Port = 8080
)

$ip = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.InterfaceAlias -notmatch "Loopback|vEthernet|WSL" -and $_.IPAddress -notmatch "^169\.254\." } |
    Select-Object -First 1).IPAddress
if (-not $ip) { $ip = "127.0.0.1" }

$baseUrl = "http://${ip}:${Port}"
Write-Host "`n============================================================" -ForegroundColor Cyan
Write-Host "  OMNI LOCAL WI-FI QR & FILE BEAM SERVER (0 MB INTERNET)" -ForegroundColor Yellow
Write-Host "  Serving Folder: $Folder" -ForegroundColor Green
Write-Host "  Console URL:    $baseUrl" -ForegroundColor Green
Write-Host "============================================================`n" -ForegroundColor Cyan

$pyQr = @"
import http.server, socketserver, os, urllib.parse, qrcode

PORT = $Port
ROOT = r'$Folder'
BASE = '$baseUrl'

class QRHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)
    def list_directory(self, path):
        files = [f for f in sorted(os.listdir(path)) if f.lower().endswith(('.cia','.3dsx','.vpk','.nsp','.nsz','.iso','.nds','.gba','.zip'))]
        html = ['<html><head><title>Omni QR Beam</title><style>body{font-family:sans-serif;background:#0e183a;color:#e6ffff;padding:20px}a{color:#00fff5;font-size:18px}</style></head><body>']
        html.append(f'<h2>Omni Wi-Fi Beam ({BASE})</h2><ul>')
        for f in files:
            url = f'{BASE}/{urllib.parse.quote(f)}'
            html.append(f'<li><a href="{url}">{f}</a></li>')
        html.append('</ul></body></html>')
        encoded = '\n'.join(html).encode('utf-8')
        self.send_response(200)
        self.send_header('Content-type', 'text/html; charset=utf-8')
        self.send_header('Content-Length', str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

qr = qrcode.QRCode(border=1)
qr.add_data(BASE)
qr.make(fit=True)
qr.print_ascii(invert=True)
print(f'\nScan QR or open {BASE} in FBI / VitaShell / Browser. Press Ctrl+C to stop.\n')

with socketserver.TCPServer(('', PORT), QRHandler) as httpd:
    httpd.serve_forever()
"@

$tmpPy = Join-Path $env:TEMP "omni_qr_server.py"
Set-Content -Path $tmpPy -Value $pyQr -Encoding UTF8
python $tmpPy

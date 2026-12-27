import http.server, json, os, platform, socket, socketserver, subprocess, threading, urllib.parse, urllib.request

HOST = "0.0.0.0"
BRIDGE_PORT = 8765
STAGE_PORT = 8080
STAGE_DIR = os.path.expanduser("~/SAGA-CT-Stage")

for p in ["3ds", "switch", "xbox", "ps2", "ps4", "ps5", "vita", "psp", "retrosd", "niche", "ios", "android"]:
    os.makedirs(os.path.join(STAGE_DIR, p), exist_ok=True)

def get_lan_ip():
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"

HUD_HTML = """<!DOCTYPE html>
<html><head><meta charset="utf-8"/><meta name="viewport" content="width=device-width,initial-scale=1"/>
<title>SAGA-CT v25.0 Native HUD</title>
<style>body{font-family:sans-serif;background:#0b132b;color:#f0f4f8;padding:20px}.card{background:#1c2541;border-radius:12px;padding:16px;margin-bottom:14px;border:1px solid #3a506b}input,button{padding:9px;border-radius:8px;border:1px solid #3a506b;background:#0b132b;color:#fff;margin:4px 0}button{background:#3a506b;cursor:pointer}pre{background:#060b19;padding:10px;border-radius:8px;color:#a8dadc;overflow-x:auto}</style>
</head><body>
<div class="card"><h2>SAGA-CT v25.0 Native Hardware & Tri-OS HUD</h2><div id="info">Loading...</div></div>
<div class="card"><h3>Native Shell</h3><input id="cmd" style="width:80%" placeholder="dir or ls"/><button onclick="run()">Run</button><pre id="out">Ready.</pre></div>
<script>
fetch('/status').then(r=>r.json()).then(d=>{document.getElementById('info').innerText=`Host: ${d.system} (${d.arch}) | LAN: ${d.lan_ip} | Bridge :${d.bridge_port} | Stage :${d.stage_port}`;});
function run(){fetch('/exec?cmd='+encodeURIComponent(document.getElementById('cmd').value)).then(r=>r.json()).then(d=>{document.getElementById('out').innerText=(d.stdout||'')+(d.stderr||'')||d.error||'Done';});}
</script></body></html>"""

class BridgeHandler(http.server.BaseHTTPRequestHandler):
    def _json(self, code, data):
        b = json.dumps(data).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def do_GET(self):
        u = urllib.parse.urlparse(self.path)
        q = urllib.parse.parse_qs(u.query)
        if u.path in ["/", "/hud"]:
            b = HUD_HTML.encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(b)))
            self.end_headers()
            self.wfile.write(b)
        elif u.path == "/status":
            self._json(200, {"service": "SAGA-CT-Apex", "version": "25.0", "arch": platform.machine(), "system": platform.system(), "lan_ip": get_lan_ip(), "bridge_port": BRIDGE_PORT, "stage_port": STAGE_PORT, "stage_dir": STAGE_DIR})
        elif u.path == "/exec":
            cmd = q.get("cmd", [""])[0]
            if not cmd:
                self._json(400, {"error": "missing cmd"})
                return
            p = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=30)
            self._json(200, {"returncode": p.returncode, "stdout": p.stdout, "stderr": p.stderr})
        else:
            self._json(404, {"error": "not found"})

    def log_message(self, *args):
        return

class StageHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=STAGE_DIR, **kwargs)
    def log_message(self, *args):
        return

class ThreadedTCP(socketserver.ThreadingMixIn, socketserver.TCPServer):
    allow_reuse_address = True

if __name__ == "__main__":
    s1 = ThreadedTCP((HOST, BRIDGE_PORT), BridgeHandler)
    s2 = ThreadedTCP((HOST, STAGE_PORT), StageHandler)
    threading.Thread(target=s1.serve_forever, daemon=True).start()
    threading.Thread(target=s2.serve_forever, daemon=True).start()
    print(f"[SAGA-CT v25.0] Active on http://127.0.0.1:{BRIDGE_PORT}/ and Stage :{STAGE_PORT}")
    threading.Event().wait()
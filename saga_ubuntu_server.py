import json, os, platform, subprocess
from http.server import BaseHTTPRequestHandler, HTTPServer
class H(BaseHTTPRequestHandler):
    def _j(self, c, d):
        self.send_response(c); self.send_header("Content-Type","application/json"); self.send_header("Access-Control-Allow-Origin","*"); self.end_headers(); self.wfile.write(json.dumps(d).encode())
    def do_GET(self):
        if self.path in ("/","/index.html"):
            u = os.path.join(os.path.dirname(os.path.abspath(__file__)), "saga_dual_core.html")
            if os.path.exists(u):
                self.send_response(200); self.send_header("Content-Type","text/html; charset=utf-8"); self.end_headers(); self.wfile.write(open(u,"rb").read()); return
        self._j(200, {"status":"online","version":"37.1-CleanMesh","os":platform.system(),"arch":platform.machine()})
    def do_POST(self):
        b = json.loads(self.rfile.read(int(self.headers.get("Content-Length",0))).decode() or "{}")
        cmd = b.get("cmd",""); tgt = b.get("target","local")
        args = ["wsl","-u","root","--","bash","-c",cmd] if tgt=="wsl" else cmd
        r = subprocess.run(args, shell=(tgt!="wsl"), capture_output=True, text=True, timeout=20)
        self._j(200, {"target":tgt,"output":((r.stdout or "")+(r.stderr or "")).strip()})
HTTPServer(("0.0.0.0", 8765), H).serve_forever()

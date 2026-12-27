#!/usr/bin/env python3
from http.server import BaseHTTPRequestHandler, HTTPServer
import json, subprocess, os, platform

class SagaHandler(BaseHTTPRequestHandler):
    def _headers(self, code=200):
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()

    def do_OPTIONS(self):
        self._headers(200)

    def do_GET(self):
        self._headers(200)
        info = f"{platform.system()} {platform.machine()} | Load: {os.getloadavg()[0]:.2f}"
        self.wfile.write(json.dumps({"status": info, "core": "SAGA-CT-DAEMON"}).encode())

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        payload = json.loads(self.rfile.read(length).decode() or "{}")
        if self.path == "/exec":
            cmd = payload.get("cmd", "")
            try:
                out = subprocess.check_output(cmd, shell=True, stderr=subprocess.STDOUT, timeout=15).decode()
                self._headers(200)
                self.wfile.write(json.dumps({"output": out}).encode())
            except Exception as e:
                self._headers(200)
                self.wfile.write(json.dumps({"error": str(e)}).encode())
        elif self.path == "/power":
            self._headers(200)
            self.wfile.write(json.dumps({"status": payload.get("action", "ok")}).encode())

if __name__ == "__main__":
    print("SAGA-CT Ubuntu Daemon listening on http://127.0.0.1:8765")
    HTTPServer(("127.0.0.1", 8765), SagaHandler).serve_forever()

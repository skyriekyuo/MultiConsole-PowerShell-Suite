#!/usr/bin/env python3
import json
import os
import platform
import subprocess
from http.server import BaseHTTPRequestHandler, HTTPServer

HOST = "0.0.0.0"
PORT = 8765

class DualPlatformHandler(BaseHTTPRequestHandler):
    def _send_json(self, code, payload):
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(json.dumps(payload).encode("utf-8"))

    def do_GET(self):
                if self.path == "/" or self.path == "/index.html":
            ui_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "saga_dual_core.html")
            if os.path.exists(ui_path):
                self.send_response(200)
                self.send_header("Content-Type", "text/html; charset=utf-8")
                self.end_headers()
                with open(ui_path, "rb") as f:
                    self.wfile.write(f.read())
                return
        if self.path == "/health":
            self._send_json(200, {
                "status": "online",
                "version": "19.0-DualSuperpower",
                "arch": platform.machine(),
                "os": platform.system(),
                "capabilities": {
                    "android_exclusive": ["CATEGORY_HOME_Launcher", "Package_Intents", "Camera2_Torch", "Direct_SD_USB_Host", "ADB_Reverse_8765"],
                    "checkm8_iphone_exclusive": ["Bootrom_Root_Chroot", "Native_ARM64_Ubuntu_22.04", "OpenSSH_Port_22", "Apple_Darwin_Hardware_Hooks"]
                }
            })
        else:
            self._send_json(404, {"error": "unknown endpoint"})

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(length).decode("utf-8") or "{}")
        target = body.get("target", "local")
        cmd = body.get("cmd", "")

        if not cmd:
            self._send_json(400, {"error": "missing cmd"})
            return

        if target == "android":
            full_cmd = ["adb", "shell", cmd]
        elif target == "iphone":
            ip = body.get("ip", "")
            if not ip:
                self._send_json(400, {"error": "missing iphone ip"})
                return
            full_cmd = ["ssh", "-o", "StrictHostKeyChecking=no", f"root@{ip}", f"chroot /var/mobile/ubuntu-arm64 /bin/bash -c '{cmd}'"]
        else:
            full_cmd = ["/bin/bash", "-c", cmd] if os.name != "nt" else ["powershell", "-Command", cmd]

        try:
            out = subprocess.check_output(full_cmd, stderr=subprocess.STDOUT, timeout=15).decode("utf-8", errors="replace")
            self._send_json(200, {"target": target, "output": out})
        except Exception as exc:
            self._send_json(500, {"target": target, "error": str(exc)})

if __name__ == "__main__":
    server = HTTPServer((HOST, PORT), DualPlatformHandler)
    print(f"SAGA-CT v19.0 Dual-Platform Ubuntu Bridge listening on http://{HOST}:{PORT}")
    server.serve_forever()
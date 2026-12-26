#!/usr/bin/env python3
import json
import os
import platform
import subprocess
from http.server import BaseHTTPRequestHandler, HTTPServer

HOST = "0.0.0.0"
PORT = 8765

def detect_device_profile(ua: str, client_ip: str) -> dict:
    u = (ua or "").lower()
    if "xbox" in u:
        return {"device": "Xbox Series X|S / Xbox One", "mode": "xbox-edge-portal", "default_target": "windows", "action_label": "Open Xbox Dev Portal (11443)", "action_cmd": f"Start-Process 'https://{client_ip}:11443'"}
    if "playstation 5" in u or "ps5" in u:
        return {"device": "PlayStation 5", "mode": "playstation-ps5", "default_target": "local", "action_label": "Check PS5 Web/Payload Bridge", "action_cmd": "echo PS5 Node Connected at " + client_ip}
    if "playstation 4" in u or "ps4" in u:
        return {"device": "PlayStation 4 (GoldHEN)", "mode": "playstation-goldhen", "default_target": "local", "action_label": "Probe GoldHEN BinLoader (9090)", "action_cmd": f"Test-NetConnection -ComputerName {client_ip} -Port 9090"}
    if "nintendo switch" in u:
        return {"device": "Nintendo Switch", "mode": "switch-nx-mode", "default_target": "local", "action_label": "Stage Atmosphere & Hekate", "action_cmd": "dir C:\\Skyriekyuo_Universal_Stage\\Switch_SD"}
    if "playstation vita" in u or "vita" in u:
        return {"device": "PS Vita (1GB Internal Ready)", "mode": "vita-internal-1gb", "default_target": "windows", "action_label": "Push VitaDeploy via FTP (1337)", "action_cmd": f"C:\\Skyriekyuo_Universal_Stage\\Universal-Launch-Hub.ps1 -Target Vita-FTP -IpAddress {client_ip}"}
    if "nintendo 3ds" in u or "new nintendo 3ds" in u:
        return {"device": "Nintendo 3DS", "mode": "3ds-luma-mode", "default_target": "windows", "action_label": "Sync 3DS SD Payloads", "action_cmd": "C:\\Skyriekyuo_Universal_Stage\\Universal-Launch-Hub.ps1 -Target 3DS-SD -DriveLetter D"}
    if "iphone" in u or "ipad" in u:
        return {"device": "Apple iPhone / iPad", "mode": "ios-4tier-runtime", "default_target": "iphone", "action_label": "Run ARM64 Ubuntu Chroot Check", "action_cmd": "uname -a"}
    if "android" in u:
        return {"device": "Android Native Node", "mode": "android-native-bridge", "default_target": "android", "action_label": "Query Android Kernel & Storage", "action_cmd": "uname -a && df -h /sdcard"}
    if "steam" in u or "linux" in u:
        return {"device": "Linux / Steam Deck PC", "mode": "desktop-linux-mesh", "default_target": "wsl", "action_label": "Check WSL2 & Linux Kernel", "action_cmd": "uname -a"}
    return {"device": "Windows / Desktop Workstation", "mode": "desktop-full-mesh", "default_target": "local", "action_label": "Run Universal Mesh Scan", "action_cmd": "C:\\Users\\Adiako\\Documents\\GitHub\\SAGA-CT-Ubuntu-iOS\\Deploy-SAGA-CT.ps1"}

class AdaptiveMeshHandler(BaseHTTPRequestHandler):
    def _send_json(self, code, payload):
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(json.dumps(payload).encode("utf-8"))

    def do_GET(self):
        client_ip = self.client_address[0]
        ua = self.headers.get("User-Agent", "")
        if self.path == "/" or self.path == "/index.html":
            ui_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "saga_dual_core.html")
            if os.path.exists(ui_path):
                self.send_response(200)
                self.send_header("Content-Type", "text/html; charset=utf-8")
                self.end_headers()
                with open(ui_path, "rb") as f:
                    self.wfile.write(f.read())
                return
        if self.path == "/device-profile":
            profile = detect_device_profile(ua, client_ip)
            profile["client_ip"] = client_ip
            self._send_json(200, profile)
            return
        if self.path == "/health":
            self._send_json(200, {
                "status": "online",
                "version": "27.0-AdaptivePerDeviceMesh",
                "arch": platform.machine(),
                "os": platform.system(),
                "detected_client": detect_device_profile(ua, client_ip)
            })
            return
        self._send_json(404, {"error": "unknown endpoint"})

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(length).decode("utf-8") or "{}")
        target = body.get("target", "local")
        cmd = body.get("cmd", "")
        ip = body.get("ip", self.client_address[0])
        user = body.get("user", "root")

        if not cmd:
            self._send_json(400, {"error": "missing cmd"})
            return

        if target == "android":
            full_cmd = ["adb", "shell", cmd]
        elif target == "iphone":
            full_cmd = ["ssh", "-o", "StrictHostKeyChecking=no", f"{user}@{ip}", f"chroot /var/mobile/ubuntu-arm64 /bin/bash -c '{cmd}'"]
        elif target == "linux":
            full_cmd = ["ssh", "-o", "StrictHostKeyChecking=no", f"{user}@{ip}", cmd]
        elif target == "wsl":
            full_cmd = ["wsl", "-u", "root", "--", "bash", "-c", cmd]
        elif target == "windows":
            full_cmd = ["powershell", "-NoProfile", "-Command", cmd]
        else:
            full_cmd = ["/bin/bash", "-c", cmd] if os.name != "nt" else ["powershell", "-NoProfile", "-Command", cmd]

        try:
            out = subprocess.check_output(full_cmd, stderr=subprocess.STDOUT, timeout=20).decode("utf-8", errors="replace")
            self._send_json(200, {"target": target, "client_ip": ip, "output": out})
        except Exception as exc:
            self._send_json(500, {"target": target, "error": str(exc)})

if __name__ == "__main__":
    server = HTTPServer((HOST, PORT), AdaptiveMeshHandler)
    print(f"SAGA-CT v27.0 Adaptive Per-Device Mesh listening on http://{HOST}:{PORT}")
    server.serve_forever()
#!/bin/sh
set -e

MODEL=$(uname -m)
IOS_VER=$(sw_vers -productVersion 2>/dev/null || echo "unknown")
echo "=== SAGA-CT v28.0 IPHONE HARDWARE & UBUNTU FULL-STACK INSTALLER ==="
echo "Hardware: $MODEL | iOS: $IOS_VER"

if [ -d "/var/jb" ]; then
    JB_PREFIX="/var/jb"
else
    JB_PREFIX=""
fi

export PATH="$JB_PREFIX/usr/bin:$JB_PREFIX/bin:$JB_PREFIX/usr/sbin:$JB_PREFIX/sbin:/usr/bin:/bin:/usr/sbin:/sbin"
UBUNTU_DIR="/var/mobile/ubuntu-arm64"
ROOTFS_TAR="ubuntu-base-22.04.5-base-arm64.tar.gz"
ROOTFS_URL="https://ubuntu.com"

apt-get update -y || true
apt-get install -y curl tar gzip wget python3 coreutils grep sed || true

mkdir -p "$UBUNTU_DIR"
cd "$UBUNTU_DIR"
if [ ! -f "$ROOTFS_TAR" ]; then
    echo "Downloading Ubuntu 22.04.5 ARM64 rootfs..."
    curl -L -o "$ROOTFS_TAR" "$ROOTFS_URL"
    tar -xzf "$ROOTFS_TAR"
fi

printf "nameserver 1.1.1.1\nnameserver 8.8.8.8\n" > "$UBUNTU_DIR/etc/resolv.conf"
mount -t devfs devfs "$UBUNTU_DIR/dev" 2>/dev/null || true
mount -t proc proc "$UBUNTU_DIR/proc" 2>/dev/null || true
mount -t sysfs sysfs "$UBUNTU_DIR/sys" 2>/dev/null || true

cp -f /var/mobile/saga_ubuntu_server.py "$UBUNTU_DIR/root/saga_ubuntu_server.py" 2>/dev/null || true

# Create boot script inside Ubuntu chroot (with graphical noVNC desktop helper)
cat << 'EOF' > "$UBUNTU_DIR/root/boot_saga.sh"
#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
if [ -f /root/saga_ubuntu_server.py ]; then
    pkill -f saga_ubuntu_server.py || true
    nohup python3 /root/saga_ubuntu_server.py > /root/saga_ios.log 2>&1 &
    echo "[ONLINE] SAGA-CT Ubuntu 22.04.5 ARM64 Server Live on 0.0.0.0:8765 (PID: $!)"
fi
EOF
chmod +x "$UBUNTU_DIR/root/boot_saga.sh"

# Create optional graphical desktop installer script inside Ubuntu chroot
cat << 'EOF' > "$UBUNTU_DIR/root/install_gui_desktop.sh"
#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
apt-get update && apt-get install -y lxqt-core tigervnc-standalone-server novnc websockify dbus-x11
mkdir -p ~/.vnc
echo "sagact" | vncpasswd -f > ~/.vnc/passwd
chmod 600 ~/.vnc/passwd
vncserver :1 -geometry 1280x720 -depth 24
websockify -D --web=/usr/share/novnc/ 6080 localhost:5901
echo "[GUI DESKTOP LIVE] Open Safari on iPhone to http://127.0.0 (Password: sagact)"
EOF
chmod +x "$UBUNTU_DIR/root/install_gui_desktop.sh"

# Create host-side startup script + Apple LaunchDaemon so Ubuntu boots automatically with palera1n
cat << EOF > /var/mobile/start_saga_ios_daemon.sh
#!/bin/sh
mount -t devfs devfs "$UBUNTU_DIR/dev" 2>/dev/null || true
mount -t proc proc "$UBUNTU_DIR/proc" 2>/dev/null || true
mount -t sysfs sysfs "$UBUNTU_DIR/sys" 2>/dev/null || true
chroot "$UBUNTU_DIR" /bin/bash /root/boot_saga.sh
EOF
chmod +x /var/mobile/start_saga_ios_daemon.sh

DAEMON_DIR="$JB_PREFIX/Library/LaunchDaemons"
mkdir -p "$DAEMON_DIR"
cat << 'EOF' > "$DAEMON_DIR/com.sagact.ubuntu.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://apple.com">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.sagact.ubuntu</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/sh</string>
        <string>/var/mobile/start_saga_ios_daemon.sh</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
</dict>
</plist>
EOF
chown root:wheel "$DAEMON_DIR/com.sagact.ubuntu.plist" 2>/dev/null || true
chmod 644 "$DAEMON_DIR/com.sagact.ubuntu.plist"

/var/mobile/start_saga_ios_daemon.sh
echo "[INSTALLED] Auto-Boot LaunchDaemon + Graphical Desktop Script (/root/install_gui_desktop.sh) ready on iPhone!"
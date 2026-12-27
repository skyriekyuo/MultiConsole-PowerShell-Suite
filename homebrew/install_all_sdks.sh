#!/usr/bin/env bash
set -e

echo "=== Installing Prerequisites ==="
sudo apt-get update
sudo apt-get install -y curl wget git build-essential cmake pkg-config libarchive-tools bzip2 xz-utils unzip python3

# 1. devkitPro (3DS + Switch)
if [ ! -d "/opt/devkitpro" ]; then
    echo "=== Installing devkitPro Pacman (3DS + Switch) ==="
    wget -q https://devkitpro.org -O /tmp/install-devkitpro-pacman
    chmod +x /tmp/install-devkitpro-pacman
    sudo /tmp/install-devkitpro-pacman
    sudo dkp-pacman -Syu --noconfirm 3ds-dev switch-dev
fi

# 2. VitaSDK (PS Vita)
if [ ! -d "/usr/local/vitasdk" ]; then
    echo "=== Installing VitaSDK (PS Vita) ==="
    git clone --depth=1 https://github.com /tmp/vdpm
    cd /tmp/vdpm
    ./bootstrap-vitasdk.sh
    ./install-all.sh
fi

# 3. PSPDEV (PSP)
if [ ! -d "/usr/local/pspdev" ]; then
    echo "=== Installing PSPDEV Prebuilt Toolchain (PSP) ==="
    PSP_URL=$(curl -s https://github.com | grep "browser_download_url.*ubuntu.*tar\.gz" | cut -d '"' -f 4 | head -n 1)
    if [ -n "$PSP_URL" ]; then
        wget -q "$PSP_URL" -O /tmp/pspdev.tar.gz
        sudo mkdir -p /usr/local/pspdev
        sudo tar -xzf /tmp/pspdev.tar.gz -C /usr/local/pspdev --strip-components=1
    fi
fi

# 4. Persist SDK paths in ~/.bashrc
grep -q "DEVKITPRO" ~/.bashrc || cat << 'EOF' >> ~/.bashrc
export DEVKITPRO=/opt/devkitpro
export DEVKITARM=${DEVKITPRO}/devkitARM
export DEVKITPPC=${DEVKITPRO}/devkitPPC
export VITASDK=/usr/local/vitasdk
export PSPDEV=/usr/local/pspdev
export PATH=${DEVKITPRO}/tools/bin:${VITASDK}/bin:${PSPDEV}/bin:$PATH
EOF

echo "=== All 4 Console SDKs (3DS, Switch, PS Vita, PSP) Installed! ==="
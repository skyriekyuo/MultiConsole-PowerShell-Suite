#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

if [ "$#" -lt 3 ]; then
  echo "Usage: $0 <xbox-ip> <password> <package-file> [user]" >&2
  exit 1
fi

XBOX_IP="$1"
XBOX_PASS="$2"
PKG_PATH="$3"
XBOX_USER="${4:-admin}"

if [ ! -f "$PKG_PATH" ]; then
  echo "Missing package file: $PKG_PATH" >&2
  exit 1
fi

PKG_NAME="$(basename "$PKG_PATH")"
ENC_NAME="$(python -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$PKG_NAME")"
PKG_DIR="$(dirname "$PKG_PATH")"

CURL_ARGS=(
  -k
  -fS
  -u "${XBOX_USER}:${XBOX_PASS}"
  -F "package=@${PKG_PATH}"
)

if [ -d "${PKG_DIR}/Dependencies" ]; then
  i=0
  for dep in "${PKG_DIR}/Dependencies/"*.appx "${PKG_DIR}/Dependencies/"*.msix; do
    [ -f "$dep" ] || continue
    CURL_ARGS+=(-F "dependency${i}=@${dep}")
    i=$((i + 1))
  done
fi

curl "${CURL_ARGS[@]}" "https://${XBOX_IP}:11443/api/app/packagemanager/package?package=${ENC_NAME}"
echo "Uploaded ${PKG_NAME} to ${XBOX_IP}:11443"

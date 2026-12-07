#!/bin/sh

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

BIN="/usr/bin/cloudflared"
INIT="/etc/init.d/cloudflared"
CONFIG_DIR="/etc/cloudflared"
TOKEN_FILE="$CONFIG_DIR/token"

URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64"

[ "$(id -u)" -eq 0 ] || {
    echo "ERROR: Run as root."
    exit 1
}

[ "$(uname -m)" = "aarch64" ] || {
    echo "ERROR: Unsupported architecture."
    exit 1
}

[ -f "$SCRIPT_DIR/cloudflared.init" ] || {
    echo "ERROR: Missing cloudflared.init."
    exit 1
}

[ ! -e "$BIN" ] && [ ! -e "$INIT" ] || {
    echo "ERROR: Existing installation detected."
    echo "Use upgrade.sh or inspect existing files."
    exit 1
}

TMP="$(mktemp /usr/bin/cloudflared.new.XXXXXX)"

trap 'rm -f "$TMP"' EXIT
trap 'exit 1' INT TERM

echo "[1/5] Preparing cloudflared binary..."

if [ -n "${1:-}" ]; then
    [ -f "$1" ] || {
        echo "ERROR: Local binary not found."
        exit 1
    }

    echo "Using local binary: $1"
    cp "$1" "$TMP"
else
    echo "Downloading latest ARM64 release..."

    curl -4 -fL \
        --retry 3 \
        --retry-delay 5 \
        --connect-timeout 30 \
        --max-time 300 \
        --speed-limit 1024 \
        --speed-time 60 \
        --progress-bar \
        -o "$TMP" "$URL"
fi

chmod 755 "$TMP"

echo "[2/5] Checking binary compatibility..."

"$TMP" --version

"$TMP" tunnel run --help | grep -q -- '--token-file' || {
    echo "ERROR: Binary does not support --token-file."
    exit 1
}

echo "[3/5] Configuring tunnel token..."

mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"

if [ ! -s "$TOKEN_FILE" ]; then
    TOKEN=""

    printf "Enter Cloudflare Tunnel token: "

    if ! read -r -s TOKEN 2>/dev/null; then
        echo
        echo "Warning: Token input will be visible."
        printf "Enter Cloudflare Tunnel token: "
        read -r TOKEN
    fi

    echo

    [ -n "$TOKEN" ] || {
        echo "ERROR: Empty token."
        exit 1
    }

    (
        umask 077
        printf '%s' "$TOKEN" > "$TOKEN_FILE"
    )

    unset TOKEN
else
    echo "Existing token preserved."
fi

chown root:root "$TOKEN_FILE"
chmod 600 "$TOKEN_FILE"

echo "[4/5] Installing service..."

mv -f "$TMP" "$BIN"

cp "$SCRIPT_DIR/cloudflared.init" "$INIT"
chmod 755 "$INIT"

echo "[5/5] Installation completed."

"$BIN" --version

echo
echo "Run ./enable.sh to enable and start cloudflared."


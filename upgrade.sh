#!/bin/sh

set -eu

BIN="/usr/bin/cloudflared"
BACKUP="${BIN}.bak"
SERVICE="/etc/init.d/cloudflared"

URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64"

[ "$(id -u)" -eq 0 ] || {
    echo "ERROR: Run as root."
    exit 1
}

[ "$(uname -m)" = "aarch64" ] || {
    echo "ERROR: Unsupported architecture."
    exit 1
}

[ -x "$BIN" ] && [ -x "$SERVICE" ] || {
    echo "ERROR: Cloudflared is not installed."
    exit 1
}

TMP="$(mktemp /usr/bin/cloudflared.new.XXXXXX)"

trap 'rm -f "$TMP"' EXIT
trap 'exit 1' INT TERM

CURRENT_VERSION="$("$BIN" --version)"

echo "Current version:"
echo "$CURRENT_VERSION"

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

NEW_VERSION="$("$TMP" --version)"

echo "New version:"
echo "$NEW_VERSION"

if [ "$CURRENT_VERSION" = "$NEW_VERSION" ]; then
    echo "Already up to date."
    exit 0
fi

"$TMP" tunnel run --help | grep -q -- '--token-file' || {
    echo "ERROR: Incompatible binary."
    exit 1
}

WAS_RUNNING=0

if "$SERVICE" running >/dev/null 2>&1; then
    WAS_RUNNING=1
fi

echo "Backing up current binary..."

cp -p "$BIN" "$BACKUP"

echo "Installing new binary..."

mv -f "$TMP" "$BIN"

if [ "$WAS_RUNNING" -eq 1 ]; then
    echo "Restarting cloudflared..."

    if "$SERVICE" restart; then
        sleep 10

        if "$SERVICE" running >/dev/null 2>&1; then
            echo "Upgrade successful."
            "$BIN" --version
            exit 0
        fi
    fi

    echo "ERROR: Restart failed."
    echo "Restoring previous binary..."

    "$SERVICE" stop || true

    mv -f "$BACKUP" "$BIN"

    "$SERVICE" start

    echo "Rollback performed."
    "$BIN" --version

    exit 1
fi

echo "Service was stopped. Leaving it stopped."
echo "Upgrade successful."

"$BIN" --version


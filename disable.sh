#!/bin/sh

set -eu

SERVICE="/etc/init.d/cloudflared"

[ "$(id -u)" -eq 0 ] || {
    echo "ERROR: Run as root."
    exit 1
}

[ -x "$SERVICE" ] || {
    echo "ERROR: Cloudflared service not installed."
    exit 1
}

echo "Disabling cloudflared..."

"$SERVICE" disable

if "$SERVICE" running >/dev/null 2>&1; then
    "$SERVICE" stop
fi

echo "Cloudflared stopped and disabled."


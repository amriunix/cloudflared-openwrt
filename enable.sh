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

[ -x /usr/bin/cloudflared ] || {
    echo "ERROR: Binary missing."
    exit 1
}

[ -s /etc/cloudflared/token ] || {
    echo "ERROR: Tunnel token missing."
    exit 1
}

echo "Enabling cloudflared..."

"$SERVICE" enable

if ! "$SERVICE" running >/dev/null 2>&1; then
    "$SERVICE" start
fi

sleep 3

if "$SERVICE" running >/dev/null 2>&1; then
    echo "Cloudflared is running."
else
    echo "WARNING: Cloudflared is not running."
    logread -e cloudflared | tail -n 20
    exit 1
fi

echo "Automatic startup enabled."


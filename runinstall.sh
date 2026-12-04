#!/usr/bin/env bash
set -euo pipefail

VERSION="2.15.1"
URL="https://raw.githubusercontent.com/aliturke8430-dot/tun/main/kariz-2.15.1.tar.gz"
SHA="ecb9f454427f95b5510a1fbbc07bbf160a254b1e1bf16982be5f4c0410304759"

if [[ $# -ne 2 || "$1" != "--agent" || "$2" != kz1_* ]]; then
    echo "Usage: runinstall.sh --agent JOIN_CODE"
    exit 1
fi

if [[ "$(id -u)" -ne 0 ]]; then
    echo "Run as root"
    exit 1
fi

JOIN="$2"

if [[ -f /etc/kariz-panel/panel.toml ]] || systemctl is-active --quiet kariz-panel; then
    echo "Main panel detected. Aborting for safety."
    exit 1
fi

if [[ -x /usr/local/bin/kariz-panel || -e /etc/kariz-panel || -e /usr/local/bin/kariz || -e /usr/local/bin/kariz-manager ]]; then

    echo "Existing Kariz installation detected."

    read -rp "Backup and reconnect this node? [y/N]: " CONFIRM </dev/tty

    if [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]]; then
        echo "Cancelled."
        exit 0
    fi

    umask 077
    BACKUP="/root/kariz-backup-$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$BACKUP"/{bin,config,services}

    for f in kariz kariz-manager kariz-panel; do
        if [[ -e "/usr/local/bin/$f" ]]; then
            cp -a "/usr/local/bin/$f" "$BACKUP/bin/"
        fi
    done

    if [[ -d /etc/kariz-panel ]]; then
        cp -a /etc/kariz-panel "$BACKUP/config/"
    fi

    for f in /etc/systemd/system/kariz*.service; do
        [[ -f "$f" ]] || continue
        cp -a "$f" "$BACKUP/services/"
    done

    echo "Backup saved: $BACKUP"
fi

CURRENT=""

if [[ -x /usr/local/bin/kariz-panel ]]; then
    CURRENT=$(/usr/local/bin/kariz-panel --version 2>/dev/null || true)
fi

if [[ "$CURRENT" == "kariz-panel $VERSION" && -x /usr/local/bin/kariz && -x /usr/local/bin/kariz-manager ]]; then

    echo "Kariz $VERSION already installed."

else

    echo "Installing Kariz $VERSION..."

    TMP=$(mktemp -d)
    trap 'rm -rf "$TMP"' EXIT

    curl -fL --retry 3 "$URL" -o "$TMP/kariz.tar.gz"

    echo "$SHA  $TMP/kariz.tar.gz" | sha256sum -c -

    tar -xzf "$TMP/kariz.tar.gz" -C "$TMP"

    "$TMP/kariz-panel" --version

    for f in kariz kariz-manager kariz-panel; do
        install -m 755 "$TMP/$f" "/usr/local/bin/$f.new"
    done

    for f in kariz kariz-manager kariz-panel; do
        mv -f "/usr/local/bin/$f.new" "/usr/local/bin/$f"
    done

fi

echo "Connecting node to panel..."

KARIZ_NO_UPDATE_CHECK=1 /usr/local/bin/kariz-manager --agent "$JOIN" </dev/tty

sleep 3

if systemctl is-active --quiet kariz-agent; then
    echo "Kariz agent service is running."
else
    echo "Agent service failed. Check logs."
    exit 1
fi

#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 || "$1" != "--agent" || -z "$2" ]]; then
    echo "Usage: runinstall.sh --agent JOIN_CODE"
    exit 1
fi

if [[ "$(id -u)" -ne 0 ]]; then
    echo "Run as root"
    exit 1
fi

JOIN="$2"

if [[ -e /etc/kariz-panel || -e /usr/local/bin/kariz-panel || -e /usr/local/bin/kariz || -e /usr/local/bin/kariz-manager ]]; then
    echo "Kariz already installed. Aborting."
    exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

curl -fL --retry 3 \
https://raw.githubusercontent.com/aliturke8430-dot/tun/main/kariz-2.15.1.tar.gz \
-o "$TMP/kariz.tar.gz"

echo "ecb9f454427f95b5510a1fbbc07bbf160a254b1e1bf16982be5f4c0410304759  $TMP/kariz.tar.gz" | sha256sum -c -

tar -xzf "$TMP/kariz.tar.gz" -C "$TMP"

install -m 755 "$TMP/kariz" /usr/local/bin/kariz
install -m 755 "$TMP/kariz-manager" /usr/local/bin/kariz-manager
install -m 755 "$TMP/kariz-panel" /usr/local/bin/kariz-panel

/usr/local/bin/kariz-panel --version

echo "Kariz installed successfully"

KARIZ_NO_UPDATE_CHECK=1 /usr/local/bin/kariz-manager --agent "$JOIN"

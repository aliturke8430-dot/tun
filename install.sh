#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root"
    exit 1
fi

if [ -e /etc/kariz-panel ] || [ -e /usr/local/bin/kariz-panel ]; then
    echo "Kariz already installed. Aborting."
    exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

curl -fL --retry 3 \
https://raw.githubusercontent.com/aliturke8430-dot/tun/main/kariz-offline.tar.gz \
-o "$TMP/kariz.tar.gz"

echo "49f21290a5b4c048c0be6a6f5bd81f8853fc230057d3d916e6892f74752f799f  $TMP/kariz.tar.gz" | sha256sum -c -

tar -xzf "$TMP/kariz.tar.gz" -C "$TMP"

install -m 755 "$TMP/kariz" /usr/local/bin/kariz
install -m 755 "$TMP/kariz-manager" /usr/local/bin/kariz-manager
install -m 755 "$TMP/kariz-panel" /usr/local/bin/kariz-panel

/usr/local/bin/kariz-panel --version

echo "Kariz binaries installed successfully"
read -rsp "Enter join code: " JOIN
echo

/usr/local/bin/kariz-manager --agent "$JOIN"

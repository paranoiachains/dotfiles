#!/usr/bin/env bash
set -euo pipefail

dev=$(ip -4 route show default 2>/dev/null | awk '{print $5; exit}')

if [[ -z "$dev" ]]; then
    printf 'off\nOffline\n'
elif [[ "$dev" == wl* ]]; then
    ssid=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes" {print $2; exit}')
    printf 'wifi\n%s\n' "${ssid:-Wi-Fi}"
else
    printf 'eth\nLAN\n'
fi

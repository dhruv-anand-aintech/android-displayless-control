#!/usr/bin/env bash
set -euo pipefail

serial="${ANDROID_SERIAL:-}"
port="${ADB_TCP_PORT:-5555}"
adb_args=()
if [[ -n "$serial" ]]; then
  adb_args=(-s "$serial")
fi

adb "${adb_args[@]}" wait-for-device
adb "${adb_args[@]}" shell "su -c 'setprop persist.adb.tcp.port $port; setprop service.adb.tcp.port $port; stop adbd; start adbd'"
sleep 3
adb "${adb_args[@]}" wait-for-device
adb "${adb_args[@]}" shell "su -c 'iptables -C INPUT -i tun0 -p tcp --dport $port -j ACCEPT 2>/dev/null || iptables -I INPUT 1 -i tun0 -p tcp --dport $port -j ACCEPT; iptables -C INPUT -p tcp --dport $port -j DROP 2>/dev/null || iptables -A INPUT -p tcp --dport $port -j DROP; iptables -S INPUT | grep $port; ss -ltnp | grep $port'"

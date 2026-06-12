#!/system/bin/sh
# Magisk service.d script for displayless recovery.
# Enables TCP ADB, then restricts port 5555 to the Tailscale/VPN interface.

PORT="${ADB_TCP_PORT:-5555}"

setprop persist.adb.tcp.port "$PORT"
setprop service.adb.tcp.port "$PORT"
stop adbd
start adbd

for i in $(seq 1 180); do
  if ip link show tun0 >/dev/null 2>&1; then
    iptables -C INPUT -i tun0 -p tcp --dport "$PORT" -j ACCEPT 2>/dev/null || iptables -I INPUT 1 -i tun0 -p tcp --dport "$PORT" -j ACCEPT
    iptables -C INPUT -p tcp --dport "$PORT" -j DROP 2>/dev/null || iptables -A INPUT -p tcp --dport "$PORT" -j DROP
    break
  fi
  sleep 1
done

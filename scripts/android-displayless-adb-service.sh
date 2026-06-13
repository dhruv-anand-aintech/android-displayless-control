#!/system/bin/sh
# Magisk service.d script for displayless recovery.
# Keeps TCP ADB available only over Tailscale, even if Tailscale starts late or
# Android flushes iptables rules after boot.

PORT="${ADB_TCP_PORT:-5555}"
LOG="${DISPLAYLESS_ADB_LOG:-/data/adb/displayless-adb.log}"
TAILSCALE_PACKAGE="${TAILSCALE_PACKAGE:-com.tailscale.ipn}"
TERMUX_PACKAGE="${TERMUX_PACKAGE:-com.termux}"

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"
}

ensure_adb_tcp() {
  current="$(getprop service.adb.tcp.port)"
  persist="$(getprop persist.adb.tcp.port)"
  if [ "$current" != "$PORT" ] || [ "$persist" != "$PORT" ]; then
    setprop persist.adb.tcp.port "$PORT"
    setprop service.adb.tcp.port "$PORT"
    stop adbd
    start adbd
    log "restarted adbd on tcp:$PORT"
  fi
}

ensure_firewall() {
  iptables -C INPUT -p tcp --dport "$PORT" -j DROP 2>/dev/null || \
    iptables -A INPUT -p tcp --dport "$PORT" -j DROP

  if ip link show tun0 >/dev/null 2>&1; then
    iptables -C INPUT -i tun0 -p tcp --dport "$PORT" -j ACCEPT 2>/dev/null || \
      iptables -I INPUT 1 -i tun0 -p tcp --dport "$PORT" -j ACCEPT
  fi
}

ensure_app_survival() {
  settings put secure always_on_vpn_app "$TAILSCALE_PACKAGE" >/dev/null 2>&1 || true
  settings put secure always_on_vpn_lockdown 0 >/dev/null 2>&1 || true
  cmd deviceidle whitelist +"$TAILSCALE_PACKAGE" >/dev/null 2>&1 || true
  cmd package set-stopped-state "$TAILSCALE_PACKAGE" false >/dev/null 2>&1 || true
  cmd appops set "$TAILSCALE_PACKAGE" RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1 || true
  cmd appops set "$TAILSCALE_PACKAGE" RUN_IN_BACKGROUND allow >/dev/null 2>&1 || true
  cmd appops set "$TAILSCALE_PACKAGE" WAKE_LOCK allow >/dev/null 2>&1 || true

  if pm path "$TERMUX_PACKAGE" >/dev/null 2>&1; then
    cmd deviceidle whitelist +"$TERMUX_PACKAGE" >/dev/null 2>&1 || true
    cmd appops set "$TERMUX_PACKAGE" RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1 || true
    cmd appops set "$TERMUX_PACKAGE" RUN_IN_BACKGROUND allow >/dev/null 2>&1 || true
    cmd appops set "$TERMUX_PACKAGE" WAKE_LOCK allow >/dev/null 2>&1 || true
  fi
}

log "displayless adb service starting"

while true; do
  ensure_adb_tcp
  ensure_firewall
  ensure_app_survival
  sleep 15
done

#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
env_file="$repo_root/.phone-remote.env"
socket="${TAILSCALE_SOCKET:-$repo_root/.tailscaled.sock}"
local_port="${PHONE_LOCAL_ADB_PORT:-5556}"
target="${PHONE_TAILSCALE_HOST:-${PHONE_TAILSCALE_IP:-}}"
log="${PHONE_RELAY_LOG:-$repo_root/.phone-relay.log}"

if [[ -z "$target" && -f "$env_file" ]]; then
  # shellcheck disable=SC1090
  source "$env_file"
  target="${PHONE_TAILSCALE_HOST:-${PHONE_TAILSCALE_IP:-}}"
fi

if [[ -z "$target" ]]; then
  echo "$(date '+%Y-%m-%d %H:%M:%S') missing PHONE_TAILSCALE_HOST" >> "$log"
  exit 2
fi

"$repo_root/scripts/start-mac-tailscale-userspace.sh" >> "$log" 2>&1

while true; do
  if ! pgrep -f "socat TCP-LISTEN:${local_port}.*tailscale .* nc ${target} 5555" >/dev/null 2>&1; then
    pkill -f "socat TCP-LISTEN:${local_port}" 2>/dev/null || true
    echo "$(date '+%Y-%m-%d %H:%M:%S') starting relay 127.0.0.1:${local_port} -> ${target}:5555" >> "$log"
    if [[ -S "$socket" ]]; then
      socat "TCP-LISTEN:${local_port},bind=127.0.0.1,reuseaddr,fork" "EXEC:tailscale --socket=${socket} nc ${target} 5555" >> "$log" 2>&1 &
    else
      socat "TCP-LISTEN:${local_port},bind=127.0.0.1,reuseaddr,fork" "EXEC:tailscale nc ${target} 5555" >> "$log" 2>&1 &
    fi
  fi

  if adb devices | grep -q "^127[.]0[.]0[.]1:${local_port}[[:space:]]*offline"; then
    adb disconnect "127.0.0.1:${local_port}" >/dev/null 2>&1 || true
  fi

  adb connect "127.0.0.1:${local_port}" >/dev/null 2>&1 || true
  sleep 15
done

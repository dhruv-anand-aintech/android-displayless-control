#!/usr/bin/env bash
set -euo pipefail

target="${1:-${PHONE_TAILSCALE_HOST:-}}"
if [[ $# -gt 0 && "${1:-}" != --* ]]; then
  shift
fi
scrcpy_args=("$@")

if [[ -z "$target" && -f .phone-remote.env ]]; then
  # shellcheck disable=SC1091
  source ./.phone-remote.env
  target="${PHONE_TAILSCALE_HOST:-${PHONE_TAILSCALE_IP:-}}"
fi

if [[ -z "$target" ]]; then
  cat >&2 <<'EOF'
Usage:
  scripts/control-phone-internet.sh <phone-tailscale-ip-or-name>

Or create .phone-remote.env with:
  PHONE_TAILSCALE_HOST=100.x.y.z
EOF
  exit 2
fi

target="${target#adb://}"
target="${target%:5555}"

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
socket="${TAILSCALE_SOCKET:-$repo_root/.tailscaled.sock}"
local_port="${PHONE_LOCAL_ADB_PORT:-5556}"
relay_log="$repo_root/.tailscale-adb-relay.log"
window_title="${PHONE_SCRCPY_WINDOW_TITLE:-Android displayless control}"
max_size="${PHONE_SCRCPY_MAX_SIZE:-1024}"
max_fps="${PHONE_SCRCPY_MAX_FPS:-30}"
video_bit_rate="${PHONE_SCRCPY_VIDEO_BIT_RATE:-4M}"

if [[ "${PHONE_ALLOW_MULTIPLE_SCRCPY:-0}" != "1" ]] && pgrep -f "scrcpy .*${window_title}" >/dev/null 2>&1; then
  echo "scrcpy window already running for '${window_title}'. Set PHONE_ALLOW_MULTIPLE_SCRCPY=1 to open another." >&2
  exit 1
fi

adb disconnect "127.0.0.1:${local_port}" >/dev/null 2>&1 || true
pkill -f "socat TCP-LISTEN:${local_port}.*tailscale .* nc ${target} 5555" 2>/dev/null || true

if [[ -S "$socket" ]]; then
  socat "TCP-LISTEN:${local_port},bind=127.0.0.1,reuseaddr,fork" "EXEC:tailscale --socket=${socket} nc ${target} 5555" >"$relay_log" 2>&1 &
else
  socat "TCP-LISTEN:${local_port},bind=127.0.0.1,reuseaddr,fork" "EXEC:tailscale nc ${target} 5555" >"$relay_log" 2>&1 &
fi
relay_pid=$!
trap 'kill "$relay_pid" 2>/dev/null || true' EXIT

sleep 1
adb connect "127.0.0.1:${local_port}"

exec scrcpy \
  --tcpip="127.0.0.1:${local_port}" \
  --no-audio \
  --max-size="$max_size" \
  --max-fps="$max_fps" \
  --video-bit-rate="$video_bit_rate" \
  --window-title="$window_title" \
  "${scrcpy_args[@]}"

#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
state="${TAILSCALE_STATE:-$repo_root/.tailscale-state}"
socket="${TAILSCALE_SOCKET:-$repo_root/.tailscaled.sock}"
log="${TAILSCALED_LOG:-$repo_root/.tailscaled.log}"

if [[ -S "$socket" ]] && tailscale --socket="$socket" status >/dev/null 2>&1; then
  tailscale --socket="$socket" status
  exit 0
fi

mkdir -p "$(dirname "$state")"
nohup tailscaled --state="$state" --socket="$socket" --tun=userspace-networking >"$log" 2>&1 &
sleep 2

tailscale --socket="$socket" status || {
  echo "If this is first run, authenticate with:" >&2
  echo "  tailscale --socket=$socket up" >&2
  exit 1
}

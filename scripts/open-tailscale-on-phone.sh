#!/usr/bin/env bash
set -euo pipefail

serial="${ANDROID_SERIAL:-}"
adb_args=()
if [[ -n "$serial" ]]; then
  adb_args=(-s "$serial")
fi

adb "${adb_args[@]}" wait-for-device
adb "${adb_args[@]}" shell 'input keyevent WAKEUP' >/dev/null
adb "${adb_args[@]}" shell 'wm dismiss-keyguard' >/dev/null 2>&1 || true
adb "${adb_args[@]}" shell 'monkey -p com.tailscale.ipn 1' >/dev/null

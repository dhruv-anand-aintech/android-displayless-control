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

adb "${adb_args[@]}" shell 'su -c "settings put global adb_enabled 1"'
adb "${adb_args[@]}" shell 'su -c "settings put global development_settings_enabled 1"'
adb "${adb_args[@]}" shell 'su -c "settings put global stay_on_while_plugged_in 3"'
adb "${adb_args[@]}" shell 'su -c "settings put system screen_off_timeout 1800000"'

adb "${adb_args[@]}" devices -l

#!/usr/bin/env bash
set -euo pipefail

serial="${ANDROID_SERIAL:-}"
adb_args=()
if [[ -n "$serial" ]]; then
  adb_args=(-s "$serial")
fi

adb "${adb_args[@]}" wait-for-device
adb "${adb_args[@]}" shell 'su -c "
settings put global window_animation_scale 0
settings put global transition_animation_scale 0
settings put global animator_duration_scale 0
settings put system screen_off_timeout 15000
settings put system screen_brightness_mode 0
settings put system screen_brightness 1
settings put global stay_on_while_plugged_in 0
settings put global low_power 1
settings put global adaptive_battery_management_enabled 1
settings put global app_standby_enabled 1
settings put global forced_app_standby_enabled 1
settings put global wifi_scan_always_enabled 0
settings put global ble_scan_always_enabled 0
settings put global mobile_data_always_on 0
cmd power set-mode 1 2>/dev/null || true
cmd deviceidle enable 2>/dev/null || true
cmd deviceidle force-idle 2>/dev/null || true
cmd jobscheduler monitor-battery on 2>/dev/null || true
cmd netpolicy set restrict-background true 2>/dev/null || true
"'

adb "${adb_args[@]}" shell 'settings get global window_animation_scale; settings get global transition_animation_scale; settings get global animator_duration_scale; settings get global low_power'

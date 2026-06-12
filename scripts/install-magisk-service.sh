#!/usr/bin/env bash
set -euo pipefail

serial="${ANDROID_SERIAL:-}"
adb_args=()
if [[ -n "$serial" ]]; then
  adb_args=(-s "$serial")
fi

adb "${adb_args[@]}" wait-for-device
adb "${adb_args[@]}" push "$(dirname "$0")/android-displayless-adb-service.sh" /sdcard/90-displayless-adb.sh >/dev/null
adb "${adb_args[@]}" shell 'su -c "mkdir -p /data/adb/service.d && cp /sdcard/90-displayless-adb.sh /data/adb/service.d/90-displayless-adb.sh && chown root:root /data/adb/service.d/90-displayless-adb.sh && chmod 700 /data/adb/service.d/90-displayless-adb.sh"'
adb "${adb_args[@]}" shell 'su -c "ls -l /data/adb/service.d/90-displayless-adb.sh"'

echo "Installed Magisk boot service. Run scripts/restart-adb-tcp.sh to apply it now."

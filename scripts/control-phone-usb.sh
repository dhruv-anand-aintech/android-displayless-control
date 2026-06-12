#!/usr/bin/env bash
set -euo pipefail

"$(dirname "$0")/prepare-displayless-phone.sh"

window_title="${PHONE_SCRCPY_WINDOW_TITLE:-Android USB control}"
max_size="${PHONE_SCRCPY_MAX_SIZE:-1024}"
max_fps="${PHONE_SCRCPY_MAX_FPS:-30}"
video_bit_rate="${PHONE_SCRCPY_VIDEO_BIT_RATE:-4M}"

exec scrcpy \
  --no-audio \
  --max-size="$max_size" \
  --max-fps="$max_fps" \
  --video-bit-rate="$video_bit_rate" \
  --window-title="$window_title"

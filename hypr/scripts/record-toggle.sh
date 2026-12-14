#!/usr/bin/env bash
# Toggle screen recording. Usage: record-toggle.sh [region|full]
if pgrep -x wf-recorder >/dev/null; then
  pkill -INT -x wf-recorder && notify-send "Recording" "saved to ~/Videos"
  exit
fi
mkdir -p ~/Videos
out=~/Videos/rec-$(date +%Y%m%d-%H%M%S).mp4
if [ "$1" = "full" ]; then
  notify-send "Recording" "full screen started, press again to stop"
  wf-recorder -f "$out"
else
  geom=$(slurp) || exit
  notify-send "Recording" "region started, press again to stop"
  wf-recorder -g "$geom" -f "$out"
fi

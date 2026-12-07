#!/usr/bin/env bash
if pgrep -f wrti-live >/dev/null; then
  pkill -f wrti-live && notify-send "WRTI Jazz" "stopped"
else
  setsid -f mpv --no-terminal --no-video https://wrti-live.streamguys1.com/jazz-mp3
  notify-send "WRTI Jazz" "playing"
fi

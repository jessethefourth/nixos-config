#!/usr/bin/env bash
# qutebrowser ,m and ,M : play the page or a hinted link in mpv
notify-send -t 5000 "mpv" "loading ${1:0:60}..."
exec mpv "$1"

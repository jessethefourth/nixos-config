#!/usr/bin/env bash
notify-send -t 5000 "mpv" "loading ${1:0:60}..."
exec mpv "$1"

#!/usr/bin/env bash
# SUPER + Y. opens youtube (brave-yt) without touching what's on screen:
#   1. window rule in hyprland.lua drops the window on the scratchpad, silently
#   2. wait here until the page has loaded (title turns into "...YouTube")
#   3. move it to ws4 with follow = false, so you stay where you are
# the scratchpad is never shown, so you don't see any of this happen
ws=4
class='^brave-www\.youtube\.com'

yt_windows() { hyprctl clients -j | jq -r --arg c "$class" '.[] | select(.class | test($c)) | .address'; }

before=$(yt_windows)
brave-yt >/dev/null 2>&1 &

# find the new window (give up after 15s)
addr=""
for _ in $(seq 150); do
  addr=$(comm -13 <(sort <<<"$before") <(yt_windows | sort) | head -1)
  [ -n "$addr" ] && break
  sleep 0.1
done
[ -z "$addr" ] && exit 1

# wait for the page to load (give up after 30s and move it anyway)
for _ in $(seq 300); do
  title=$(hyprctl clients -j | jq -r --arg a "$addr" '.[] | select(.address == $a) | .title')
  [ -z "$title" ] && exit 0        # window got closed
  [[ $title == *YouTube* ]] && { sleep 1; break; }
  sleep 0.1
done

hyprctl dispatch "hl.dsp.window.move({ workspace = $ws, window = \"address:$addr\", follow = false })" >/dev/null

#!/usr/bin/env bash
# SUPER + X : lock / logout / suspend / reboot / shutdown
choice=$(printf '%s\n' lock logout suspend reboot shutdown | fuzzel --dmenu -p "power ")
case "$choice" in
  lock)     loginctl lock-session ;;
  logout)   loginctl terminate-user "$USER" ;;
  suspend)  systemctl suspend ;;
  reboot)   systemctl reboot ;;
  shutdown) systemctl poweroff ;;
esac

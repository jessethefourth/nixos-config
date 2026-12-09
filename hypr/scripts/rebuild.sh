#!/usr/bin/env bash
# SUPER + CTRL + R : rebuild nixos from ~/nixos-config in a kitty window
# asks for the sudo password there, mako says how it went.
# success closes the window, failure keeps it open to read the error
flake="$HOME/nixos-config#nixos"

echo "sudo nixos-rebuild switch --flake $flake"
echo
if sudo nixos-rebuild switch --flake "$flake"; then
    notify-send -a nixos "rebuild done" "generation $(readlink /nix/var/nix/profiles/system | tr -dc 0-9)"
else
    notify-send -a nixos -u critical "rebuild failed" "see the rebuild window"
    echo
    read -rn1 -p "rebuild failed, press any key to close"
fi

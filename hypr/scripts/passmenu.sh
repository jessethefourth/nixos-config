#!/usr/bin/env bash
# SUPER + P : pick a pass entry in fuzzel, copies the password
# based on passmenu from https://git.zx2c4.com/password-store/tree/contrib/dmenu/passmenu
shopt -s nullglob globstar
prefix=${PASSWORD_STORE_DIR:-$HOME/.password-store}
files=("$prefix"/**/*.gpg)
files=("${files[@]#"$prefix"/}")
files=("${files[@]%.gpg}")
entry=$(printf '%s\n' "${files[@]}" | fuzzel --dmenu -p "pass ") || exit
[ -n "$entry" ] && pass show -c "$entry"

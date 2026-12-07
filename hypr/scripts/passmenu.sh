#!/usr/bin/env bash
shopt -s nullglob globstar
prefix=${PASSWORD_STORE_DIR:-$HOME/.password-store}
files=("$prefix"/**/*.gpg)
files=("${files[@]#"$prefix"/}")
files=("${files[@]%.gpg}")
entry=$(printf '%s\n' "${files[@]}" | fuzzel --dmenu -p "pass ") || exit
[ -n "$entry" ] && pass show -c "$entry"

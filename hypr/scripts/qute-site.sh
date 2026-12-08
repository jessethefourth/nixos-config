#!/usr/bin/env bash
# usage: qute-site.sh <name> <url>
# opens <url> in its own qutebrowser instance (own cookies/history/session),
# config + quickmarks symlinked from the main one
# --basedir: https://qutebrowser.org/doc/qutebrowser.1.html
name=$1; url=$2
base="$HOME/.local/share/qute-$name"
mkdir -p "$base/config"
for f in config.py quickmarks; do
  [ -e "$base/config/$f" ] || ln -s "$HOME/.config/qutebrowser/$f" "$base/config/$f"
done
exec qutebrowser --basedir "$base" "$url"

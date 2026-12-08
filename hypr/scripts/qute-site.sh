#!/usr/bin/env bash
# usage: qute-site.sh <name> <url>  -- separate qutebrowser instance per site
name=$1; url=$2
base="$HOME/.local/share/qute-$name"
mkdir -p "$base/config"
for f in config.py quickmarks; do
  [ -e "$base/config/$f" ] || ln -s "$HOME/.config/qutebrowser/$f" "$base/config/$f"
done
exec qutebrowser --basedir "$base" "$url"

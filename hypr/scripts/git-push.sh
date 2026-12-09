#!/usr/bin/env bash
# SUPER + SHIFT + G : commit everything in ~/nixos-config and push it
# fuzzel asks for the commit message (Esc or empty = cancel), mako shows the result
repo="$HOME/nixos-config"
cd "$repo" || exit 1

note() { notify-send -a git "$@"; }

changes=$(git status --short)
ahead=$(git rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0)

if [ -z "$changes" ] && [ "$ahead" -eq 0 ]; then
    note "nixos-config" "nothing to commit or push"
    exit 0
fi

if [ -n "$changes" ]; then
    summary=$(head -n 15 <<<"$changes")
    [ "$(wc -l <<<"$changes")" -gt 15 ] && summary+=$'\n…'
    msg=$(fuzzel --dmenu --prompt-only "commit: " --mesg "$summary" --width 60) || exit 0
    [ -n "$msg" ] || exit 0
    git add -A
    if ! out=$(git commit -q -m "$msg" 2>&1); then
        note -u critical "commit failed" "$(tail -n 5 <<<"$out")"
        exit 1
    fi
fi

branch=$(git branch --show-current)
if out=$(git push -q 2>&1); then
    note "nixos-config" "pushed $(git rev-parse --short HEAD) to $branch"
else
    note -u critical "push failed" "$(tail -n 5 <<<"$out")"
    exit 1
fi

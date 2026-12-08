#!/usr/bin/env bash
# per-VM user setup: tmux.conf, shell rc (prompt/history/aliases), ~/CLAUDE.md and
# Claude Code (red + blue; target has no internet). idempotent.
# usage: vms/finish.sh red|blue|target
set -euo pipefail
source "$(dirname "$0")/../lib.sh"
VM=${1:-}
case "$VM" in
  red)    run() { lab_ssh "kali@${MGMT_IP[red]}" "$@"; };  rc=.zshrc;  color='#e05561'; c256=167; claude=1 ;;
  blue)   run() { lab_ssh "lab@${MGMT_IP[blue]}" "$@"; };  rc=.bashrc; color='#4169e1'; c256=63;  claude=1 ;;
  target) run() { target_ssh "$@"; };                       rc=.bashrc; color='#8a93a6'; c256=245; claude=0 ;;
  *) echo "usage: $0 red|blue|target" >&2; exit 2 ;;
esac

log "tmux + shell"
sed -e "s|@ROLE@|$VM|g" -e "s|@COLOR@|$color|g" "$LAB_DIR/shell/tmux.conf" | run 'cat > ~/.tmux.conf'
sed -e "s|@ROLE@|$VM|g" -e "s|@COLOR256@|$c256|g" "$LAB_DIR/shell/rc.sh" | run 'cat > ~/.lab-rc.sh'
run "grep -qxF '[ -f ~/.lab-rc.sh ] && . ~/.lab-rc.sh' ~/$rc || printf '\n# lab\n[ -f ~/.lab-rc.sh ] && . ~/.lab-rc.sh\n' >> ~/$rc"

if ((claude)); then
  log "CLAUDE.md + Claude Code"
  run 'cat > ~/CLAUDE.md' < "$LAB_DIR/claude/$VM.md"
  # official installer, https://code.claude.com/docs/en/setup -> ~/.local/bin/claude, self-updating
  run 'test -x ~/.local/bin/claude || curl -fsSL https://claude.ai/install.sh | bash >/dev/null'
  run '~/.local/bin/claude --version'
fi
if ((claude)); then log "done. log in to Claude yourself: lab.sh ssh $VM, then: claude"; else log done; fi

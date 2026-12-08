# lab VM shell setup, sourced from ~/.bashrc (blue, target) or ~/.zshrc (red, kali).
# @ROLE@/@COLOR256@ filled in by vms/finish.sh
export LAB_ROLE=@ROLE@
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac

HISTSIZE=50000
if [ -n "$ZSH_VERSION" ]; then
  SAVEHIST=50000
  setopt HIST_IGNORE_DUPS SHARE_HISTORY
  PROMPT="%B%F{@COLOR256@}[@ROLE@]%f%b $PROMPT"
else
  HISTFILESIZE=50000
  HISTCONTROL=ignoredups:erasedups
  shopt -s histappend
  PS1="\[\e[1;38;5;@COLOR256@m\][@ROLE@]\[\e[0m\] \u@\h:\w\\$ "
fi

alias ll='ls -lah --color=auto'
alias ..='cd ..'
alias t='tmux new -A -s lab'
alias lab-scope='echo "in scope: 10.66.0.0/24 only (red .10, blue .20, target .30)"'

if [ "$LAB_ROLE" = blue ]; then
  # live views of what the sensors and wazuh see
  alias alerts='sudo tail -n0 -F /var/ossec/logs/alerts/alerts.json | jq -c "{t: .timestamp[11:19], lvl: .rule.level, agent: .agent.name, rule: .rule.description}"'
  alias eve='sudo tail -n0 -F /var/log/suricata/eve.json | jq -c "select(.event_type==\"alert\") | {t: .timestamp[11:19], src: .src_ip, dst: \"\(.dest_ip):\(.dest_port)\", sig: .alert.signature}"'
  alias zconn='sudo tail -n0 -F /opt/zeek/logs/current/conn.log | jq -c "{src: .\"id.orig_h\", dst: \"\(.\"id.resp_h\"):\(.\"id.resp_p\")\", proto, conn_state}"'
fi

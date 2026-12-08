#!/usr/bin/env bash
# build the target VM (Ubuntu 24.04: DVWA + Juice Shop in docker, Wazuh agent -> blue).
# provisions with internet, then removes its mgmt NIC for good. needs blue running.
# usage: vms/target.sh
set -euo pipefail
source "$(dirname "$0")/../lib.sh"
VM=target
B="lab@${MGMT_IP[blue]}"

[[ $(v domstate blue 2>/dev/null) == running ]] || die "blue must be running (the agent registers with it)"

build_ubuntu_vm $VM 30

log "agent on blue:"
lab_ssh "$B" 'sudo /var/ossec/bin/agent_control -l | grep -i target' || die "target agent not registered on blue"

log "shutting down, removing the mgmt (internet) NIC"
v shutdown $VM >/dev/null
for ((i = 0; i < 120; i += 2)); do [[ $(v domstate $VM) == "shut off" ]] && break; sleep 2; done
[[ $(v domstate $VM) == "shut off" ]] || die "$VM did not shut down"
"$LAB_DIR/mgmt-nic.sh" detach $VM
v start $VM >/dev/null

log "waiting for target on lab-isolated (via blue)"
for ((i = 0; i < 300; i += 5)); do target_ssh true 2>/dev/null && break; sleep 5; done
target_ssh '
  echo -n "internet: "; curl -sS -m5 -o /dev/null https://example.com 2>/dev/null && echo REACHABLE || echo none
  echo -n "host 10.67.0.1: "; ping -c1 -W2 10.67.0.1 >/dev/null 2>&1 && echo REACHABLE || echo unreachable
  ip -br -4 addr | grep -v ^lo
  for i in $(seq 40); do curl -fs -o /dev/null http://10.66.0.30/login.php && break; sleep 3; done
  sudo docker ps --format "{{.Names}}\t{{.Status}}"'

log "apps from red:"
lab_ssh "kali@${MGMT_IP[red]}" 'for u in http://10.66.0.30/login.php http://10.66.0.30:3000/; do printf "%-36s %s\n" $u $(curl -s -m5 -o /dev/null -w %{http_code} $u); done'
log "done. DVWA http://10.66.0.30 (admin/password), Juice Shop http://10.66.0.30:3000, ssh: lab.sh ssh target"

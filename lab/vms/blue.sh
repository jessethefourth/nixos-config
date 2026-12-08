#!/usr/bin/env bash
# build the blue VM (Ubuntu 24.04: Wazuh + Suricata + Zeek) with cloud-init/blue.yaml.
# first boot installs everything, ~20-30 min. usage: vms/blue.sh
set -euo pipefail
source "$(dirname "$0")/../lib.sh"
VM=blue
H="lab@${MGMT_IP[$VM]}"
PWFILE=$STATE_DIR/passwords

build_ubuntu_vm $VM 60

adm=$(lab_ssh "$H" 'sudo cat /root/wazuh-admin-password')
sed -i "/^$VM wazuh admin:/d" "$PWFILE"
echo "$VM wazuh admin: $adm" >> "$PWFILE"

lab_ssh "$H" 'for s in wazuh-indexer wazuh-manager wazuh-dashboard suricata zeek; do printf "%-16s %s\n" $s $(systemctl is-active $s); done; ip -br -4 addr | grep -v ^lo'
log "done. dashboard: https://${MGMT_IP[$VM]} (admin, password in $PWFILE)"

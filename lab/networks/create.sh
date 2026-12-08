#!/usr/bin/env bash
# define + autostart + start the lab networks. idempotent, no sudo (libvirtd group).
# re-running after editing an xml redefines it; restart the network to apply:
#   virsh -c qemu:///system net-destroy <net> && ./create.sh
set -euo pipefail
cd "$(dirname "$0")"
v() { virsh -c qemu:///system "$@"; }

for xml in lab-isolated.xml lab-mgmt.xml; do
  net=${xml%.xml}
  v net-define "$xml" >/dev/null            # define or update the persistent config
  v net-autostart "$net" >/dev/null
  if v net-info "$net" | grep -q '^Active:.*yes'; then
    echo "$net: already active"
  else
    v net-start "$net" >/dev/null && echo "$net: started"
  fi
done
v net-list --all

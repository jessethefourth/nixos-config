#!/usr/bin/env bash
# add/remove a VM's lab-mgmt (internet) NIC, by its fixed MAC 52:54:00:67:00:xx.
# changes the saved config, and the running VM too if it is up.
# usage: mgmt-nic.sh detach|attach|status red|blue|target
set -euo pipefail
v() { virsh -c qemu:///system "$@"; }

op=${1:-}; vm=${2:-}
case "$vm" in
  red) mac=52:54:00:67:00:10 ;; blue) mac=52:54:00:67:00:20 ;; target) mac=52:54:00:67:00:30 ;;
  *) echo "usage: $0 detach|attach|status red|blue|target" >&2; exit 2 ;;
esac

flags=(--config)
v domstate "$vm" 2>/dev/null | grep -q '^running' && flags+=(--live)
has_nic() { v domiflist "$vm" --inactive | grep -qi "$mac"; }

case "$op" in
  detach)
    if has_nic; then v detach-interface "$vm" network --mac "$mac" "${flags[@]}"; echo "$vm: mgmt NIC removed"
    else echo "$vm: no mgmt NIC"; fi ;;
  attach)
    if has_nic; then echo "$vm: mgmt NIC already present"
    else v attach-interface "$vm" network lab-mgmt --mac "$mac" --model virtio "${flags[@]}"; echo "$vm: mgmt NIC added"; fi ;;
  status)
    if has_nic; then echo "$vm: mgmt NIC present ($mac)"; else echo "$vm: no mgmt NIC"; fi ;;
  *) echo "usage: $0 detach|attach|status red|blue|target" >&2; exit 2 ;;
esac

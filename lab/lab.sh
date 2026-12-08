#!/usr/bin/env bash
# day-to-day lab control. no sudo needed (libvirtd group).
#   lab.sh start [all|red|blue]   all = red+blue+target, red = red+target, blue = blue+target
#   lab.sh stop                   shut down every lab VM
#   lab.sh status                 VM states, addresses, host RAM
#   lab.sh reset                  stop, then revert every VM to its "clean" snapshot
#   lab.sh snapshot               (re)take "clean" for every VM; VMs must be shut off
#   lab.sh console <vm>           graphical console (virt-viewer)
#   lab.sh ssh <vm> [cmd...]      ssh with the lab key + lab/ssh_config
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib.sh"
ALL=(blue target red)   # start order: the wazuh manager first, then its agent
SNAP=clean

state() { v domstate "$1" 2>/dev/null || echo missing; }
need_vm() { [[ " ${ALL[*]} " == *" ${1:-} "* ]] || die "unknown vm '${1:-}' (red|blue|target)"; }

wait_off() {  # wait_off <timeout s> vm...
  local t=$1 vm i; shift
  for ((i = 0; i < t; i += 2)); do
    for vm in "$@"; do [[ $(state $vm) == "shut off" ]] || continue 2; done
    return 0
  done
  return 1
}

cmd_start() {
  local set=() vm
  case "${1:-all}" in
    all)  set=(blue target red) ;;
    red)  set=(target red) ;;
    blue) set=(blue target) ;;
    *) die "start all|red|blue" ;;
  esac
  for vm in "${set[@]}"; do
    if [[ $(state $vm) == running ]]; then echo "$vm: already running"
    else v start $vm >/dev/null && echo "$vm: started"; fi
  done
  cmd_mem
}

cmd_stop() {
  local vm up=()
  for vm in "${ALL[@]}"; do [[ $(state $vm) == running ]] && up+=($vm); done
  ((${#up[@]})) || { echo "nothing running"; return 0; }
  for vm in "${up[@]}"; do v shutdown $vm >/dev/null && echo "$vm: shutting down"; done
  for ((i = 0; i < 180; i += 2)); do
    local left=()
    for vm in "${up[@]}"; do [[ $(state $vm) == "shut off" ]] || left+=($vm); done
    ((${#left[@]})) || { echo "all off"; return 0; }
    sleep 2
  done
  for vm in "${left[@]}"; do v destroy $vm >/dev/null && echo "$vm: forced off after 3 min"; done
}

cmd_mem() {
  awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{printf "host RAM: %.1f GiB free of %.1f GiB\n", a/1048576, t/1048576}' /proc/meminfo
}

cmd_status() {
  local vm st snap
  printf '%-7s %-9s %-11s %-11s %-6s %s\n' VM STATE ISOLATED MGMT RAM SNAPSHOT
  for vm in red blue target; do
    st=$(state $vm)
    snap=$(v snapshot-list $vm --name 2>/dev/null | grep -qx $SNAP && echo $SNAP || echo -)
    local mg=${MGMT_IP[$vm]}
    [[ $vm == target ]] && mg="none"
    printf '%-7s %-9s %-11s %-11s %-6s %s\n' $vm "${st// /-}" "${ISO_IP[$vm]}" "$mg" \
      "$(awk -v m=${RAM_MB[$vm]} 'BEGIN{printf "%.1fG", m/1024}')" "$snap"
  done
  echo; cmd_mem
  local mine
  # comm is cut to 15 chars, and nixos wraps the binary: shows as .qemu-system-x8
  mine=$(ps -eo comm=,rss= | awk '$1 ~ /qemu-system/ {s+=$2} END{printf "%.1f", s/1048576}')
  echo "lab VMs using: ${mine:-0} GiB"
}

cmd_reset() {
  cmd_stop
  local vm
  for vm in "${ALL[@]}"; do
    v snapshot-list $vm --name | grep -qx $SNAP || die "$vm has no '$SNAP' snapshot (lab.sh snapshot)"
  done
  for vm in "${ALL[@]}"; do v snapshot-revert $vm $SNAP >/dev/null && echo "$vm: reverted to $SNAP"; done
}

cmd_snapshot() {
  local vm
  for vm in "${ALL[@]}"; do
    [[ $(state $vm) == "shut off" ]] || die "$vm is $(state $vm); run lab.sh stop first"
  done
  for vm in "${ALL[@]}"; do
    v snapshot-list $vm --name | grep -qx $SNAP && v snapshot-delete $vm $SNAP >/dev/null
    v snapshot-create-as $vm $SNAP "lab baseline $(date +%F)" >/dev/null && echo "$vm: snapshot '$SNAP' taken"
  done
}

case "${1:-status}" in
  start)    shift; cmd_start "$@" ;;
  stop)     cmd_stop ;;
  status)   cmd_status ;;
  reset)    cmd_reset ;;
  snapshot) cmd_snapshot ;;
  console)  need_vm "${2:-}"; exec virt-viewer --connect "$LIBVIRT_DEFAULT_URI" --attach "$2" ;;
  ssh)      need_vm "${2:-}"; vm=$2; shift 2; exec ssh -F "$LAB_DIR/ssh_config" "$vm" "$@" ;;
  *) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac

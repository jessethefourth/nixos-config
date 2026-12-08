# shared settings + helpers for the lab scripts. source it, don't run it.
# addresses/MACs must match lab/networks/lab-mgmt.xml

export LIBVIRT_DEFAULT_URI=qemu:///system
export LIBGUESTFS_BACKEND=direct   # virt-customize runs its own appliance, no libvirt perms needed

LAB_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
IMG_DIR=/var/lib/libvirt/images
BASE_DIR=$IMG_DIR/base
STATE_DIR=$HOME/.local/share/lab          # passwords etc, mode 700, outside the repo
LAB_KEY=$HOME/.ssh/lab_ed25519            # lab-only ssh key, not id_ed25519

KALI_IMG=$BASE_DIR/kali/kali-linux-2026.3-qemu-amd64.qcow2
UBUNTU_IMG=$BASE_DIR/ubuntu/noble-server-cloudimg-amd64.img

# per vm: isolated ip, mgmt ip, vcpus, ram MiB, disk GiB (ubuntu vms only)
declare -A ISO_IP=(  [red]=10.66.0.10 [blue]=10.66.0.20 [target]=10.66.0.30 )
declare -A MGMT_IP=( [red]=10.67.0.10 [blue]=10.67.0.20 [target]=10.67.0.30 )
declare -A VCPUS=(   [red]=2          [blue]=4          [target]=1 )
declare -A RAM_MB=(  [red]=2560       [blue]=7168       [target]=1536 )
declare -A DISK_GB=(                  [blue]=60         [target]=20 )

# MACs: 52:54:00:66:00:xx on lab-isolated, 52:54:00:67:00:xx on lab-mgmt (xx = last octet)
iso_mac()  { printf '52:54:00:66:00:%s' "${ISO_IP[$1]##*.}"; }
mgmt_mac() { printf '52:54:00:67:00:%s' "${MGMT_IP[$1]##*.}"; }

v() { virsh "$@"; }
log() { printf '\e[1m[%s]\e[0m %s\n' "${VM:-lab}" "$*"; }
die() { log "error: $*" >&2; exit 1; }

vm_exists() { v dominfo "$1" &>/dev/null; }

lab_ssh() {  # lab_ssh <user@ip> [cmd...]
  ssh -i "$LAB_KEY" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new \
      -o UserKnownHostsFile="$STATE_DIR/known_hosts" -o ConnectTimeout=5 -o BatchMode=yes "$@"
}

wait_ssh() {  # wait_ssh <user@ip> [timeout s]
  local t=${2:-300} i
  for ((i = 0; i < t; i += 5)); do
    lab_ssh "$1" true 2>/dev/null && return 0
    sleep 5
  done
  return 1
}

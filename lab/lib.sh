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

target_ssh() {  # target has no mgmt NIC: hop through blue (ProxyCommand, so the jump uses the lab key too)
  lab_ssh -o ProxyCommand="ssh -i $LAB_KEY -o IdentitiesOnly=yes -o BatchMode=yes -o UserKnownHostsFile=$STATE_DIR/known_hosts -W %h:%p lab@${MGMT_IP[blue]}" \
    "lab@${ISO_IP[target]}" "$@"
}

wait_ssh() {  # wait_ssh <user@ip> [timeout s]
  local t=${2:-300} i
  for ((i = 0; i < t; i += 5)); do
    lab_ssh "$1" true 2>/dev/null && return 0
    sleep 5
  done
  return 1
}

# build_ubuntu_vm <vm> [provision timeout min]
# ubuntu 24.04 cloud image + cloud-init/<vm>.yaml -> running, provisioned VM.
# the yaml's provisioning script must touch /var/lib/lab-provisioned when done.
build_ubuntu_vm() {
  local VM=$1 limit=${2:-60}
  local DISK=$IMG_DIR/$VM.qcow2 SEED=$IMG_DIR/$VM-seed.iso PWFILE=$STATE_DIR/passwords
  local H="lab@${MGMT_IP[$VM]}" pw hash pub tmp cd_dev st i

  vm_exists $VM && die "$VM already exists (virsh undefine --remove-all-storage $VM to rebuild)"
  [[ -f $UBUNTU_IMG ]] || die "missing $UBUNTU_IMG"
  [[ -f $LAB_KEY.pub ]] || die "missing $LAB_KEY.pub"

  # random console password for user lab, kept outside the repo
  install -d -m 700 "$STATE_DIR"; touch "$PWFILE"; chmod 600 "$PWFILE"
  pw=$(head -c 18 /dev/urandom | base64)
  sed -i "/^$VM console lab:/d" "$PWFILE"
  echo "$VM console lab: $pw" >> "$PWFILE"
  hash=$(mkpasswd -m sha-512 --stdin <<<"$pw")

  tmp=$(mktemp -d); trap "rm -rf '$tmp'" EXIT
  pub=$(cat "$LAB_KEY.pub")
  sed -e "s|@LAB_PUBKEY@|$pub|" -e "s|@PW_HASH@|$hash|" "$LAB_DIR/cloud-init/$VM.yaml" > "$tmp/user-data"
  # mgmt0 optional: target loses it after provisioning, boot shouldn't wait for it
  cat > "$tmp/network-config" <<NET
version: 2
ethernets:
  lab0:
    match: { macaddress: "$(iso_mac $VM)" }
    set-name: lab0
    dhcp4: false
    addresses: [${ISO_IP[$VM]}/24]
    link-local: []
  mgmt0:
    match: { macaddress: "$(mgmt_mac $VM)" }
    set-name: mgmt0
    dhcp4: true
    link-local: []
    optional: true
NET

  log "creating ${DISK_GB[$VM]} GiB disk from the ubuntu cloud image"
  qemu-img convert -O qcow2 "$UBUNTU_IMG" "$DISK"
  qemu-img resize -q "$DISK" "${DISK_GB[$VM]}G"

  # cloud-init NoCloud seed. built here, not via virt-install --cloud-init, which wants a
  # root-owned /var/lib/libvirt/boot. holds the password hash: removed once ssh is up
  printf 'instance-id: %s-1\nlocal-hostname: %s\n' $VM $VM > "$tmp/meta-data"
  xorriso -as genisoimage -quiet -output "$SEED" -volid cidata -joliet -rock \
    "$tmp/user-data" "$tmp/meta-data" "$tmp/network-config"

  log "defining + booting VM"
  virt-install --name $VM --import --osinfo ubuntu24.04 \
    --vcpus "${VCPUS[$VM]}" --memory "${RAM_MB[$VM]}" --cpu host-passthrough \
    --disk "path=$DISK,format=qcow2,bus=virtio" \
    --network "network=lab-isolated,mac=$(iso_mac $VM),model=virtio" \
    --network "network=lab-mgmt,mac=$(mgmt_mac $VM),model=virtio" \
    --disk "path=$SEED,device=cdrom,readonly=on" \
    --graphics spice --video virtio --sound none \
    --noautoconsole

  log "waiting for ssh on ${MGMT_IP[$VM]}"
  wait_ssh "$H" 300 || die "no ssh after 5 min; check: virt-viewer $VM"

  # cloud-init has read + cached the seed by now; drop it
  cd_dev=$(v domblklist $VM | awk -v f="$SEED" '$2 == f {print $1}')
  v change-media $VM "$cd_dev" --eject --live >/dev/null || true
  v detach-disk $VM "$cd_dev" --config >/dev/null
  rm -f "$SEED"

  log "provisioning; watch: ssh in, tail -f /var/log/lab-provision.log"
  for ((i = 0; i < limit*60; i += 30)); do
    st=$(lab_ssh "$H" 'test -f /var/lib/lab-provisioned && echo done || cloud-init status 2>/dev/null | grep -o "error\|degraded" || true')
    [[ $st == done ]] && return 0
    [[ -n $st ]] && { lab_ssh "$H" 'sudo tail -30 /var/log/lab-provision.log'; die "cloud-init: $st"; }
    sleep 30
  done
  die "provisioning not done after $limit min"
}

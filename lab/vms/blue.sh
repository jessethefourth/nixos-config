#!/usr/bin/env bash
# build the blue VM (Ubuntu 24.04: Wazuh + Suricata + Zeek) with cloud-init.
# first boot installs everything, ~20-30 min. usage: vms/blue.sh
set -euo pipefail
source "$(dirname "$0")/../lib.sh"
VM=blue
DISK=$IMG_DIR/$VM.qcow2
PWFILE=$STATE_DIR/passwords

vm_exists $VM && die "$VM already exists (virsh undefine --remove-all-storage $VM to rebuild)"
[[ -f $UBUNTU_IMG ]] || die "missing $UBUNTU_IMG"
[[ -f $LAB_KEY.pub ]] || die "missing $LAB_KEY.pub"

# random console password for user lab, kept outside the repo
install -d -m 700 "$STATE_DIR"; touch "$PWFILE"; chmod 600 "$PWFILE"
pw=$(head -c 18 /dev/urandom | base64)
sed -i "/^$VM console lab:/d" "$PWFILE"
echo "$VM console lab: $pw" >> "$PWFILE"
hash=$(mkpasswd -m sha-512 --stdin <<<"$pw")

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
pub=$(cat "$LAB_KEY.pub")
sed -e "s|@LAB_PUBKEY@|$pub|" -e "s|@PW_HASH@|$hash|" "$LAB_DIR/cloud-init/$VM.yaml" > "$tmp/user-data"
cat > "$tmp/network-config" <<EOF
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
EOF

log "creating ${DISK_GB[$VM]} GiB disk from the ubuntu cloud image"
qemu-img convert -O qcow2 "$UBUNTU_IMG" "$DISK"
qemu-img resize -q "$DISK" "${DISK_GB[$VM]}G"

# cloud-init NoCloud seed. built here, not via virt-install --cloud-init, which wants a
# root-owned /var/lib/libvirt/boot. holds the password hash: deleted after provisioning
SEED=$IMG_DIR/$VM-seed.iso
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

H="lab@${MGMT_IP[$VM]}"
log "waiting for ssh on ${MGMT_IP[$VM]}"
wait_ssh "$H" 300 || die "no ssh after 5 min; check: virt-viewer $VM"

# cloud-init has read + cached the seed by now; drop it (it holds the password hash)
cd_dev=$(v domblklist $VM | awk -v f="$SEED" '$2 == f {print $1}')
v change-media $VM "$cd_dev" --eject --live >/dev/null || true
v detach-disk $VM "$cd_dev" --config >/dev/null
rm -f "$SEED"

log "provisioning (wazuh, suricata, zeek); watch: ssh in, tail -f /var/log/lab-provision.log"
for ((i = 0; i < 60*60; i += 30)); do
  st=$(lab_ssh "$H" 'test -f /var/lib/lab-provisioned && echo done || cloud-init status 2>/dev/null | grep -o "error\|degraded" || true')
  [[ $st == done ]] && break
  [[ -n $st ]] && { lab_ssh "$H" 'sudo tail -30 /var/log/lab-provision.log'; die "cloud-init: $st"; }
  sleep 30
done
[[ $st == done ]] || die "provisioning not done after 60 min"

adm=$(lab_ssh "$H" 'sudo cat /root/wazuh-admin-password')
sed -i "/^$VM wazuh admin:/d" "$PWFILE"
echo "$VM wazuh admin: $adm" >> "$PWFILE"

lab_ssh "$H" 'for s in wazuh-indexer wazuh-manager wazuh-dashboard suricata zeek; do printf "%-16s %s\n" $s $(systemctl is-active $s); done; ip -br -4 addr | grep -v ^lo'
log "done. dashboard: https://${MGMT_IP[$VM]} (admin, password in $PWFILE)"

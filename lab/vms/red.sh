#!/usr/bin/env bash
# build the red VM (Kali) from the verified Kali QEMU image.
# kali has no cloud-init, so virt-customize writes network/ssh config into the disk copy.
# copy-in keeps the host uid (1000 = kali in the guest); NM ignores keyfiles not owned by root, hence the chown.
# usage: vms/red.sh            (refuses if red already exists)
set -euo pipefail
source "$(dirname "$0")/../lib.sh"
VM=red
DISK=$IMG_DIR/$VM.qcow2

vm_exists $VM && die "$VM already exists (virsh undefine --remove-all-storage $VM to rebuild)"
[[ -f $KALI_IMG ]] || die "missing $KALI_IMG"
[[ -f $LAB_KEY.pub ]] || die "missing $LAB_KEY.pub"

log "copying base image -> $DISK"
qemu-img convert -O qcow2 "$KALI_IMG" "$DISK"

# NetworkManager keyfiles, matched by MAC so interface names don't matter
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/lab-isolated.nmconnection" <<EOF
[connection]
id=lab-isolated
type=ethernet
autoconnect=true

[ethernet]
mac-address=$(iso_mac $VM)

[ipv4]
method=manual
address1=${ISO_IP[$VM]}/24
never-default=true

[ipv6]
method=disabled
EOF
cat > "$tmp/lab-mgmt.nmconnection" <<EOF
[connection]
id=lab-mgmt
type=ethernet
autoconnect=true

[ethernet]
mac-address=$(mgmt_mac $VM)

[ipv4]
method=auto

[ipv6]
method=disabled
EOF
cat > "$tmp/lab.conf" <<'EOF'
# lab: key-only ssh. desktop login stays kali/kali
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
EOF

log "customizing disk (hostname, network, ssh)"
virt-customize -a "$DISK" --no-network \
  --hostname $VM \
  --run-command "sed -i 's/^127\.0\.1\.1.*/127.0.1.1\t$VM/' /etc/hosts; grep -q '^127.0.1.1' /etc/hosts || echo '127.0.1.1	$VM' >> /etc/hosts" \
  --copy-in "$tmp/lab-isolated.nmconnection:/etc/NetworkManager/system-connections" \
  --copy-in "$tmp/lab-mgmt.nmconnection:/etc/NetworkManager/system-connections" \
  --chmod 0600:/etc/NetworkManager/system-connections/lab-isolated.nmconnection \
  --chmod 0600:/etc/NetworkManager/system-connections/lab-mgmt.nmconnection \
  --copy-in "$tmp/lab.conf:/etc/ssh/sshd_config.d" \
  --run-command 'chown root:root /etc/NetworkManager/system-connections/lab-*.nmconnection /etc/ssh/sshd_config.d/lab.conf' \
  --run-command 'rm -f /etc/ssh/ssh_host_*; ssh-keygen -A' \
  --run-command 'systemctl enable ssh' \
  --ssh-inject "kali:file:$LAB_KEY.pub" \
  --run-command 'rm -f /etc/machine-id; touch /etc/machine-id'

log "defining + booting VM"
virt-install --name $VM --import --osinfo debian13 \
  --vcpus "${VCPUS[$VM]}" --memory "${RAM_MB[$VM]}" --cpu host-passthrough \
  --disk "path=$DISK,format=qcow2,bus=virtio" \
  --network "network=lab-isolated,mac=$(iso_mac $VM),model=virtio" \
  --network "network=lab-mgmt,mac=$(mgmt_mac $VM),model=virtio" \
  --graphics spice --video virtio --sound none \
  --noautoconsole

log "waiting for ssh on ${MGMT_IP[$VM]}"
wait_ssh "kali@${MGMT_IP[$VM]}" 300 || die "no ssh after 5 min; check: virt-viewer $VM"
lab_ssh "kali@${MGMT_IP[$VM]}" 'hostname; ip -br -4 addr | grep -v "^lo"'
log "done. desktop: virt-viewer $VM (kali/kali), ssh: kali@${MGMT_IP[$VM]} with $LAB_KEY"

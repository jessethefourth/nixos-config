# VMs for the home cyber lab (~/nixos-config/lab/README.md)
# libvirt + qemu/kvm, managed with virt-manager / virsh as e4ght (no sudo, libvirtd group)
# https://wiki.nixos.org/wiki/Libvirt
# https://wiki.nixos.org/wiki/Virt-manager
{ pkgs, ... }:

let
  user = "e4ght";

  # runs as root whenever a libvirt network starts/stops. args: <network> <operation> ...
  # https://libvirt.org/hooks.html#etc-libvirt-hooks-network
  labNetHook = pkgs.writeShellScript "lab-network-hook" ''
    net=$1; op=$2
    case "$net:$op" in
      # hub mode: the bridge floods every frame to every port, so blue's sensor
      # NIC sees all traffic on lab-isolated (suricata + zeek need that)
      lab-isolated:started)
        ${pkgs.iproute2}/bin/ip link set dev virbr-lab type bridge ageing_time 0 ;;

      # red/blue get internet through lab-mgmt, but never my home LAN
      # or anything else private. drop in any base chain is final in nftables
      lab-mgmt:started)
        ${pkgs.nftables}/bin/nft -f - <<'EOF'
    table inet lab_mgmt_guard
    delete table inet lab_mgmt_guard
    table inet lab_mgmt_guard {
      chain forward {
        type filter hook forward priority -10; policy accept;
        iifname "virbr-mgmt" ip daddr 10.67.0.0/24 accept
        iifname "virbr-mgmt" ip daddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 169.254.0.0/16, 100.64.0.0/10 } drop
        iifname "virbr-mgmt" meta nfproto ipv6 drop
      }
    }
    EOF
        ;;
      lab-mgmt:stopped)
        ${pkgs.nftables}/bin/nft delete table inet lab_mgmt_guard 2>/dev/null || true ;;
    esac
    exit 0
  '';
in
{
  virtualisation.libvirtd = {
    enable = true;
    qemu.swtpm.enable = true;   # virtual TPM, for VMs that want one
    onBoot = "ignore";          # never autostart lab VMs at boot
    onShutdown = "shutdown";    # shut VMs down cleanly with the host
    hooks.network."lab" = labNetHook;
  };

  programs.virt-manager.enable = true;           # also brings virt-install
  virtualisation.spiceUSBRedirection.enable = true;

  users.users.${user}.extraGroups = [ "libvirtd" "kvm" ];

  environment.systemPackages = with pkgs; [
    virt-viewer    # lab.sh console <vm>
    guestfs-tools  # virt-customize, preps the kali image (no cloud-init there)
    xorriso        # virt-install builds the cloud-init seed iso with it
  ];

  # disk images live here, not in $HOME (keeps them out of git and restic).
  # group-writable so lab scripts work without sudo. +C = no copy-on-write,
  # qcow2 on btrfs crawls and fragments otherwise
  # https://www.freedesktop.org/software/systemd/man/latest/tmpfiles.d.html
  systemd.tmpfiles.rules = [
    "d /var/lib/libvirt/images 0775 root libvirtd -"
    "h /var/lib/libvirt/images - - - - +C"
    "d /var/lib/libvirt/images/base 0775 root libvirtd -"
  ];

  # dhcp + dns for VMs on the lab-mgmt NAT network
  networking.firewall.interfaces."virbr-mgmt" = {
    allowedUDPPorts = [ 53 67 ];
    allowedTCPPorts = [ 53 ];
  };

  # virt-manager opens straight onto the system connection
  home-manager.users.${user}.dconf.settings."org/virt-manager/virt-manager/connections" = {
    autoconnect = [ "qemu:///system" ];
    uris = [ "qemu:///system" ];
  };
}

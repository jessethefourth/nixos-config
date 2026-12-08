# VMs for the home cyber lab (~/nixos-config/lab/README.md)
# libvirt + qemu/kvm, managed with virt-manager / virsh as e4ght (no sudo, libvirtd group)
# https://wiki.nixos.org/wiki/Libvirt
# https://wiki.nixos.org/wiki/Virt-manager
{ lib, pkgs, ... }:

let
  user = "e4ght";
  c = import ../../home/colors.nix;

  # ---- virt-manager in the desktop palette
  # a gtk3 theme only virt-manager sees, the rest of the desktop stays untouched
  vmTheme = pkgs.symlinkJoin {
    name = "lab-navy-theme";
    paths = [
      (pkgs.writeTextDir "share/themes/lab-navy/gtk-3.0/gtk.css" ''
        @import url("resource:///org/gtk/libgtk/theme/Adwaita/gtk-contained-dark.css");
        @define-color bg #${c.bg};
        @define-color surface #${c.surface};
        @define-color fg #${c.fg};
        @define-color accent #${c.accent};
        @define-color accent2 #${c.accent2};
        @define-color raised mix(@bg, @surface, 0.5);
        ${builtins.readFile ./virt-manager-theme.css}
      '')
      # the XML tab is a GtkSourceView, which ignores gtk css for its colors.
      # virt-manager is patched below to pick this scheme
      # https://gnome.pages.gitlab.gnome.org/gtksourceview/gtksourceview4/style-reference.html
      (pkgs.writeTextDir "share/gtksourceview-4/styles/lab-navy.xml" ''
        <?xml version="1.0" encoding="UTF-8"?>
        <style-scheme id="lab-navy" name="Lab Navy" version="1.0">
          <description>home/colors.nix palette</description>
          <style name="text"                 foreground="#${c.fg}" background="#${c.bg}"/>
          <style name="selection"            foreground="#ffffff" background="#${c.accent}"/>
          <style name="selection-unfocused"  foreground="#ffffff" background="#${mix c.accent c.bg 0.4}"/>
          <style name="cursor"               foreground="#${c.accent2}"/>
          <style name="current-line"         background="#${mix c.bg c.surface 0.5}"/>
          <style name="line-numbers"         foreground="#${mix c.fg c.bg 0.55}" background="#${c.bg}"/>
          <style name="bracket-match"        background="#${c.surface}" bold="true"/>
          <style name="search-match"         background="#${c.surface}" underline="true"/>
          <style name="def:identifier"       foreground="#${c.accent2}" bold="true"/>    <!-- element names -->
          <style name="def:type"             foreground="#${mix c.accent c.accent2 0.5}"/> <!-- attribute names -->
          <style name="def:string"           foreground="#${c.fg}"/>                     <!-- attribute values -->
          <style name="def:constant"         foreground="#${c.fg}"/>
          <style name="def:comment"          foreground="#${mix c.fg c.bg 0.45}" italic="true"/>
          <style name="def:preprocessor"     foreground="#${mix c.fg c.bg 0.35}"/>       <!-- <?xml ?>, entities -->
          <style name="def:statement"        foreground="#${c.accent2}"/>
          <style name="def:error"            underline="error" underline-color="#e06c75"/>
        </style-scheme>
      '')
    ];
  };

  # blend two palette colors: mix "c9d6f2" "0b1220" 0.45 -> 45% of the way to the second
  hex2 = n: lib.fixedWidthString 2 "0" (lib.toLower (lib.toHexString n));
  mix = a: b: t: lib.concatMapStrings (i:
    let ch = h: lib.fromHexString (builtins.substring i 2 h);
    in hex2 (builtins.floor (ch a * (1 - t) + ch b * t + 0.5))) [ 0 2 4 ];

  # wrapGAppsHook picks these up for every binary it wraps
  useVmTheme = ''
    gappsWrapperArgs+=(--set GTK_THEME lab-navy --prefix XDG_DATA_DIRS : "${vmTheme}/share")
  '';

  # "4169e1" ->"0.254902, 0.411765, 0.882353" for the cairo calls below
  rgb = hex: lib.concatMapStringsSep ", "
    (i: toString (lib.fromHexString (builtins.substring i 2 hex) / 255.0)) [ 0 2 4 ];

  virtManager = pkgs.virt-manager.overrideAttrs (old: {
    # colors virt-manager hard-codes, so no theme can reach them:
    # the new-vm wizard header (its css is added at USER priority, after ~/.config/gtk-3.0/gtk.css)
    # and the cpu sparklines in the vm list (raw cairo)
    # --replace-fail: the rebuild errors out if an update moves these, instead of quietly going teal again
    postPatch = (old.postPatch or "") + ''
      substituteInPlace virtManager/config.py \
        --replace-fail "color: white" "color: #${c.fg}" \
        --replace-fail "#59B0E2" "#${c.accent2}" \
        --replace-fail "#0072A8" "#${c.surface}"
      substituteInPlace virtManager/lib/graphwidgets.py \
        --replace-fail "set_source_rgb(0.8828125, 0.8671875, 0.8671875)" "set_source_rgb(${rgb c.surface})" \
        --replace-fail "set_source_rgb(0.421875, 0.640625, 0.73046875)" "set_source_rgb(${rgb c.accent2})" \
        --replace-fail "set_source_rgba(0.71484375, 0.84765625, 0.89453125, 0.5)" "set_source_rgba(${rgb c.accent}, 0.5)"
      # xml tab: it never sets a scheme, so gtksourceview falls back to light "classic"
      substituteInPlace virtManager/xmleditor.py \
        --replace-fail "            self._srcbuff.set_highlight_syntax(True)" \
                       "            self._srcbuff.set_highlight_syntax(True)
                  self._srcbuff.set_style_scheme(GtkSource.StyleSchemeManager.get_default().get_scheme(\"lab-navy\"))"
    '';
    preFixup = old.preFixup + useVmTheme;
  });

  # the spice console (lab.sh console <vm>), same theme. covers remote-viewer too
  virtViewer = pkgs.virt-viewer.overrideAttrs (old: {
    preFixup = (old.preFixup or "") + useVmTheme;
  });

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

  programs.virt-manager = {
    enable = true;                               # also brings virt-install
    package = virtManager;                       # themed, see the let block
  };
  virtualisation.spiceUSBRedirection.enable = true;

  users.users.${user}.extraGroups = [ "libvirtd" "kvm" ];

  environment.systemPackages = with pkgs; [
    virtViewer     # lab.sh console <vm>, themed (let block)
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

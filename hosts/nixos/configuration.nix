# system config. most of my stuff lives in home/ instead
# manual:  https://nixos.org/manual/nixos/stable/
# options: https://search.nixos.org/options
{ lib, pkgs, ... }:

let
  user = "e4ght";
  home = "/home/${user}";
  backupDrive = "/run/media/${user}/BACKUP";
in
{
  imports = [ ./hardware-configuration.nix ./virtualisation.nix ];

  # ---------------------------------------------------------------- nix
  # https://nix.dev/manual/nix/stable/command-ref/conf-file
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
  };
  nixpkgs.config.allowUnfree = true;

  # gtk3 apps repainted in the navy palette (navy-gtk.nix). an overlay so every
  # copy gets it: nm-applet's "Edit Connections" (nm-connection-editor) and blueman,
  # whichever module installs them (home-manager shares these pkgs, useGlobalPkgs)
  nixpkgs.overlays = [
    (final: prev:
      let navy = import ./navy-gtk.nix { inherit lib; pkgs = prev; };
      in {
        networkmanagerapplet = navy.apply prev.networkmanagerapplet;
        blueman = navy.apply prev.blueman;
      })
  ];

  # lets random prebuilt binaries run (uv pythons, npm native deps, etc)
  # https://github.com/nix-community/nix-ld
  programs.nix-ld.enable = true;

  # `nh os switch` + auto garbage collection
  # https://github.com/nix-community/nh
  programs.nh = {
    enable = true;
    flake = "${home}/nixos-config";
    clean = {
      enable = true;
      extraArgs = "--keep-since 14d --keep 5";
    };
  };

  # `, nmap -sV x` runs a tool once without installing it; an unknown command
  # says which package has it. db comes prebuilt from the flake input
  # https://github.com/nix-community/comma
  programs.nix-index-database.comma.enable = true;

  # ---------------------------------------------------------------- boot
  # https://wiki.nixos.org/wiki/Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  # ---------------------------------------------------------------- disks
  # thinkpad t495 tweaks come from nixos-hardware (see flake.nix)
  # https://github.com/NixOS/nixos-hardware/tree/master/lenovo/thinkpad/t495

  # compress new writes + don't write access times on every read.
  # these merge with the mounts in hardware-configuration.nix
  # https://btrfs.readthedocs.io/en/latest/Compression.html
  fileSystems = {
    "/".options = [ "compress=zstd" "noatime" ];
    "/home".options = [ "compress=zstd" "noatime" ];
    "/nix".options = [ "compress=zstd" "noatime" ];
  };

  # monthly checksum check of everything on disk
  # https://wiki.nixos.org/wiki/Btrfs#Scrubbing
  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [ "/" ];
  };

  # hourly btrfs snapshots of /home, kept 12 hourly / 7 daily / 4 weekly / 3 monthly.
  # restores a deleted or clobbered file between restic runs:
  #   snapper -c home list
  #   cp /home/.snapshots/<n>/snapshot/e4ght/path/to/file ~/path/to/file
  # only /home: / is the btrfs top level and holds the nocow VM disks, which
  # snapshots would force back into copy-on-write (fragmentation)
  # one-time setup before the first rebuild:  sudo btrfs subvolume create /home/.snapshots
  # https://wiki.nixos.org/wiki/Snapper
  services.snapper.configs.home = {
    SUBVOLUME = "/home";
    ALLOW_USERS = [ user ];
    TIMELINE_CREATE = true;
    TIMELINE_CLEANUP = true;
    TIMELINE_LIMIT_HOURLY = 12;
    TIMELINE_LIMIT_DAILY = 7;
    TIMELINE_LIMIT_WEEKLY = 4;
    TIMELINE_LIMIT_MONTHLY = 3;
    TIMELINE_LIMIT_QUARTERLY = 0;
    TIMELINE_LIMIT_YEARLY = 0;
  };

  # compressed swap in ram, gets used before the swap partition
  # https://wiki.nixos.org/wiki/Swap#Enable_zram_swap
  zramSwap.enable = true;

  # firmware updates: `fwupdmgr refresh && fwupdmgr update`
  # https://wiki.nixos.org/wiki/Fwupd
  services.fwupd.enable = true;

  # ---------------------------------------------------------------- network / locale
  # https://wiki.nixos.org/wiki/NetworkManager
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  # private mesh vpn: reach this laptop from the iphone (tailscale app) or
  # anywhere else, no open ports. first time: `sudo tailscale up`, log in
  # https://wiki.nixos.org/wiki/Tailscale
  services.tailscale = {
    enable = true;
    openFirewall = true; # udp 41641, direct connections instead of relays
  };

  # syncthing (user service in home/apps.nix): sync + lan discovery
  # https://docs.syncthing.net/users/firewall.html
  networking.firewall.allowedTCPPorts = [ 22000 ];
  networking.firewall.allowedUDPPorts = [ 22000 21027 ];

  # network tools that need raw sockets, given capabilities so no sudo:
  #   trip 1.1.1.1    traceroute + ping per hop, live (mtr-style tui)
  #   bandwhich       live bandwidth per process / connection
  # https://github.com/fujiapple852/trippy  https://github.com/imsnif/bandwhich
  programs.trippy.enable = true;
  programs.bandwhich.enable = true;

  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";

  # ---------------------------------------------------------------- desktop
  # uwsm runs hyprland as a proper systemd session, so the home-manager
  # services (waybar, mako, hypridle...) start and restart on their own
  # https://wiki.hypr.land/nix/installing-hyprland-on-nixos/
  # https://wiki.hypr.land/configuring/extra/systemd/
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };
  programs.hyprlock.enable = true; # adds the PAM entry hyprlock needs

  # ssh-agent as a systemd user service; first ssh/git push after login asks
  # for the key passphrase once, then the agent holds the key until logout
  # https://wiki.nixos.org/wiki/SSH#SSH_agent
  # https://man.openbsd.org/ssh_config#AddKeysToAgent
  programs.ssh.startAgent = true;
  programs.ssh.extraConfig = ''
    AddKeysToAgent yes

    # GitHub uses its own key; IdentitiesOnly stops ssh offering the others
    Host github.com
      IdentityFile ~/.ssh/id_ed25519_github
      IdentitiesOnly yes
  '';

  # sddm, auto login straight into hyprland
  # https://wiki.nixos.org/wiki/SDDM
  services.displayManager = {
    sddm = { enable = true; wayland.enable = true; };
    defaultSession = "hyprland-uwsm";
    autoLogin = { enable = true; inherit user; };
  };

  security.polkit.enable = true;
  programs.dconf.enable = true;    # home-manager's gtk settings need this
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  environment.sessionVariables.NIXOS_OZONE_WL = "1"; # electron/chromium apps run native wayland

  # https://wiki.nixos.org/wiki/Fonts
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
  ];

  # ---------------------------------------------------------------- hardware / services
  services.printing.enable = true;              # https://wiki.nixos.org/wiki/Printing
  services.libinput.enable = true;
  services.udisks2.enable = true;               # usb drives + backup disk
  services.upower.enable = true;                # battery info for waybar
  services.power-profiles-daemon.enable = true; # powerprofilesctl

  # kill the biggest memory hog before the laptop locks up. with the lab VMs
  # up the host has ~2.5 GiB, so browsers/electron go first and the VMs + desktop
  # are spared. a desktop notification says what got killed
  # https://github.com/rfjakob/earlyoom
  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;  # act at <5% free ram (and <10% free swap, the default)
    enableNotifications = true;
    extraArgs = [
      "--prefer" "^(brave|QtWebEngineProc|obsidian|electron|node)$"
      "--avoid" "^(Hyprland|qemu-system-x86|sddm|systemd|kitty|waybar|ollama)$"
    ];
  };

  # bluetooth: bluez + blueman (tray applet is in home/desktop.nix, manager is `blueman-manager`)
  # cli: `bluetoothctl`  ->  power on / scan on / pair <mac> / connect <mac>
  # https://wiki.nixos.org/wiki/Bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General.Experimental = true; # battery % for headsets (shows in blueman + upower)
  };
  services.blueman.enable = true;

  # https://wiki.nixos.org/wiki/PipeWire
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # containers for benchmark harnesses + sandboxing agent runs
  # https://wiki.nixos.org/wiki/Podman
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  # local models. vega igpu isn't supported by rocm, so vulkan it is
  # api on localhost:11434, models live in /var/lib/ollama
  # https://wiki.nixos.org/wiki/Ollama
  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;
  };

  # ---------------------------------------------------------------- user
  users.users.${user} = {
    isNormalUser = true;
    description = "Jesse Grubb I.V.";
    extraGroups = [ "networkmanager" "wheel" "video" ];
  };

  # just the essentials here, everything else is in home/
  environment.systemPackages = with pkgs; [ git curl wget vim sops age ];

  # index man pages so `man -k <word>` / `apropos <word>` search them
  # (adds a little time to each rebuild)
  # https://wiki.nixos.org/wiki/Apropos
  documentation.man.cache.enable = true;

  # `locate <name>`: instant filename search across the whole disk (plocate is
  # the default). index refreshes daily, so brand-new files show up next day
  # (`sudo updatedb` forces it). mkOptionDefault adds to the default skip list:
  # snapper snapshots would list every home file 20+ times
  # https://plocate.sesse.net/
  services.locate = {
    enable = true;
    pruneNames = lib.mkOptionDefault [ ".snapshots" "node_modules" ];
  };

  # ---------------------------------------------------------------- secrets
  # sops-nix: secrets live encrypted in secrets/*.yaml (safe to commit), the age
  # key that unlocks them stays out of git (restic still backs it up, encrypted).
  # nothing is declared yet. to start:
  #   mkdir -p ~/.config/sops/age && age-keygen -o ~/.config/sops/age/keys.txt
  #   put the printed public key (age1...) in .sops.yaml at the repo root
  #   sops secrets/secrets.yaml        # opens $EDITOR, encrypts on save
  # then declare each one, e.g. sops.secrets.restic-pw = { }; and point the
  # service at config.sops.secrets.restic-pw.path
  # https://github.com/Mic92/sops-nix#usage-example
  sops.age.keyFile = "${home}/.config/sops/age/keys.txt";

  # ---------------------------------------------------------------- backups
  # restic, home dir -> external drive, daily
  # https://wiki.nixos.org/wiki/Restic
  # https://restic.readthedocs.io/en/stable/060_forget.html  (prune policy)
  #
  # password file setup:
  #   sudo mkdir -p /etc/nixos-secrets
  #   echo "<passphrase>" | sudo tee /etc/nixos-secrets/restic-pw && sudo chmod 600 /etc/nixos-secrets/restic-pw
  # keep the passphrase in pass. lose it and the backups are unreadable
  services.restic.backups.home = {
    paths = [ home ];
    exclude = [
      "${home}/.cache"
      "${home}/.local/share/Trash"
      "${home}/.local/share/containers"
      "**/node_modules"
      "**/target"
      "**/.venv"
    ];
    repository = "${backupDrive}/restic"; # external drive (could also be sftp:/b2:/s3:)
    passwordFile = "/etc/nixos-secrets/restic-pw";
    initialize = true;
    timerConfig = { OnCalendar = "daily"; Persistent = true; };
    pruneOpts = [ "--keep-daily 7" "--keep-weekly 4" "--keep-monthly 6" ];
  };
  # drive not plugged in -> skip quietly instead of failing
  # https://www.freedesktop.org/software/systemd/man/latest/systemd.unit.html#ConditionPathIsMountPoint=
  systemd.services.restic-backups-home.unitConfig.ConditionPathIsMountPoint = backupDrive;

  # don't change this, it's not the nixos version
  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.05";
}

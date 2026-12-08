# system config. most of my stuff lives in home/home.nix instead
# manual:  https://nixos.org/manual/nixos/stable/
# options: https://search.nixos.org/options
{ config, pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  # ---------------------------------------------------------------- nix
  # https://nix.dev/manual/nix/stable/command-ref/conf-file
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
  };
  nixpkgs.config.allowUnfree = true;

  # lets random prebuilt binaries run (uv pythons, npm native deps, etc)
  # https://github.com/nix-community/nix-ld
  programs.nix-ld.enable = true;

  # `nh os switch` + auto garbage collection
  # https://github.com/nix-community/nh
  programs.nh = {
    enable = true;
    flake = "/home/e4ght/nixos-config";
    clean = {
      enable = true;
      extraArgs = "--keep-since 14d --keep 5";
    };
  };

  # ---------------------------------------------------------------- boot
  # https://wiki.nixos.org/wiki/Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  # ---------------------------------------------------------------- network / locale
  # https://wiki.nixos.org/wiki/NetworkManager
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # ---------------------------------------------------------------- desktop
  # https://wiki.hypr.land/nix/installing-hyprland-on-nixos/
  services.xserver.enable = true; # keeps the xkb layout applying
  services.xserver.xkb = { layout = "us"; variant = ""; };

  # sddm, auto login straight into hyprland
  # https://wiki.nixos.org/wiki/SDDM
  services.displayManager = {
    sddm = { enable = true; wayland.enable = true; };
    defaultSession = "hyprland";
    autoLogin = { enable = true; user = "e4ght"; };
  };

  programs.hyprland.enable = true;
  programs.hyprlock.enable = true; # adds the PAM entry hyprlock needs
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

  # ---------------------------------------------------------------- user
  users.users.e4ght = {
    isNormalUser = true;
    description = "Jesse Grubb I.V.";
    extraGroups = [ "networkmanager" "wheel" "video" ];
  };

  # just the essentials here, everything else is in home/home.nix
  environment.systemPackages = with pkgs; [ git curl wget vim ];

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
    paths = [ "/home/e4ght" ];
    exclude = [
      "/home/e4ght/.cache"
      "/home/e4ght/.local/share/Trash"
      "/home/e4ght/.local/share/containers"
      "**/node_modules"
      "**/target"
      "**/.venv"
    ];
    repository = "/run/media/e4ght/BACKUP/restic"; # external drive (could also be sftp:/b2:/s3:)
    passwordFile = "/etc/nixos-secrets/restic-pw";
    initialize = true;
    timerConfig = { OnCalendar = "daily"; Persistent = true; };
    pruneOpts = [ "--keep-daily 7" "--keep-weekly 4" "--keep-monthly 6" ];
  };

  # don't change this, it's not the nixos version
  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.05";
}

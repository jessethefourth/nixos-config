# Copy /etc/nixos/hardware-configuration.nix into this directory first.
{ config, pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  # ---------------------------------------------------------------- Nix itself
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
  };
  nixpkgs.config.allowUnfree = true;

  # Run unpatched binaries (uv-downloaded Pythons, npm native deps, etc.)
  programs.nix-ld.enable = true;

  # `nh os switch` + automatic cleanup
  programs.nh = {
    enable = true;
    flake = "/home/e4ght/nixos-config";
    clean = {
      enable = true;
      extraArgs = "--keep-since 14d --keep 5";
    };
  };

  # ---------------------------------------------------------------- Boot
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  # ---------------------------------------------------------------- Network / locale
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

  # ---------------------------------------------------------------- Desktop
  services.xserver.enable = true; # keeps xkb layout applying
  services.xserver.xkb = { layout = "us"; variant = ""; };

  services.displayManager = {
    sddm = { enable = true; wayland.enable = true; };
    defaultSession = "hyprland";
    autoLogin = { enable = true; user = "e4ght"; };
  };

  programs.hyprland.enable = true;
  programs.hyprlock.enable = true; # PAM entry for hyprlock
  security.polkit.enable = true;
  programs.dconf.enable = true;    # needed by Home Manager's GTK settings
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
  ];

  # ---------------------------------------------------------------- Hardware / services
  services.printing.enable = true;
  services.libinput.enable = true;
  services.udisks2.enable = true;               # USB drives / backup disk
  services.upower.enable = true;                # battery info for waybar
  services.power-profiles-daemon.enable = true; # powerprofilesctl

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Containers (benchmark harnesses, sandboxes for agent runs)
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  # ---------------------------------------------------------------- User
  users.users.e4ght = {
    isNormalUser = true;
    description = "Jesse Grubb I.V.";
    extraGroups = [ "networkmanager" "wheel" "video" ];
  };

  # Only bare essentials at system level; everything else lives in home/home.nix
  environment.systemPackages = with pkgs; [ git curl wget vim ];

  # ---------------------------------------------------------------- Backups
  # Home dir -> restic repo. Edit `repository`, then create the password file:
  #   sudo mkdir -p /etc/nixos-secrets
  #   echo "<passphrase>" | sudo tee /etc/nixos-secrets/restic-pw && sudo chmod 600 /etc/nixos-secrets/restic-pw
  # Keep that passphrase in your password manager. Without it the backup is unreadable.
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
    repository = "/run/media/e4ght/BACKUP/restic"; # <- your external drive (or sftp:/b2:/s3:)
    passwordFile = "/etc/nixos-secrets/restic-pw";
    initialize = true;
    timerConfig = { OnCalendar = "daily"; Persistent = true; };
    pruneOpts = [ "--keep-daily 7" "--keep-weekly 4" "--keep-monthly 6" ];
  };

  system.stateVersion = "26.05";
}

# kitty, mpv, passwords, default apps
{ config, pkgs, ... }:

let
  c = import ./colors.nix;
in
{
  # https://sw.kovidgoyal.net/kitty/conf/
  programs.kitty = {
    enable = true;
    font = { name = "JetBrainsMono Nerd Font"; size = 11; };
    settings = {
      background = "#${c.bg}";
      foreground = "#${c.fg}";
      selection_background = "#${c.accent}";
      cursor = "#${c.accent2}";
      background_opacity = "0.92";
      window_padding_width = 6;
      confirm_os_window_close = 0;
      enable_audio_bell = "no";
      scrollback_lines = 20000;
      repaint_delay = 8;
      input_delay = 1;
      sync_to_monitor = "yes";
      shell_integration = "enabled";
      tab_bar_style = "powerline";
    };
    keybindings = {
      "ctrl+shift+equal" = "change_font_size all +1.0";
      "ctrl+shift+minus" = "change_font_size all -1.0";
    };
  };

  # https://mpv.io/manual/stable/
  # sponsorblock: https://github.com/po5/mpv_sponsorblock
  programs.mpv = {
    enable = true;
    scripts = [ pkgs.mpvScripts.sponsorblock ];
    config = { hwdec = "auto-safe"; vo = "gpu-next"; ytdl-format = "bestvideo[height<=1080]+bestaudio/best"; };
  };

  # https://www.passwordstore.org/
  # gpg-agent: https://www.gnupg.org/documentation/manuals/gnupg/Agent-Options.html
  programs.password-store = {
    enable = true;
    package = pkgs.pass.withExtensions (e: [ e.pass-otp e.pass-update ]);
    settings.PASSWORD_STORE_DIR = "${config.home.homeDirectory}/.password-store";
  };
  programs.gpg.enable = true;

  # peer-to-peer file sync (obsidian vault etc), no cloud. runs as a user service,
  # folders + devices are added in the web ui: http://127.0.0.1:8384
  # iphone: no official app; Synctrain (free) or Möbius Sync (paid) on the App Store
  # https://docs.syncthing.net/intro/getting-started.html
  services.syncthing.enable = true;

  # screenshot annotation (arrows, boxes, blur, text). Ctrl+Print in hyprland.lua.
  # Ctrl+C in satty copies, Ctrl+S saves to ~/Pictures
  # https://github.com/gabm/Satty#configuration-file
  programs.satty = {
    enable = true;
    settings = {
      general = {
        early-exit = true;          # close after copy/save
        initial-tool = "arrow";
        copy-command = "wl-copy";
        output-filename = "${config.home.homeDirectory}/Pictures/shot-%Y%m%d-%H%M%S.png";
      };
      color-palette.palette = [ "#${c.accent}" "#${c.accent2}" "#ff5555" "#ffd166" "#ffffff" "#000000" ];
    };
  };
  services.gpg-agent = {
    enable = true;
    pinentry.package = pkgs.pinentry-qt;
    defaultCacheTtl = 3600;  # 1 hour
    maxCacheTtl = 86400;     # 1 day
  };

  # https://specifications.freedesktop.org/mime-apps-spec/latest/
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = "org.qutebrowser.qutebrowser.desktop";
      "x-scheme-handler/https" = "org.qutebrowser.qutebrowser.desktop";
      "text/html" = "org.qutebrowser.qutebrowser.desktop";
    };
  };
}

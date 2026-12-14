# hyprland side of things: theming, dotfiles + scripts, launcher, bar, lock, idle, notifications
# the hyprland config itself is hypr/hyprland.lua
{ config, lib, pkgs, ... }:

let
  c = import ./colors.nix;
  repo = "${config.home.homeDirectory}/nixos-config";
  scripts = [ "powermenu.sh" "jazz-toggle.sh" "passmenu.sh" "qute-mpv.sh" "qute-site.sh" "yt-open.sh" "cheatsheet.py" "git-push.sh" "rebuild.sh" ];
in
{
  # ------------------------------------------------------------------ theming
  # https://nix-community.github.io/home-manager/options.xhtml#opt-home.pointerCursor
  # cursor name is also set in hyprland.lua
  home.pointerCursor = {
    enable = true;
    package = pkgs.nordzy-cursor-theme;
    name = "Nordzy-catppuccin-frappe-sapphire-lefthand";
    size = 24;
    gtk.enable = true;
  };
  gtk = {
    enable = true;
    iconTheme = { name = "Adwaita"; package = pkgs.adwaita-icon-theme; };
  };
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  # ------------------------------------------------------------------ dotfiles
  xdg.configFile = {
    # symlinked straight to the repo (not the nix store) so I can edit
    # hypr/hyprland.lua and hyprland reloads it live, no rebuild needed
    "hypr/hyprland.lua".source =
      config.lib.file.mkOutOfStoreSymlink "${repo}/hypr/hyprland.lua";
  }
  # every script ends up in ~/.config/hypr/scripts/ (needs a rebuild after editing)
  // lib.genAttrs (map (s: "hypr/scripts/${s}") scripts) (path: {
    source = ../. + "/${path}";
    executable = true;
  })
  // lib.optionalAttrs (builtins.pathExists ../hypr/wallpaper.jpg) {
    "hypr/wallpaper.jpg".source = ../hypr/wallpaper.jpg;
  };

  # ------------------------------------------------------------------ background services
  # these all run as systemd user services tied to the hyprland session (uwsm),
  # so they restart if they crash and after a rebuild
  # check on them: `systemctl --user status waybar`

  # polkit password prompts
  # https://wiki.hypr.land/hypr-ecosystem/user/hyprpolkitagent/
  services.hyprpolkitagent.enable = true;

  # wifi tray icon. right click -> Edit Connections is nm-connection-editor (navy themed, see configuration.nix)
  services.network-manager-applet.enable = true;

  # bluetooth tray icon (blueman, also navy themed)
  services.blueman-applet.enable = true;

  # clipboard history, SUPER + C to pick from it
  # https://github.com/sentriz/cliphist
  services.cliphist = { enable = true; allowImages = true; };

  # lock at 5 min, screen off at 5.5, suspend at 15
  # https://wiki.hypr.land/hypr-ecosystem/user/hypridle/
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };
      listener = [
        { timeout = 300; on-timeout = "loginctl lock-session"; }
        { timeout = 330; on-timeout = "hyprctl dispatch dpms off"; on-resume = "hyprctl dispatch dpms on"; }
        { timeout = 900; on-timeout = "systemctl suspend"; }
      ];
    };
  };

  # notifications. SUPER + N dismisses
  # https://github.com/emersion/mako  (man 5 mako)
  services.mako = {
    enable = true;
    settings = {
      font = "JetBrainsMono Nerd Font 10";
      background-color = "#${c.bg}ee";
      text-color = "#${c.fg}";
      border-color = "#${c.accent}";
      border-size = 1;
      border-radius = 10;
      padding = "10";
      default-timeout = 5000;
      max-visible = 4;
    };
  };

  # ------------------------------------------------------------------ launcher / bar / lock
  # https://codeberg.org/dnkl/fuzzel  (man fuzzel.ini)
  programs.fuzzel = {
    enable = true;
    settings = {
      main = { font = "JetBrainsMono Nerd Font:size=12"; terminal = "kitty"; width = 40; lines = 10; icons-enabled = false; };
      colors = {
        background = "${c.bg}99"; text = "${c.fg}ff"; match = "${c.accent2}ff";
        selection = "${c.accent}b3"; selection-text = "ffffffff"; border = "${c.accent}ff";
      };
      border = { width = 1; radius = 10; };
    };
  };

  # https://github.com/Alexays/Waybar/wiki
  programs.waybar = {
    enable = true;
    systemd.enable = true; # restart with `systemctl --user restart waybar` (SUPER + SHIFT + R)
    settings.mainBar = {
      layer = "top";
      position = "top";
      height = 28;
      modules-left = [ "hyprland/workspaces" "hyprland/window" ];
      modules-center = [ "clock" ];
      modules-right = [ "pulseaudio" "network" "bluetooth" "cpu" "memory" "battery" "tray" ];
      "hyprland/window".max-length = 60;
      clock.format = "{:%a %b %d   %H:%M}";
      cpu.format = " {usage}%";
      memory.format = " {}%";
      battery = { format = "{icon} {capacity}%"; format-icons = [ "" "" "" "" "" ]; };
      pulseaudio = { format = "{icon} {volume}%"; format-muted = " muted"; format-icons.default = [ "" "" "" ]; on-click = "pavucontrol"; };
      network = { format-wifi = " {essid}"; format-ethernet = "󰈀 wired"; format-disconnected = "󰖪 offline"; on-click = "nm-connection-editor"; };
      bluetooth = {
        format = "󰂯"; format-disabled = "󰂲"; format-off = "󰂲";
        format-connected = "󰂱 {device_alias}";
        format-connected-battery = "󰂱 {device_alias} {device_battery_percentage}%";
        tooltip-format-connected = "{device_enumerate}";
        tooltip-format-enumerate-connected = "{device_alias}\t{device_address}";
        on-click = "blueman-manager";
      };
      tray.spacing = 8;
    };
    # gtk css, alpha() is gtk's rgba
    style = ''
      * { font-family: "JetBrainsMono Nerd Font"; font-size: 13px; border: none; min-height: 0; }
      window#waybar { background: alpha(#${c.bg}, 0.85); color: #${c.fg}; }
      #workspaces button { padding: 0 8px; color: #${c.fg}; background: transparent; }
      #workspaces button.active { color: #${c.accent2}; border-bottom: 2px solid #${c.accent}; }
      #bluetooth.connected { color: #${c.accent2}; }
      #bluetooth.off, #bluetooth.disabled { color: alpha(#${c.fg}, 0.4); }
      #clock, #cpu, #memory, #battery, #pulseaudio, #network, #bluetooth, #tray { padding: 0 10px; }

      /* tray right-click menus (nm-applet, blueman...) are gtk menus drawn by waybar in their
         own popup windows (so plain `menu`, not `#tray menu`). they take this css,
         not the apps' own theme. same look as mako/fuzzel */
      #tray > .needs-attention { color: #${c.accent2}; }
      menu {
        background: #${c.bg}; color: #${c.fg};
        border: 1px solid #${c.accent}; border-radius: 8px; padding: 4px 0;
      }
      menu menuitem { padding: 4px 12px; border-radius: 4px; margin: 0 4px; }
      menu menuitem:hover { background: #${c.accent}; color: #ffffff; }
      menu menuitem:disabled { color: alpha(#${c.fg}, 0.4); }
      menu menuitem:disabled label { color: alpha(#${c.fg}, 0.4); } /* section headers like "Available networks" */
      menu separator { background: #${c.surface}; min-height: 1px; margin: 4px 8px; }
      menu check, menu radio {
        background: #${c.surface}; border: 1px solid #${c.surface}; min-width: 12px; min-height: 12px; margin-right: 6px;
      }
      menu radio { border-radius: 50%; }
      menu check:checked, menu radio:checked { background: #${c.accent}; border-color: #${c.accent2}; }
      menu arrow { color: #${c.accent2}; min-width: 12px; min-height: 12px; }
    '';
  };

  # https://wiki.hypr.land/hypr-ecosystem/user/hyprlock/
  programs.hyprlock = {
    enable = true;
    settings = {
      general.hide_cursor = true;
      background = [{ color = "rgb(${c.bg})"; }];
      input-field = [{
        size = "300, 50";
        outline_thickness = 2;
        outer_color = "rgb(${c.accent})";
        inner_color = "rgb(${c.bg})";
        font_color = "rgb(${c.fg})";
        placeholder_text = "";
        position = "0, -80";
        halign = "center";
        valign = "center";
      }];
      label = [{
        text = "$TIME";
        color = "rgb(${c.fg})";
        font_size = 72;
        position = "0, 120";
        halign = "center";
        valign = "center";
      }];
    };
  };
}

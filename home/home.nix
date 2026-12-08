# home-manager config, everything user-level lives here
# manual:  https://nix-community.github.io/home-manager/
# options: https://nix-community.github.io/home-manager/options.xhtml
{ config, pkgs, lib, ... }:

let
  repo = "${config.home.homeDirectory}/nixos-config";

  # brave in --app mode. the flags stop it throttling video/timers when the window is in the background
  mkBrave = url: pkgs.writeShellScript "brave-app" ''
    exec ${pkgs.brave}/bin/brave --app=${url} \
      --disable-renderer-backgrounding \
      --disable-backgrounding-occluded-windows \
      --disable-background-timer-throttling "$@"
  '';
  script = path: { source = path; executable = true; };

  # colors, same royal blue as the hyprland borders
  bg = "0b1220"; fg = "c9d6f2"; accent = "4169e1"; accent2 = "8fb8ff";
in
{
  imports = [ ./qutebrowser.nix ];

  home = {
    username = "e4ght";
    homeDirectory = "/home/e4ght";
    stateVersion = "26.05";
    sessionVariables = {
      BROWSER = "qutebrowser";
      TERMINAL = "kitty";
    };
  };

  # ------------------------------------------------------------------ packages
  # search: https://search.nixos.org/packages
  home.packages = with pkgs; [
    # apps
    brave obsidian haruna kdePackages.dolphin
    (writeShellScriptBin "brave-yt" ''exec ${mkBrave "https://www.youtube.com"} "$@"'')
    (writeShellScriptBin "brave-chess" ''exec ${mkBrave "https://www.chess.com"} "$@"'')

    # hyprland stuff (hyprland + hyprlock themselves come from the system config)
    hypridle fuzzel swaybg grim slurp wl-clipboard cliphist brightnessctl
    playerctl wireplumber libnotify pavucontrol networkmanagerapplet
    mako polkit_gnome quickshell
    (writeShellScriptBin "polkit-agent" ''
      exec ${polkit_gnome}/libexec/polkit-gnome-authentication-agent-1
    '')

    # cli tools
    ripgrep fd jq yq-go tree unzip zip p7zip dust duf procs tlrc gdu
    rustormy microfetch yt-dlp

    # git
    delta lazydocker

    # ai agents
    claude-code
    nodejs pnpm bun
    opencode
    aider-chat
    gemini-cli
    ollama             # local models

    # benchmarking
    uv hyperfine oha duckdb visidata nvtopPackages.full
    # lm-eval, inspect-ai, lighteval, promptfoo move too fast for nixpkgs,
    # install those per project with `nix develop .#bench` + uv

    # toolchains
    gcc gnumake cmake pkg-config clang-tools gdb
    rustup go python3 just
    shellcheck shfmt stylua tree-sitter

    # nix tools
    nil nixd nixfmt statix deadnix nix-tree nvd
  ];

  # ------------------------------------------------------------------ theming
  # https://nix-community.github.io/home-manager/options.xhtml#opt-home.pointerCursor
  home.pointerCursor = {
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

  # ------------------------------------------------------------------ git
  # https://git-scm.com/docs/git-config
  # delta: https://dandavison.github.io/delta/
  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      user = { name = "Jesse Grubb"; email = "3ohaa@proton.me"; };
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      rerere.enabled = true;
      merge.conflictStyle = "zdiff3";
      core.pager = "delta";
      interactive.diffFilter = "delta --color-only";
      delta = { navigate = true; line-numbers = true; };
    };
  };

  # https://github.com/jesseduffield/lazygit/blob/master/docs/Config.md
  programs.lazygit = {
    enable = true;
    settings = {
      gui = {
        nerdFontsVersion = "3";
        showRandomTip = false;
        theme = {
          activeBorderColor = [ "#${accent2}" "bold" ];
          inactiveBorderColor = [ "#${accent}" ];
          selectedLineBgColor = [ "#1a2a4a" ];
        };
      };
      git.paging = { colorArg = "always"; pager = "delta --dark --paging=never"; };
    };
  };

  # https://cli.github.com/manual/
  # https://github.com/dlvhdr/gh-dash
  programs.gh = { enable = true; settings.git_protocol = "ssh"; };
  programs.gh-dash.enable = true;

  # ------------------------------------------------------------------ passwords
  # https://www.passwordstore.org/
  # gpg-agent: https://www.gnupg.org/documentation/manuals/gnupg/Agent-Options.html
  programs.password-store = {
    enable = true;
    package = pkgs.pass.withExtensions (e: [ e.pass-otp e.pass-update ]);
    settings.PASSWORD_STORE_DIR = "${config.home.homeDirectory}/.password-store";
  };
  programs.gpg.enable = true;
  services.gpg-agent = {
    enable = true;
    pinentry.package = pkgs.pinentry-qt;
    defaultCacheTtl = 3600;  # 1 hour
    maxCacheTtl = 86400;     # 1 day
  };

  # ------------------------------------------------------------------ shell
  programs.bash = {
    enable = true;
    enableCompletion = true;
    shellAliases = {
      "jazz.wrti" = "setsid -f mpv --no-terminal --no-video https://wrti-live.streamguys1.com/jazz-mp3";
      "jazz.stop" = "pkill -f wrti-live";
      cat = "bat";
      lg = "lazygit";
      rebuild = "sudo nixos-rebuild switch --flake ~/nixos-config#nixos && (pkill waybar; setsid -f waybar)";
      cc = "claude";
      ".." = "cd ..";
    };
  };
  programs.starship.enable = true;   # https://starship.rs/config/
  programs.zoxide.enable = true;     # https://github.com/ajeetdsouza/zoxide
  programs.fzf.enable = true;        # https://junegunn.github.io/fzf/
  programs.bat.enable = true;        # https://github.com/sharkdp/bat
  programs.eza = { enable = true; icons = "auto"; git = true; };   # https://eza.rocks/
  programs.direnv = { enable = true; nix-direnv.enable = true; };  # https://direnv.net/  https://github.com/nix-community/nix-direnv
  programs.btop.enable = true;       # https://github.com/aristocratos/btop
  programs.yazi = { enable = true; enableBashIntegration = true; shellWrapperName = "y"; };  # https://yazi-rs.github.io/docs/configuration/overview

  # https://man.openbsd.org/tmux
  # https://github.com/tmux/tmux/wiki
  programs.tmux = {
    enable = true;
    prefix = "C-a";
    keyMode = "vi";
    mouse = true;
    baseIndex = 1;
    escapeTime = 0;
    historyLimit = 50000;
    terminal = "tmux-256color";
    extraConfig = ''
      set -ag terminal-overrides ",xterm-kitty:RGB"
      set -g focus-events on
      set -g renumber-windows on
      bind | split-window -h -c "#{pane_current_path}"
      bind - split-window -v -c "#{pane_current_path}"
      bind c new-window -c "#{pane_current_path}"
      bind h select-pane -L
      bind j select-pane -D
      bind k select-pane -U
      bind l select-pane -R
      set -g status-style "bg=#${bg},fg=#${fg}"
      set -g pane-active-border-style "fg=#${accent}"
    '';
  };

  # https://neovim.io/doc/
  # extraPackages = language servers + tools nvim can see on its PATH
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    extraPackages = with pkgs; [
      nil nixd lua-language-server ruff pyright gopls clang-tools
      typescript-language-server ripgrep fd
    ];
  };

  # https://mpv.io/manual/stable/
  # sponsorblock: https://github.com/po5/mpv_sponsorblock
  programs.mpv = {
    scripts = [ pkgs.mpvScripts.sponsorblock ];
    enable = true;
    config = { hwdec = "auto-safe"; vo = "gpu-next"; ytdl-format = "bestvideo[height<=1080]+bestaudio/best"; };
  };

  # ------------------------------------------------------------------ terminal
  # https://sw.kovidgoyal.net/kitty/conf/
  programs.kitty = {
    enable = true;
    font = { name = "JetBrainsMono Nerd Font"; size = 11; };
    settings = {
      background = "#${bg}";
      foreground = "#${fg}";
      selection_background = "#${accent}";
      cursor = "#${accent2}";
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

  # ------------------------------------------------------------------ launcher / bar / lock
  # https://codeberg.org/dnkl/fuzzel  (man fuzzel.ini)
  programs.fuzzel = {
    enable = true;
    settings = {
      main = { font = "JetBrainsMono Nerd Font:size=12"; terminal = "kitty"; width = 40; lines = 10; };
      colors = {
        background = "${bg}f2"; text = "${fg}ff"; match = "${accent2}ff";
        selection = "${accent}ff"; selection-text = "ffffffff"; border = "${accent}ff";
      };
      border = { width = 1; radius = 10; };
    };
  };

  # https://github.com/Alexays/Waybar/wiki
  programs.waybar = {
    enable = true;
    settings.mainBar = {
      layer = "top";
      position = "top";
      height = 28;
      modules-left = [ "hyprland/workspaces" "hyprland/window" ];
      modules-center = [ "clock" ];
      modules-right = [ "pulseaudio" "network" "cpu" "memory" "battery" "tray" ];
      "hyprland/window".max-length = 60;
      clock.format = "{:%a %b %d   %H:%M}";
      cpu.format = " {usage}%";
      memory.format = " {}%";
      battery = { format = "{icon} {capacity}%"; format-icons = [ "" "" "" "" "" ]; };
      pulseaudio = { format = "{icon} {volume}%"; format-muted = " muted"; format-icons.default = [ "" "" "" ]; on-click = "pavucontrol"; };
      network = { format-wifi = " {essid}"; format-ethernet = "󰈀 wired"; format-disconnected = "󰖪 offline"; };
      tray.spacing = 8;
    };
    style = ''
      * { font-family: "JetBrainsMono Nerd Font"; font-size: 13px; border: none; min-height: 0; }
      window#waybar { background: rgba(11,18,32,0.85); color: #${fg}; }
      #workspaces button { padding: 0 8px; color: #${fg}; background: transparent; }
      #workspaces button.active { color: #${accent2}; border-bottom: 2px solid #${accent}; }
      #clock, #cpu, #memory, #battery, #pulseaudio, #network, #tray { padding: 0 10px; }
    '';
  };

  # https://wiki.hypr.land/hypr-ecosystem/user/hyprlock/
  programs.hyprlock = {
    enable = true;
    settings = {
      general.hide_cursor = true;
      background = [{ color = "rgb(${bg})"; }];
      input-field = [{
        size = "300, 50";
        outline_thickness = 2;
        outer_color = "rgb(${accent})";
        inner_color = "rgb(${bg})";
        font_color = "rgb(${fg})";
        placeholder_text = "";
        position = "0, -80";
        halign = "center";
        valign = "center";
      }];
      label = [{
        text = "$TIME";
        color = "rgb(${fg})";
        font_size = 72;
        position = "0, 120";
        halign = "center";
        valign = "center";
      }];
    };
  };

  # ------------------------------------------------------------------ default apps
  # https://specifications.freedesktop.org/mime-apps-spec/latest/
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = "org.qutebrowser.qutebrowser.desktop";
      "x-scheme-handler/https" = "org.qutebrowser.qutebrowser.desktop";
      "text/html" = "org.qutebrowser.qutebrowser.desktop";
    };
  };

  # ------------------------------------------------------------------ dotfiles
  xdg.configFile = {
    # symlinked straight to the repo (not the nix store) so I can edit
    # hypr/hyprland.lua and hyprland reloads it live, no rebuild needed
    "hypr/hyprland.lua".source =
      config.lib.file.mkOutOfStoreSymlink "${repo}/hypr/hyprland.lua";

    "hypr/scripts/powermenu.sh" = script ../hypr/scripts/powermenu.sh;
    "hypr/scripts/jazz-toggle.sh" = script ../hypr/scripts/jazz-toggle.sh;
    "hypr/scripts/passmenu.sh" = script ../hypr/scripts/passmenu.sh;

    # lock at 5 min, screen off at 5.5, suspend at 15
    # https://wiki.hypr.land/hypr-ecosystem/user/hypridle/
    "hypr/hypridle.conf".text = ''
      general {
        lock_cmd = pidof hyprlock || hyprlock
        before_sleep_cmd = loginctl lock-session
        after_sleep_cmd = hyprctl dispatch dpms on
      }
      listener { timeout = 300  on-timeout = loginctl lock-session }
      listener { timeout = 330  on-timeout = hyprctl dispatch dpms off  on-resume = hyprctl dispatch dpms on }
      listener { timeout = 900  on-timeout = systemctl suspend }
    '';

    # https://github.com/emersion/mako  (man 5 mako)
    "mako/config".text = ''
      font=JetBrainsMono Nerd Font 10
      background-color=#${bg}ee
      text-color=#${fg}
      border-color=#${accent}
      border-size=1
      border-radius=10
      padding=10
      default-timeout=5000
      max-visible=4
    '';
  } // lib.optionalAttrs (builtins.pathExists ../hypr/wallpaper.jpg) {
    "hypr/wallpaper.jpg".source = ../hypr/wallpaper.jpg;
  };
}

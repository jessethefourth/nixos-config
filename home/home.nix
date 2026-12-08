{ config, pkgs, lib, ... }:

let
  repo = "${config.home.homeDirectory}/nixos-config";

  mkBrave = url: pkgs.writeShellScript "brave-app" ''
    exec ${pkgs.brave}/bin/brave --app=${url} \
      --disable-renderer-backgrounding \
      --disable-backgrounding-occluded-windows \
      --disable-background-timer-throttling "$@"
  '';
  script = path: { source = path; executable = true; };

  # Palette (matches your royal-blue Hyprland borders)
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
  home.packages = with pkgs; [
    # Apps
    brave obsidian haruna kdePackages.dolphin
    (writeShellScriptBin "brave-yt" ''exec ${mkBrave "https://www.youtube.com"} "$@"'')
    (writeShellScriptBin "brave-chess" ''exec ${mkBrave "https://www.chess.com"} "$@"'')

    # Hyprland essentials (hyprland/hyprlock come from system programs.*)
    hypridle fuzzel swaybg grim slurp wl-clipboard cliphist brightnessctl
    playerctl wireplumber libnotify pavucontrol networkmanagerapplet
    mako polkit_gnome quickshell
    (writeShellScriptBin "polkit-agent" ''
      exec ${polkit_gnome}/libexec/polkit-gnome-authentication-agent-1
    '')

    # Shell quality of life
    ripgrep fd jq yq-go tree unzip zip p7zip dust duf procs tlrc gdu
    rustormy microfetch yt-dlp

    # Git / GitHub
    delta lazydocker

    # Claude Code style agent workflows
    claude-code        # unfree, already allowed
    nodejs pnpm bun
    opencode           # optional: other terminal agents to compare
    aider-chat
    gemini-cli
    ollama             # local models for benchmarking/offline

    # AI benchmarking / perf
    uv hyperfine oha duckdb visidata nvtopPackages.full
    # lm-eval, inspect-ai, lighteval, promptfoo: install per-project via
    # `nix develop .#bench` + uv (they change too fast for nixpkgs)

    # Programming toolchains
    gcc gnumake cmake pkg-config clang-tools gdb
    rustup go python3 just
    shellcheck shfmt stylua tree-sitter

    # Nix tooling
    nil nixd nixfmt statix deadnix nix-tree nvd
  ];

  # ------------------------------------------------------------------ theming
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

  # ------------------------------------------------------------------ git & friends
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

  programs.gh = { enable = true; settings.git_protocol = "ssh"; };
  programs.gh-dash.enable = true;

  # ------------------------------------------------------------------ passwords
  programs.password-store = {
    enable = true;
    package = pkgs.pass.withExtensions (e: [ e.pass-otp e.pass-update ]);
    settings.PASSWORD_STORE_DIR = "${config.home.homeDirectory}/.password-store";
  };
  programs.gpg.enable = true;
  services.gpg-agent = {
    enable = true;
    pinentry.package = pkgs.pinentry-qt;
    defaultCacheTtl = 3600;
    maxCacheTtl = 86400;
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
  programs.starship.enable = true;
  programs.zoxide.enable = true;
  programs.fzf.enable = true;
  programs.bat.enable = true;
  programs.eza = { enable = true; icons = "auto"; git = true; };
  programs.direnv = { enable = true; nix-direnv.enable = true; };
  programs.btop.enable = true;
  programs.yazi = { enable = true; enableBashIntegration = true; shellWrapperName = "y"; };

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

  programs.mpv = {
    scripts = [ pkgs.mpvScripts.sponsorblock ];
    enable = true;
    config = { hwdec = "auto-safe"; vo = "gpu-next"; ytdl-format = "bestvideo[height<=1080]+bestaudio/best"; };
  };

  # ------------------------------------------------------------------ terminal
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
    # Out-of-store symlink: edit hypr/hyprland.lua in the repo and Hyprland
    # live-reloads it with no rebuild. Still tracked by git.
    "hypr/hyprland.lua".source =
      config.lib.file.mkOutOfStoreSymlink "${repo}/hypr/hyprland.lua";

    "hypr/scripts/powermenu.sh" = script ../hypr/scripts/powermenu.sh;
    "hypr/scripts/jazz-toggle.sh" = script ../hypr/scripts/jazz-toggle.sh;
    "hypr/scripts/passmenu.sh" = script ../hypr/scripts/passmenu.sh;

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

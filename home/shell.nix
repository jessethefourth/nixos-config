# bash + terminal tools, tmux, neovim
{ pkgs, ... }:

let
  c = import ./colors.nix;
in
{
  programs.bash = {
    enable = true;
    enableCompletion = true;
    shellAliases = {
      "jazz.wrti" = "setsid -f mpv --no-terminal --no-video https://wrti-live.streamguys1.com/jazz-mp3";
      "jazz.stop" = "pkill -f wrti-live";
      cat = "bat";
      lg = "lazygit";
      rebuild = "nh os switch"; # shows what changed, waybar etc restart on their own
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
      set -g status-style "bg=#${c.bg},fg=#${c.fg}"
      set -g pane-active-border-style "fg=#${c.accent}"
    '';
  };

  # https://neovim.io/doc/
  # extraPackages = language servers only nvim needs. nil/nixd/clangd/rg/fd
  # are already on PATH from packages.nix
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    extraPackages = with pkgs; [
      lua-language-server ruff pyright gopls typescript-language-server
    ];
  };
}

# plain packages. anything with config lives in its own file as programs.<name>
# search: https://search.nixos.org/packages
{ pkgs, ... }:

let
  # brave in --app mode. the flags stop it throttling video/timers when the window is in the background
  mkBrave = url: pkgs.writeShellScript "brave-app" ''
    exec ${pkgs.brave}/bin/brave --app=${url} \
      --disable-renderer-backgrounding \
      --disable-backgrounding-occluded-windows \
      --disable-background-timer-throttling "$@"
  '';
in
{
  home.packages = with pkgs; [
    # apps
    brave obsidian haruna kdePackages.dolphin
    (writeShellScriptBin "brave-yt" ''exec ${mkBrave "https://www.youtube.com"} "$@"'')
    (writeShellScriptBin "brave-chess" ''exec ${mkBrave "https://www.chess.com"} "$@"'')

    # hyprland stuff. hyprland + hyprlock come from the system config,
    # waybar/mako/hypridle/cliphist/polkit agent are services in desktop.nix
    swaybg grim slurp wl-clipboard brightnessctl
    playerctl wireplumber libnotify pavucontrol quickshell
    networkmanagerapplet # nm-connection-editor on PATH (waybar network click, fuzzel)

    # cli tools
    ripgrep fd jq yq-go tree unzip zip p7zip dust duf procs tlrc gdu
    rustormy microfetch yt-dlp

    # git
    delta lazydocker

    # ai agents (ollama runs as a system service)
    claude-code
    nodejs pnpm bun
    opencode
    aider-chat
    gemini-cli

    # benchmarking
    uv hyperfine oha duckdb visidata nvtop
    # lm-eval, inspect-ai, lighteval, promptfoo move too fast for nixpkgs,
    # install those per project with `nix develop .#bench` + uv

    # toolchains + language servers (nvim picks these up from PATH too)
    gcc gnumake cmake pkg-config clang-tools gdb
    rustup go python3 just
    shellcheck shfmt stylua tree-sitter

    # nix tools
    nil nixd nixfmt statix deadnix nix-tree nvd
  ];
}

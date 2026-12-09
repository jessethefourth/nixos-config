# home-manager entry point, the actual config is split into the files below
# manual:  https://nix-community.github.io/home-manager/
# options: https://nix-community.github.io/home-manager/options.xhtml
_:

{
  imports = [
    ./packages.nix
    ./shell.nix
    ./git.nix
    ./apps.nix
    ./desktop.nix
    ./qutebrowser.nix
    ./mail.nix
  ];

  home = {
    username = "e4ght";
    homeDirectory = "/home/e4ght";
    stateVersion = "26.05";
    sessionVariables = {
      BROWSER = "qutebrowser";
      TERMINAL = "kitty";
    };
  };
}

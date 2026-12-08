# git, lazygit, gh
_:

let
  c = import ./colors.nix;
in
{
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
          activeBorderColor = [ "#${c.accent2}" "bold" ];
          inactiveBorderColor = [ "#${c.accent}" ];
          selectedLineBgColor = [ "#${c.surface}" ];
        };
      };
      git.paging = { colorArg = "always"; pager = "delta --dark --paging=never"; };
    };
  };

  # https://cli.github.com/manual/
  # https://github.com/dlvhdr/gh-dash
  programs.gh = { enable = true; settings.git_protocol = "ssh"; };
  programs.gh-dash.enable = true;
}

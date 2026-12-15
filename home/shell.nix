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
  programs.fzf = { enable = true; historyWidget.command = ""; };  # Ctrl-T/Alt-C; Ctrl-R is atuin  https://junegunn.github.io/fzf/
  programs.bat.enable = true;        # https://github.com/sharkdp/bat
  programs.eza = { enable = true; icons = "auto"; git = true; };   # https://eza.rocks/
  programs.direnv = { enable = true; nix-direnv.enable = true; };  # https://direnv.net/  https://github.com/nix-community/nix-direnv
  programs.btop.enable = true;       # https://github.com/aristocratos/btop
  # shell history in sqlite with cwd + exit code. Ctrl-R opens it (takes over
  # from fzf's), up arrow stays normal. local only, no sync account.
  # first run: `atuin import bash` pulls in the old ~/.bash_history
  # https://docs.atuin.sh/configuration/config/
  programs.atuin = {
    enable = true;
    flags = [ "--disable-up-arrow" ];
    settings = {
      auto_sync = false;
      update_check = false;
      style = "compact";
      filter_mode_shell_up_key_binding = "directory";
    };
  };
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
    # save / commit / push keys. git runs in the repo of the current file
    # (falls back to nvim's cwd), same idea as Super+Shift+G
    initLua = ''
      vim.g.mapleader = " "
      local map = vim.keymap.set

      local function git_root()
        return vim.fs.root(0, ".git") or vim.fn.getcwd()
      end

      -- run git async, report errors, call on_ok(result) when it worked
      local function git(args, root, on_ok)
        vim.system(vim.list_extend({ "git", "-C", root }, args), { text = true }, function(r)
          vim.schedule(function()
            if r.code ~= 0 then
              local err = vim.trim(r.stderr ~= "" and r.stderr or r.stdout)
              vim.notify("git " .. args[1] .. ": " .. err, vim.log.levels.ERROR)
            elseif on_ok then
              on_ok(r)
            end
          end)
        end)
      end

      local function push(root)
        vim.notify("pushing...")
        git({ "push", "-q" }, root, function()
          git({ "rev-parse", "--short", "HEAD" }, root, function(r)
            vim.notify("pushed " .. vim.trim(r.stdout))
          end)
        end)
      end

      -- save all buffers, ask for a message, add -A + commit (+ push)
      local function commit(and_push)
        vim.cmd("silent! wall")
        local root = git_root()
        vim.ui.input({ prompt = "commit: " }, function(msg)
          if not msg or msg == "" then return end
          git({ "add", "-A" }, root, function()
            git({ "commit", "-q", "-m", msg }, root, function()
              if and_push then push(root) else vim.notify("committed") end
            end)
          end)
        end)
      end

      local function lazygit()
        vim.cmd("silent! wall")
        local root = git_root()
        vim.cmd("tabnew")
        vim.fn.jobstart({ "lazygit" }, {
          term = true,
          cwd = root,
          on_exit = function()
            pcall(vim.cmd, "bdelete!")
            vim.cmd("checktime")
          end,
        })
        vim.cmd("startinsert")
      end

      map("n", "<leader>w", "<cmd>write<cr>", { desc = "save" })
      map({ "n", "i" }, "<C-s>", "<cmd>write<cr>", { desc = "save" })
      map("n", "<leader>gc", function() commit(false) end, { desc = "save all + commit" })
      map("n", "<leader>gP", function() commit(true) end, { desc = "save all + commit + push" })
      map("n", "<leader>gp", function() push(git_root()) end, { desc = "push" })
      map("n", "<leader>gg", lazygit, { desc = "lazygit" })
    '';
  };
}

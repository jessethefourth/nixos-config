# qutebrowser, my main browser
# settings: https://qutebrowser.org/doc/help/settings.html
# commands: https://qutebrowser.org/doc/help/commands.html
# hm options: https://nix-community.github.io/home-manager/options.xhtml#opt-programs.qutebrowser.enable
{ pkgs, ... }:
{
  programs.qutebrowser = {
    enable = true;
    loadAutoconfig = false; # this file is the only config, ignore anything set from inside the browser

    # type `<shortcut> <search>` in the url bar, e.g. `np ripgrep`
    searchEngines = {
      DEFAULT = "https://duckduckgo.com/?q={}";
      g = "https://www.google.com/search?q={}";
      yt = "https://www.youtube.com/results?search_query={}";
      gh = "https://github.com/search?q={}";
      np = "https://search.nixos.org/packages?query={}";
      no = "https://search.nixos.org/options?query={}";
      hm = "https://home-manager-options.extranix.com/?query={}";
    };

    quickmarks = {
      gh = "https://github.com";
      claude = "https://claude.ai";
      yt = "https://www.youtube.com";
      lichess = "https://lichess.org";
    };

    settings = {
      auto_save.session = false;
      content = {
        autoplay = false;
        # "both" = brave-style adblock lists below + hosts file blocking
        # https://qutebrowser.org/doc/help/settings.html#content.blocking.method
        blocking.method = "both";
        blocking.adblock.lists = [
          "https://easylist.to/easylist/easylist.txt"
          "https://easylist.to/easylist/easyprivacy.txt"
          "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters.txt"
          "https://github.com/uBlockOrigin/uAssets/raw/master/filters/privacy.txt"
          "https://github.com/uBlockOrigin/uAssets/raw/master/filters/badware.txt"
          "https://github.com/uBlockOrigin/uAssets/raw/master/filters/unbreak.txt"
          "https://github.com/uBlockOrigin/uAssets/raw/master/filters/quick-fixes.txt"
          "https://secure.fanboy.co.nz/fanboy-annoyance.txt"
        ];
        pdfjs = true;
        notifications.enabled = false;
      };
      colors.webpage.preferred_color_scheme = "dark";
      downloads.location.directory = "~/Downloads";
      editor.command = [ "kitty" "nvim" "{file}" "-c" "normal {line}G{column0}l" ];
      fonts = { default_family = "JetBrainsMono Nerd Font"; default_size = "11pt"; };
      hints = { chars = "asdfghjkl"; auto_follow = "unique-match"; };
      scrolling.smooth = false; # feels snappier on the keyboard
      statusbar.show = "in-mode";
      tabs = { show = "multiple"; position = "top"; last_close = "close"; };
      url = { default_page = "file:///home/e4ght/.config/qutebrowser/start.html"; start_pages = [ "file:///home/e4ght/.config/qutebrowser/start.html" ]; };
      colors = {
        statusbar.normal.bg = "#0b1220";
        statusbar.insert.bg = "#4169e1";
        tabs.bar.bg = "#0b1220";
        tabs.selected.even.bg = "#4169e1";
        tabs.selected.odd.bg = "#4169e1";
        hints.bg = "#8fb8ff";
        hints.fg = "#0b1220";
      };
    };

    # if you change these, update the list in hypr/scripts/cheatsheet.py too
    # qute-pass: https://github.com/qutebrowser/qutebrowser/blob/main/misc/userscripts/qute-pass
    keyBindings.normal = {
      ",m" = "spawn --detach /home/e4ght/nixos-config/hypr/scripts/qute-mpv.sh {url}";
      ",M" = "hint links spawn --detach /home/e4ght/nixos-config/hypr/scripts/qute-mpv.sh {hint-url}";
      ",p" = "spawn --userscript qute-pass --dmenu-invocation 'fuzzel --dmenu'";
      ",P" = "spawn --userscript qute-pass --dmenu-invocation 'fuzzel --dmenu' --password-only";
      ",o" = "spawn --userscript qute-pass --dmenu-invocation 'fuzzel --dmenu' --otp-only";
      ",d" = "config-cycle colors.webpage.darkmode.enabled true false";
      "xx" = "config-cycle statusbar.show always in-mode ;; config-cycle tabs.show always multiple";
    };
    keyBindings.insert."<Ctrl-e>" = "edit-text";
  };

  # start/new tab page
  xdg.configFile."qutebrowser/start.html".text = ''
    <!doctype html><html><head><meta charset="utf-8"><title>start</title>
    <style>html,body{height:100%;margin:0;background:#0b1220;color:#c9d6f2;
    font:14px "JetBrainsMono Nerd Font",monospace}
    body{display:flex;align-items:center;justify-content:center}
    a{color:#8fb8ff;margin:0 12px;text-decoration:none}</style></head>
    <body><nav><a href="https://claude.ai">claude</a><a href="https://github.com">github</a>
    <a href="https://www.youtube.com">youtube</a><a href="https://www.chess.com">chess</a></nav></body></html>
  '';
}

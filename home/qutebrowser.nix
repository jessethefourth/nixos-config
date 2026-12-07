{ pkgs, ... }:
{
  programs.qutebrowser = {
    enable = true;
    loadAutoconfig = false; # everything below is the source of truth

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
      chess = "https://www.chess.com";
    };

    settings = {
      auto_save.session = true;
      content = {
        autoplay = false;
        blocking.method = "auto"; # Brave adblock if python `adblock` is present, else hosts
        pdfjs = true;
        notifications.enabled = false;
      };
      colors.webpage.preferred_color_scheme = "dark";
      downloads.location.directory = "~/Downloads";
      editor.command = [ "kitty" "nvim" "{file}" "-c" "normal {line}G{column0}l" ];
      fonts = { default_family = "JetBrainsMono Nerd Font"; default_size = "11pt"; };
      hints = { chars = "asdfghjkl"; auto_follow = "unique-match"; };
      scrolling.smooth = false; # snappier on a keyboard
      statusbar.show = "in-mode";
      tabs = { show = "multiple"; position = "top"; last_close = "close"; };
      url = { default_page = "about:blank"; start_pages = [ "about:blank" ]; };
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

    keyBindings.normal = {
      ",m" = "spawn mpv {url}";
      ",M" = "hint links spawn mpv {hint-url}";
      ",p" = "spawn --userscript qute-pass --dmenu-invocation 'fuzzel --dmenu'";
      ",P" = "spawn --userscript qute-pass --dmenu-invocation 'fuzzel --dmenu' --password-only";
      ",o" = "spawn --userscript qute-pass --dmenu-invocation 'fuzzel --dmenu' --otp-only";
      ",d" = "config-cycle colors.webpage.darkmode.enabled true false";
      "xx" = "config-cycle statusbar.show always in-mode ;; config-cycle tabs.show always multiple";
    };
    keyBindings.insert."<Ctrl-e>" = "edit-text";
  };
}

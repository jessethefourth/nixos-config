# aerc (terminal mail) + accounts
# aerc:      https://aerc-mail.org/   man aerc-config(5), aerc-stylesets(7)
# accounts:  https://nix-community.github.io/home-manager/options.xhtml#opt-accounts.email.accounts
# passwords come from pass at runtime, nothing secret ends up in the nix store
_:

let
  c = import ./colors.nix;
in
{
  accounts.email.accounts = {
    # needs 2-step verification on and an app password:
    #   https://myaccount.google.com/apppasswords  ->  pass insert email/gmail
    gmail = {
      primary = true;
      flavor = "gmail.com"; # imap.gmail.com:993 + smtp.gmail.com:465
      address = "fourthjesse@gmail.com";
      realName = "Jesse Grubb";
      passwordCommand = [ "pass" "show" "email/gmail" ];
      folders = {
        inbox = "INBOX";
        drafts = "[Gmail]/Drafts";
        sent = null; # gmail files sent mail itself, copying it again makes duplicates
      };
      aerc = {
        enable = true;
        extraAccounts = {
          archive = "[Gmail]/All Mail"; # :archive flat  ==  gmail's archive button
          folders-sort = "INBOX";
          cache-headers = true;
          check-mail = "5m";
        };
      };
    };

    # proton only speaks imap/smtp through proton mail bridge, which needs a paid plan.
    # on a paid plan: add protonmail-bridge, run `protonmail-bridge --cli` once to log in,
    # then uncomment. the password here is the bridge-generated one, not the proton login
    # proton = {
    #   address = "3ohaa@proton.me";
    #   realName = "Jesse Grubb";
    #   userName = "3ohaa@proton.me";
    #   passwordCommand = [ "pass" "show" "email/proton-bridge" ];
    #   imap = { host = "127.0.0.1"; port = 1143; tls.useStartTls = true; };
    #   smtp = { host = "127.0.0.1"; port = 1025; tls.useStartTls = true; };
    #   aerc.enable = true;
    # };
  };

  programs.aerc = {
    enable = true;

    extraConfig = {
      general = {
        # accounts.conf is a read-only store symlink, aerc wants 0600. safe: no passwords in it
        unsafe-accounts-conf = true;
        default-save-path = "~/Downloads";
      };
      ui = {
        styleset-name = "navy";
        index-columns = "flags:4,name<20%,subject,date>=";
        timestamp-format = "2006-01-02";
        this-day-time-format = "15:04";
        this-year-time-format = "Jan 02";
        sidebar-width = 24;
        threading-enabled = true;
        mouse-enabled = true;
        fuzzy-complete = true;
        border-char-vertical = "│";
        border-char-horizontal = "─";
        spinner = "◜,◠,◝,◞,◡,◟";
        # nerd font icons (JetBrainsMono Nerd Font)
        icon-new = "●";
        icon-replied = "󰑚";
        icon-forwarded = "󰒊";
        icon-flagged = "󰈿";
        icon-attachment = "󰁦";
        icon-marked = "";
        icon-deleted = "󰆴";
        icon-draft = "󰏫";
      };
      viewer = {
        pager = "less -Rc";
        alternatives = "text/plain,text/html";
      };
      compose = {
        editor = "nvim";
      };
      # links and attachments open through xdg-open -> qutebrowser
      filters = {
        "text/plain" = "colorize";
        "text/html" = "html | colorize";
        "text/calendar" = "calendar";
        "message/delivery-status" = "colorize";
        "message/rfc822" = "colorize";
        ".headers" = "colorize";
      };
    };

    stylesets.navy = ''
      *.default = true
      *.normal = true
      *.selected.bg = #${c.surface}
      *.selected.fg = #${c.accent2}
      *.selected.bold = true

      default.fg = #${c.fg}
      error.fg = red
      warning.fg = yellow
      success.fg = #${c.accent2}

      title.fg = #${c.bg}
      title.bg = #${c.accent}
      title.bold = true
      header.fg = #${c.accent2}
      header.bold = true
      border.fg = #${c.surface}
      spinner.fg = #${c.accent}

      tab.fg = #${c.fg}
      tab.bg = #${c.surface}
      tab.selected.fg = #${c.bg}
      tab.selected.bg = #${c.accent}

      statusline_default.fg = #${c.fg}
      statusline_default.bg = #${c.surface}
      statusline_error.fg = red
      statusline_error.bg = #${c.surface}
      statusline_warning.fg = yellow
      statusline_warning.bg = #${c.surface}
      statusline_success.fg = #${c.accent2}
      statusline_success.bg = #${c.surface}

      dirlist_default.fg = #${c.fg}
      dirlist_unread.fg = #${c.accent2}
      dirlist_unread.bold = true
      dirlist_recent.fg = #${c.accent2}

      msglist_default.fg = #${c.fg}
      msglist_read.fg = #${c.fg}
      msglist_read.dim = true
      msglist_unread.fg = #${c.accent2}
      msglist_unread.bold = true
      msglist_flagged.fg = #${c.accent}
      msglist_flagged.bold = true
      msglist_deleted.dim = true
      msglist_marked.fg = #${c.bg}
      msglist_marked.bg = #${c.accent}
      msglist_result.fg = #${c.accent2}
      msglist_result.underline = true
      msglist_thread_folded.fg = #${c.accent}
      msglist_pill.fg = #${c.bg}
      msglist_pill.bg = #${c.accent2}

      part_switcher.bg = #${c.surface}
      part_mimetype.fg = #${c.accent2}
      part_filename.fg = #${c.fg}
      part_*.selected.fg = #${c.bg}
      part_*.selected.bg = #${c.accent}

      selector_default.fg = #${c.fg}
      selector_focused.fg = #${c.bg}
      selector_focused.bg = #${c.accent}
      selector_chooser.bold = true

      completion_default.fg = #${c.fg}
      completion_default.bg = #${c.surface}
      completion_pill.bg = #${c.accent}
      completion_default.selected.fg = #${c.bg}
      completion_default.selected.bg = #${c.accent}

      [viewer]
      header.fg = #${c.accent}
      header.bold = true
      url.fg = #${c.accent2}
      url.underline = true
      signature.dim = true
      quote_1.fg = #${c.accent2}
      quote_2.fg = #${c.accent}
      quote_x.dim = true
      diff_meta.bold = true
      diff_chunk.fg = #${c.accent2}
      diff_add.fg = green
      diff_del.fg = red
    '';
  };
}

# a gtk3 theme in the home/colors.nix palette, applied per app through its wrapper
# (GTK_THEME=lab-navy) so nothing else on the desktop changes
# used by: virt-manager + virt-viewer (virtualisation.nix),
#          nm-connection-editor/nm-applet + blueman (configuration.nix overlay)
{ lib, pkgs }:

let
  c = import ../../home/colors.nix;

  # blend two palette colors: mix "c9d6f2" "0b1220" 0.45 -> 45% of the way to the second
  hex2 = n: lib.fixedWidthString 2 "0" (lib.toLower (lib.toHexString n));
  mix = a: b: t: lib.concatMapStrings (i:
    let ch = h: lib.fromHexString (builtins.substring i 2 h);
    in hex2 (builtins.floor (ch a * (1 - t) + ch b * t + 0.5))) [ 0 2 4 ];

  theme = pkgs.symlinkJoin {
    name = "lab-navy-theme";
    paths = [
      (pkgs.writeTextDir "share/themes/lab-navy/gtk-3.0/gtk.css" ''
        @import url("resource:///org/gtk/libgtk/theme/Adwaita/gtk-contained-dark.css");
        @define-color bg #${c.bg};
        @define-color surface #${c.surface};
        @define-color fg #${c.fg};
        @define-color accent #${c.accent};
        @define-color accent2 #${c.accent2};
        @define-color raised mix(@bg, @surface, 0.5);
        ${builtins.readFile ./navy-gtk.css}
      '')
      # virt-manager's XML tab is a GtkSourceView, which ignores gtk css for its colors.
      # virt-manager is patched (virtualisation.nix) to pick this scheme
      # https://gnome.pages.gitlab.gnome.org/gtksourceview/gtksourceview4/style-reference.html
      (pkgs.writeTextDir "share/gtksourceview-4/styles/lab-navy.xml" ''
        <?xml version="1.0" encoding="UTF-8"?>
        <style-scheme id="lab-navy" name="Lab Navy" version="1.0">
          <description>home/colors.nix palette</description>
          <style name="text"                 foreground="#${c.fg}" background="#${c.bg}"/>
          <style name="selection"            foreground="#ffffff" background="#${c.accent}"/>
          <style name="selection-unfocused"  foreground="#ffffff" background="#${mix c.accent c.bg 0.4}"/>
          <style name="cursor"               foreground="#${c.accent2}"/>
          <style name="current-line"         background="#${mix c.bg c.surface 0.5}"/>
          <style name="line-numbers"         foreground="#${mix c.fg c.bg 0.55}" background="#${c.bg}"/>
          <style name="bracket-match"        background="#${c.surface}" bold="true"/>
          <style name="search-match"         background="#${c.surface}" underline="true"/>
          <style name="def:identifier"       foreground="#${c.accent2}" bold="true"/>    <!-- element names -->
          <style name="def:type"             foreground="#${mix c.accent c.accent2 0.5}"/> <!-- attribute names -->
          <style name="def:string"           foreground="#${c.fg}"/>                     <!-- attribute values -->
          <style name="def:constant"         foreground="#${c.fg}"/>
          <style name="def:comment"          foreground="#${mix c.fg c.bg 0.45}" italic="true"/>
          <style name="def:preprocessor"     foreground="#${mix c.fg c.bg 0.35}"/>       <!-- <?xml ?>, entities -->
          <style name="def:statement"        foreground="#${c.accent2}"/>
          <style name="def:error"            underline="error" underline-color="#e06c75"/>
        </style-scheme>
      '')
    ];
  };

  # append to a package's preFixup: wrapGAppsHook picks these up for every binary it wraps
  # (blueman wraps in postFixup via makeWrapperArgs, which still reads gappsWrapperArgs)
  wrapArgs = ''
    gappsWrapperArgs+=(--set GTK_THEME lab-navy --prefix XDG_DATA_DIRS : "${theme}/share")
  '';
in
{
  inherit theme mix wrapArgs;

  # pkg -> same pkg, themed
  apply = pkg: pkg.overrideAttrs (old: { preFixup = (old.preFixup or "") + wrapArgs; });
}

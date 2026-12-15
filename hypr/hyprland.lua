-- hyprland config (lua). lives in ~/nixos-config/hypr/, symlinked into ~/.config/hypr
-- save and hyprland reloads it, no rebuild needed
-- wiki: https://wiki.hypr.land/configuring/

local mod      = "SUPER"
local terminal = "kitty"
local launcher = "fuzzel"
local scripts  = "$HOME/.config/hypr/scripts"

------------------------------------------------------------ monitors
-- https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "1.0" })

------------------------------------------------------------ environment
-- https://wiki.hypr.land/configuring/core/environment-variables/
-- cursor has to match home.pointerCursor in home/home.nix
hl.env("XCURSOR_THEME", "Nordzy-catppuccin-frappe-sapphire-lefthand")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Nordzy-catppuccin-frappe-sapphire-lefthand")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")

------------------------------------------------------------ autostart
-- waybar, mako, hypridle, cliphist, nm-applet and the polkit agent are
-- systemd user services now (home/desktop.nix), only the wallpaper starts here
-- https://wiki.hypr.land/configuring/core/autostart/
-- swaybg: https://github.com/swaywm/swaybg
hl.on("hyprland.start", function()
    hl.exec_cmd("swaybg -i $HOME/.config/hypr/wallpaper.jpg -m fill")
end)

------------------------------------------------------------ look and feel
-- all the variables: https://wiki.hypr.land/configuring/core/config-options/
-- colors match home/colors.nix
hl.config({
    general = {
        gaps_in = 2,
        gaps_out = 5,
        border_size = 1,
        col = {
            active_border = { colors = { "rgba(4169e1ee)", "rgba(8fb8ffee)" }, angle = 45 },
            inactive_border = "rgba(1a2a4aaa)",
        },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",  -- https://wiki.hypr.land/configuring/layouts/dwindle-layout/
    },
    decoration = {
        rounding = 10,
        active_opacity = 1.0,
        inactive_opacity = 0.94, -- 0.88 made unfocused browser text hard to read
        shadow = { enabled = false },
        blur = { enabled = true, size = 3, passes = 1 },
    },

    animations = { enabled = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        focus_on_activate = false,  -- don't let background apps steal focus
    },

    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = 0.5,
        repeat_rate = 50,           -- fast key repeat
        repeat_delay = 250,
        touchpad = { natural_scroll = true },
    },
})

-- 3 finger swipe switches workspaces
-- https://wiki.hypr.land/configuring/core/binds/gestures/
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- thinkpad trackpoint. hold middle click (274) + move to scroll
-- device names: `hyprctl devices`
-- https://wiki.hypr.land/configuring/core/binds/devices/per-device/
hl.device({
    name = "tpps/2-elan-trackpoint",
    sensitivity = 0.4,
    accel_profile = "flat",
    scroll_method = "on_button_down",
    scroll_button = 274,
})

-- quick animations, one curve, no springs
-- https://wiki.hypr.land/configuring/core/animations/
hl.curve("ease", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.animation({ leaf = "global",     enabled = true, speed = 3, bezier = "ease" })
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "ease", style = "popin 90%" })
hl.animation({ leaf = "border",     enabled = true, speed = 3, bezier = "ease" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3, bezier = "ease" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "ease", style = "slide" })

------------------------------------------------------------ window rules
-- https://wiki.hypr.land/configuring/core/rules/window-rules/
-- youtube always lands on ws4 and lichess on ws5, everything else opens where you are
hl.window_rule({ name = "suppress-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })
-- brave-yt windows open hidden on the scratchpad so they can load, then
-- scripts/yt-open.sh moves them to ws4. matched by class because brave hands the
-- window to its existing process, so an exec rule on the bind can miss it.
-- render_unfocused keeps frame callbacks coming while it's hidden, otherwise
-- brave pauses and won't load until you look at it
hl.window_rule({ name = "youtube-load-in-scratchpad", match = { class = "^brave-www\\.youtube\\.com.*$" }, workspace = "special:magic silent", render_unfocused = true })

-- blur behind the translucent fuzzel launcher (SUPER + space)
-- https://wiki.hypr.land/configuring/core/rules/layer-rules/
hl.layer_rule({ name = "fuzzel-blur", match = { namespace = "^launcher$" }, blur = true, ignore_alpha = 0.1 })

-- binds:       https://wiki.hypr.land/configuring/core/binds/
-- dispatchers: https://wiki.hypr.land/configuring/core/dispatchers/
-- SUPER + / opens the cheat sheet (scripts/cheatsheet.py). it reads this file:
-- every "-----  name" section below is a page, and the "-- text" at the end of
-- a bind is what the sheet shows for it. binds made in loops are listed by hand
-- in cheatsheet.py

------------------------------------------------------------ apps
-- everything here opens on the workspace you're on, except youtube (ws4) and lichess (ws5)
hl.bind(mod .. " + Return",         hl.dsp.exec_cmd(terminal))                                   -- terminal
hl.bind(mod .. " + SHIFT + Return", hl.dsp.exec_cmd("kitty tmux new-session -A -s main"))        -- terminal in tmux
hl.bind(mod .. " + A",              hl.dsp.exec_cmd("kitty --class claude -d $HOME/code tmux new-session -A -s claude claude")) -- claude code
hl.bind(mod .. " + space",          hl.dsp.exec_cmd(launcher))                                   -- app launcher
hl.bind(mod .. " + D",              hl.dsp.exec_cmd(launcher))                                   -- app launcher
hl.bind(mod .. " + B",              hl.dsp.exec_cmd("qutebrowser"))                              -- qutebrowser
hl.bind(mod .. " + SHIFT + B",      hl.dsp.exec_cmd("brave"))                                    -- brave
hl.bind(mod .. " + O",              hl.dsp.exec_cmd("obsidian"))                                 -- obsidian
hl.bind(mod .. " + E",              hl.dsp.exec_cmd("kitty yazi"))                               -- files (yazi)
hl.bind(mod .. " + G",              hl.dsp.exec_cmd("kitty -d $HOME/nixos-config lazygit"))      -- lazygit (nixos-config)
hl.bind(mod .. " + SHIFT + G",      hl.dsp.exec_cmd(scripts .. "/git-push.sh"))                  -- commit + push nixos-config
hl.bind(mod .. " + CTRL + R",       hl.dsp.exec_cmd("kitty --class rebuild " .. scripts .. "/rebuild.sh")) -- rebuild nixos
hl.bind(mod .. " + SHIFT + M",      hl.dsp.exec_cmd([[sh -c 'pass show email/gmail >/dev/null && exec kitty --class aerc aerc']])) -- mail (aerc); unlock gpg before kitty opens so pinentry can't steal its focus
hl.bind(mod .. " + T",              hl.dsp.exec_cmd("kitty nvtop"))                              -- nvtop
-- youtube is a brave app window, loads hidden on the scratchpad, then lands on
-- ws4 without moving you (scripts/yt-open.sh). lichess is its own qutebrowser
hl.bind(mod .. " + Y",              hl.dsp.exec_cmd(scripts .. "/yt-open.sh"))                   -- youtube (ws4)
hl.bind(mod .. " + SHIFT + C",      hl.dsp.exec_cmd("[workspace 5] " .. scripts .. "/qute-site.sh lichess https://lichess.org")) -- lichess (ws5)
-- home cyber lab (~/nixos-config/lab/README.md)
hl.bind(mod .. " + SHIFT + V",      hl.dsp.exec_cmd("virt-manager"))                             -- lab VMs (virt-manager)
hl.bind(mod .. " + CTRL + L",       hl.dsp.exec_cmd("kitty --hold $HOME/nixos-config/lab/lab.sh status")) -- lab status

------------------------------------------------------------ tools
-- grim: https://sr.ht/~emersion/grim/   slurp: https://github.com/emersion/slurp
hl.bind(mod .. " + slash",     hl.dsp.exec_cmd(scripts .. "/cheatsheet.py"))                     -- this cheat sheet
hl.bind(mod .. " + P",         hl.dsp.exec_cmd(scripts .. "/passmenu.sh"))                       -- passwords (pass)
hl.bind(mod .. " + C",         hl.dsp.exec_cmd([[cliphist list | fuzzel --dmenu | cliphist decode | wl-copy]])) -- clipboard history
hl.bind(mod .. " + M",         hl.dsp.exec_cmd(scripts .. "/jazz-toggle.sh"))                    -- jazz on / off
hl.bind(mod .. " + N",         hl.dsp.exec_cmd("makoctl dismiss"))                               -- dismiss notification
hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("makoctl dismiss --all"))                         -- dismiss all notifications
hl.bind("Print",               hl.dsp.exec_cmd([[grim -g "$(slurp)" - | wl-copy]]))              -- screenshot region to clipboard
hl.bind("SHIFT + Print",       hl.dsp.exec_cmd([[mkdir -p ~/Pictures && grim -g "$(slurp)" ~/Pictures/shot-$(date +%s).png]])) -- screenshot region to ~/Pictures
hl.bind("CTRL + Print",        hl.dsp.exec_cmd([[grim -g "$(slurp)" - | satty --filename -]]))  -- screenshot region, annotate (satty)

------------------------------------------------------------ windows
hl.bind(mod .. " + Q",         hl.dsp.window.close())                                            -- close window
hl.bind(mod .. " + F",         hl.dsp.window.fullscreen())                                       -- fullscreen
hl.bind(mod .. " + V",         hl.dsp.window.float({ action = "toggle" }))                       -- float / tile

-- focus with vim keys or arrows, add SHIFT to move the window
local dirs = { H = "left", J = "down", K = "up", L = "right" }
for key, d in pairs(dirs) do
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ direction = d }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = d }))
end
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))                                 -- focus (arrow keys)
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))                                -- focus (arrow keys)
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))                                   -- focus (arrow keys)
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))                                 -- focus (arrow keys)

-- 272 = left click, 273 = right click
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })                         -- drag window
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })                         -- resize window

------------------------------------------------------------ workspaces
-- SUPER + 1..0 switches, SUPER + SHIFT + 1..0 sends the window there
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + Tab",          hl.dsp.focus({ workspace = "previous" }))                      -- previous workspace
hl.bind(mod .. " + bracketright", hl.dsp.focus({ workspace = "e+1" }))                           -- next workspace
hl.bind(mod .. " + bracketleft",  hl.dsp.focus({ workspace = "e-1" }))                           -- prev workspace
hl.bind(mod .. " + mouse_down",   hl.dsp.focus({ workspace = "e+1" }))                           -- next workspace
hl.bind(mod .. " + mouse_up",     hl.dsp.focus({ workspace = "e-1" }))                           -- prev workspace

-- scratchpad
hl.bind(mod .. " + S",            hl.dsp.workspace.toggle_special("magic"))                      -- show / hide scratchpad
hl.bind(mod .. " + SHIFT + S",    hl.dsp.window.move({ workspace = "special:magic" }))           -- send window to scratchpad

------------------------------------------------------------ system
hl.bind(mod .. " + X",         hl.dsp.exec_cmd(scripts .. "/powermenu.sh"))                      -- power menu
hl.bind(mod .. " + Escape",    hl.dsp.exec_cmd("hyprlock"))                                      -- lock screen
-- under uwsm this ends the whole session cleanly
hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd("uwsm stop"))                                     -- log out
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd("systemctl --user restart waybar"))               -- restart waybar

------------------------------------------------------------ media
-- locked = still works on the lock screen
-- wpctl: https://pipewire.pages.freedesktop.org/wireplumber/
-- brightnessctl: https://github.com/Hummer12007/brightnessctl
-- playerctl: https://github.com/altdesktop/playerctl
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true }) -- volume up
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true }) -- volume down
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })                   -- mute
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })                   -- mute mic
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true }) -- brightness up
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true }) -- brightness down
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })                                             -- play / pause
hl.bind("XF86AudioPause",        hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })                                             -- play / pause
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),       { locked = true })                                             -- next track
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),   { locked = true })                                             -- previous track

-- screen recording: Mod+Print = region, Mod+Shift+Print = full screen (press again to stop)
hl.bind(mod .. " + Print",         hl.dsp.exec_cmd("$HOME/nixos-config/hypr/scripts/record-toggle.sh region"))
hl.bind(mod .. " + SHIFT + Print", hl.dsp.exec_cmd("$HOME/nixos-config/hypr/scripts/record-toggle.sh full"))

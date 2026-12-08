-- Hyprland (Lua) -- managed from ~/nixos-config/hypr/hyprland.lua
-- Docs: https://wiki.hypr.land/Configuring/Start/

local mod      = "SUPER"
local terminal = "kitty"
local launcher = "fuzzel"
local scripts  = "$HOME/.config/hypr/scripts"

------------------------------------------------------------ monitors
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "1.0" })

------------------------------------------------------------ environment
hl.env("XCURSOR_THEME", "Nordzy-catppuccin-frappe-sapphire-lefthand")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Nordzy-catppuccin-frappe-sapphire-lefthand")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")

------------------------------------------------------------ autostart
hl.on("hyprland.start", function()
    hl.exec_cmd("swaybg -i $HOME/.config/hypr/wallpaper.jpg -m fill")
    hl.exec_cmd("waybar")
    hl.exec_cmd("mako")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("polkit-agent")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)

------------------------------------------------------------ look and feel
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
        layout = "scrolling",
    },
    decoration = {
        rounding = 10,
        active_opacity = 1.0,
        inactive_opacity = 0.94, -- 0.88 made unfocused browser text hard to read
        shadow = { enabled = false },
        blur = { enabled = true, size = 3, passes = 1 },
    },

    animations = { enabled = true },

    -- NOTE: verify these keys against the wiki for your Hyprland version
    scrolling = { column_width = 0.6, fullscreen_on_one_column = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        focus_on_activate = false,  -- background apps can't steal focus
    },

    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = 0.5,
        repeat_rate = 50,           -- fast key repeat for a keyboard-first setup
        repeat_delay = 250,
        touchpad = { natural_scroll = true },
    },
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.device({
    name = "tpps/2-elan-trackpoint",
    sensitivity = 0.4,
    accel_profile = "flat",
    scroll_method = "on_button_down",
    scroll_button = 274,
})

-- Snappy animations: short durations, one bezier, no springs
hl.curve("ease", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.animation({ leaf = "global",     enabled = true, speed = 3, bezier = "ease" })
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "ease", style = "popin 90%" })
hl.animation({ leaf = "border",     enabled = true, speed = 3, bezier = "ease" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3, bezier = "ease" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "ease", style = "slide" })

------------------------------------------------------------ rules
-- Workspace map: 1 terminal, 2 browser, 3 notes/editor, 4 youtube
hl.window_rule({ name = "suppress-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ name = "obsidian-to-ws3", match = { class = "^obsidian$" }, workspace = "3" })

------------------------------------------------------------ apps
hl.bind(mod .. " + Return",         hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + SHIFT + Return", hl.dsp.exec_cmd("kitty tmux new-session -A -s main"))
hl.bind(mod .. " + A",              hl.dsp.exec_cmd("kitty --class claude -d $HOME/code tmux new-session -A -s claude claude"))
hl.bind(mod .. " + D",              hl.dsp.exec_cmd(launcher))
hl.bind(mod .. " + space",          hl.dsp.exec_cmd(launcher))
hl.bind(mod .. " + B",              hl.dsp.exec_cmd("qutebrowser"))
hl.bind(mod .. " + SHIFT + B",      hl.dsp.exec_cmd("brave"))
hl.bind(mod .. " + E",              hl.dsp.exec_cmd("kitty yazi"))
hl.bind(mod .. " + G",              hl.dsp.exec_cmd("kitty lazygit"))
hl.bind(mod .. " + P",              hl.dsp.exec_cmd(scripts .. "/passmenu.sh"))
hl.bind(mod .. " + C",              hl.dsp.exec_cmd([[cliphist list | fuzzel --dmenu | cliphist decode | wl-copy]]))
hl.bind(mod .. " + M",              hl.dsp.exec_cmd(scripts .. "/jazz-toggle.sh"))
hl.bind(mod .. " + X",              hl.dsp.exec_cmd(scripts .. "/powermenu.sh"))
hl.bind(mod .. " + Escape",         hl.dsp.exec_cmd("hyprlock"))
hl.bind(mod .. " + N",              hl.dsp.exec_cmd("makoctl dismiss"))
hl.bind(mod .. " + SHIFT + N",      hl.dsp.exec_cmd("makoctl dismiss --all"))

------------------------------------------------------------ windows
hl.bind(mod .. " + Q",         hl.dsp.window.close())
hl.bind(mod .. " + F",         hl.dsp.window.fullscreen())
hl.bind(mod .. " + V",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())

-- focus: vim keys + arrows; SHIFT moves the window
local dirs = { H = "left", J = "down", K = "up", L = "right" }
for key, d in pairs(dirs) do
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ direction = d }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = d }))
end
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- scrolling layout: column width
hl.bind(mod .. " + minus", hl.dsp.layout("colresize -0.1"))
hl.bind(mod .. " + equal", hl.dsp.layout("colresize +0.1"))
hl.bind(mod .. " + R",     hl.dsp.layout("colresize +conf"))

------------------------------------------------------------ workspaces
-- SUPER+1..0 switch, SUPER+SHIFT+1..0 send window
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + Tab",          hl.dsp.focus({ workspace = "previous" }))
hl.bind(mod .. " + bracketright", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + bracketleft",  hl.dsp.focus({ workspace = "e-1" }))

-- scratchpad
hl.bind(mod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

------------------------------------------------------------ mouse
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

------------------------------------------------------------ screenshots
hl.bind("Print",         hl.dsp.exec_cmd([[grim -g "$(slurp)" - | wl-copy]]))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd([[mkdir -p ~/Pictures && grim -g "$(slurp)" ~/Pictures/shot-$(date +%s).png]]))

------------------------------------------------------------ media keys
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause",        hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

------------------------------------------------------------ qutebrowser site windows

-- restart the bar (also runs automatically after `rebuild`)
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd("pkill waybar; waybar"))
hl.bind(mod .. " + Y",         hl.dsp.exec_cmd("[workspace 4] $HOME/nixos-config/hypr/scripts/qute-site.sh youtube https://www.youtube.com"))
hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd("[workspace 5] $HOME/nixos-config/hypr/scripts/qute-site.sh lichess https://lichess.org"))
hl.bind(mod .. " + Y",         hl.dsp.exec_cmd("[workspace 4] $HOME/nixos-config/hypr/scripts/qute-site.sh youtube https://www.youtube.com"))
hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd("[workspace 5] $HOME/nixos-config/hypr/scripts/qute-site.sh lichess https://lichess.org"))

-- keybind cheat sheet
hl.bind(mod .. " + slash", hl.dsp.exec_cmd("$HOME/nixos-config/hypr/scripts/cheatsheet.py"))

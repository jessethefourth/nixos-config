#!/usr/bin/env python3
# SUPER + / : keybind cheat sheet, split into pages
# the first page is apps. pick a "›" line to open another page, "‹ back" to return, Esc to close
#
# pages come from hyprland.lua: each "-----  name" section after the apps
# header is a page, and the "-- text" at the end of a bind line is its description.
# binds made in loops, plus qutebrowser + tmux + nvim keys, are listed by hand in EXTRA
# fuzzel: https://codeberg.org/dnkl/fuzzel
import os, re, subprocess

LUA = os.path.expanduser("~/.config/hypr/hyprland.lua")
FIRST_SECTION = "apps"   # sections before this one (monitors, look and feel...) have no binds

KEY_NAMES = {
    "Return": "Enter", "space": "Space", "slash": "/", "Escape": "Esc", "Tab": "Tab",
    "bracketleft": "[", "bracketright": "]", "left": "←", "right": "→", "up": "↑", "down": "↓",
    "mouse_down": "Scroll down", "mouse_up": "Scroll up",
    "mouse:272": "Left drag", "mouse:273": "Right drag", "Print": "PrtSc",
    "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol -",
    "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mic mute",
    "XF86MonBrightnessUp": "Bright +", "XF86MonBrightnessDown": "Bright -",
    "XF86AudioPlay": "Play", "XF86AudioPause": "Pause",
    "XF86AudioNext": "Next", "XF86AudioPrev": "Prev",
}

# keep in sync with the loops in hyprland.lua, home/qutebrowser.nix and the tmux + nvim config in home/shell.nix
EXTRA = {
    "windows": [
        ("Super + H J K L",          "focus left / down / up / right"),
        ("Super + Shift + H J K L",  "move window left / down / up / right"),
    ],
    "workspaces": [
        ("Super + 1 … 0",            "go to workspace 1-10"),
        ("Super + Shift + 1 … 0",    "send window to workspace 1-10"),
    ],
    "qutebrowser": [
        (", m  /  , M",              "play page / hinted link in mpv"),
        (", p  /  , P  /  , o",      "pass: login / password / OTP"),
        (", d",                      "toggle dark page rendering"),
        ("x x",                      "hide / show bars"),
        ("Ctrl + E  (in a field)",   "edit text in nvim"),
    ],
    "tmux": [
        ("Ctrl + A",                 "prefix"),
        ("prefix  |  /  -",          "split right / split below"),
        ("prefix  h j k l",          "move between panes"),
        ("prefix  ?",                "list every tmux key"),
    ],
    "nvim": [
        ("Space w  /  Ctrl + S",     "save"),
        ("Space g c",                "save all + commit (asks for message)"),
        ("Space g P",                "save all + commit + push"),
        ("Space g p",                "push"),
        ("Space g g",                "lazygit in a tab"),
    ],
}

def pretty_key(expr):
    # 'mod .. " + SHIFT + B"'  ->  'Super + Shift + B'
    parts = [p.strip() for p in expr.replace("mod ..", "SUPER +").replace('"', "").split("+")]
    mods = {"SUPER": "Super", "SHIFT": "Shift", "CTRL": "Ctrl", "ALT": "Alt"}
    return " + ".join(mods.get(p, KEY_NAMES.get(p, p)) for p in parts if p)

def read_pages():
    pages, section = {}, None
    for line in open(LUA):
        line = line.strip()
        m = re.match(r"^-{20,}\s*(.+)$", line)
        if m:
            name = m.group(1).strip()
            if name == FIRST_SECTION or section is not None:
                section = name
                pages.setdefault(section, [])
            continue
        if section is None or not line.startswith("hl.bind("):
            continue
        m = re.match(r'hl\.bind\((.*?"),\s*hl\.dsp\.', line)
        if not m or m.group(1).count("..") > 1:   # loop bind, covered by EXTRA
            continue
        key_expr = m.group(1)
        desc = line.rsplit("--", 1)[1].strip() if re.search(r"\)\s*--", line) else "(no description)"
        key = pretty_key(key_expr)
        rows = pages[section]
        # two keys for the same thing (Super + Space / Super + D) share one row
        same = next((i for i, (_, d) in enumerate(rows) if d == desc), None)
        if same is None:
            rows.append((key, desc))
        else:
            rows[same] = (f"{rows[same][0]} / {key.rsplit(' + ', 1)[-1]}", desc)
    for name, rows in EXTRA.items():
        pages.setdefault(name, [])[:0] = rows
    return pages

def fmt(rows, width):
    return [f"{k:<{width}}  {d}" for k, d in rows]

def show(prompt, lines):
    r = subprocess.run(
        ["fuzzel", "--dmenu", "-p", prompt, "--width", "70", "--lines", str(min(len(lines), 22))],
        input="\n".join(lines), text=True, capture_output=True,
    )
    return r.stdout.strip() if r.returncode == 0 else None

def main():
    try:
        pages = read_pages()
    except FileNotFoundError:
        show("error ", ["hyprland.lua not found"])
        return
    width = max(len(k) for rows in pages.values() for k, _ in rows)
    others = [p for p in pages if p != FIRST_SECTION]
    links = {f"›  {p.capitalize()}": p for p in others}
    page = FIRST_SECTION
    while True:
        if page == FIRST_SECTION:
            lines = fmt(pages[page], width) + [""] + list(links)
            prompt = "apps  "
        else:
            lines = ["‹  back"] + fmt(pages[page], width)
            prompt = f"{page}  "
        pick = show(prompt, lines)
        if pick is None:
            return                      # Esc
        if pick in links:
            page = links[pick]
        elif pick == "‹  back":
            page = FIRST_SECTION
        else:
            return                      # picked a bind row

main()

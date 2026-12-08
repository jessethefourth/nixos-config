#!/usr/bin/env python3
# SUPER + / : searchable list of every keybind
# reads hl.bind lines from hyprland.lua, loop binds + qutebrowser/tmux keys are listed by hand at the bottom
# fuzzel: https://codeberg.org/dnkl/fuzzel
import os, re, subprocess

LUA = os.path.expanduser("~/nixos-config/hypr/hyprland.lua")

def pretty_key(expr):
    k = expr.replace('mod .. "', 'Mod').replace('"', '')
    return re.sub(r'\s*\+\s*', '+', k).strip()

def pretty_action(rest):
    if re.search(r',\s*\{[^}]*\}\)\s*$', rest):
        rest = re.sub(r',\s*\{[^}]*\}\)\s*$', '', rest)
    else:
        rest = rest.rstrip()[:-1]
    m = re.match(r'(\w+(?:\.\w+)*)\((.*)\)$', rest)
    if not m:
        return rest
    name, args = m.groups()
    if name == "exec_cmd":
        a = args.strip()
        a = {"terminal": "kitty", "launcher": "fuzzel"}.get(a, a)
        a = re.sub(r'scripts\s*\.\.\s*"/([^"]+)"', r'\1', a)
        a = re.sub(r'^\[\[|\]\]$', '', a).strip('"')
        return "run: " + a
    cleaned = re.sub(r'[{}()"]', '', args).strip()
    return (name.replace(".", " ") + " " + cleaned).strip()

rows = []
try:
    for line in open(LUA):
        line = line.strip()
        if not line.startswith("hl.bind(") or ", hl.dsp." not in line:
            continue
        key_expr, rest = line[len("hl.bind("):].split(", hl.dsp.", 1)
        key = pretty_key(key_expr)
        if ".." in key:   # loop-generated binds are listed manually below
            continue
        rows.append(f"{key:<24} {pretty_action(rest)}")
except FileNotFoundError:
    rows.append("hyprland.lua not found")

# keep these in sync with hyprland.lua loops, home/qutebrowser.nix and the tmux block in home/home.nix
rows += [
    "--- generated in loops ---",
    f"{'Mod+H/J/K/L':<24} focus left/down/up/right",
    f"{'Mod+Shift+H/J/K/L':<24} move window left/down/up/right",
    f"{'Mod+1..0':<24} go to workspace 1-10",
    f"{'Mod+Shift+1..0':<24} send window to workspace 1-10",
    "--- qutebrowser ---",
    f"{',m / ,M':<24} play page / hinted link in mpv",
    f"{',p / ,P / ,o':<24} pass: login / password / OTP",
    f"{',d':<24} toggle dark page rendering",
    f"{'xx':<24} hide/show bars",
    f"{'Ctrl+E (in field)':<24} edit text in nvim",
    "--- tmux (prefix Ctrl+A) ---",
    f"{'prefix |  /  -':<24} split right / split below",
    f"{'prefix h/j/k/l':<24} move between panes",
    f"{'prefix ?':<24} list all tmux keys",
]

subprocess.run(
    ["fuzzel", "--dmenu", "-p", "keys ", "--width", "80", "--lines", "24"],
    input="\n".join(rows), text=True,
)

"""Screens: check a layout and turn it into Hyprland rules.

A wrong mode can leave a black screen, so screen changes are always TRIED
first (trial.py): applied live, saved only after `settingsctl keep`.
"""
import json
import os
import re

from .store import Bad, run

MODE = re.compile(r"^(preferred|highres|highrr|\d{3,5}x\d{3,5}(@\d{1,3}(\.\d{1,3})?)?)$")
OUTPUT = re.compile(r"^[A-Za-z0-9_-]+$")


def check(v):
    """One screen's settings, cleaned: only known fields, right types."""
    if not isinstance(v, dict):
        raise Bad("monitor: a JSON object, e.g. {\"mode\": \"1920x1080@60\", \"x\": 0, \"y\": 0, \"scale\": 1}")
    out = {}
    if v.get("disabled") is True:
        return {"disabled": True}
    mode = str(v.get("mode", "preferred")).replace("Hz", "")
    if not MODE.match(mode):
        raise Bad(f"monitor: bad mode {mode!r}")
    out["mode"] = mode
    if "x" in v or "y" in v:
        x, y = v.get("x", 0), v.get("y", 0)
        if not all(isinstance(n, int) and not isinstance(n, bool) and abs(n) <= 30000 for n in (x, y)):
            raise Bad("monitor: x and y are whole pixels")
        out["x"], out["y"] = x, y
    scale = v.get("scale", 1)
    if isinstance(scale, bool) or not isinstance(scale, (int, float)) or not 0.25 <= scale <= 4:
        raise Bad("monitor: scale between 0.25 and 4")
    out["scale"] = round(float(scale), 6)
    transform = v.get("transform", 0)
    if transform not in range(8):
        raise Bad("monitor: transform 0-7 (0 normal, 1 = 90°, 2 = 180°, 3 = 270°, 4-7 flipped)")
    out["transform"] = transform
    mirror = v.get("mirror") or ""
    if mirror:
        if not OUTPUT.match(mirror):
            raise Bad("monitor: bad mirror name")
        out["mirror"] = mirror
    return out


def touch_mode():
    """Touch mode (config/hypr/touch.lua) changes the panel's scale for a while."""
    try:
        with open(os.path.join(os.environ["XDG_RUNTIME_DIR"], "hypr-touch"), encoding="utf-8") as f:
            return "touch=on" in f.read().split()
    except (KeyError, OSError):
        return False


def rule(name, v):
    """The hl.monitor() line for one screen."""
    if v.get("disabled"):
        return f'hl.monitor({{ output = "{name}", disabled = true }})'
    pos = f'{v["x"]}x{v["y"]}' if "x" in v else "auto"
    # "disabled = false" is said out loud: sent live (hyprctl eval), a rule
    # without it leaves a screen that was switched off dark.
    parts = [f'output = "{name}"', f'mode = "{v["mode"]}"', f'position = "{pos}"',
             f'scale = {v["scale"]:g}', f'transform = {v["transform"]}', 'disabled = false']
    if v.get("mirror"):
        parts.append(f'mirror = "{v["mirror"]}"')
    return "hl.monitor({ " + ", ".join(parts) + " })"


def check_layout_off(layout):
    """Refuse a change that would leave no screen on. layout: {output: settings}."""
    for name in layout:
        if not OUTPUT.match(name):
            raise Bad(f"monitor: bad output name {name!r}")
    if layout and all(v.get("disabled") for v in layout.values()):
        connected = json.loads(run(["hyprctl", "-j", "monitors", "all"]) or "[]")
        if all(layout.get(m["name"], {}).get("disabled", m["disabled"]) for m in connected):
            raise Bad("monitor: that would switch every screen off")

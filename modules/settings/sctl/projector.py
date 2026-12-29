"""Projector menu and monitor hotplug: whole-layout choices on top of monitors.py.

  settingsctl projector                 open the menu (Quickshell, else rofi)
  settingsctl projector status          JSON: screens, the layout now, what can be chosen
  settingsctl projector internal|extend|mirror|external
                                        try that layout (15 s "keep?", like every screen change)
  settingsctl hotplug added|removed <output>
                                        called by Hyprland (config/hypr/monitors.lua)

"internal" is the laptop panel (eDP / LVDS / DSI), or the first screen on a
machine without one; every other screen is "external".

A layout is only a set of `monitor.<output>` values: it goes through the same
trial as the Display page (trial.py), and a kept one is saved the same way.
"""
import html
import json
import os
import re
import subprocess

from . import monitors
from .store import BIN, RUNTIME, Bad, run

MODES = {
    "internal": "Laptop screen only",
    "extend":   "Extend",
    "mirror":   "Mirror",
    "external": "External screen only",
}
PANEL = re.compile(r"^(eDP|LVDS|DSI)")
# Set when the last screen in use was unplugged and another had to be
# switched on to have a picture at all (see hotplug()).
RESCUED = RUNTIME / "monitor-rescued"
KNOWN = RUNTIME / "monitor-known"          # the screens connected at the last hotplug call


def screens():
    """Every connected screen, as `hyprctl monitors all` lists it. Hyprland
    gives "mirrorOf" as the other screen's id ("0"); here it is its name."""
    try:
        mons = json.loads(run(["hyprctl", "-j", "monitors", "all"]) or "[]")
    except json.JSONDecodeError:
        return []
    # With no screen in use Hyprland invents one called FALLBACK: not a real screen.
    mons = [m for m in mons if m["name"] != "FALLBACK"]
    names = {str(m["id"]): m["name"] for m in mons}
    for m in mons:
        m["mirrorOf"] = names.get(str(m.get("mirrorOf")), "none")
    return mons


def internal(mons):
    """The built-in panel, else the first screen."""
    for m in mons:
        if PANEL.match(m["name"]):
            return m
    return mons[0] if mons else None


def live(m):
    """What a screen does now, in the form the store keeps (monitors.check)."""
    if m.get("disabled"):
        return {"disabled": True}
    now = {"mode": f'{m["width"]}x{m["height"]}@{m["refreshRate"]:.2f}', "x": m["x"], "y": m["y"],
           "scale": m["scale"], "transform": m["transform"]}
    if (m.get("mirrorOf") or "none") != "none":        # a mirror has no place of its own
        now = dict({k: v for k, v in now.items() if k not in ("x", "y")}, mirror=m["mirrorOf"])
    return monitors.check(now)


def switched_on(m, saved):
    """Settings for a screen that should show its own picture. One that does
    so already keeps mode, place and scale; one that was off or mirroring
    gets its saved mode (else its preferred one) and a free place ("auto")."""
    now = live(m)
    if not now.get("disabled") and not now.get("mirror"):
        return now
    old = now if not now.get("disabled") else saved.get(m["name"], {})
    if old.get("disabled") or not old:
        return {"mode": "preferred", "scale": 1.0, "transform": 0}
    return {k: old[k] for k in ("mode", "scale", "transform") if k in old}


def current(mons):
    """Which of MODES the screens show now."""
    main = internal(mons)
    rest = [m for m in mons if m is not main]
    used = [m for m in rest if not m.get("disabled")]
    if not used:
        return "internal"
    if main.get("disabled"):
        return "external"
    if any((m.get("mirrorOf") or "none") != "none" for m in used):
        return "mirror"
    return "extend"


def layout(mode, mons, saved):
    """{output: settings} for the screens that have to CHANGE to get `mode`
    (None = forget the saved setting).
    Screens to switch on come first, screens to switch off last, so there is
    always a picture while the rules are applied one by one."""
    if mode not in MODES:
        raise Bad("projector: one of " + ", ".join(MODES))
    main = internal(mons)
    if main is None:
        raise Bad("projector: no screen found (is Hyprland running?)")
    rest = [m for m in mons if m is not main]
    if mode != "internal" and not rest:
        raise Bad("projector: no second screen is connected")
    want = {}
    if mode == "external":
        for m in rest:
            want[m["name"]] = switched_on(m, saved)
        want[main["name"]] = {"disabled": True}
    else:
        want[main["name"]] = switched_on(main, saved)
        for m in rest:
            if mode == "internal":
                want[m["name"]] = {"disabled": True}
            elif mode == "mirror":
                want[m["name"]] = {k: v for k, v in switched_on(m, saved).items() if k not in ("x", "y")}
                want[m["name"]]["mirror"] = main["name"]
            else:
                want[m["name"]] = switched_on(m, saved)
    by_name = {m["name"]: m for m in mons}
    changed = {}
    for name, v in want.items():
        if v == {"mode": "preferred", "scale": 1.0, "transform": 0} and saved.get(name) == {"disabled": True}:
            # Switched off by a saved setting and nothing else known about it:
            # forget that setting, so the config files' rule counts again
            # (monitors.lua, local.lua) instead of a guess.
            changed[name] = None
        elif monitors.check(v) != live(by_name[name]):
            changed[name] = monitors.check(v)
    return dict(sorted(changed.items(), key=lambda kv: bool(kv[1] and kv[1].get("disabled"))))


def status():
    mons = screens()
    main = internal(mons)
    return {
        "screens": [{"name": m["name"], "description": m.get("description", ""), "internal": m is main,
                     "on": not m.get("disabled")} for m in mons],
        "current": current(mons) if mons else "",
        # With one screen there is nothing to choose.
        "choices": list(MODES) if len(mons) > 1 else ["internal"],
        "names": MODES,
    }


# ---- The menu without Quickshell: rofi ---------------------------------------------
def rofi(prompt, entries):
    """The chosen entry, or "" (Esc, or rofi is missing)."""
    try:
        r = subprocess.run(["rofi", "-config", os.path.expanduser("~/.config/rofi/menu.rasi"), "-dmenu", "-no-custom", "-p", prompt, "-l", str(len(entries))],
                           input="\n".join(entries), capture_output=True, text=True)
    except OSError:
        return ""
    return r.stdout.strip()


def open_menu():
    """True when the Quickshell menu took the call."""
    try:
        r = subprocess.run(["qs", "ipc", "call", "projector", "toggle"], capture_output=True, text=True, timeout=3)
    except (OSError, subprocess.SubprocessError):
        return False
    # Not running: an error code. Running without this app: "Target not found", code 0.
    return r.returncode == 0 and "not found" not in (r.stdout + r.stderr).lower()


def rofi_choice():
    """Ask with rofi. Returns a mode, "settings" or ""."""
    st = status()
    entries = {("✓ " if k == st["current"] else "   ") + MODES[k]: k for k in st["choices"]}
    entries["   Display settings…"] = "settings"
    return entries.get(rofi("Screens", list(entries)), "")


def rofi_keep(seconds):
    """True = keep. "Go back" is first: Enter by mistake changes nothing."""
    return rofi(f"Keep this layout? (goes back by itself after {seconds} s)", ["Go back", "Keep"]) == "Keep"


# ---- Hotplug ---------------------------------------------------------------------------
def notify(title, text):
    try:
        subprocess.run(["notify-send", "-a", "Screens", "-h", "string:x-canonical-private-synchronous:screens",
                        title, text], capture_output=True, timeout=5)
    except (OSError, subprocess.SubprocessError):
        pass


def describe(m):
    """"HDMI-A-1 (Some Monitor)". The description comes from the monitor
    itself (EDID): it is only ever shown, with its markup characters escaped."""
    text = html.escape((m.get("description") or "")[:60])
    return m["name"] + (f" ({text})" if text else "")


def workspaces_back(name):
    """Move the workspaces that were on this screen when it went away back
    to it. config/hypr/monitors.lua noted their numbers in a file."""
    notes = RUNTIME / f"hypr-workspaces-{name}"
    try:
        ids = [int(w) for w in notes.read_text().split() if w.isdigit()]
        notes.unlink()
    except OSError:
        return
    try:
        there = {w["id"] for w in json.loads(run(["hyprctl", "-j", "workspaces"]) or "[]")}
    except json.JSONDecodeError:
        return
    for i in ids:
        if i in there:                             # an empty workspace is gone by now
            subprocess.run(["hyprctl", "dispatch", f'hl.dsp.workspace.move({{ workspace = {i}, monitor = "{name}" }})'],
                           capture_output=True)


def hotplug(event, name, saved):
    """A screen was plugged in or unplugged. Saved per-screen settings are
    Hyprland rules already (overrides/hyprland.lua), so a known screen comes
    up as it was kept; this only handles what rules cannot:
      - the last screen in use was unplugged while the others are switched
        off ("External screen only", then the cable is pulled): switch one
        on, for now. Nothing is saved, so the kept layout returns with the cable.
      - its workspaces go back to a screen that returns
      - tell what happened, and how to change it. Hyprland reports a screen
        switched off / on in the settings the same way: no message for that."""
    if event not in ("added", "removed") or not monitors.OUTPUT.match(name):
        raise Bad("usage: settingsctl hotplug added|removed <output>")
    if name == "FALLBACK":                         # Hyprland's stand-in screen coming or going
        return
    mons = screens()
    names = {m["name"] for m in mons}
    try:
        known = set(KNOWN.read_text().split())
    except OSError:
        known = names                              # first call after login: these were there already
    KNOWN.write_text(" ".join(sorted(names)))
    if event == "removed":
        if mons and all(m.get("disabled") for m in mons):
            main = internal(mons)
            RESCUED.write_text(main["name"])
            # Only "not disabled": mode, place and scale stay as its rule had them.
            subprocess.run(["hyprctl", "eval", f'hl.monitor({{ output = "{main["name"]}", disabled = false }})'],
                           capture_output=True)
            notify(f"{name} unplugged", f"{describe(main)} was switched on again.")
        elif name not in names:
            notify(f"{name} unplugged", "Its windows moved to another screen.")
        return
    if RESCUED.exists() and RESCUED.read_text() != name:
        RESCUED.unlink()
        subprocess.run(["hyprctl", "reload"], capture_output=True)     # the saved layout again
        mons = screens()
    workspaces_back(name)
    m = next((m for m in mons if m["name"] == name), None)
    if m is None or name in known or m is internal(mons):       # never news: the laptop's own screen
        return
    if m.get("disabled"):
        notify(f"{describe(m)} connected", "Switched off by a saved setting. SUPER+SHIFT+P: choose how to use it.")
    else:
        notify(f"{describe(m)} connected", f'{m["width"]} × {m["height"]}. SUPER+SHIFT+P: extend, mirror, one screen only.')

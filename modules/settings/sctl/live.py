"""Make a change show right now, without logging out.

Each key family has its own way: Hyprland takes single options with
`hyprctl eval`; the other apps re-read their (override) file.
"""
import json
import subprocess
import sys
import time

from . import generate, monitors
from .store import notify_app as chosen_notify_app
from .store import BIN, KEYS, NOTIFYCTL, OVERRIDES, RUNTIME, HYPR_KEY, MONITOR_KEY, APPS_KEY, run


def sh(*cmd, timeout=10):
    try:
        subprocess.run(cmd, capture_output=True, timeout=timeout)
    except (OSError, subprocess.SubprocessError):
        pass


def hypr_eval(code):
    sh("hyprctl", "eval", code)


def hypr_reload():
    sh("hyprctl", "reload")


def idle():
    sh("systemctl", "--user", "try-restart", "hypridle.service")


def night():
    """Restart hyprsunset with the new schedule, then put back what the screen
    showed (on / off): a restart alone would follow the schedule."""
    was_on = '"class": "on"' in run([str(BIN / "night-light"), "status"])
    sh("systemctl", "--user", "try-restart", "hyprsunset.service")
    time.sleep(0.6)                                  # wait for its socket
    (RUNTIME / "night-light").unlink(missing_ok=True)
    sh(str(BIN / "night-light"), "on" if was_on else "off")


def notifications():
    """swaync reads overrides/swaync.json only when started with it (see the
    unit drop-in in modules/notifications): restart when the file it runs with
    is not the one it should use, else just reload. Quickshell's own
    notifications read overrides/notifications.json again."""
    sh("qs", "ipc", "call", "notifications", "reload", timeout=3)
    want = (OVERRIDES / "swaync.json").exists()
    pid = run(["systemctl", "--user", "show", "-P", "MainPID", "swaync.service"]).strip()
    try:
        has = "overrides/swaync.json" in open(f"/proc/{pid}/cmdline").read()
    except OSError:
        has = None
    if has is None:
        return                                       # not running: nothing to reload
    if has != want:
        sh("systemctl", "--user", "restart", "swaync.service")
    else:
        sh("swaync-client", "-R", "-sw")


def look(key=""):
    themectl = str(BIN / "themectl")
    if key in ("look.icons_dark", "look.icons_light"):
        sh(themectl, "reload", timeout=30)
    elif key in ("look.wallpaper_mode", "look.wallpaper_color"):
        if run([themectl, "current"]).strip() == "wallpaper":
            sh(themectl, "wallpaper", timeout=30)
    else:
        sh(themectl, "look", timeout=30)             # cursor, fonts, text scale


def kitty():
    sh("pkill", "-USR1", "-x", "kitty")


def bar(data):
    sh("pkill", "-USR2", "-x", "waybar")
    quickshell_bar_reload()
    dropdown(data)


# ---- Which program draws the bar (bar.app) --------------------------------------
# One bar at a time, and never none:
#  - "quickshell": the Quickshell bar (config/quickshell/apps/Bar) sees
#    overrides/bar.json change, appears, and stops waybar.service itself once
#    its window is there. Here we only wait for it to say so.
#  - "waybar": the Quickshell bar hides (same file) and waybar.service starts.
#  - waybar.service asks the Quickshell bar at every start and stays away only
#    when it answers (waybar.service.d/bar-choice.conf): a missing or broken
#    Quickshell always ends with Waybar.
def quickshell_bar_reload():
    """The Quickshell bar re-reads overrides/bar.json (it may miss the file
    being replaced). Harmless when Quickshell is not running."""
    sh("qs", "ipc", "call", "bar", "reload", timeout=3)


def quickshell_bar_up():
    return run(["qs", "ipc", "call", "bar", "owns"], timeout=3).strip() == "true"


def in_session():
    # The user's systemd is shared by every login of the user, so this is also
    # true from a text console while Hyprland runs on another one.
    return subprocess.run(["systemctl", "--user", "is-active", "--quiet", "graphical-session.target"]).returncode == 0


def bar_app(data, wait=True):
    """Make the chosen program draw the bar. False = the Quickshell bar did
    not come up in time; Waybar was started instead."""
    if not in_session():
        return True                                  # the next login starts the right one
    quickshell_bar_reload()
    if data.get("bar.app", KEYS["bar.app"]["default"]) == "quickshell":
        for _ in range(16 if wait else 0):           # up to 8 s
            if quickshell_bar_up():
                return True
            time.sleep(0.5)
        if not wait:
            return True
        sh("systemctl", "--user", "start", "waybar.service")
        return False
    sh("systemctl", "--user", "start", "waybar.service", timeout=30)
    return True


def bar_status(data):
    chosen = data.get("bar.app", KEYS["bar.app"]["default"])
    waybar = subprocess.run(["systemctl", "--user", "is-active", "--quiet", "waybar.service"]).returncode == 0
    qs = quickshell_bar_up()
    running = ("both: run `settingsctl bar " + chosen + "` again" if waybar and qs
               else "waybar" if waybar else "quickshell" if qs
               else "none (no graphical session, or nothing started yet)")
    return f"chosen:  {chosen}" + ("" if "bar.app" in data else " (the default)") + f"\nrunning: {running}"


# ---- Which program shows notifications (notify.app) ------------------------------
# One owner of org.freedesktop.Notifications at a time, and never none:
#  - "quickshell": Quickshell takes the name, and asks swaync to stop once
#    that holds no notification any more (nothing is lost).
#  - "swaync": Quickshell can only let go of the name by restarting.
#  - swaync.service is started by the bus itself when a notification comes and
#    nobody has the name (swaync.service.d/quickshell-first.conf).
def notify_owner():
    return run([str(NOTIFYCTL), "owner"], timeout=5).strip()


def notify_app(data):
    """Make the chosen program show the notifications. False = nobody does it
    (then swaync was started)."""
    if not in_session():
        return True                                  # the next login starts the right one
    sh("systemctl", "--user", "daemon-reload")       # the start check may be new here
    if chosen_notify_app(data) == "quickshell":
        sh("qs", "ipc", "call", "notifications", "reload", timeout=3)
        for _ in range(16):                          # up to 8 s
            if notify_owner() in ("quickshell", "swaync"):   # swaync: until it holds nothing
                return True
            time.sleep(0.5)
        sh("systemctl", "--user", "start", "--no-block", "swaync.service")
        return False
    # --no-block: this may be called from the settings app, which goes down with
    # Quickshell; systemd does both on its own then. swaync's start check waits
    # until the name is free.
    if notify_owner() == "quickshell":
        sh("systemctl", "--user", "restart", "--no-block", "quickshell.service")
    sh("systemctl", "--user", "start", "--no-block", "swaync.service")
    return True


def notify_status(data):
    chosen = chosen_notify_app(data)
    owner = notify_owner()
    text = f"chosen:  {chosen}\nshowing: {owner}"
    if chosen == "quickshell" and owner == "swaync":
        held = run(["swaync-client", "-c", "-sw"], timeout=5).strip() or "?"
        text += (f"\nswaync still holds {held} notification(s). Quickshell takes over when it holds none "
                 "(read them: SUPER+CTRL+comma, dismiss all: SUPER+SHIFT+comma)")
    return text


def dropdown(data):
    """The rule decides the size of the NEXT drop-down terminal; one that is
    already running (it keeps running, hidden) is resized and moved here."""
    rule = generate.dropdown_rule(data)
    if rule:
        hypr_eval(rule)
        share = data.get("dropdown.height", KEYS["dropdown.height"]["default"]) / 100
        bar = data.get("bar.height", KEYS["bar.height"]["default"])
        top = bar if data.get("bar.position", "top") == "top" else 0
    else:
        hypr_reload()                                # the rule of config/hypr/windows.lua again
        share, bar, top = 0.45, 0, 30
    try:
        clients = json.loads(run(["hyprctl", "-j", "clients"]) or "[]")
        screens = {m["id"]: m for m in json.loads(run(["hyprctl", "-j", "monitors"]) or "[]")}
    except json.JSONDecodeError:
        return
    for c in clients:
        m = screens.get(c.get("monitor"))
        if c.get("class") != "dropdown" or not m:
            continue
        w, h = m["width"] / m["scale"], m["height"] / m["scale"]
        if m.get("transform", 0) % 2:
            w, h = h, w
        win = f'window = "address:{c["address"]}"'
        sh("hyprctl", "dispatch", f"hl.dsp.window.resize({{ x = {round(w)}, y = {round((h - bar) * share)}, {win} }})")
        sh("hyprctl", "dispatch", f"hl.dsp.window.move({{ x = {m['x']}, y = {m['y'] + top}, {win} }})")


def timer():
    sh("systemctl", "--user", "daemon-reload")
    sh("systemctl", "--user", "try-restart", "sysup-check.timer")


def apply(key, data):
    """After `set` / `unset` of one key. data = the store after the change."""
    if HYPR_KEY.match(key):
        if key in data:
            hypr_eval("hl.config(" + generate.lua(generate.hypr_table({key: data[key]})) + ")")
        else:
            hypr_reload()                            # back to the config as written
    elif MONITOR_KEY.match(key):
        if key in data:
            hypr_eval(monitors.rule(key[8:], data[key]))
        else:
            hypr_reload()
    elif APPS_KEY.match(key):
        from . import defapps
        defapps.apply_one(key[5:], data.get(key))
    elif key.startswith("anim."):
        lines = generate.animations(data)
        if key in data and lines:
            hypr_eval("\n".join(lines))
        else:
            hypr_reload()
    elif key.startswith("idle."):
        idle()
    elif key.startswith("night."):
        night()
    elif key.startswith("power."):
        # powerctl reads its file at every check; only the profile is set now.
        sh(str(BIN / "modectl"), "power")
    elif key == "notify.app":
        if not notify_app(data):
            print("settingsctl: Quickshell does not take the notifications (see `qs log`); swaync shows them", file=sys.stderr)
    elif key.startswith("notify."):
        notifications()
    elif key.startswith("look."):
        look(key)
    elif key.startswith("kitty."):
        kitty()
    elif key == "bar.app":
        if not bar_app(data):
            print("settingsctl: the Quickshell bar did not come up (see `qs log`); Waybar runs instead", file=sys.stderr)
    elif key.startswith("bar."):
        bar(data)
    elif key == "dropdown.height":
        dropdown(data)
    elif key == "updates.interval":
        timer()
    # powermenu.*: read by power-menu the next time it opens


def apply_many(keys, data):
    """After several keys changed at once (the app's Apply button): each
    kind of reload runs once, however many of its keys changed."""
    hypr = [k for k in keys if HYPR_KEY.match(k) or MONITOR_KEY.match(k) or k.startswith("anim.")]
    if any(k not in data for k in hypr):
        hypr_reload()                                # something went back to the default
    else:
        table = generate.hypr_table({k: data[k] for k in hypr})
        if table:
            hypr_eval("hl.config(" + generate.lua(table) + ")")
        for k in hypr:
            if MONITOR_KEY.match(k):
                hypr_eval(monitors.rule(k[8:], data[k]))
        if any(k.startswith("anim.") for k in hypr) and generate.animations(data):
            hypr_eval("\n".join(generate.animations(data)))
    done = set()
    for key in keys:
        if key in hypr:
            continue
        # One run per kind: "look" has three (icons, wallpaper colours, the rest).
        kind = key if APPS_KEY.match(key) else key.split(".")[0]
        if kind == "look":
            kind = "look-icons" if "icons" in key else "look-wallpaper" if "wallpaper" in key else "look"
        if key == "notify.app":
            kind = "notify.app"
        elif key == "bar.app":
            kind = "bar.app"                         # its own step: which program, not how it looks
        elif kind in ("bar", "dropdown"):
            kind = "bar" if any(k.startswith("bar.") and k != "bar.app" for k in keys) else "dropdown"   # bar() does both
        if kind not in done:
            done.add(kind)
            apply(key, data)


def apply_all(data, quiet=False):
    """`settingsctl apply`: everything re-read (after an install or a restore)."""
    hypr_reload()
    idle()
    notifications()
    look()
    kitty()
    sh("pkill", "-USR2", "-x", "waybar")
    bar_app(data, wait=False)
    timer()
    from . import defapps
    defapps.apply_saved(data)

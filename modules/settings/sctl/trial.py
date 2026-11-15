"""Settings that can lock you out are first only TRIED.

A wrong screen mode gives a black picture; a wrong keyboard layout or a
pointer that is far too slow can make it hard to change anything back. So
for those keys (store.needs_confirm) a change is applied live but NOT saved,
and a timer outside Quickshell (a transient systemd timer) goes back to the
saved config after 15 s unless `settingsctl keep` was called. Like KDE's
"Keep display configuration?".

  start(changes, data)   apply live, start the timer        (settingsctl change)
  keep()                 save what is being tried            (settingsctl keep)
  revert()               `hyprctl reload`: the saved config  (settingsctl revert)

All of these keys are Hyprland's, and nothing is written to settings.json
before `keep`: even if the whole session dies, the next login starts with
the last confirmed settings.
"""
import json
import subprocess
import time

from . import generate, monitors
from .store import BIN, RUNTIME, HYPR_KEY, MONITOR_KEY, run

PENDING = RUNTIME / "settings-pending.json"
REVERT_AFTER = 15                                   # seconds


def merged(data, changes):
    """The store with `changes` in it ({key: value}, None = back to the default)."""
    out = dict(data)
    for key, value in changes.items():
        if value is None:
            out.pop(key, None)
        else:
            out[key] = value
    return out


def hyprctl(*args):
    subprocess.run(["hyprctl", *args], capture_output=True)


def start(changes, data):
    """Apply live, not saved. Reverts by itself unless `keep` follows."""
    stamp = str(time.time_ns())
    if any(v is None for v in changes.values()):
        # "Back to the default" has no value to send: load the config once
        # with a trial override file, then put the saved file back at once
        # (Hyprland does not watch that file, so nothing reloads again).
        try:
            generate.write("hyprland.lua", generate.hyprland(merged(data, changes)))
            hyprctl("reload")
        finally:
            generate.write("hyprland.lua", generate.hyprland(data))
    else:
        table = generate.hypr_table({k: v for k, v in changes.items() if HYPR_KEY.match(k)})
        if table:
            hyprctl("eval", "hl.config(" + generate.lua(table) + ")")
        for key, value in changes.items():
            if MONITOR_KEY.match(key):
                hyprctl("eval", monitors.rule(key[8:], value))
    PENDING.write_text(json.dumps({"id": stamp, "changes": changes, "until": time.time() + REVERT_AFTER}))
    watchdog(stamp)
    return REVERT_AFTER


def watchdog(stamp):
    """Still the same trial after 15 s -> go back. A transient systemd timer:
    it does not belong to Quickshell, so it fires even when Quickshell was
    stopped or crashed. Without systemd-run: a detached shell does the same."""
    back = [str(BIN / "settingsctl"), "revert", "--if", stamp]
    unit = ["systemd-run", "--user", "--quiet", "--collect", f"--unit=settings-revert-{stamp}",
            f"--on-active={REVERT_AFTER}s", "--timer-property=AccuracySec=200ms",
            "--setenv=HYPRLAND_INSTANCE_SIGNATURE", "--setenv=XDG_RUNTIME_DIR", "--setenv=WAYLAND_DISPLAY"]
    try:
        if subprocess.run(unit + back, capture_output=True, timeout=5).returncode == 0:
            return
    except (OSError, subprocess.SubprocessError):
        pass
    subprocess.Popen(["sh", "-c", f'sleep {REVERT_AFTER}; exec "$@"', "sh"] + back, start_new_session=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def pending():
    """The trial now running: {"id", "changes", "left"} or None."""
    try:
        p = json.loads(PENDING.read_text())
        p["left"] = max(0, round(p["until"] - time.time()))
        return p
    except (OSError, ValueError, KeyError):
        return None


def stop_timer(stamp):
    run(["systemctl", "--user", "stop", f"settings-revert-{stamp}.timer"])


def keep(data):
    """Returns the store with the tried values in it (the caller saves it), or None."""
    p = pending()
    if p is None:
        return None
    PENDING.unlink(missing_ok=True)
    stop_timer(p["id"])
    return merged(data, p["changes"])


def revert(only_id=None):
    """Back to the saved config (hyprctl reload re-reads every option and
    monitor rule). only_id: the timer's call, ignored when that trial is over."""
    p = pending()
    if only_id is not None and (p is None or p["id"] != only_id):
        return False
    PENDING.unlink(missing_ok=True)
    if p is not None and only_id is None:
        stop_timer(p["id"])
    hyprctl("reload")
    return True

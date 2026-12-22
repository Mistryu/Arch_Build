"""Root-only settings, through polkit (pkexec): you get the normal password
prompt, nothing is stored. Only values from the fixed lists below ever reach
the root shell; the files written are two systemd drop-ins (logind, sleep).

  lid              what closing the laptop lid does
  power-key        what the power button does
  hibernate-after  "sleep, then hibernate": how long it sleeps first
"""
import subprocess
from pathlib import Path

from .store import Bad, run

DROPIN = "/etc/systemd/logind.conf.d/50-arch-build-settings.conf"
OPTIONS = {
    "lid":       ("HandleLidSwitch", ["suspend", "suspend-then-hibernate", "lock", "ignore", "poweroff", "hibernate"]),
    "power-key": ("HandlePowerKey",  ["poweroff", "suspend", "suspend-then-hibernate", "lock", "ignore", "hibernate"]),
}
# "auto" = no HibernateDelaySec: systemd hibernates when the battery is nearly empty.
SLEEP_DROPIN = "/etc/systemd/sleep.conf.d/50-arch-build-settings.conf"
HIBERNATE_AFTER = ["auto", "30min", "1h", "2h", "4h", "8h"]


def current():
    """What logind uses now: {"lid": "suspend", "power-key": "poweroff"}."""
    out = {}
    for what, (prop, _) in OPTIONS.items():
        text = run(["busctl", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1",
                    "org.freedesktop.login1.Manager", prop])
        out[what] = text.split('"')[1] if '"' in text else ""
    return out


def hibernate_after():
    """The delay set by this app, or "auto"."""
    try:
        text = Path(SLEEP_DROPIN).read_text()
    except OSError:
        return "auto"
    for line in text.splitlines():
        if line.startswith("HibernateDelaySec="):
            return line.split("=", 1)[1].strip()
    return "auto"


def write_root(path, content, then=""):
    """Write one root-owned file through polkit, then run the fixed command `then`."""
    script = 'install -d -m 755 "${2%/*}" && printf "%s" "$1" > "$2" && chmod 644 "$2"' + then
    r = subprocess.run(["pkexec", "/bin/sh", "-c", script, "sh", content, path])
    if r.returncode != 0:
        raise Bad("system: not changed (password prompt cancelled or failed)")


def set_option(what, value):
    if what == "hibernate-after":
        if value not in HIBERNATE_AFTER:
            raise Bad(f"system {what}: one of {', '.join(HIBERNATE_AFTER)}")
        lines = ["# Written by settingsctl (Arch_Build settings app): sleep, then hibernate.", "[Sleep]"]
        if value != "auto":
            lines.append(f"HibernateDelaySec={value}")
        write_root(SLEEP_DROPIN, "\n".join(lines) + "\n")      # read by systemd-sleep at every sleep
        return
    if what not in OPTIONS:
        raise Bad("system: lid, power-key or hibernate-after")
    if value not in OPTIONS[what][1]:
        raise Bad(f"system {what}: one of {', '.join(OPTIONS[what][1])}")
    now = current()
    now[what] = value
    lines = ["# Written by settingsctl (Arch_Build settings app): lid and power button."]
    lines.append("[Login]")
    for w, (prop, allowed) in OPTIONS.items():
        if now[w] in allowed:                       # never pass on anything unexpected
            lines.append(f"{prop}={now[w]}")
    # logind re-reads its config on SIGHUP; it is never restarted (that could end the session).
    write_root(DROPIN, "\n".join(lines) + "\n", " && systemctl kill -s HUP systemd-logind")

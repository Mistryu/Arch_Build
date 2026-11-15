"""Root-only settings, through polkit (pkexec): you get the normal password
prompt, nothing is stored. Only values from the fixed lists below ever reach
the root shell; the file written is one logind drop-in.

  lid        what closing the laptop lid does
  power-key  what the power button does
"""
import subprocess

from .store import Bad, run

DROPIN = "/etc/systemd/logind.conf.d/50-arch-build-settings.conf"
OPTIONS = {
    "lid":       ("HandleLidSwitch", ["suspend", "lock", "ignore", "poweroff", "hibernate"]),
    "power-key": ("HandlePowerKey",  ["poweroff", "suspend", "lock", "ignore", "hibernate"]),
}


def current():
    """What logind uses now: {"lid": "suspend", "power-key": "poweroff"}."""
    out = {}
    for what, (prop, _) in OPTIONS.items():
        text = run(["busctl", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1",
                    "org.freedesktop.login1.Manager", prop])
        out[what] = text.split('"')[1] if '"' in text else ""
    return out


def set_option(what, value):
    if what not in OPTIONS:
        raise Bad("system: lid or power-key")
    if value not in OPTIONS[what][1]:
        raise Bad(f"system {what}: one of {', '.join(OPTIONS[what][1])}")
    now = current()
    now[what] = value
    lines = ["# Written by settingsctl (Arch_Build settings app): lid and power button."]
    lines.append("[Login]")
    for w, (prop, allowed) in OPTIONS.items():
        if now[w] in allowed:                       # never pass on anything unexpected
            lines.append(f"{prop}={now[w]}")
    content = "\n".join(lines) + "\n"
    # logind re-reads its config on SIGHUP; it is never restarted (that could end the session).
    script = ('install -d -m 755 /etc/systemd/logind.conf.d && printf "%s" "$1" > "$2" '
              '&& chmod 644 "$2" && systemctl kill -s HUP systemd-logind')
    r = subprocess.run(["pkexec", "/bin/sh", "-c", script, "sh", content, DROPIN])
    if r.returncode != 0:
        raise Bad("system: not changed (password prompt cancelled or failed)")

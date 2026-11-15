"""Autostart entries (XDG): switch one on or off for this user.

System entries live in /etc/xdg/autostart. A file of the same name in
~/.config/autostart wins, and `Hidden=true` in it means "don't start": that
is the standard way to switch a system entry off without root. The folder
~/.config/autostart is per machine by nature, so nothing goes into
settings.json for this.
"""
import re

from .store import Bad, HOME

USER_DIR = HOME / ".config/autostart"
SYSTEM_DIR = "/etc/xdg/autostart"


def switch(name, on):
    if not re.fullmatch(r"[A-Za-z0-9._@-]+\.desktop", name):
        raise Bad("autostart: a .desktop file name")
    user = USER_DIR / name
    system_text = ""
    try:
        system_text = open(f"{SYSTEM_DIR}/{name}", encoding="utf-8").read()
    except OSError:
        pass
    if not user.exists() and not system_text:
        raise Bad(f"autostart: no such entry: {name}")
    text = user.read_text() if user.exists() else system_text
    text = re.sub(r"^Hidden=.*\n", "", text, flags=re.M)
    if on and system_text and text.strip() == re.sub(r"^Hidden=.*\n", "", system_text, flags=re.M).strip():
        user.unlink(missing_ok=True)              # same as the system entry again: no copy needed
        return
    if not on:
        text = text.rstrip("\n") + "\nHidden=true\n"
    USER_DIR.mkdir(parents=True, exist_ok=True)
    user.write_text(text)

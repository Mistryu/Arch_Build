"""JSON for the app's pages: `settingsctl page <name>`.

Each page gets one object:
  "v"        {key: value now in effect} for the keys the page shows
  "changed"  the keys of this page that differ from the repo (saved in settings.json)
  "spec"     limits / choices for the non-Hyprland keys
  ...        plus the lists the page needs (screens, themes, apps, units...)
So the QML never parses a config file itself.
"""
import glob
import json
import os
import re
import shutil

from . import defapps, projector, system
from .store import (BIN, HOME, KEYS, NOTIFYCTL, OVERRIDES, REPO, RUNTIME, HYPR_KEY, hypr_option, hypr_read, load, notify_app, run)


def values(data, keys):
    """The "v", "changed" and "spec" parts for a list of keys."""
    live = hypr_read([hypr_option(k) for k in keys if HYPR_KEY.match(k)])
    v, spec = {}, {}
    for k in keys:
        if HYPR_KEY.match(k):
            v[k] = live.get(hypr_option(k))
        else:
            v[k] = data.get(k, KEYS[k]["default"])
            spec[k] = {f: KEYS[k][f] for f in ("min", "max", "choices", "default")}
    return {"v": v, "changed": [k for k in keys if k in data], "spec": spec}


def jrun(cmd, fallback):
    try:
        return json.loads(run(cmd))
    except json.JSONDecodeError:
        return fallback


def lines(cmd):
    return [l for l in run(cmd).splitlines() if l.strip()]


# ---- Display --------------------------------------------------------------------------
def display(data):
    out = values(data, ["night.warm", "night.start", "night.end"])
    mons = []
    for m in projector.screens():                    # "mirrorOf" as a screen name
        mons.append({k: m.get(k) for k in ("name", "description", "width", "height", "refreshRate", "x", "y",
                                           "scale", "transform", "disabled", "mirrorOf", "availableModes", "focused")})
    out["monitors"] = mons
    out["saved"] = {k[8:]: v for k, v in data.items() if k.startswith("monitor.")}
    out["nightOn"] = '"class": "on"' in run([str(BIN / "night-light"), "status"])
    b = run(["brightnessctl", "-m", "-c", "backlight", "info"]).strip().split(",")
    out["backlight"] = int(b[3].rstrip("%")) if len(b) >= 4 else -1
    # No backlight (external monitors, a VM): software dimming, hyprsunset's gamma.
    try:
        out["gamma"] = int(float(run(["hyprctl", "hyprsunset", "gamma"]).strip()))
    except ValueError:
        out["gamma"] = -1
    return out


# ---- Appearance ---------------------------------------------------------------------
def icon_dirs():
    return [str(HOME / ".icons"), str(HOME / ".local/share/icons"), "/usr/share/icons"]


def appearance(data):
    out = values(data, [
        "look.cursor_theme", "look.cursor_size", "look.font_family", "look.font_size",
        "look.icons_dark", "look.icons_light", "look.wallpaper_mode", "look.wallpaper_color",
        "anim.window_style", "anim.window_speed", "anim.border_spin", "anim.border_rest", "anim.scratchpad",
        "kitty.font_size", "kitty.opacity", "bar.position", "bar.height", "bar.app",
        "hypr.general.gaps_in", "hypr.general.gaps_out", "hypr.general.border_size",
        "hypr.decoration.rounding", "hypr.decoration.blur.enabled", "hypr.decoration.blur.size",
        "hypr.decoration.blur.passes", "hypr.decoration.shadow.enabled", "hypr.decoration.shadow.range",
        "hypr.decoration.dim_inactive", "hypr.decoration.active_opacity", "hypr.decoration.inactive_opacity",
        "hypr.animations.enabled"])
    themes = []
    for line in lines([str(BIN / "themectl"), "list"]):
        m = re.match(r"(\S+)\s+(.*) \((dark|light)\)$", line)
        if m:
            themes.append({"id": m.group(1), "name": m.group(2), "mode": m.group(3)})
    out["themes"] = themes
    out["theme"] = run([str(BIN / "themectl"), "current"]).strip()
    out["mode"] = run([str(BIN / "modectl"), "get"]).strip()
    pictures = run(["xdg-user-dir", "PICTURES"]).strip() or str(HOME / "Pictures")
    out["wallpaper"] = os.path.realpath(HOME / ".local/state/wallpaper/current")
    out["wallpaperDir"] = pictures + "/Wallpapers"
    out["files"] = {"looknfeel": str(REPO / "config/hypr/looknfeel.lua")}
    cursors, icons = set(), set()
    for d in icon_dirs():
        for path in glob.glob(d + "/*/"):
            name = os.path.basename(path.rstrip("/"))
            if os.path.isdir(path + "cursors"):
                cursors.add(name)
            if os.path.exists(path + "index.theme") and name not in ("default", "hicolor", "locolor") \
                    and any(os.path.isdir(path + s) for s in ("apps", "actions", "places", "16x16", "scalable", "symbolic")):
                icons.add(name)
    out["cursors"] = sorted(cursors)
    out["icons"] = sorted(icons)
    out["fonts"] = sorted(set(l.split(",")[0].strip() for l in lines(["fc-list", ":", "family"])))
    return out


# ---- Windows and workspaces -------------------------------------------------------------
def window_rules():
    """Names and matches of the window rules written in config/hypr/*.lua."""
    rules = []
    for f in ("windows.lua", "looknfeel.lua", "local.lua"):
        try:
            text = (REPO / "config/hypr" / f).read_text()
        except OSError:
            continue
        text = "\n".join(l for l in text.splitlines() if not l.lstrip().startswith("--"))
        for block in re.findall(r"hl\.window_rule\(\{(.*?)\n\}\)", text, re.S):
            name = re.search(r'name\s*=\s*"([^"]+)"', block)
            match = re.search(r"match\s*=\s*\{(.*?)\}", block, re.S)
            body = re.sub(r"match\s*=\s*\{.*?\},?", "", block, flags=re.S)
            body = re.sub(r'name\s*=\s*"[^"]+",?', "", body)
            rules.append({"name": name.group(1) if name else "(unnamed)", "file": f,
                          "match": " ".join(match.group(1).split()) if match else "",
                          "does": " ".join(body.split())})
    return rules


def windows(data):
    out = values(data, ["hypr.general.layout", "hypr.dwindle.force_split", "hypr.dwindle.preserve_split",
                        "hypr.input.follow_mouse", "hypr.general.resize_on_border",
                        "hypr.scrolling.fullscreen_on_one_column", "hypr.misc.focus_on_activate",
                        "hypr.binds.workspace_back_and_forth", "hypr.cursor.no_warps",
                        "dropdown.height"])
    # Special workspaces (scratchpad, drop-down terminal) have no "id" in
    # hyprctl's JSON: they are left out (the page lists the numbered ones).
    out["workspaces"] = sorted(({"id": w["id"], "name": w["name"], "windows": w["windows"],
                                 "layout": w.get("tiledLayout", ""), "monitor": w.get("monitor", "")}
                                for w in jrun(["hyprctl", "-j", "workspaces"], [])
                                if isinstance(w.get("id"), int) and w["id"] > 0), key=lambda w: w["id"])
    out["active"] = jrun(["hyprctl", "-j", "activeworkspace"], {}).get("id", 0)
    out["rules"] = window_rules()
    return out


# ---- Input ------------------------------------------------------------------------------
def xkb_names():
    """Layouts (with their variants) and key options from xkb's own list.
    Layouts: [{id: "us" or "us:dvorak", name}]; options: [{id: "grp:...", name}]."""
    layouts, variants, options, section = [], [], [], ""
    try:
        for line in open("/usr/share/X11/xkb/rules/evdev.lst", encoding="utf-8", errors="replace"):
            if line.startswith("!"):
                section = line[1:].strip()
                continue
            parts = line.split(None, 1)
            if len(parts) < 2:
                continue
            if section == "layout":
                layouts.append({"id": parts[0], "name": parts[1].strip()})
            elif section == "variant" and ":" in parts[1]:           # "dvorak   us: English (Dvorak)"
                layout, name = parts[1].split(":", 1)
                variants.append({"id": layout.strip() + ":" + parts[0], "name": name.strip()})
            elif section == "option" and parts[0].startswith(("grp:", "caps:", "compose:")):
                options.append({"id": parts[0], "name": parts[1].strip()})
    except OSError:
        pass
    return sorted(layouts + variants, key=lambda l: l["name"]), options


def input_page(data):
    out = values(data, ["hypr.input.kb_layout", "hypr.input.kb_variant", "hypr.input.kb_options",
                        "hypr.input.repeat_rate", "hypr.input.repeat_delay", "hypr.input.numlock_by_default",
                        "hypr.input.sensitivity", "hypr.input.accel_profile", "hypr.input.natural_scroll",
                        "hypr.input.left_handed", "hypr.input.scroll_factor", "hypr.input.follow_mouse",
                        "hypr.input.touchpad.natural_scroll", "hypr.input.touchpad.tap_to_click",
                        "hypr.input.touchpad.disable_while_typing", "hypr.input.touchpad.scroll_factor",
                        "hypr.input.touchpad.clickfinger_behavior", "hypr.input.touchpad.middle_button_emulation",
                        "hypr.input.touchpad.drag_lock"])
    out["layouts"], out["options"] = xkb_names()
    dev = jrun(["hyprctl", "-j", "devices"], {})
    out["mice"] = [m["name"] for m in dev.get("mice", [])]
    out["touchpad"] = any("touchpad" in m["name"].lower() for m in dev.get("mice", []))
    kb = next((k for k in dev.get("keyboards", []) if k.get("main")), None)
    out["keymap"] = kb["active_keymap"] if kb else ""
    return out


# ---- Shortcuts ------------------------------------------------------------------------
MODS = [(64, "SUPER"), (4, "CTRL"), (8, "ALT"), (1, "SHIFT")]
CODES = {**{9 + i: str(i % 10) for i in range(1, 11)}, 20: "-", 21: "="}
NAMES = {"RETURN": "Enter", "ESCAPE": "Esc", "grave": "`", "slash": "/", "comma": ",",
         "mouse:272": "left drag", "mouse:273": "right drag", "mouse_down": "scroll down", "mouse_up": "scroll up"}


def shortcuts(data):
    rows = []
    for b in jrun(["hyprctl", "-j", "binds"], []):
        key = b.get("key") or CODES.get(b.get("keycode", 0), f"code:{b.get('keycode')}")
        key = NAMES.get(key, key)
        mods = [n for bit, n in MODS if b.get("modmask", 0) & bit]
        rows.append({"keys": "+".join(mods + [key.upper() if len(key) == 1 else key]),
                     "text": b.get("description") or b.get("dispatcher", ""),
                     "locked": bool(b.get("locked"))})
    return {"binds": rows, "file": str(REPO / "config/hypr/bindings.lua"), "doc": str(REPO / "docs/shortcuts.md")}


# ---- Power and lock ---------------------------------------------------------------------
def power(data):
    out = values(data, ["idle.dim", "idle.lock", "idle.screen_off", "idle.suspend", "idle.sleep_mode", "idle.grace", "powermenu.hide",
                        "idle.battery_dim", "idle.battery_screen_off", "idle.battery_suspend"]
                 + [k for k in KEYS if k.startswith("power.")])
    profiles, active = [], ""
    for line in run(["powerprofilesctl", "list"]).splitlines():
        m = re.match(r"^([* ]) (\S+):$", line)
        if m:
            profiles.append(m.group(2))
            if m.group(1) == "*":
                active = m.group(2)
    out["profiles"], out["profile"] = profiles, active
    out["logind"] = system.current()
    out["logindChoices"] = {k: v[1] for k, v in system.OPTIONS.items()}
    out["stayAwake"] = '"class": "on"' in run([str(BIN / "stay-awake"), "status"])
    out["lid"] = bool(glob.glob("/proc/acpi/button/lid/*"))
    out["battery"] = bool(run([str(BIN / "powerctl"), "percent"]).strip()) \
        or bool(glob.glob("/sys/class/power_supply/BAT*"))
    out["source"] = run([str(BIN / "powerctl"), "source"]).strip() or "ac"
    out["mode"] = run([str(BIN / "modectl"), "get"]).strip()
    # Hibernate only works with swap + a resume setup: logind knows.
    for name, method in (("hibernate", "CanHibernate"), ("sleepThenHibernate", "CanSuspendThenHibernate")):
        out[name] = '"yes"' in run(["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1",
                                    "org.freedesktop.login1.Manager", method])
    out["hibernateAfter"] = system.hibernate_after()
    return out


# ---- Notifications ------------------------------------------------------------------------
def notifications(data):
    out = values(data, [k for k in KEYS if k.startswith("notify.")])
    # The program in use is its own default: "Defaults" never switches it.
    app = out["v"]["notify.app"] = notify_app(data)
    out["spec"]["notify.app"] = dict(out["spec"]["notify.app"], default=app)
    out["changed"] = [k for k in out["changed"] if k != "notify.app"]
    out["dnd"] = run([str(NOTIFYCTL), "dnd", "status"]).strip() == "true"
    out["count"] = run([str(NOTIFYCTL), "count"]).strip()
    out["owner"] = run([str(NOTIFYCTL), "owner"]).strip()
    return out


# ---- Startup and services -----------------------------------------------------------------
UNITS = [  # the user units this desktop runs (install-config.sh USER_UNITS + the audio stack)
    ("waybar.service", "The bar"),
    ("quickshell.service", "Own panels and apps (this app too)"),
    ("swaync.service", "Notifications, when Quickshell does not show them"),
    ("hypridle.service", "Idle: dim, lock, screen off, sleep"),
    ("hyprpaper.service", "Wallpaper"),
    ("hyprsunset.service", "Night light schedule"),
    ("cliphist.service", "Clipboard history"),
    ("hyprpolkitagent.service", "Password prompt for root actions"),
    ("gnome-keyring-daemon.socket", "Saved passwords for apps"),
    ("sysup-check.timer", "Counts waiting updates"),
    ("pipewire.service", "Sound and video server"),
    ("wireplumber.service", "Sound device manager"),
    ("pipewire-pulse.service", "Sound for PulseAudio apps"),
    ("xdg-desktop-portal.service", "File pickers, screen sharing for apps"),
    ("xdg-desktop-portal-hyprland.service", "Screen sharing backend"),
]


def desktop_field(path, field):
    try:
        for line in open(path, encoding="utf-8", errors="replace"):
            if line.startswith(field + "="):
                return line.split("=", 1)[1].strip()
    except OSError:
        pass
    return ""


def startup(data):
    units = []
    for unit, what in UNITS:
        show = dict(l.split("=", 1) for l in lines(
            ["systemctl", "--user", "show", unit, "-p", "ActiveState,SubState,UnitFileState,LoadState"]) if "=" in l)
        if show.get("LoadState") != "loaded":
            continue
        units.append({"unit": unit, "what": what, "active": show.get("ActiveState", ""),
                      "sub": show.get("SubState", ""), "enabled": show.get("UnitFileState", "")})
    failed = [l.split()[0] for l in lines(["systemctl", "--user", "--failed", "--no-legend", "--plain"])]
    # XDG autostart: /etc/xdg/autostart and ~/.config/autostart (a file of the
    # same name in ~ wins; Hidden=true there switches a system entry off).
    auto, user_dir = {}, HOME / ".config/autostart"
    for d in ("/etc/xdg/autostart", str(user_dir)):
        for path in sorted(glob.glob(d + "/*.desktop")):
            name = os.path.basename(path)
            entry = auto.setdefault(name, {"file": name, "system": d.startswith("/etc")})
            entry["name"] = desktop_field(path, "Name") or entry.get("name", name)
            entry["exec"] = desktop_field(path, "Exec") or entry.get("exec", "")
            entry["enabled"] = desktop_field(path, "Hidden").lower() != "true"
            only = desktop_field(path, "OnlyShowIn")
            entry["note"] = f"only in {only.rstrip(';')}" if only else ""
    return {"units": units, "failed": failed, "autostart": sorted(auto.values(), key=lambda a: a["name"].lower())}


# ---- Login screen -----------------------------------------------------------------------
def login(data):
    pictures = run(["xdg-user-dir", "PICTURES"]).strip() or str(HOME / "Pictures")
    folder = pictures + "/Live_wallpapers"
    exts = (".png", ".jpg", ".jpeg", ".webp", ".mp4", ".webm", ".mkv", ".mov", ".m4v")
    files = sorted(f for f in glob.glob(folder + "/*") + glob.glob(pictures + "/Wallpapers/*") if f.lower().endswith(exts))
    conf = {}
    try:
        for line in (REPO / "modules/login/backgrounds.conf").read_text().splitlines():
            parts = line.split()
            if parts and not line.startswith("#"):
                conf[parts[0]] = dict(p.split("=", 1) for p in parts[1:] if "=" in p)
    except OSError:
        pass
    current = {}
    try:
        text = open("/usr/share/sddm/themes/arch-build/theme.conf").read()
        m = re.search(r"Generated by login-theme from (.+?)\. ", text)
        current = dict(re.findall(r"^(\w+)=(.*)$", text, re.M))
        current["source"] = m.group(1) if m else ""
    except OSError:
        pass
    active = ""
    for path in sorted(glob.glob("/etc/sddm.conf.d/*.conf")) + ["/etc/sddm.conf"]:
        active = desktop_field(path, "Current") or active
    return {"files": files, "folder": folder, "conf": str(REPO / "modules/login/backgrounds.conf"), "perFile": conf, "current": current, "sddmTheme": active,
            "themes": [l.split()[0] for l in lines([str(BIN / "themectl"), "list"])]}


# ---- Regional -----------------------------------------------------------------------------
def regional(data):
    td = dict(l.split("=", 1) for l in lines(["timedatectl", "show"]) if "=" in l)
    locale = {}
    for part in run(["localectl", "status"]).split("\n"):
        for m in re.finditer(r"(LANG|LC_[A-Z]+)=(\S+)", part):
            locale[m.group(1)] = m.group(2)
    available = [l for l in lines(["locale", "-a"]) if re.search(r"utf-?8$", l, re.I)]
    return {"timezone": td.get("Timezone", ""), "ntp": td.get("NTP") == "yes",
            "synced": td.get("NTPSynchronized") == "yes", "localRtc": td.get("LocalRTC") == "yes",
            "timezones": lines(["timedatectl", "list-timezones"]),
            "locale": locale, "locales": available,
            "session": {k: os.environ.get(k, "") for k in ("LANG", "LC_TIME")}}


# ---- Updates ------------------------------------------------------------------------------
def updates(data):
    out = values(data, ["updates.interval"])
    try:
        out["status"] = json.loads((HOME / ".cache/sysup/status.json").read_text())
        out["checked"] = int(os.path.getmtime(HOME / ".cache/sysup/status.json"))
    except (OSError, ValueError):
        out["status"], out["checked"] = {}, 0
    t = dict(l.split("=", 1) for l in lines(["systemctl", "--user", "show", "sysup-check.timer", "-p",
                                             "ActiveState,NextElapseUSecMonotonic,LastTriggerUSec"]) if "=" in l)
    out["timer"] = t
    last = ""
    try:
        with open("/var/log/pacman.log", "rb") as f:
            f.seek(max(0, os.path.getsize("/var/log/pacman.log") - 400_000))
            for line in f.read().decode("utf-8", "replace").splitlines():
                if "starting full system upgrade" in line:
                    last = line[1:17].replace("T", " ")
    except OSError:
        pass
    out["lastUpgrade"] = last
    out["snapper"] = shutil.which("snapper") is not None
    out["snapperConfig"] = os.path.exists("/etc/snapper/configs/root")
    out["rootFs"] = run(["findmnt", "-no", "FSTYPE", "/"]).strip()
    out["packages"] = len(lines(["pacman", "-Qq"]))
    out["files"] = {"paru": str(REPO / "modules/updates/paru/paru.conf")}
    return out


# ---- Accessibility --------------------------------------------------------------------------
def accessibility(data):
    return values(data, ["look.cursor_size", "look.text_scale", "look.font_size", "kitty.font_size",
                         "hypr.animations.enabled", "hypr.cursor.zoom_factor", "hypr.cursor.inactive_timeout",
                         "hypr.decoration.dim_inactive", "hypr.decoration.dim_strength",
                         "hypr.general.border_size", "hypr.input.repeat_delay", "hypr.input.repeat_rate",
                         "hypr.input.follow_mouse", "notify.timeout"])


# ---- About ------------------------------------------------------------------------------
def about(data):
    def read(path):
        try:
            return open(path).read().strip()
        except OSError:
            return ""
    os_name = re.search(r'^PRETTY_NAME="?([^"\n]*)', read("/etc/os-release"), re.M)
    cpu = re.search(r"model name\s*:\s*(.*)", read("/proc/cpuinfo"))
    mem = dict(re.findall(r"^(\w+):\s+(\d+)", read("/proc/meminfo"), re.M))
    # lspci (pciutils) is used when it is there; without it the row is simply left out.
    gpus = [re.sub(r"^.*?: ", "", l) for l in lines(["lspci"]) if re.search(r"VGA|3D|Display", l)]
    disks = []
    for line in lines(["df", "-B1", "--output=target,fstype,size,used,avail", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs"])[1:]:
        p = line.split()
        if len(p) == 5 and not p[0].startswith(("/run", "/dev", "/sys")):
            disks.append({"mount": p[0], "fs": p[1], "size": int(p[2]), "used": int(p[3]), "free": int(p[4])})
    seen, unique = set(), []
    for d in disks:                                   # btrfs subvolumes share one disk: show it once
        if (d["size"], d["used"]) not in seen or d["fs"] != "btrfs":
            unique.append(d)
        seen.add((d["size"], d["used"]))
    def version(cmd, pattern=r"(\d+\.\d+(\.\d+)?)"):
        m = re.search(pattern, run(cmd))
        return m.group(1) if m else ""
    return {
        "os": os_name.group(1) if os_name else "Arch Linux",
        "kernel": os.uname().release,
        "host": os.uname().nodename,
        "machine": " ".join(x for x in (read("/sys/class/dmi/id/sys_vendor"), read("/sys/class/dmi/id/product_name")) if x),
        "cpu": cpu.group(1) if cpu else "", "cores": os.cpu_count(),
        "memTotal": int(mem.get("MemTotal", 0)) * 1024, "memFree": int(mem.get("MemAvailable", 0)) * 1024,
        "gpus": gpus, "disks": unique,
        "uptime": int(float(read("/proc/uptime").split()[0])) if read("/proc/uptime") else 0,
        "versions": {"Hyprland": version(["hyprctl", "version"], r"Hyprland (\S+)"),
                     "Quickshell": version(["qs", "--version"]),
                     "Waybar": version(["waybar", "--version"]),
                     "swaync": version(["swaync", "--version"]),
                     "kitty": version(["kitty", "--version"]),
                     "PipeWire": version(["pipewire", "--version"]),
                     "Qt": version(["qmake6", "--version"], r"Qt version (\S+)") or version(["qtpaths6", "--qt-version"])},
        "packages": len(lines(["pacman", "-Qq"])),
        "repo": str(REPO), "settings": str(OVERRIDES.parent),
        "changed": len(data),
    }


PAGES = {
    "display": display, "appearance": appearance, "windows": windows, "input": input_page,
    "shortcuts": shortcuts, "power": power, "notifications": notifications,
    "apps": lambda data: defapps.page(data), "startup": startup, "login": login,
    "regional": regional, "updates": updates, "accessibility": accessibility, "about": about,
    # Sound and Network read Quickshell's own services; they need nothing from here.
    "sound": lambda data: {}, "network": lambda data: {},
}


def page(name):
    return PAGES[name](load())

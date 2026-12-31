"""The saved choices and the list of keys.

settings.json holds only what was changed in the app: {"key": value}. A key
that is not in the file means "the repo's default". Keys:

  hypr.<section>.<option>   any Hyprland option (hyprctl getoption knows them)
  monitor.<output>          one screen: mode, position, scale, rotation...
  everything else           listed in KEYS below, with its type and limits
"""
import json
import os
import re
import subprocess
from pathlib import Path

HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "arch-build"
STORE = CONFIG / "settings.json"
OVERRIDES = CONFIG / "overrides"
REPO = Path(__file__).resolve().parents[3]          # .../Arch_Build
# Private runtime folder (pending "Keep?" trials live here). Never /tmp: anyone
# can write there, and a planted trial file would be applied.
RUNTIME = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}")
BIN = HOME / ".local/bin"
NOTIFYCTL = REPO / "config/quickshell/apps/Notifications/notifyctl"

# "Never" for an idle step: hypridle has no off switch per step, so the
# step gets a timeout nobody reaches (about three years).
NEVER = 100_000_000


class Bad(Exception):
    """A key or value the store refuses (shown to the user as one line)."""


def spec(kind, default, lo=None, hi=None, choices=None, pattern=None, help=""):
    return {"type": kind, "default": default, "min": lo, "max": hi,
            "choices": choices, "pattern": pattern, "help": help}


NAME = r"[A-Za-z0-9][A-Za-z0-9 ._+-]*"             # theme / font names
TIME = r"([01]?\d|2[0-3]):[0-5]\d"

# Every key that is not a Hyprland option or a monitor. "default" is the
# value the repo's own config gives (shown when nothing was changed).
KEYS = {
    # --- idle timeline (modules/lock/hypridle.conf), seconds; 0 = never
    "idle.dim":        spec("int", 150,  0, 7200, help="dim the screen after (s); 0 = never"),
    "idle.lock":       spec("int", 300,  30, 3600, help="lock after (s)"),
    "idle.screen_off": spec("int", 330,  0, 7200, help="screen off after (s); 0 = never"),
    "idle.suspend":    spec("int", 1800, 0, 14400, help="sleep after (s); 0 = never"),
    "idle.grace":      spec("int", 10,   0, 60, help="seconds after the idle lock in which input unlocks without password"),
    # The same steps while a laptop runs on battery (the lock time is shared).
    "idle.battery_dim":        spec("int", 90,  0, 7200, help="on battery: dim the screen after (s); 0 = never"),
    "idle.battery_screen_off": spec("int", 330, 0, 7200, help="on battery: screen off after (s); 0 = never"),
    "idle.battery_suspend":    spec("int", 900, 0, 14400, help="on battery: sleep after (s); 0 = never"),
    "idle.sleep_mode": spec("str", "suspend", choices=["suspend", "suspend-then-hibernate", "hibernate"],
                            help="how the idle sleep step sleeps"),
    # --- laptop power (modules/power/powerctl; the profile itself is set by modectl)
    "power.auto_profile":    spec("bool", True, help="power profile follows the charger (in Normal mode)"),
    "power.profile_ac":      spec("str", "balanced", choices=["balanced", "performance"], help="Normal mode, plugged in"),
    "power.profile_battery": spec("str", "power-saver", choices=["power-saver", "balanced"], help="Normal mode, on battery"),
    "power.low":             spec("int", 15, 5, 50, help="battery % for the 'low' notification"),
    "power.critical":        spec("int", 5, 2, 25, help="battery % for the 'critical' notification and action"),
    "power.critical_action": spec("str", "suspend", choices=["none", "suspend", "hibernate", "poweroff"],
                                  help="what happens 30 s after the critical notification"),
    "power.saver_at":        spec("int", 0, 0, 50, help="battery % at which Battery saver switches itself on; 0 = never"),
    # --- night light (modules/night-light/hyprsunset.conf)
    "night.warm":  spec("int", 4500, 1500, 6000, help="evening colour temperature (K)"),
    "night.start": spec("str", "20:00", pattern=TIME, help="night light on at (HH:MM)"),
    "night.end":   spec("str", "7:00", pattern=TIME, help="night light off at (HH:MM)"),
    # --- notifications (modules/notifications/swaync/config.json; the same options
    # for Quickshell's own, which reads overrides/notifications.json)
    "notify.app": spec("str", "quickshell", choices=["swaync", "quickshell"],
                       help="which program shows notifications (settingsctl notifications ...)"),
    "notify.positionX": spec("str", "right", choices=["left", "center", "right"]),
    "notify.positionY": spec("str", "bottom", choices=["top", "center", "bottom"]),
    "notify.control-center-positionY": spec("str", "top", choices=["top", "bottom"]),
    "notify.timeout":          spec("int", 10, 1, 120, help="seconds a normal popup stays"),
    "notify.timeout-low":      spec("int", 5, 1, 120),
    "notify.timeout-critical": spec("int", 0, 0, 600, help="0 = until dismissed"),
    "notify.notification-window-width": spec("int", 500, 250, 900),
    "notify.control-center-width":      spec("int", 500, 300, 900),
    "notify.notification-grouping":     spec("bool", True),
    "notify.notification-2fa-action":   spec("bool", True),
    "notify.layer": spec("str", "top", choices=["top", "overlay"], help="overlay = popups also over fullscreen"),
    # --- look (modules/theme: themectl look / reload)
    "look.cursor_theme": spec("str", "Breeze_Light", pattern=NAME),
    "look.cursor_size":  spec("int", 25, 16, 96),
    "look.font_family":  spec("str", "Noto Sans", pattern=NAME),
    "look.font_size":    spec("int", 10, 6, 24),
    "look.icons_dark":   spec("str", "breeze-dark", pattern=NAME),
    "look.icons_light":  spec("str", "breeze", pattern=NAME),
    "look.wallpaper_mode": spec("str", "dark", choices=["dark", "light"],
                                help="light or dark colours for the theme made from the wallpaper"),
    "look.text_scale":   spec("float", 1.0, 0.8, 2.0, help="GTK text scaling factor"),
    "look.wallpaper_color": spec("int", 0, 0, 3, help="which of the wallpaper's main colours the theme is built on (0 = most dominant)"),
    # --- animations (config/hypr/looknfeel.lua: the hl.animation lines)
    "anim.window_style": spec("str", "slide", choices=["slide", "popin", "gnomed"], help="how windows open and close"),
    "anim.window_speed": spec("float", 2.0, 0.5, 10.0, help="open / close duration, in tenths of a second"),
    "anim.border_spin":  spec("int", 6, 0, 30, help="seconds per turn of the border gradient; 0 = still"),
    "anim.border_rest":  spec("float", 3.0, 0, 30, help="seconds until the window borders fade away after a focus change; 0 = always visible"),
    "anim.scratchpad":   spec("str", "slidevert", choices=["slidevert", "fade"], help="how the scratchpad and drop-down terminal appear"),
    # --- kitty (config/kitty/kitty.conf)
    "kitty.font_size": spec("float", 11.0, 6, 30),
    "kitty.opacity":   spec("float", 1.0, 0.3, 1.0),
    # --- bar (config/waybar/defaults.jsonc; the Quickshell bar reads overrides/bar.json)
    "bar.position": spec("str", "top", choices=["top", "bottom"]),
    "bar.height":   spec("int", 30, 20, 60),
    # Which program draws the bar. The Quickshell bar is the default, Waybar
    # the fallback (it starts by itself when the Quickshell bar doesn't
    # answer); switch with `settingsctl bar quickshell | waybar` (live.bar_app).
    "bar.app":      spec("str", "quickshell", choices=["waybar", "quickshell"],
                         help="which program draws the bar (settingsctl bar ...)"),
    # --- power menu (modules/power-menu): entries to leave out, "|" between them
    "powermenu.hide": spec("str", "", pattern=r"((Lock|Sleep|Hibernate|Log out|Reboot|Shut down)(\|(Lock|Sleep|Hibernate|Log out|Reboot|Shut down))*)?"),
    # --- drop-down terminal (config/hypr/windows.lua): height, % of the screen
    "dropdown.height": spec("int", 45, 20, 100),
    # --- updates (modules/updates/sysup-check.timer): hours between checks
    "updates.interval": spec("int", 3, 1, 48),
}

HYPR_KEY = re.compile(r"^hypr\.([a-z_]+(\.[a-z_0-9]+){1,3})$")
MONITOR_KEY = re.compile(r"^monitor\.([A-Za-z0-9_-]+)$")
APPS_KEY = re.compile(r"^apps\.([a-z0-9.+-]+/[A-Za-z0-9.+_-]+)$")
# Text allowed in a Hyprland string option (layouts, variants, xkb options).
HYPR_STR = re.compile(r"^[A-Za-z0-9 _,:.+()-]*$")

# Changes that can lock you out (no picture, a keyboard that types something
# else, a pointer that hardly moves): the app applies them on trial and asks
# "keep?" with a countdown (trial.py). All of them are Hyprland's.
CONFIRM_KEYS = {"hypr.input.kb_layout", "hypr.input.kb_variant", "hypr.input.kb_options",
                "hypr.input.sensitivity", "hypr.input.accel_profile", "hypr.input.left_handed"}


def needs_confirm(key):
    return key in CONFIRM_KEYS or bool(MONITOR_KEY.match(key))


def notify_app(data):
    """The program that shows notifications: the choice, else the one in use (a
    reset must never switch it), else swaync (never chosen on this machine)."""
    if "notify.app" in data:
        return data["notify.app"]
    try:
        app = json.loads((OVERRIDES / "notifications.json").read_text()).get("app")
    except (OSError, ValueError, AttributeError):
        app = None
    return app if app in KEYS["notify.app"]["choices"] else "swaync"


def load():
    try:
        return json.loads(STORE.read_text())
    except FileNotFoundError:
        return {}
    except json.JSONDecodeError as e:
        raise Bad(f"{STORE} is not valid JSON ({e}); fix or delete it")


def save(data):
    """Write settings.json in one step (never a half-written file)."""
    CONFIG.mkdir(parents=True, exist_ok=True)
    tmp = STORE.with_suffix(".json.new")
    tmp.write_text(json.dumps(data, indent=2, sort_keys=True, ensure_ascii=False) + "\n")
    tmp.replace(STORE)


def run(cmd, timeout=5):
    """Run a command, return its output ("" when it fails or is missing)."""
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def parse(text):
    """A command-line value: JSON when it parses (40, true, "x"), else text."""
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        return text


# ---- Hyprland options -----------------------------------------------------------
def hypr_option(key):
    """'hypr.input.repeat_rate' -> 'input:repeat_rate'"""
    return key[5:].replace(".", ":")


def hypr_read(options):
    """Current values of Hyprland options: {option: value}. Unknown ones are left out."""
    if not options:
        return {}
    out = run(["hyprctl", "--batch", " ; ".join("j/getoption " + o for o in options)])
    values = {}
    # The batch answer is one JSON object per option, with blank lines between.
    for chunk in re.findall(r"\{[^{}]*\}", out):
        try:
            o = json.loads(chunk)
        except json.JSONDecodeError:
            continue
        for kind in ("int", "float", "bool", "str", "css"):
            if kind in o:
                v = o[kind]
                if kind == "css":                   # gaps: "5 5 5 5" -> 5
                    v = int(str(v).split()[0])
                elif kind == "float":
                    v = round(v, 3)
                values[o["option"]] = v
    return values


def check(key, value):
    """Return the value in its right type, or raise Bad."""
    if key in KEYS:
        s = KEYS[key]
        kind = s["type"]
        if kind == "bool":
            if not isinstance(value, bool):
                raise Bad(f"{key}: true or false")
        elif kind in ("int", "float"):
            if isinstance(value, bool) or not isinstance(value, (int, float)):
                raise Bad(f"{key}: a number")
            value = int(round(value)) if kind == "int" else round(float(value), 3)
            if s["min"] is not None and not s["min"] <= value <= s["max"]:
                # 0 = "never" is allowed where the minimum says so
                raise Bad(f"{key}: between {s['min']} and {s['max']}")
        else:
            value = str(value)
            if s["choices"] and value not in s["choices"]:
                raise Bad(f"{key}: one of {', '.join(s['choices'])}")
            if s["pattern"] and not re.fullmatch(s["pattern"], value):
                raise Bad(f"{key}: not a valid value: {value!r}")
        return value
    if HYPR_KEY.match(key):
        opt = hypr_option(key)
        now = hypr_read([opt])
        if opt not in now:
            raise Bad(f"{key}: Hyprland has no option '{opt}' (or Hyprland is not running)")
        cur = now[opt]
        if isinstance(cur, bool):
            if not isinstance(value, bool):
                raise Bad(f"{key}: true or false")
        elif isinstance(cur, (int, float)):
            if isinstance(value, bool) or not isinstance(value, (int, float)):
                raise Bad(f"{key}: a number")
            if isinstance(cur, int) and not opt.startswith("general:gaps"):
                value = int(round(value))
            if abs(value) > 100000:
                raise Bad(f"{key}: out of range")
        else:
            value = str(value)
            if not HYPR_STR.match(value) or len(value) > 200:
                raise Bad(f"{key}: only letters, digits, space and _ , : . + ( ) - are allowed")
        return value
    if MONITOR_KEY.match(key):
        from . import monitors
        return monitors.check(value)
    if APPS_KEY.match(key):
        value = str(value)
        if not re.fullmatch(r"[A-Za-z0-9._-]+\.desktop", value):
            raise Bad(f"{key}: an app's .desktop file name")
        return value
    raise Bad(f"unknown key: {key} (see: settingsctl keys)")


def effective(key, data=None):
    """The value now in effect: the saved one, else the default / live one."""
    data = load() if data is None else data
    if HYPR_KEY.match(key):
        return hypr_read([hypr_option(key)]).get(hypr_option(key), data.get(key))
    if key in data:
        return data[key]
    if key in KEYS:
        return KEYS[key]["default"]
    return None

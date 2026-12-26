"""The command line of settingsctl (see the help text in ../settingsctl)."""
import json
import shutil
import sys

from . import autostart, defapps, generate, live, monitors, pages, projector, store, system, trial
from .store import Bad


def show(value):
    print(json.dumps(value, ensure_ascii=False) if isinstance(value, (dict, list, bool)) else value)


def cmd_set(key, text):
    data = store.load()
    data[key] = store.check(key, store.parse(text))
    store.save(data)
    generate.all_files(data)
    live.apply(key, data)


def cmd_unset(key):
    data = store.load()
    if key not in data:
        return
    del data[key]
    store.save(data)
    generate.all_files(data)
    live.apply(key, data)


def cmd_reset(args):
    data = store.load()
    if "--yes" not in args:
        answer = input(f"Forget all {len(data)} changed settings and go back to the repo's defaults? [y/N] ")
        if not answer.lower().startswith("y"):
            return
    store.save({})
    generate.all_files({})
    live.apply_all({})
    for key in data:
        if key.startswith("apps."):
            defapps.apply_one(key[5:], None)


def cmd_keys():
    for key, s in store.KEYS.items():
        allowed = "|".join(s["choices"]) if s["choices"] else \
            (f"{s['min']}..{s['max']}" if s["min"] is not None else s["type"])
        print(f"{key:36} {allowed:28} default {s['default']!r:10} {s['help']}")
    print("hypr.<section>.<option>              any Hyprland option, e.g. hypr.general.gaps_in, hypr.input.repeat_rate")
    print("monitor.<output>                     {\"mode\": \"1920x1080@60\", \"x\": 0, \"y\": 0, \"scale\": 1, \"transform\": 0}")
    print("apps.<mime/type>                     an app's .desktop file (or: settingsctl apps <category> <app>)")


def cmd_change(text):
    """Several keys at once: {"key": value, "key2": null (= default)}. What the
    app's Apply button calls. Everything is checked first; nothing changes
    when one value is refused. Keys that can lock you out are only tried
    (trial.py). Prints {"confirm": seconds, "keys": [...]} (0 = nothing to confirm)."""
    changes = json.loads(text)
    if not isinstance(changes, dict):
        raise Bad("change: a JSON object {\"key\": value, ...}; null = back to the default")
    if trial.pending():
        raise Bad("change: a change is still waiting for 'keep' or 'revert'")
    clean = {k: (None if v is None else store.check(k, v)) for k, v in changes.items()}
    data = store.load()
    clean = {k: v for k, v in clean.items() if v is not None or k in data}
    # A screen whose saved setting is forgotten (None) goes back to its config
    # rule, i.e. it is switched on: counted as {} (on), so "laptop only" <->
    # "external only" isn't refused as "every screen off".
    if any(store.MONITOR_KEY.match(k) for k in clean) and monitors.touch_mode():
        raise Bad("Leave touch mode first: its bigger scale would be saved for good")
    monitors.check_layout_off({k[8:]: (v or {}) for k, v in clean.items() if store.MONITOR_KEY.match(k)})
    safe = {k: v for k, v in clean.items() if not store.needs_confirm(k)}
    risky = {k: v for k, v in clean.items() if store.needs_confirm(k)}
    if safe:
        data = trial.merged(data, safe)
        store.save(data)
        generate.all_files(data)
        live.apply_many(list(safe), data)
    seconds = trial.start(risky, data) if risky else 0
    print(json.dumps({"confirm": seconds, "keys": sorted(risky)}))


def cmd_keep():
    data = trial.keep(store.load())
    if data is None:
        raise Bad("keep: nothing is being tried (it was already reverted?)")
    store.save(data)
    generate.all_files(data)


def cmd_revert(args):
    if len(args) == 2 and args[0] == "--if":       # the timer: only when that trial is still on
        trial.revert(args[1])
    else:
        trial.revert()


def cmd_monitor(args):
    what = args[0] if args else ""
    if what == "try" and len(args) == 2:
        layout = json.loads(args[1])
        if not isinstance(layout, dict):
            raise Bad("monitor try: a JSON object {\"<output>\": {...}, ...}")
        cmd_change(json.dumps({"monitor." + name: v for name, v in layout.items()}))
    elif what == "keep":
        cmd_keep()
    elif what == "revert":
        cmd_revert([])
    elif what == "forget" and len(args) == 2:      # back to the repo / local.lua rule for one screen
        cmd_unset("monitor." + args[1])
    else:
        raise Bad("usage: settingsctl monitor try '<json>' | keep | revert | forget <output>")


def saved_screens(data):
    return {k[8:]: v for k, v in data.items() if store.MONITOR_KEY.match(k)}


def cmd_projector(args):
    """The projector menu's choices (projector.py). A layout is tried like
    any screen change: prints {"confirm": seconds, "keys": [...]}."""
    what = args[0] if args else "menu"
    if what == "status":
        print(json.dumps(projector.status(), ensure_ascii=False))
    elif what == "menu":
        if projector.open_menu():                  # Quickshell shows it
            return
        choice = projector.rofi_choice()
        if choice == "settings":
            import subprocess
            subprocess.Popen(["uwsm", "app", "--", "nwg-displays"], start_new_session=True)
        elif choice:
            changes = projector.layout(choice, projector.screens(), saved_screens(store.load()))
            if changes:
                cmd_change(json.dumps({"monitor." + n: v for n, v in changes.items()}))
                if projector.rofi_keep(trial.REVERT_AFTER):
                    cmd_keep()
                else:
                    cmd_revert([])
    elif what in projector.MODES and len(args) == 1:
        changes = projector.layout(what, projector.screens(), saved_screens(store.load()))
        if changes:
            cmd_change(json.dumps({"monitor." + n: v for n, v in changes.items()}))
        else:
            print(json.dumps({"confirm": 0, "keys": []}))      # the screens are like that already
    else:
        raise Bad("usage: settingsctl projector [status | " + " | ".join(projector.MODES) + "]")


def cmd_bar(args):
    """settingsctl bar [status | waybar | quickshell]: which program draws the
    bar (live.bar_app). The Quickshell bar is the default ("quickshell" forgets
    the choice); "waybar" is saved as a choice of its own."""
    what = args[0] if args else "status"
    data = store.load()
    if what == "status" and len(args) <= 1:
        print(live.bar_status(data))
        return
    if what not in ("waybar", "quickshell") or len(args) != 1:
        raise Bad("usage: settingsctl bar [status | waybar | quickshell]")
    if what == "quickshell" and not shutil.which("qs"):
        raise Bad("Quickshell (qs) is not installed: staying with Waybar")
    if what == "quickshell":
        data.pop("bar.app", None)                    # the default
    else:
        data["bar.app"] = "waybar"
    store.save(data)
    generate.all_files(data)
    if not live.bar_app(data):
        # Never leave a choice that shows no bar: back to Waybar, and say why.
        data["bar.app"] = "waybar"
        store.save(data)
        generate.all_files(data)
        live.bar_app(data)
        raise Bad("the Quickshell bar did not come up within 8 s (see `qs log`): back to Waybar")
    print(live.bar_status(data))


def cmd_notifications(args):
    """settingsctl notifications [status | swaync | quickshell]: which program
    shows them (live.notify_app)."""
    what = args[0] if args else "status"
    data = store.load()
    if what == "status" and len(args) <= 1:
        print(live.notify_status(data))
        return
    if what not in ("swaync", "quickshell") or len(args) != 1:
        raise Bad("usage: settingsctl notifications [status | swaync | quickshell]")
    if what == "quickshell" and not shutil.which("qs"):
        raise Bad("Quickshell (qs) is not installed: staying with swaync")
    data["notify.app"] = what
    store.save(data)
    generate.all_files(data)
    if not live.notify_app(data):
        data["notify.app"] = "swaync"
        store.save(data)
        generate.all_files(data)
        raise Bad("Quickshell did not take the notifications within 8 s (see `qs log`): back to swaync")
    print(live.notify_status(data) if what == "quickshell" else "swaync shows the notifications in a moment; Quickshell restarts (its panels close)")


def cmd_apps(args):
    data = store.load()
    if len(args) == 2 and args[0] == "unset":
        defapps.unset_default(data, args[1])
    elif len(args) == 2:
        defapps.set_default(data, args[0], args[1])
    else:
        raise Bad("usage: settingsctl apps <category|mime/type> <app.desktop> | apps unset <category|mime/type>")
    store.save(data)
    generate.all_files(data)


def main(args):
    cmd, rest = (args[0], args[1:]) if args else ("", [])
    try:
        if cmd == "get" and len(rest) == 1:
            show(store.effective(rest[0]))
        elif cmd == "set" and len(rest) == 2:
            cmd_set(*rest)
        elif cmd == "unset" and len(rest) == 1:
            cmd_unset(rest[0])
        elif cmd == "list":
            for key, value in sorted(store.load().items()):
                print(f"{key} = {json.dumps(value, ensure_ascii=False)}")
        elif cmd == "keys":
            cmd_keys()
        elif cmd == "apply":
            data = store.load()
            # --fresh: the installer found nothing of ours here. Checked again: a
            # machine with any settings or generated files never gets a new choice.
            fresh = "--fresh" in rest and not data and not (store.OVERRIDES / "bar.json").exists()
            generate.all_files(data, fresh=fresh)
            if "--files-only" not in rest:
                live.apply_all(data)
        elif cmd == "reset":
            cmd_reset(rest)
        elif cmd == "page" and len(rest) == 1 and rest[0] in pages.PAGES:
            print(json.dumps(pages.page(rest[0]), ensure_ascii=False))
        elif cmd == "change" and len(rest) == 1:
            cmd_change(rest[0])
        elif cmd == "keep":
            cmd_keep()
        elif cmd == "revert":
            cmd_revert(rest)
        elif cmd == "pending":
            p = trial.pending()
            print(json.dumps({"left": p["left"], "keys": sorted(p["changes"])} if p else {"left": 0, "keys": []}))
        elif cmd == "monitor":
            cmd_monitor(rest)
        elif cmd == "projector":
            cmd_projector(rest)
        elif cmd == "hotplug" and len(rest) == 2:
            projector.hotplug(rest[0], rest[1], saved_screens(store.load()))
        elif cmd == "system" and len(rest) == 2:
            system.set_option(*rest)
        elif cmd == "autostart" and len(rest) == 2 and rest[1] in ("on", "off"):
            autostart.switch(rest[0], rest[1] == "on")
        elif cmd == "apps":
            cmd_apps(rest)
        elif cmd == "notifications":
            cmd_notifications(rest)
        elif cmd == "bar":
            cmd_bar(rest)
        else:
            import os
            text = open(os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "settingsctl")).read()
            print(text.split('"""')[1], file=sys.stderr)
            return 1
    except Bad as e:
        print(f"settingsctl: {e}", file=sys.stderr)
        return 2
    except json.JSONDecodeError as e:
        print(f"settingsctl: not valid JSON: {e}", file=sys.stderr)
        return 2
    return 0

"""Default applications: which app opens which kind of file.

xdg-mime writes ~/.config/mimeapps.list (a normal file on every machine).
The repo's modules/default-apps/defaults.list stays the shared default; a
choice made here is also kept in settings.json (apps.<type>), so the
installer's setup run does not put the repo default back.
"""
import configparser
import glob
import os
import re
import subprocess

from .store import Bad, HOME, REPO, run

APP_DIRS = [str(HOME / ".local/share/applications"), "/usr/share/applications",
            "/var/lib/flatpak/exports/share/applications"]
DEFAULTS = REPO / "modules/default-apps/defaults.list"

# The categories the app shows. "types": prefixes or exact types; a category
# covers every type of the repo list (plus the first, "main" one) that matches.
CATEGORIES = [
    ("browser",  "Web browser",    ["x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml"]),
    ("mail",     "Email links",    ["x-scheme-handler/mailto"]),
    ("files",    "File manager",   ["inode/directory"]),
    ("text",     "Text editor",    ["text/plain", "text/", "application/x-shellscript", "application/json", "application/xml", "application/toml", "application/yaml"]),
    ("pdf",      "PDF viewer",     ["application/pdf"]),
    ("images",   "Image viewer",   ["image/png", "image/"]),
    ("video",    "Video player",   ["video/mp4", "video/"]),
    ("audio",    "Music player",   ["audio/mpeg", "audio/"]),
    ("archives", "Archive tool",   ["application/zip", "application/x-tar", "application/x-7z-compressed", "application/gzip",
                                    "application/x-compressed-tar", "application/vnd.rar", "application/x-xz-compressed-tar",
                                    "application/x-bzip2-compressed-tar", "application/zstd", "application/x-zstd-compressed-tar"]),
]


def repo_defaults():
    """defaults.list as {type: app}."""
    out = {}
    for line in DEFAULTS.read_text().splitlines():
        parts = line.split()
        if len(parts) == 2 and not line.startswith("#"):
            out[parts[0]] = parts[1]
    return out


def installed_apps():
    """Every .desktop file: {id: {"name": ..., "types": set}} (first folder wins)."""
    apps = {}
    for d in APP_DIRS:
        for path in sorted(glob.glob(d + "/*.desktop")):
            app_id = os.path.basename(path)
            if app_id in apps:
                continue
            name, types, hidden, section = app_id, set(), False, ""
            try:
                for line in open(path, encoding="utf-8", errors="replace"):
                    line = line.strip()
                    if line.startswith("["):
                        section = line
                    elif section == "[Desktop Entry]":
                        if line.startswith("Name="):
                            name = line[5:]
                        elif line.startswith("MimeType="):
                            types = set(t for t in line[9:].split(";") if t)
                        elif line in ("NoDisplay=true", "Hidden=true") and not types:
                            hidden = True
            except OSError:
                continue
            if not hidden or types:
                apps[app_id] = {"name": name, "types": types}
    return apps


def current_defaults():
    """[Default Applications] of ~/.config/mimeapps.list as {type: app}."""
    cp = configparser.RawConfigParser(strict=False, delimiters=("=",))
    cp.optionxform = str
    try:
        cp.read(HOME / ".config/mimeapps.list")
        return {k: v.split(";")[0] for k, v in cp.items("Default Applications")}
    except (configparser.Error, OSError):
        return {}


def category_types(cat_id):
    for cid, _, patterns in CATEGORIES:
        if cid == cat_id:
            known = list(repo_defaults()) + list(current_defaults())
            types = [p for p in patterns if not p.endswith("/")]
            for t in known:
                if t in types:
                    continue
                if any(p.endswith("/") and t.startswith(p) for p in patterns) and t != "text/html":
                    types.append(t)
            return types
    return None


def candidates(mime, apps):
    """Apps that say they open this type, by name."""
    found = [{"id": a, "name": apps[a]["name"]} for a in apps if mime in apps[a]["types"]]
    return sorted(found, key=lambda a: a["name"].lower())


def targets(what):
    """A category id or a single type -> the list of types it means."""
    types = category_types(what)
    if types is None:
        if not re.fullmatch(r"[a-z0-9.+-]+/[A-Za-z0-9.+_-]+", what):
            raise Bad(f"apps: unknown category or type: {what}")
        types = [what]
    return types


def set_default(data, what, app):
    """Make `app` the default for a category or type. Changes `data` (the store)."""
    apps = installed_apps()
    if app not in apps:
        raise Bad(f"apps: no such app: {app}")
    types = targets(what)
    for t in types:
        data["apps." + t] = app
    subprocess.run(["xdg-mime", "default", app] + types, capture_output=True)


def unset_default(data, what):
    """Back to the repo's default for a category or type."""
    repo = repo_defaults()
    for t in targets(what):
        data.pop("apps." + t, None)
        if t in repo:
            subprocess.run(["xdg-mime", "default", repo[t], t], capture_output=True)


def apply_one(mime, app):
    """`settingsctl set apps.<type>`: one type; None = back to the repo default."""
    app = app or repo_defaults().get(mime)
    if app:
        subprocess.run(["xdg-mime", "default", app, mime], capture_output=True)


def apply_saved(data):
    now = current_defaults()
    for key, app in data.items():
        if key.startswith("apps.") and now.get(key[5:]) != app:
            subprocess.run(["xdg-mime", "default", app, key[5:]], capture_output=True)


def page(data):
    apps = installed_apps()
    now = current_defaults()
    repo = repo_defaults()

    def name(app):
        return apps.get(app, {}).get("name", app or "none")

    cats = []
    for cid, title, patterns in CATEGORIES:
        main = patterns[0]
        cur = now.get(main) or run(["xdg-mime", "query", "default", main]).strip()
        cats.append({"id": cid, "title": title, "type": main, "app": cur, "name": name(cur),
                     "changed": ("apps." + main) in data, "default": name(repo.get(main, "")),
                     "candidates": candidates(main, apps)})
    every = [{"type": t, "app": a, "name": name(a), "changed": ("apps." + t) in data,
              "candidates": candidates(t, apps)} for t, a in sorted(now.items())]
    return {"categories": cats, "all": every,
            "terminal": (HOME / ".config/xdg-terminals.list").read_text().split()[0]
            if (HOME / ".config/xdg-terminals.list").exists() else ""}

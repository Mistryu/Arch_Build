# Module: diagnose

`diagnose`: a read-only report that answers "what is missing, what won't
start?" after an install, an update, or when something on the desktop
doesn't react. Idea from pocket-dots (own code).

```bash
diagnose              # problems and warnings; one line per section that is fine
diagnose -v           # every single check
diagnose links disk   # only some sections
```

| Section | Checks |
|---|---|
| `session` | Hyprland answers; `hyprctl configerrors` is empty; the GPU renderer (warning for software rendering = `llvmpipe`, see `extras/vm-tweaks.md`); Wayland session started through uwsm |
| `units` | failed systemd units, system and user |
| `services` | every unit of `USER_UNITS` in `install-config.sh` (Waybar, swaync, hypridle, hyprpaper, hyprsunset, Quickshell, ...): exists, enabled, running; a polkit agent runs |
| `quickshell` | service runs, answers IPC, errors in its log (`qs log`) |
| `packages` | every entry of `packages.txt` against `pacman -Q` (and `flatpak info`), per stage; stages without an installer yet are only counted |
| `links` | every entry of `LINKS` in `install-config.sh`: linked to the repo, dead, replaced by a real file, missing; dead links in `~/.local/bin` and `~/.config/systemd/user` |
| `portals` | the three portal packages, the portal service on the session bus, `XDG_CURRENT_DESKTOP` |
| `disk` | `/`, `/home`, `/boot`, the runtime folder: warning from 85 % full, problem from 95 % |
| `keys` | no Hyprland shortcut is used twice; every shortcut is in `docs/shortcuts.md`, and none there that no longer exists |

Output: `✓` fine, `!` warning (worth knowing, not broken), `✗` problem, with
the command to look closer. Colours only on a terminal (`NO_COLOR=1` turns
them off). **Exit code:** 0 = no problems (warnings allowed), 1 = at least
one problem, 2 = wrong usage; so it can be used in scripts
(`diagnose || echo "look at the desktop"`).

| File | Linked to | What |
|---|---|---|
| `diagnose` | `~/.local/bin/diagnose` | the script |

**It changes nothing:** no sudo, no network, no writes. The lists (units,
links, packages) are read from `install-config.sh` and `packages.txt` as
text (the installer is never run), so a new module is checked as soon as it
is added there.

Name: `diagnose` is not taken in `/usr/bin` (checked 2026-11-15).

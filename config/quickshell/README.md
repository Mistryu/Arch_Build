# Quickshell (own panels and apps)

Quickshell draws desktop UI from QML files. Here it is used for **non-critical
parts only**, each with a fallback, because Quickshell is still alpha (its QML
API may change until 1.0; see `docs/update-notes.md`). The important parts
stay on the proven tools: Waybar, rofi, swaync, hyprlock.

| App | Opens with | Fallback without Quickshell |
|---|---|---|
| Theme menu (`apps/ThemeMenu/`) | SUPER+CTRL+SHIFT+SPACE (`qs ipc call themes toggle`) | `themectl list` / `themectl set <name>` |
| Cheat sheet (`apps/Cheatsheet/`) | SUPER+K (`qs ipc call cheatsheet toggle`) | read `docs/shortcuts.md` |

## Layout

| Path | What |
|---|---|
| `shell.qml` | entry point: loads every app |
| `Theme.qml` | colours of the active theme (`Theme.accent`, ...), from `~/.local/state/theme/current/quickshell.json` (modules/theme); `themectl` tells it to reload on every switch (`qs ipc call theme reload`) |
| `apps/<Name>/` | one folder per app; each has an `IpcHandler` so a Hyprland key can open it |
| `systemd/quickshell.service` | runs one Quickshell in the background (linked into `~/.config/systemd/user/`, enabled by `install-config.sh`) |

Keys for the apps are in `config/hypr/bindings.lua`, like all keys.

## Theme menu

A carousel: the chosen theme is a large card, its neighbours narrow slices.
Each card is a **live mini desktop** (`MiniDesktop.qml`) in that theme's
colours over the current wallpaper: bar, terminal, Neovim, a notification.
Nothing is a screenshot, so new themes and wallpapers show up by themselves.
"From wallpaper" previews the palette matugen would make from the current
wallpaper without applying it (`themectl menu-data`).

Keys: ← → (h l, mouse wheel) choose, Enter apply, Esc close; click the middle
card to apply, a side card to move to it, outside to close.

## Check / debug

```bash
systemctl --user status quickshell
qs log                          # this instance's log (warnings, QML errors)
qs ipc show                     # every app's IPC functions
systemctl --user restart quickshell   # after editing QML (it doesn't always reload by itself)
```

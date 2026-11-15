# Module: notifications (swaync)

| File | Linked to | What |
|---|---|---|
| `swaync/config.json` | `~/.config/swaync/` (folder link) | settings |

The fullscreen hook lives in `config/hypr/windows.lua`, the keys in
`config/hypr/bindings.lua`. Package: `swaync` (`@stage base`, its systemd
unit enabled by `install-base.sh`).

`swaync/config.json` is the package default
(`/etc/xdg/swaync/config.json`) with the changes below. swaync's JSON allows
**no comments**, so the notes live here. All options:
`/etc/xdg/swaync/configSchema.json`. Apply changes: `swaync-client -R`.
`style.css`: package default until the theme module.

## Changed from the default

| Option | Value | Default | Why |
|---|---|---|---|
| `positionY` | `bottom` | `top` | Popups and centre bottom right, away from the bar. |
| `layer` | `top` | `overlay` | Below fullscreen windows. Not enough on its own: Hyprland puts a popup that *appears* during fullscreen above it. |
| `notification-visibility` | removed | example rule | The package only ships an example entry there. |

## No popups over fullscreen

A hook in `config/hypr/windows.lua` adds a swaync **inhibitor** named
`fullscreen` while the focused window is fullscreen and removes it otherwise
(checked on every fullscreen and focus change). While inhibited, new
notifications skip the popup and go straight to the notification centre (the
Waybar bell still counts them). To see popups over fullscreen instead: delete
that hook and set `layer` back to `overlay`.
Check: `swaync-client -I` prints `true` while a fullscreen window is focused.

## Kept on purpose

- Timeouts: normal 10 s, low 5 s, critical until dismissed.
- `notification-2fa-action: true`: when a notification's text contains a
  code (3-8 digits, or `123 456` / `123-456`), it gets a `COPY "123456"`
  button. The code is copied like any normal copy, so it also lands in the
  clipboard history (cliphist keeps 15 entries and is wiped at every login).
- History lives in memory only: gone after logout.

## Keys (config/hypr/bindings.lua)

| Keys | Action |
|---|---|
| SUPER+comma | Dismiss newest |
| SUPER+SHIFT+comma | Dismiss all |
| SUPER+ALT+comma | Run newest notification's main action |
| SUPER+CTRL+comma | Notification centre (history, DND switch) |
| SUPER+CTRL+ALT+comma | Do not disturb on / off |

Waybar bell: left click = centre, right click = DND.

## Check / debug

```bash
systemctl --user status swaync
journalctl --user -u swaync -b      # "Parse error" = broken config.json
notify-send "Test" "Hello"
```

## Settings app

Position, timeouts and widths can be changed in the settings app
(Notifications page). swaync's JSON has no include, so `settingsctl`
(modules/settings) writes a full copy of `config.json` with the changes
merged in to `~/.config/arch-build/overrides/swaync.json`, and the drop-in
`swaync.service.d/settings-override.conf` (linked to
`~/.config/systemd/user/swaync.service.d`) starts swaync with that file
while it exists. Nothing changed there = this folder's `config.json`.
After editing `config.json` by hand while overrides exist: `settingsctl apply`.

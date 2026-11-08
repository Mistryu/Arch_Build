# Module: night-light

Warmer screen colours in the evening (hyprsunset), on a schedule plus a
manual on/off.

## Files

| File | Linked to | What |
|---|---|---|
| `hyprsunset.conf` | `~/.config/hypr/hyprsunset.conf`, via the relative link `config/hypr/hyprsunset.conf` | the schedule (hyprsunset has no option for another path) |
| `night-light` | `~/.local/bin/night-light` | toggle + Waybar status |

`hyprsunset.service` (ships with the package) is enabled by
`install-config.sh`. Package: `hyprsunset` (`@stage base`).
Key: **SUPER+CTRL+ALT+N** (`config/hypr/bindings.lua`). Waybar:
`custom/night-light` in the centre (`config/waybar/`).

## How it works

| Time | Profile |
|---|---|
| 07:00 | off (no colour change) |
| 20:00 | on: 4500 K (6000 K = neutral, lower = warmer) |

- On start, hyprsunset applies the profile for the current time.
- **Manual on/off** (key or click on the Waybar icon) lasts until the next
  scheduled switch; each profile resets manual changes (hyprsunset's design).
- **Waybar icon:** sun = off, moon = on; always visible, click toggles.
- hyprsunset can't report whether it's on (after "identity" it still reports
  the old temperature), so `night-light` keeps the state in
  `$XDG_RUNTIME_DIR/night-light`. The profiles update it through
  `on-switch`, the toggle updates it directly; both refresh Waybar with a
  signal (`RTMIN+9`).

## Ideas

- Follow **sunset/sunrise** instead of fixed times (needs the location and a
  small script that rewrites the profile times daily).
- Settings for the future settings menu: see `docs/settings-menu.md`.

## Check / debug

```bash
systemctl --user status hyprsunset
hyprctl hyprsunset temperature        # last set temperature
night-light status
```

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
  `$XDG_RUNTIME_DIR/night-light` when you switch by hand (refreshing Waybar
  with `RTMIN+9`). hyprsunset 0.4 has no hook for its scheduled switches, so
  that note only counts until the next 07:00 / 20:00 switch; after it the
  script follows the schedule again. Waybar asks every minute, so its icon is
  right at most a minute after a scheduled switch.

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

## Settings app

Warmth and the two times are variables at the top of `hyprsunset.conf`
(`$warm`, `$night_at`, `$day_at`); the settings app (Display > Night light;
`settingsctl set night.warm 4000`, modules/settings) redefines them in
`~/.config/arch-build/overrides/hyprsunset.conf`. `night-light` reads both
files, so the script and hyprsunset always agree. `night-light on` / `off`
switch it explicitly.

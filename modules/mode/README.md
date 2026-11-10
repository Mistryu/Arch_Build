# Module: mode

Normal / Performance mode: one switch for everything that costs GPU / CPU
time but only looks nice.

| | Normal | Performance |
|---|---|---|
| Animations (slide, fade, springy, rotating border) | on | off: windows appear instantly |
| Blur | on | off |
| Shadows (floating windows) | on | off |
| Power profile (power-profiles-daemon) | balanced | performance (if the machine has it) |

Use Performance for games, screen sharing, a slow moment. Do not disturb is
not touched (its own toggle: right-click the bell).

| File | Linked to | What |
|---|---|---|
| `modectl` | `~/.local/bin/modectl` | `toggle`, `normal`, `performance`, `get`, `status` (Waybar JSON) |

Switch: **SUPER+CTRL+P**, or click the gauge in the bar (`custom/mode`,
orange in Performance; it replaced Waybar's power-profile item).

How it works: `modectl performance` applies the settings live
(`hyprctl eval`) and writes them to `$XDG_RUNTIME_DIR/hypr-mode.lua`;
`config/hypr/looknfeel.lua` runs that file last on every reload, so a theme
switch keeps Performance. `modectl normal` deletes the file and reloads.
`$XDG_RUNTIME_DIR` is emptied at log out: **every session starts in Normal**.

Change what Performance does: `PERF_LUA` in `modectl`.

In the VM the power profile part is skipped (no "performance" profile
there); it is on the real-hardware list. Later ideas: Battery saver as a
third mode; switch automatically on unplug / plug-in (laptop).
Fallback: `powerprofilesctl set performance`, `hyprctl eval 'hl.config({ animations = { enabled = false } })'`.

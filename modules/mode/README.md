# Module: mode

Normal / Performance / Battery saver: one switch for everything that costs
GPU / CPU time but only looks nice, and for the power profile.

| | Normal | Performance | Battery saver |
|---|---|---|---|
| Animations (slide, fade, springy, rotating border) | on | off: windows appear instantly | off |
| Blur | on | off | off |
| Shadows (floating windows) | on | off | off |
| Power profile (power-profiles-daemon) | balanced; on a laptop by charger: balanced / power-saver (a setting) | performance (if the machine has it) | power-saver |

Use Performance for games, screen sharing, a slow moment. Do not disturb is
not touched (its own toggle: right-click the bell).

| File | Linked to | What |
|---|---|---|
| `modectl` | `~/.local/bin/modectl` | `toggle`, `toggle-saver`, `normal`, `performance`, `saver`, `power` (set the profile again), `get`, `status` (Waybar JSON) |

Switch: **SUPER+CTRL+P**, or click the gauge in the bar (`custom/mode`,
orange in Performance; it replaced Waybar's power-profile item). Battery
saver: right click on the gauge (it becomes a leaf), the switch in Settings >
Power & Lock, or by itself at a battery level (`power.saver_at`, off by
default; `modules/power`).

modectl is the **only** script that sets a power profile. For Normal mode it
asks `powerctl profile` (modules/power): "plugged in" or "on battery"
profile, by the settings `power.auto_profile`, `power.profile_ac`,
`power.profile_battery`. When the charger is plugged in or pulled, powerctl
calls `modectl power`, which sets the profile of the current mode again, so
your choice of Performance or Battery saver is kept.

How it works: `modectl performance` applies the settings live
(`hyprctl eval`) and writes them to `$XDG_RUNTIME_DIR/hypr-mode.lua`;
`config/hypr/looknfeel.lua` runs that file last on every reload, so a theme
switch keeps Performance. `modectl normal` deletes the file and reloads.
`$XDG_RUNTIME_DIR` is emptied at log out: **every session starts in Normal**.

Change what Performance does: `PERF_LUA` in `modectl`.

In the VM the "performance" profile is missing (skipped with a message);
balanced and power-saver work. The laptop checks are on the real-hardware
list.
Fallback: `powerprofilesctl set performance`, `hyprctl eval 'hl.config({ animations = { enabled = false } })'`.

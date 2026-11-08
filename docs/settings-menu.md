# Future settings menu

Collected settings for a menu I want to build later (KDE's System Settings
is the reference: change things without editing files). Each entry names the
module and the file or command it would change. Add to this list whenever a
module has something worth adjusting.

## Night light (modules/night-light)

| Setting | Now | Where |
|---|---|---|
| On / off now | key SUPER+CTRL+ALT+N, Waybar icon | `night-light toggle` |
| Evening warmth | 4500 K | `hyprsunset.conf` (evening profile) + `warm=` in `night-light` |
| Start time | 20:00 | `hyprsunset.conf` |
| End time | 07:00 | `hyprsunset.conf` |
| Follow sunset / sunrise (idea) | off | not built yet: needs location + a script |

## Windows (config/hypr/looknfeel.lua)

| Setting | Now | Where |
|---|---|---|
| Where new windows open | right / bottom (`force_split = 2`) | `dwindle` block; 0 = follow mouse, 1 = left / top |

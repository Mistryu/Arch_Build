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

## Input (config/hypr/input.lua)

| Setting | Now | Where |
|---|---|---|
| Keyboard focus follows | click (`follow_mouse = 2`) | 1 = the pointer |
| Touchpad off while typing | on | `touchpad.disable_while_typing` |

## Windows (config/hypr/looknfeel.lua)

| Setting | Now | Where |
|---|---|---|
| Where new windows open | right / bottom (`force_split = 2`) | `dwindle` block; 0 = follow mouse, 1 = left / top |
| Gaps (between / screen edge) | 0 / 0 | `general.gaps_in` / `gaps_out` |
| Border width | 2 px | `general.border_size` |
| Corner rounding | 0 | `decoration.rounding` |
| Shadow | on, range 12 | `decoration.shadow` |
| Dim inactive windows | off | `decoration.dim_inactive` |
| Animations on / off | on | `animations.enabled` |
| Window open / close | slide, speed 2 | `windowsIn` / `windowsOut` |
| Rotating border gradient | on, 6 s per turn | `borderangle` (speed 60) |
| Scratchpad | drops from the top | `specialWorkspaceIn` / `Out` |

## Theme (modules/theme)

| Setting | Now | Where |
|---|---|---|
| Theme | Tokyo Night | `themectl set <name>` / `themectl list` |
| Follow the wallpaper | off | `themectl wallpaper` (any `set` turns it off) |
| Which wallpaper colour | most dominant | `--source-color-index` in `themectl` (idea: choose 0-3) |
| Icons | Breeze (breeze-dark / breeze by the theme's mode) | `icons_dark` / `icons_light` in `modules/theme/themectl` |
| Interface font | JetBrains Mono Nerd Font 10 | `modules/theme/setup` (`font_family=` / `font_size=`) |
| Cursor | Breeze_Light, 25 | `config/hypr/env.lua` + `modules/theme/setup` (`cursor=` / `size=`) |
| kitty transparency | solid (1.0) | `config/kitty/kitty.conf` `background_opacity` |

## Bar (config/waybar)

| Setting | Now | Where |
|---|---|---|
| Position | top | `config.jsonc` `position`. Idea: try **left** one day (a vertical bar needs its own module layout: rotated or icon-only items) |
| Height | 30 px | `config.jsonc` `height` |
| Design | B "underline" | `style.css` (variants tried: flat, underline, blocks, filled) |

## Updates and snapshots (modules/updates)

| Setting | Now | Where |
|---|---|---|
| Check for updates | 5 min after login, then every 3 h | `sysup-check.timer` (`OnStartupSec`, `OnUnitActiveSec`) |
| Snapshots kept | last 10 updates, 5 hourly, 7 daily | `modules/updates/setup` (`NUMBER_LIMIT`, `TIMELINE_LIMIT_*`), then run it again |
| Hourly snapshots | on | `modules/updates/setup` `TIMELINE_CREATE` |
| Package cache | last 2 versions per package | `paccache -rk2` in `sysup` |
| pacman look | Color, ILoveCandy, VerbosePkgLists | `modules/updates/setup` (edits `/etc/pacman.conf`) |
| Parallel downloads | 5 | `/etc/pacman.conf` `ParallelDownloads` |
| paru | BottomUp, SudoLoop, review in yazi | `modules/updates/paru/paru.conf` |
| Packages that get a warning | hyprland, linux, hyprlock, hypridle, quickshell, waybar, sddm... | `CARE=( ... )` in `sysup` |

## Mode (modules/mode)

| Setting | Now | Where |
|---|---|---|
| What Performance turns off | animations, blur, shadows | `PERF_LUA` in `modules/mode/modectl` |
| Power profile per mode | Normal: balanced, Performance: performance | `power ...` calls in `modectl` |
| Mode at login | always Normal | `$XDG_RUNTIME_DIR/hypr-mode.lua` (gone at log out) |

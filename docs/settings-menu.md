# Settings menu

The settings app (SUPER+CTRL+S, `config/quickshell/apps/Settings`) and where
each setting is stored. KDE's System Settings is the model: change things
without editing files. Add a row here whenever a module gets something worth
adjusting (and a row in the app: its README says how).

## How settings are stored

| Layer | Where | In git |
|---|---|---|
| Shared defaults | `config/`, `modules/` (this repo) | yes |
| Machine facts, by hand | `config/hypr/local.lua` | no |
| **Choices made in the app** | `~/.config/arch-build/settings.json`, turned into `~/.config/arch-build/overrides/*`, which every app loads last | outside the repo |
| State of other owners | themectl, wallpaper, modectl, layoutctl, swaync, WirePlumber, NetworkManager, BlueZ, xdg-mime, systemd | their own files |

Only `settingsctl` (modules/settings) writes the app's layer. "Key" below is
its name there: `settingsctl set <key> <value>`, `settingsctl unset <key>`
(default back; `u` in the app). Details: `modules/settings/README.md`.

"Edit file" = the app opens the file in Neovim: settings that are code or
need root stay in their file. These rows sit at the bottom of their section.

## Apply, Cancel, "Keep?"

Like KDE's System Settings, nothing changes until **Apply** (bottom right;
`a` or CTRL+S). A changed row gets a yellow bar and an undo arrow; **Cancel**
(`c`, CTRL+Z) drops all changes, `u` only the focused row's. **Defaults**
(`U`) stages "back to the repo default" for every changed key of the page.
Leaving the page or closing the window with changes asks: Apply / Discard /
Cancel.

Sections marked "works at once" are switches of the moment and need no
Apply: night light now, brightness, stay awake, do not disturb, the whole
Sound and Network pages, restarting a service.

Changes that could lock you out are **tried** first: after Apply the window
asks "Keep these settings?" and counts down 15 s. "Keep" (`y`) saves them;
"Go back" (Esc, `n`), no answer, or a crashed Quickshell puts the previous
settings back (a systemd timer started by `settingsctl` does it). Tried:

| What | Keys |
|---|---|
| Screens: mode, scale, rotation, position, on / off, mirror, "forget" | `monitor.<output>` |
| Keyboard layouts, variants, switch key and key options | `hypr.input.kb_layout`, `kb_variant`, `kb_options` |
| Pointer speed, acceleration, left-handed | `hypr.input.sensitivity`, `accel_profile`, `left_handed` |

Not tried (they cannot lock you out: every theme stays readable, text and
cursor sizes have limits, each has `u` and Defaults): theme, fonts, cursor,
touchpad switches, scroll speed.

## Display & Monitor

| Setting | Default | Stored / changed by |
|---|---|---|
| Per screen: mode, refresh rate, scale, rotation, position, on / off, mirror | preferred mode, auto position (`monitors.lua`; `local.lua` per machine) | key `monitor.<output>`; tried first: "Keep?" with a 15 s auto-revert (`settingsctl change` / `keep` / `revert`) |
| Whole layout with a second screen: laptop only / extend / mirror / external only | - | not in the app: the projector menu (SUPER+SHIFT+P; `settingsctl projector <layout>`), which stages the same `monitor.<output>` keys and is tried the same way |
| Night light on / off now | by schedule | `night-light on / off / toggle` (state in RAM) |
| Night light warmth | 4500 K | key `night.warm` (`$warm` in `hyprsunset.conf`) |
| Night light start / end | 20:00 / 7:00 | keys `night.start`, `night.end` |
| Follow sunset / sunrise (idea) | - | not built: needs a location + a script |
| Brightness | - | backlight: `brightnessctl`; no backlight: software dimming (`hyprctl hyprsunset gamma`), not saved |

## Appearance

| Setting | Default | Stored / changed by |
|---|---|---|
| Theme | Tokyo Night | `themectl set <name>` (`~/.local/state/theme`) |
| Colours from the wallpaper | off | "From the wallpaper" in the theme list: `themectl wallpaper` (any `set` turns it off) |
| Wallpaper colours dark / light | dark | key `look.wallpaper_mode` |
| Which wallpaper colour | most dominant | key `look.wallpaper_color` (0-3) |
| Wallpaper | - | preview + "Choose…" opens the wallpaper picker (`qs ipc call wallpaper open`; rofi without it), "Select picture…" = `wallpaper choose`; both set it at once (`~/.local/state/wallpaper/current`) |
| Normal / Performance mode | Normal at every login | `modectl` (`$XDG_RUNTIME_DIR/hypr-mode.lua`) |
| What Performance turns off, power profile per mode | animations, blur, shadows; balanced / performance | not in the app (code): `PERF_LUA` in `modules/mode/modectl` |
| Animations on / off | on | key `hypr.animations.enabled` |
| Window open / close style, duration | slide, 200 ms | keys `anim.window_style`, `anim.window_speed` |
| Rotating border gradient | 6 s per turn | key `anim.border_spin` (0 = still) |
| Window borders fade away | 3 s after a focus change | key `anim.border_rest` (0 = always visible) |
| Scratchpad / drop-down animation | drops from the top | key `anim.scratchpad` |
| Blur on / off, strength, passes | on, 3, 1 | keys `hypr.decoration.blur.*` |
| Shadow on / off, size | on, 12 | keys `hypr.decoration.shadow.enabled`, `.range` |
| Gaps (between / screen edge) | 0 / 0 | keys `hypr.general.gaps_in`, `gaps_out` |
| Border width | 2 px | key `hypr.general.border_size` |
| Corner rounding | 0 | key `hypr.decoration.rounding` |
| Dim inactive windows, opacity | off, 1.0 | keys `hypr.decoration.dim_inactive`, `inactive_opacity`, `active_opacity` |
| Cursor theme, size | Breeze_Light, 25 | keys `look.cursor_theme`, `look.cursor_size` (`themectl look` + `hyprctl setcursor`; session env at next login) |
| Interface font, size | JetBrains Mono Nerd Font 10 | keys `look.font_family`, `look.font_size` (`themectl look`) |
| Terminal font size, transparency | 11, solid | keys `kitty.font_size`, `kitty.opacity` |
| Icons (dark / light themes) | breeze-dark / breeze | keys `look.icons_dark`, `look.icons_light` |
| Bar program | Quickshell | key `bar.app` (waybar / quickshell); `settingsctl bar quickshell \| waybar \| status` does the same in a terminal. Only one bar runs; Waybar comes back by itself when Quickshell fails (`config/quickshell/apps/Bar`) |
| Bar position | top | key `bar.position` (top / bottom; left needs its own layout); both bars |
| Bar height | 30 px | key `bar.height`; both bars |
| Bar design, bar items | B "underline" | Edit file: `config/waybar/style.css`, `config.jsonc` (the Quickshell bar copies them in `config/quickshell/apps/Bar/BarWindow.qml`) |

## Workspace & Windows

| Setting | Default | Stored / changed by |
|---|---|---|
| Layout for every workspace | dwindle (tiles) | key `hypr.general.layout` |
| Layout of one workspace | - | `layoutctl set <layout> [workspace]` (until log out; SUPER+Y) |
| Where new windows open | right / below | key `hypr.dwindle.force_split` |
| Keyboard focus follows | click | key `hypr.input.follow_mouse` |
| Apps may take the focus, pointer warping, resize on border, workspace back-and-forth | Hyprland's defaults | keys `hypr.misc.focus_on_activate`, `hypr.cursor.no_warps`, `hypr.general.resize_on_border`, `hypr.binds.workspace_back_and_forth` |
| Drop-down terminal height | 45 % | key `dropdown.height`: share of the screen under the bar (100 = fills it); a running drop-down terminal is resized too |
| Window rules | see `windows.lua` | shown read-only; Edit file: `config/hypr/windows.lua` |

## Input

| Setting | Default | Stored / changed by |
|---|---|---|
| Keyboard layouts: list with order (drag, or "Set as primary"), add (with variants) / remove | us, pl | keys `hypr.input.kb_layout`, `kb_variant` (tried first) |
| Switch layouts with, Caps Lock key, Compose key | SUPER+I only; unchanged; none | key `hypr.input.kb_options` (one `grp:` / `caps:` / `compose:` option each; tried first) |
| Key repeat delay / rate, NumLock | 400 ms, 35 /s, on | keys `hypr.input.repeat_delay`, `repeat_rate`, `numlock_by_default` |
| Mouse: speed, acceleration, natural scroll, scroll speed, left-handed | 0, flat, off, 1, off | keys `hypr.input.sensitivity`, `accel_profile`, `natural_scroll`, `scroll_factor`, `left_handed` |
| Touchpad: tap to click, natural scroll, off while typing, scroll speed, clickfinger, drag lock | on, off, on, 1, off, off | keys `hypr.input.touchpad.*` |

## Shortcuts

Read-only list of `hyprctl binds` with a filter. Changing keys: Edit file
`config/hypr/bindings.lua` (and `docs/shortcuts.md`).

## Sound · Network & Bluetooth

Live through Quickshell's Pipewire, Networking and Bluetooth services.
Volumes and default devices are remembered by WirePlumber, networks by
NetworkManager (passwords in the keyring), paired devices by BlueZ.
Sound has everything pavucontrol had (apps recording, camera and screen use, card profiles); pavucontrol stays as the fallback without Quickshell. Advanced: nm-connection-editor, blueman.

## Power & Lock

| Setting | Default | Stored / changed by |
|---|---|---|
| Power profile (right now) | balanced | `powerprofilesctl set` (power-profiles-daemon); the next plug / unplug or mode switch sets it again |
| Switch the profile with the charger | on | key `power.auto_profile`; applied by `modectl power` (modules/mode), told by `powerctl` (modules/power) |
| Profile plugged in / on battery (Normal mode) | balanced / power-saver | keys `power.profile_ac`, `power.profile_battery` |
| Battery low warning at | 15 % | key `power.low` (read by `powerctl`, the power-watch service; works without Quickshell) |
| Battery critical at, and what happens then | 5 %, sleep (30 s after the notification) | keys `power.critical`, `power.critical_action` (`none`, `suspend`, `hibernate`, `poweroff`) |
| Battery saver by itself at | never | key `power.saver_at` (%, 0 = never) |
| Battery saver now | off | `modectl saver / normal` (a mode like Performance; until log out) |
| Dim / lock / screen off / sleep after | 150 / 300 / 330 / 1800 s | keys `idle.dim`, `idle.lock`, `idle.screen_off`, `idle.suspend` (0 = never; lock can't be never) |
| On battery: dim / screen off / sleep after | 90 / 330 / 900 s | keys `idle.battery_dim`, `idle.battery_screen_off`, `idle.battery_suspend` (0 = never; the lock time is shared) |
| How to sleep when idle | sleep | key `idle.sleep_mode` (`suspend`, `suspend-then-hibernate`, `hibernate`; read by `powerctl idle suspend`) |
| Unlock without password after the idle lock | 10 s | key `idle.grace` |
| Stay awake | off | `stay-awake on / off` (until log out) |
| Lid close, power button | systemd's: sleep, shut down | `settingsctl system lid / power-key` (polkit; `/etc/systemd/logind.conf.d/50-arch-build-settings.conf`); also `hibernate`, `suspend-then-hibernate` |
| Sleep, then hibernate: after | when the battery is nearly empty (systemd's) | `settingsctl system hibernate-after 2h` (polkit; `/etc/systemd/sleep.conf.d/50-arch-build-settings.conf`) |
| Power menu entries | all (Hibernate only where it works) | key `powermenu.hide` |

## Notifications

| Setting | Default | Stored / changed by |
|---|---|---|
| Shown by: swaync / Quickshell | Quickshell on a new install, else swaync until chosen | key `notify.app` (`settingsctl notifications ...`) |
| Do not disturb | off | `notifyctl dnd on / off` (config/quickshell/apps/Notifications) |
| Popup side, top / bottom; centre position | right, bottom; top | keys `notify.positionX`, `notify.positionY`, `notify.control-center-positionY` |
| Popup time: normal / low / urgent | 10 / 5 s / until dismissed | keys `notify.timeout`, `notify.timeout-low`, `notify.timeout-critical` |
| Popup width, centre width | 500, 500 | keys `notify.notification-window-width`, `notify.control-center-width` |
| Popups over fullscreen | under | key `notify.layer` |
| Group by app, copy button for codes | on, on | keys `notify.notification-grouping`, `notify.notification-2fa-action` |

## Default Applications

| Setting | Default | Stored / changed by |
|---|---|---|
| Browser, email, files, text, PDF, images, video, music, archives | `modules/default-apps/defaults.list` | `settingsctl apps <kind> <app>`: `xdg-mime` + keys `apps.<type>` |
| Any single file type | same list | `settingsctl apps <mime/type> <app>` |
| Terminal for terminal apps | kitty | shown; `modules/default-apps/xdg-terminals.list` |

## Startup & Services

Units of `install-config.sh` (`USER_UNITS`) and the audio stack: state and
Restart. Autostart entries: on / off writes `~/.config/autostart/<file>`
(`settingsctl autostart <file> on|off`).

## Login Screen

Background, style, shade, shift, zoom, colours: passed to `login-theme test`
(preview) and `login-theme set` (sudo, in a terminal). Per-file defaults:
`modules/login/backgrounds.conf`. Installed state: `/usr/share/sddm/themes/arch-build/`.

## Regional

| Setting | Stored / changed by |
|---|---|
| Time zone, automatic time | `timedatectl` (polkit) |
| Language, formats | `localectl set-locale` (polkit; next login). New languages: `/etc/locale.gen` + `locale-gen` |

## Updates

| Setting | Default | Stored / changed by |
|---|---|---|
| Check for updates | 5 min after login, then every 3 h | key `updates.interval` (systemd drop-in for `sysup-check.timer`) |
| Update, check now, news | - | `sysup`, `sysup check`, `sysup news` |
| Snapshots kept, hourly snapshots, pacman look, parallel downloads | 10 updates, 5 hourly, 7 daily; on; Color, ILoveCandy, VerbosePkgLists; 5 | not in the app (a script): `modules/updates/setup` (then run it, sudo) |
| Package cache, packages that get a warning | 2 versions; `CARE=( ... )` | not in the app (a script): `modules/updates/sysup` |
| paru | BottomUp, `aur-check` before every build, 2 days waiting | Edit file: `modules/updates/paru/paru.conf` |

## Accessibility

| Setting | Default | Stored / changed by |
|---|---|---|
| Text scaling (GTK) | 1.0 | key `look.text_scale` |
| Screen zoom (magnifier) | off | key `hypr.cursor.zoom_factor` |
| Hide the idle pointer | never | key `hypr.cursor.inactive_timeout` |
| Dim strength | 0.5 | key `hypr.decoration.dim_strength` |
| Cursor size, font sizes, animations, border, key repeat, notification time | see above | the same keys as on the other pages |

## About this System

Read-only: OS, kernel, hardware, memory, disks, versions.

## Not in the app

- Security hardening (firewall, encryption...): private repo, on purpose.
- Bar on the left: needs its own module layout first.
- Sunset-based night light, per-monitor brightness (ddcutil): ideas.

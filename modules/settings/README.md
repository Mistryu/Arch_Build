# Module: settings

`settingsctl`: the one owner of every setting changed in the settings app
(`config/quickshell/apps/Settings`, SUPER+CTRL+S). The app only calls this
script, so everything also works from a terminal when Quickshell is down.

| File | Linked to / used by | What |
|---|---|---|
| `settingsctl` | `~/.local/bin/settingsctl` | the command (Python; it only starts `sctl/cli.py`) |
| `sctl/store.py` | | the saved choices, every allowed key with its limits |
| `sctl/generate.py` | | writes the override files |
| `sctl/live.py` | | applies a change right now (`hyprctl eval`, reloads) |
| `sctl/trial.py` | | risky changes: tried first, `keep`, auto-revert |
| `sctl/monitors.py` | | screen settings: checks, Hyprland rules |
| `sctl/projector.py` | | whole layouts for a second screen (laptop only / extend / mirror / external only), monitor hotplug |
| `sctl/system.py` | | lid / power button, through polkit |
| `sctl/defapps.py`, `sctl/autostart.py` | | default apps (xdg-mime), autostart entries |
| `sctl/pages.py` | | JSON for the app's pages (`settingsctl page <name>`) |
| `setup` | `install-config.sh` (`MODULE_SETUP`) | rebuilds the override files |
| `arch-build-settings.desktop` | `~/.local/share/applications/` | "Settings" in the launcher (rofi) |

No package of its own: Python is already there (`@stage lazyvim`).

## Where settings are stored (the design)

The repo holds the **shared defaults**. A choice made in the app must not
rewrite them (the repo is public and shared between machines), so there are
three layers, each loaded after the one before:

| Layer | Where | In git | Written by |
|---|---|---|---|
| 1. Shared defaults | `config/`, `modules/` | yes | by hand |
| 2. Machine facts | `config/hypr/local.lua` | no (`.gitignore`) | by hand |
| 3. App choices | `~/.config/arch-build/settings.json` → `~/.config/arch-build/overrides/` | outside the repo | `settingsctl` only |

`settings.json` holds **only what was changed**, one `"key": value` each.
From it `settingsctl` generates one small file per app in `overrides/`, and
each app loads its file **last**:

| App | Override file | How it is loaded last |
|---|---|---|
| Hyprland | `hyprland.lua` | `dofile` at the end of `config/hypr/hyprland.lua`, after `local.lua` (Performance mode's file still comes after it) |
| hypridle | `hypridle.conf` | `modules/lock/hypridle.conf` defines `$dim_after` ...; `source =` redefines them |
| hyprsunset | `hyprsunset.conf` | same, `$warm`, `$night_at`, `$day_at` (the `night-light` script reads both files) |
| Notifications (Quickshell), and which program shows them | `notifications.json` | written once chosen (`settingsctl notifications ...`) or on a new installation (`settingsctl apply --fresh`, by install-config.sh); no file = swaync |
| swaync | `swaync.json` | JSON has no include: a full copy of the repo config with the changes merged in; the drop-in `modules/notifications/swaync.service.d/` starts swaync with it while it exists |
| Waybar | `waybar.jsonc` | `include` in `config.jsonc`: Waybar keeps the first value it finds, so this file comes before `defaults.jsonc` |
| kitty | `kitty.conf` | `include` on the last line of `config/kitty/kitty.conf` |
| Session environment | `env` | sourced at the end of `config/uwsm/env` (cursor for the next login) |
| themectl, theme setup | `look.env` | sourced by `modules/theme/themectl` (cursor, fonts, icons, wallpaper colours) |
| power-menu | `power-menu.conf` | sourced by `modules/power-menu/power-menu` |
| Default apps | `default-apps.list` | read by `modules/default-apps/setup` after `defaults.list` |
| Update timer | `~/.config/systemd/user/sysup-check.timer.d/settings.conf` | a normal systemd drop-in |

Settings that already have an owner with its own state are **not** copied
into `settings.json`; the app calls the owner: theme (`themectl`), wallpaper
(`wallpaper set`), Normal / Performance (`modectl`), layout per workspace
(`layoutctl`), night light on / off (`night-light`), stay awake
(`stay-awake`), do not disturb (`notifyctl`), volumes and devices
(WirePlumber), networks (NetworkManager), Bluetooth (BlueZ), time zone
(`timedatectl`), language (`localectl`), autostart (`~/.config/autostart`),
login screen (`login-theme`).

Back to the default: `settingsctl unset <key>` (in the app: `u` on a row
with a dot, or the Defaults button, then Apply), or `settingsctl reset` for
everything. Deleting
`~/.config/arch-build/` and running `settingsctl apply` does the same.

## Commands

```bash
settingsctl keys                         # every key, its limits and default
settingsctl list                         # what was changed on this machine
settingsctl get idle.lock                # value now in effect
settingsctl set idle.lock 600            # save + rebuild the override file + apply live
settingsctl set hypr.general.gaps_in 4   # any Hyprland option: hypr.<section>.<option>
settingsctl unset idle.lock              # the repo default is back
settingsctl apply                        # rebuild all override files, reload the apps
settingsctl change '{"idle.lock": 600, "bar.height": null}'   # several at once; null = default (the app's Apply)
settingsctl change '{"monitor.eDP-1": {"mode": "1920x1080@60", "x": 0, "y": 0, "scale": 1.25}}'
settingsctl keep                         # within 15 s, else it goes back by itself
settingsctl revert                       # go back now
settingsctl pending                      # what is on trial, seconds left
settingsctl apps images org.kde.gwenview.desktop     # default app for a kind / a mime type
settingsctl system lid ignore            # root: polkit asks for the password
settingsctl bar status | quickshell | waybar   # which program draws the bar (below)
```

Key families: `hypr.*` (any Hyprland option; checked against `hyprctl
getoption`), `monitor.<output>`, `idle.*`, `night.*`, `notify.*` (swaync's
own option names), `look.*`, `anim.*`, `kitty.*`, `bar.*`, `dropdown.*`,
`powermenu.*`, `updates.*`, `apps.<mime type>`.

Values are checked before they are saved (type, range, allowed characters):
they end up in Lua, shell and config files.

## Which bar: Waybar or Quickshell (`bar.app`)

`settingsctl bar quickshell` switches to the Quickshell bar
(`config/quickshell/apps/Bar`, the default: it forgets the key),
`settingsctl bar waybar` to Waybar (saved as `bar.app=waybar`; Waybar is
also the automatic fallback), `settingsctl bar status` says what is
chosen and what runs. Same as `settingsctl set bar.app ...` or Settings >
Appearance > Bar program, except that `bar quickshell` goes back to Waybar
by itself when the Quickshell bar does not answer within 8 s.

How only one runs (details: `config/quickshell/README.md`, "Bar"):

| Piece | Job |
|---|---|
| `overrides/bar.json` (`generate.py`) | the choice plus position and height, for the Quickshell bar and Waybar's start check |
| `live.bar_app()` | Quickshell: tell the bar to re-read the file, wait until it answers `qs ipc call bar owns`; Waybar: start `waybar.service` |
| `waybar.service.d/bar-choice.conf` | Waybar's start check (`ExecCondition`): stay away only while the Quickshell bar answers; linked by `install-config.sh` |
| the Quickshell bar | stops `waybar.service` once its window is up |
| `config/quickshell/systemd/quickshell.service` | starts Waybar when Quickshell fails (`OnFailure=`) and asks for it at every start (`ExecStartPost=`), so the check runs again |

Works from a text console too (CTRL+ALT+F3): the user's systemd and
Quickshell are the same for every login, so `settingsctl bar waybar` there
brings Waybar back on the Hyprland screen.

## The app: Apply, and "keep?" for risky changes

The app stages changes and sends them with one `settingsctl change
'{"key": value, ...}'` when Apply is pressed (`null` = back to the default).
Every value is checked first; one refused value and nothing changes.

Keys that can lock you out (`store.CONFIRM_KEYS` and every `monitor.*`:
screens, keyboard layouts and options, pointer speed / acceleration /
left-handed) are only **tried** (`sctl/trial.py`):

1. applied live with `hyprctl eval`, **not** written to `settings.json`;
2. a transient systemd timer (`settings-revert-<id>.timer`, made with
   `systemd-run --user`) is started. It is not part of Quickshell: it fires
   when the app was closed, restarted or has crashed;
3. `settingsctl keep` within 15 s saves the values and stops the timer.
   Otherwise the timer (or `settingsctl revert`) runs `hyprctl reload`, which
   puts back the saved config.

Because nothing is saved before `keep`, even a dead session comes back with
the last confirmed settings. `change` prints `{"confirm": 15, "keys": [...]}`
so the app knows to ask; `settingsctl pending` tells a reopened app that a
trial is running. A layout that would switch every screen off is refused.
`settingsctl set` in a terminal saves at once, without a trial (you are at
a keyboard that works).

## Projector menu and monitor hotplug (`sctl/projector.py`)

```bash
settingsctl projector                 # the menu: Quickshell (apps/Projector), else a rofi list
settingsctl projector status          # JSON: the screens, the layout now, what can be chosen
settingsctl projector extend          # or: internal | mirror | external; then `keep` within 15 s
```

Key: **SUPER+SHIFT+P** (SUPER+P is pseudo-tile) or the laptop's display key.
"internal" is the laptop panel (eDP / LVDS / DSI), or the first screen on a
machine without one. A layout is only a set of `monitor.<output>` values for
the screens that have to change, so it goes through the same trial as the
Display page: "Keep this layout?" for 15 s, then back by itself. A kept
layout is saved per output name, like every screen setting. Screens that
come back on are applied before the ones that go off, and a screen that was
only "switched off by a saved setting" is put back by forgetting that
setting (so `monitors.lua` / `local.lua` decide its mode again).

Hotplug: `config/hypr/monitors.lua` listens to Hyprland's `monitor.added` /
`monitor.removed` and calls `settingsctl hotplug added|removed <output>`
(the name is checked on both sides; the monitor's own description is only
ever shown, escaped). It

- shows a notification (plugged in: size and the menu's key; unplugged), but
  not for the laptop's own screen or for screens that are there at login;
- moves the workspaces that were on a screen back to it when it returns
  (the Lua side notes their numbers in `$XDG_RUNTIME_DIR/hypr-workspaces-<output>`
  at the moment they are taken off; only Hyprland knows them then);
- **never leaves you without a picture:** if the only screen in use is
  unplugged while the others are switched off ("External screen only", then
  the cable is pulled), one of them is switched on, live and unsaved. When
  the external screen returns, `hyprctl reload` brings the kept layout back.

Saved per-screen settings need no code here: they are `hl.monitor` rules in
`overrides/hyprland.lua`, so Hyprland applies them the moment a known
screen is connected.

Fallback without Quickshell: the rofi list on the same key, the CLI above,
or `nwg-displays`.

Test hooks of the app (no screen needed): `qs ipc call settings status`
(page, focus, staged changes, open question), `pending`, `rows`,
`press <key>` (`a`, `c`, `u`, `y`, `esc`, `C-s`...), `page <id>`, `find <text>`.

## Root-only settings

- Time zone, automatic time, language: `timedatectl` / `localectl` ask
  through polkit themselves.
- Lid and power button: `settingsctl system ...` runs one fixed shell line
  through `pkexec`; it writes `/etc/systemd/logind.conf.d/50-arch-build-settings.conf`
  from a fixed list of values and sends logind a reload signal (never a
  restart). Remove that file to get systemd's defaults back.
- Login screen: `login-theme set` in a terminal, with its own `sudo`.

No password is ever stored, and nothing here changes sudo or polkit rules.

## Check / debug

```bash
settingsctl list                              # what this machine changed
ls ~/.config/arch-build/overrides/            # the generated files
settingsctl page power | jq                   # what the app's page gets
settingsctl pending                           # a trial waiting for keep / revert?
systemctl --user list-timers 'settings-revert-*'   # its revert timer
hyprctl configerrors                          # after a hypr.* change
journalctl --user -u hypridle -b | grep "timeout rule"    # the idle times in use
```

Before the first `settingsctl apply` (the installer runs it) hypridle and
hyprsunset log one `source= globbing error` for the missing override file
and use the defaults.

# Quickshell (own panels and apps)

Quickshell draws desktop UI from QML files. Here it is used for **non-critical
parts only**, each with a fallback, because Quickshell is still alpha (its QML
API may change until 1.0; see `docs/update-notes.md`). The important parts
stay on the proven tools: Waybar, rofi, swaync, hyprlock.

| App | Opens with | Fallback without Quickshell |
|---|---|---|
| Theme menu (`apps/ThemeMenu/`) | SUPER+CTRL+SHIFT+SPACE (`qs ipc call themes toggle`) | `themectl list` / `themectl set <name>` |
| Wallpaper picker + change effect (`apps/Wallpaper/`) | SUPER+CTRL+SPACE (`wallpaper`, which calls `qs ipc call wallpaper toggle`) | the rofi list (`wallpaper menu`, same key); without the effect the wallpaper switches at once |
| Cheat sheet (`apps/Cheatsheet/`) | SUPER+/ (`qs ipc call cheatsheet toggle`) | read `docs/shortcuts.md` |
| Quick panel (`apps/QuickPanel/`) | SUPER+A or the sliders icon at the right end of the bar (`qs ipc call quickpanel toggle`) | the bar items: speaker → pavucontrol, network → nm-connection-editor, Bluetooth → blueman, eye / moon / gauge / bell toggles; tool keys |
| Settings (`apps/Settings/`) | SUPER+CTRL+S, the gear in the quick panel, "Settings" in the launcher (`qs ipc call settings toggle`) | `settingsctl list / get / set` in a terminal (modules/settings), the config files, the existing scripts and keys |
| Packages: last cheat sheet tab (`apps/Cheatsheet/PackagesView.qml` + `packages-data`) | SUPER+/, then the last tab | `pacman -Qi <name>`, `pacman -Qe`, `pacman -Qdt` |

## Layout

| Path | What |
|---|---|
| `shell.qml` | entry point: loads every app |
| `Theme.qml` | colours of the active theme (`Theme.accent`, ...), from `~/.local/state/theme/current/quickshell.json` (modules/theme); `themectl` tells it to reload on every switch (`qs ipc call theme reload`) |
| `common/` | pieces shared by several apps: the carousel of slanted cards (`CoverFlow`, `CoverSlot`, `CoverStage`) |
| `apps/<Name>/` | one folder per app; each has an `IpcHandler` so a Hyprland key can open it |
| `systemd/quickshell.service` | runs one Quickshell in the background (linked into `~/.config/systemd/user/`, enabled by `install-config.sh`) |

Keys for the apps are in `config/hypr/bindings.lua`, like all keys.

## Wallpaper picker and theme menu (the carousel)

Both are the same carousel (`common/`): slanted cards over the dimmed
desktop, the chosen one large in the middle, its neighbours smaller, darker
and half behind it; everything fades in, and out a little faster. The design
follows pocket-dots' wallpaper picker (credit: `modules/wallpaper/README.md`).

| File | What |
|---|---|
| `common/CoverFlow.qml` | the list: card size, slant, how cards shrink away from the middle, wheel |
| `common/CoverSlot.qml` | one card: slanted frame, upright content, dimming, accent frame, clicks |
| `common/CoverStage.qml` | the full-screen window: dimming, fade in / out, keyboard |
| `apps/Wallpaper/Wallpaper.qml` | wallpaper picker: thumbnails + the "Select picture…" card |
| `apps/Wallpaper/WallpaperFx.qml`, `transition.frag` | the effect while the wallpaper changes (how: `modules/wallpaper/README.md`) |
| `apps/ThemeMenu/ThemeMenu.qml`, `MiniDesktop.qml` | theme menu |

Keys (both): ← → (h l, j k, mouse wheel) choose, g / G first / last, Enter
apply, Esc / q close; click the middle card to apply, a side card to move to
it, outside to close.

**Wallpaper picker:** the pictures of `~/Pictures/Wallpapers`; the list,
thumbnails, copying and setting are done by `modules/wallpaper/wallpaper`
(the app only shows and asks). IPC: `wallpaper` (`toggle`, `open`, `close`,
`status`, `press <key>`) and `wallpaperfx` (used by the script).

**Theme menu:** each card is a **live mini desktop** (`MiniDesktop.qml`) in
that theme's colours over the current wallpaper: bar, terminal, Neovim, a
notification. Nothing is a screenshot, so new themes and wallpapers show up
by themselves. "From wallpaper" previews the palette matugen would make from
the current wallpaper without applying it (`themectl menu-data`). IPC:
`themes` (`toggle`, `open`, `close`, `status`, `press <key>`).

## Check / debug

```bash
systemctl --user status quickshell
qs log                          # this instance's log (warnings, QML errors)
qs ipc show                     # every app's IPC functions
systemctl --user restart quickshell   # after editing QML (it doesn't always reload by itself)
```

## Packages tab

What is installed and why, read-only. `packages-data` (Python) combines
`pacman -Qi` with `packages.txt` (stage, section, the comment written there)
into JSON; it runs when the tab opens (about half a second).

| List (Tab) | Shows |
|---|---|
| User | `packages.txt` lines tagged `[user]`: apps I open and commands I type |
| System | the rest of `packages.txt`: runs in the background or is used by other programs |
| All | every installed package (search with `/`) |

The split follows the `[user]` tag in `packages.txt` (explained in its
header): tag a new package there when you add it. A package's details still
say "Orphan" when nothing needs it any more.

Right side: the selected package (why it's installed, comment, its section
of `docs/package-guide.md` with examples, pacman's description,
"Needs" and "Needed by"). Enter goes into those chips; j / k + Enter follows
one, Esc goes back.

## Quick panel

Quick access in a floating card at the top right, as tall as its content
(scrolls when the screen is too small); the gear opens the
settings app (below). Top to bottom: time + battery with calendar / lock / power menu /
settings buttons (the time, the date or the calendar button opens a month calendar; a
fuller calendar app comes later);
a red privacy bar while an app uses the mic, screen or camera
(`modules/privacy/`); toggles (Wi-Fi, Bluetooth, Do not disturb, Night light,
Performance, Stay awake); brightness (the backlight, or software dimming
through hyprsunset when there is none); sound (volume, output choice, mic: its
icon mutes it, per-app volume); Wi-Fi networks (click to connect,
password field); Bluetooth devices (connect, pair, search); what's playing
(MPRIS); the latest notifications; tools (screenshot, colour picker,
clipboard, theme menu, cheat sheet).

**Notifications:** swaync stays the only notification daemon.
`NotifyWatch.qml` only *listens* on your session bus (`busctl --user
monitor`, no root) for new notifications, the id swaync gives them and
"closed" signals, and keeps them in memory (never on disk). So the panel
shows the newest 3 to 6 (more on a taller screen), × dismisses one in swaync
too, "Clear all" clears swaync, and the rest are one click away in swaync's
centre. Notifications from before Quickshell started are only in swaync.

Data comes from Quickshell's own services (Networking = NetworkManager,
Bluetooth = BlueZ, Pipewire, Mpris, UPower) and from our scripts for the
script-owned toggles (`swaync-client`, `night-light`, `modectl`,
`stay-awake`), so the bar and the panel always agree.

| File | What |
|---|---|
| `QuickPanel.qml` | the window, all sections, keys, IPC |
| `Tile.qml` / `PSlider.qml` / `ListRow.qml` / `IconButton.qml` / `Block.qml` | building blocks |
| `NoteCard.qml` | one notification |
| `Calendar.qml` | month calendar (Monday first) |
| `NotifyWatch.qml` | read-only mirror of swaync's notifications (bus monitor) |
| `PanelFocus.qml` | keyboard focus (j / k through everything, in screen order) |

## Weather

The forecast card (`apps/Weather/Weather.qml`): click the weather in the bar
(`qs ipc call weather toggle`). Data, icons and texts come from
`modules/weather/weather data`, fetched at start and every 30 minutes, so the
card opens without waiting. Fallback: the bar's tooltip. Details:
`modules/weather/README.md`.

## Calendar card

`apps/Clock/ClockCard.qml`: click the clock in the bar (`qs ipc call calendar
toggle`). Time, date with ISO week number, and the month view the quick panel
uses (`apps/QuickPanel/Calendar.qml`). h / l (← →) change the month, t goes
back to today; a second click, a click elsewhere, Esc or q close it. A fuller
calendar app comes later. Fallback: Waybar's calendar tooltip on hover.

## Settings

The "main menu": every adjustable setting in one window, modelled on KDE's
System Settings. Left: search and 16 categories; right: the page. What each
page changes and where it is stored: `docs/settings-menu.md`.

**The app saves nothing itself.** Every change goes through `settingsctl`
(`modules/settings/`, its README explains the storage): choices are kept
outside the repo in `~/.config/arch-build/` and loaded last by each app, so
the repo's files stay the shared defaults. Settings that already have an
owner (theme, wallpaper, mode, layouts, do not disturb...) call that script.

**Nothing changes until Apply** (bottom right; `a` or CTRL+S), as in KDE: a
changed row gets a yellow bar, Cancel (`c`, CTRL+Z) drops the changes, `u`
only the focused row's. Leaving a page or closing with changes asks first.
Screen, keyboard-layout and pointer changes are tried: "Keep these
settings?" counts down 15 s and goes back by itself (also when Quickshell
dies: the timer belongs to `settingsctl`). Sections marked "works at once"
(volume, Wi-Fi, do not disturb...) need no Apply.

Keys: j / k (↓ ↑, Tab) move; l / Enter go into the page, h (←) back to the
categories; on a row h / l change the value, Enter / Space switch or open it;
`u` cancels the row's change, or stages "back to the default" (rows with a
dot were changed here), `U` for the whole page; `/` search (↓ ↑ result, Enter
go, Esc back); g / G first / last row; r reload the page; Esc / q close. In
an open list: j / k, Enter choose, `/` filter (long lists), Esc close.

```bash
qs ipc call settings page display     # open one page (ids: Catalog.qml)
qs ipc call settings find "repeat"    # open the first search result
qs ipc call settings status           # what is shown / focused (for checking)
qs ipc call settings press j          # a key, as if typed (for checking)
qs ipc call settings pending          # the staged changes; `rows`: the rows of the page
```

| File | What |
|---|---|
| `Settings.qml` | the window, sidebar, search, keys, IPC |
| `Catalog.qml` | the pages (order, titles, icons) and the search index |
| `Ctl.qml` | runs commands; Apply (`settingsctl change`), keep / revert of a trial |
| `Nav.qml` | keyboard focus (j / k through the rows of the page) |
| `Page.qml` | base of a page: loads `settingsctl page <name>`, keeps the staged changes (`pend`), `apply()` / `discard()` |
| `RowBase.qml` + `SwitchRow`, `SliderRow`, `ChoiceRow`, `PickRow`, `TextRow`, `ActionRow`, `InfoRow`, `Section` | building blocks |
| `Btn.qml`, `Prompt.qml` | a button; a question over the window ("apply?", "keep?") |
| `LayoutRow.qml`, `WallpaperRow.qml` | a keyboard layout in the Input page's list; the wallpaper preview row |
| `pages/<Name>Page.qml` | one file per category |

**Add a setting:** a row in the page (`SwitchRow { skey: "hypr.x.y"; label: ... }`
is enough for any Hyprland option), a line in `Catalog.qml`'s index (search),
a row in `docs/settings-menu.md`. A setting that is not a Hyprland option
also needs its key in `modules/settings/sctl/store.py` and its line in
`generate.py`. A setting another script owns: give the row a
`pkey: "own:name"`, show `page.view(pkey, applied)`, call
`page.stage(pkey, value, applied)` and run the script in the page's
`commit()` (see `pages/PowerPage.qml`).

Root: time zone / language (timedatectl, localectl) and lid / power button
ask through polkit; the window steps aside for the prompt. The login screen
is installed by `login-theme set` in a terminal (sudo). Nothing is stored.

Not here on purpose: anything security-related (private repo).

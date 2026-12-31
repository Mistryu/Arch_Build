# Quickshell (own panels and apps)

Quickshell draws desktop UI from QML files. Here it is used for **non-critical
parts only**, each with a fallback, because Quickshell is still alpha (its QML
API may change until 1.0; see `docs/update-notes.md`). The important parts
stay on the proven tools or fall back to them: Waybar, rofi, swaync, hyprlock.

| App | Opens with | Fallback without Quickshell |
|---|---|---|
| Theme menu (`apps/ThemeMenu/`) | SUPER+CTRL+SHIFT+SPACE (`qs ipc call themes toggle`) | `themectl list` / `themectl set <name>` |
| Wallpaper picker + change effect (`apps/Wallpaper/`) | SUPER+CTRL+SPACE (`wallpaper`, which calls `qs ipc call wallpaper toggle`) | the rofi list (`wallpaper menu`, same key); without the effect the wallpaper switches at once |
| App launcher (`apps/Launcher/`) | SUPER+SPACE, the bar's Arch logo (`launcher`, which calls `qs ipc call launcher toggle`) | the same menus in rofi, same keys (modules/launcher) |
| Clipboard history (`apps/Clipboard/`) | SUPER+CTRL+V, `#` in the launcher, the quick panel (`clipboard-menu`, which calls `qs ipc call clipboard toggle`) | the rofi list, same key (modules/clipboard) |
| Calculator (`apps/Calculator/`) | SUPER+CTRL+C (`launcher calc`, which calls `qs ipc call calculator toggle`) | rofi-calc, same key (modules/launcher) |
| Cheat sheet (`apps/Cheatsheet/`) | SUPER+/ (`qs ipc call cheatsheet toggle`) | read `docs/shortcuts.md` |
| Quick panel (`apps/QuickPanel/`) | SUPER+A or the sliders icon at the right end of the bar (`qs ipc call quickpanel toggle`) | the bar items: speaker → pavucontrol (when Quickshell is down; normally the settings app's Sound page), network → nm-connection-editor, Bluetooth → blueman, eye / moon / gauge / bell toggles; tool keys |
| Settings (`apps/Settings/`) | SUPER+CTRL+S, the gear in the quick panel, "Settings" in the launcher (`qs ipc call settings toggle`) | `settingsctl list / get / set` in a terminal (modules/settings), the config files, the existing scripts and keys |
| Packages: last cheat sheet tab (`apps/Cheatsheet/PackagesView.qml` + `packages-data`) | SUPER+/, then the last tab | `pacman -Qi <name>`, `pacman -Qe`, `pacman -Qdt` |
| Media (`apps/Media/`), first tab of the clock's card | click the clock in the bar, SUPER+M (`qs ipc call media toggle`) | the media keys (`playerctl`), the apps themselves |
| Calendar: card + app (`apps/Clock/`) | click the clock in the bar (`qs ipc call calendar toggle`), Calendar tab, then Enter or a day for the app (`qs ipc call calendar app`) | Waybar's calendar tooltip (hover the clock); the `.ics` files are plain text, `khal` reads the same folders |
| Projector menu (`apps/Projector/`) | SUPER+SHIFT+P or the display key (`settingsctl projector`, which calls `qs ipc call projector toggle`) | a rofi list on the same key; `settingsctl projector extend` + `settingsctl keep`; `nwg-displays` |
| System panel (`apps/System/`) | SUPER+CTRL+M, or click network, Bluetooth, CPU, RAM or battery in the bar (`qs ipc call system toggle <page>`) | btop (the CPU / RAM click without Quickshell, right click, SUPER+SHIFT+T) |
| Workspace overview (`apps/Overview/`) | SUPER+E (`qs ipc call overview toggle`) | SUPER+TAB, SUPER+1..0, the bar's workspaces, the window switcher (SUPER+CTRL+W) |
| Volume / brightness popup (`apps/Osd/`) | the volume, mute, microphone, brightness and keyboard light keys (`media`, which calls `qs ipc call -- osd show ...`) | a notification with a bar, as before (modules/media-keys) |
| Area screenshot (`apps/Screenshot/`) | F12 key, SUPER+SHIFT+A, PRINT (`screenshot region`, which calls `qs ipc call screenshot pick`) | satty's crop tool (modules/screenshot) |
| Power menu (`apps/PowerMenu/`) | SUPER+ESCAPE, the quick panel's power button (`power-menu`, which calls `qs ipc call powermenu toggle`) | the same menu in rofi (`modules/power-menu/power-menu`) |
| Devices (`apps/Devices/`) | SUPER+CTRL+D (`devicectl menu`, which calls `qs ipc call devices toggle`) | the same choices in rofi, same key; `devicectl` in a terminal (modules/devices) |
| VPN: Windscribe and Tailscale (`apps/Vpn/`) | the shield in the bar, SUPER+SHIFT+V, "VPN" in the launcher (`qs ipc call vpn toggle`) | the Windscribe app; `windscribe-cli` and `tailscale` in a terminal (modules/vpn) |
| Notifications (`apps/Notifications/`): popups and centre, once chosen with `settingsctl notifications quickshell` | by themselves; centre: SUPER+CTRL+comma, the bar's bell (`notifyctl toggle`) | swaync: starts by itself whenever a notification comes and Quickshell is not there (see "Notifications") |
| Bar (`apps/Bar/`), the default | always, unless `settingsctl bar waybar` was chosen (or Settings > Appearance > Bar program) | Waybar: starts by itself whenever the Quickshell bar is not there (see "Bar") |

## Layout

| Path | What |
|---|---|
| `shell.qml` | entry point: loads every app |
| `Theme.qml` | colours of the active theme (`Theme.accent`, ...), from `~/.local/state/theme/current/quickshell.json` (modules/theme); `themectl` tells it to reload on every switch (`qs ipc call theme reload`) |
| `common/` | pieces shared by several apps: the carousel of slanted cards (`CoverFlow`, `CoverSlot`, `CoverStage`); `ScrollFade` (a list fades at its top / bottom edge where more can be scrolled to: `ScrollFade { target: list; color: <colour behind the list> }`); `Peek` (an app's card as a hover preview from the bar); `Players` (which media player is shown, its icon and window) and `Cover` (its picture, checked first), for the media card and the quick panel |
| `common/Qalc.qml` + `qalc.js` | a typed calculation answered by qalc, for the calculator and the launcher's `=` (see "Calculator") |
| `apps/<Name>/` | one folder per app; each has an `IpcHandler` so a Hyprland key can open it |
| `systemd/quickshell.service` | runs one Quickshell in the background (linked into `~/.config/systemd/user/`, enabled by `install-config.sh`) |

Keys for the apps are in `config/hypr/bindings.lua`, like all keys.

## Bar

`apps/Bar/`: a Quickshell copy of the Waybar bar, with **real hover cards**
(Waybar can only show tooltips). This bar is the **default**, Waybar the
**fallback**; only one of the two runs. The hover cards are the Quickshell
apps themselves (Weather, ClockCard, System), shown without keyboard focus.

```bash
settingsctl bar status        # which one is chosen, which one runs
settingsctl bar quickshell    # the Quickshell bar (the default): forgets a "waybar" choice
settingsctl bar waybar        # Waybar instead; kept for the next logins
```

Also Settings > Appearance > Bar program. The choice is the setting
`bar.app`, saved by `settingsctl` (`modules/settings`) in
`~/.config/arch-build/settings.json` and written out as
`~/.config/arch-build/overrides/bar.json` (with the bar's position and
height), which the bar reads.

**Same as Waybar:** every item of `config/waybar/config.jsonc` in the same
order, the same clicks / right clicks / scrolling (the bar runs the
command lines written there, as they are), the same scripts for the data
(`stay-awake`, `night-light`, `modectl`, `sysup`, `privacy`, `swaync-client
-swb`, the weather app's data), the same look (design B: thin line, the
active workspace underlined, theme colours that follow `themectl`), position
and height from the settings, one bar per screen, windows kept clear of it.
SUPER+SHIFT+SPACE hides / shows whichever bar runs. Change an item or a
click in both files (`config.jsonc` and `apps/Bar/BarWindow.qml`).

**Hover:** resting the mouse on the **clock**, the **weather**, **network**,
**VPN**, **CPU**, **RAM** or **battery** shows its card (media / calendar, forecast,
VPN, system panel) as a *peek*:
it takes no keys (typing goes on in your window), only the card itself takes
clicks, and it closes when the mouse has left the item and the card. A click
on the item pins it (the normal card, with its keys). While a card is pinned
no peek opens over it. Scrolling over the clock while its card is open
changes the month (like Waybar's calendar tooltip), or the volume on its media
tab. The clock itself is in the exact middle of the bar (Waybar centres the whole
group), except where the screen is too narrow. The other items show a
small tooltip (Waybar's text). The tray hides in a drawer like Waybar's: hover
the arrow.

**One bar, never none:**

| Situation | What happens |
|---|---|
| `settingsctl bar quickshell` | the bar appears and stops `waybar.service` once its window is there; if it does not answer within 8 s the choice goes back to Waybar |
| Login, Quickshell chosen | `waybar.service` asks the bar (`qs ipc call bar owns`) for up to 15 s and only stays away when it answers |
| Quickshell crashes | `quickshell.service` starts Waybar (`OnFailure=`) and restarts itself; the bar stops Waybar again when it is back |
| Quickshell's config does not load (e.g. after an update), Quickshell missing | Waybar starts (its start check sees no answer, a failed or restarting Quickshell, or no `qs`) |
| Quickshell restarted by hand | its start asks systemd to start Waybar too, which stays away once the bar answers |
| KDE Plasma | neither runs (`modules/plasma`: Hyprland-only drop-ins) |

The Waybar side is a drop-in, `modules/settings/waybar.service.d/bar-choice.conf`
(linked into `~/.config/systemd/user/` by `install-config.sh`).

**Getting Waybar back by hand** (from a terminal, or a text console:
CTRL+ALT+F3, log in; Hyprland keeps running on its own console):

```bash
settingsctl bar waybar                    # the normal way, works from a text console too
# without settingsctl: the file says which bar; remove it and start Waybar
rm ~/.config/arch-build/overrides/bar.json && systemctl --user start waybar
```

(The second way lasts until `settingsctl` writes the file again; run
`settingsctl bar waybar` once it works.) Back to the desktop: CTRL+ALT+F1
or F2.

**Refreshing:** scripts tell Waybar with a signal (`pkill -RTMIN+N waybar`)
and this bar with `qs ipc call bar refresh <item>`, on the same line
(`stay-awake`, `night-light`, `modectl`, `sysup`). Clock, workspaces,
sound, network, Bluetooth, battery and tray follow Quickshell's services
at once; CPU / RAM are read every 5 s, the camera every 5 s, the rest every
minute or ten (Waybar's intervals). Nothing runs while Waybar is chosen.

**Light:** while Waybar is chosen the bar has no windows and runs no
scripts; it does not even start Quickshell's tray service (two tray hosts
would compete).

| File | What |
|---|---|
| `Bar.qml` | the choice (`bar.json`), the data of every item, IPC |
| `BarWindow.qml` | one bar on one screen: the items, their clicks |
| `Chip.qml` | one item: text, hover colour, clicks, wheel, tooltip, hover card |
| `PeekLink.qml` | opens / closes an app's card as a peek (with `common/Peek.qml`) |
| `ScriptStatus.qml` | runs one of Waybar's JSON scripts (text, class, tooltip) |
| `Workspaces.qml` | workspace numbers (1-5 always, more while they exist) |
| `Tray.qml` | the tray drawer |

IPC `bar`: `toggle` (hide / show), `reload` (re-read `bar.json`; settingsctl
calls it), `owns` (`true` while this bar is the bar), `refresh <item>`,
`status` (what every item shows, as JSON), `peek weather|calendar|system|vpn|none`
(a hover card without a mouse, for checking).

Not the same as Waybar (yet): Waybar's own tooltips for the tray icons are
not shown; the network tooltip asks NetworkManager (`nmcli`) when it opens.
Untested on real hardware: `docs/real-machine-tests.md` ("Quickshell bar").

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

## Cheat sheet search

On a keys page `/` searches **every page** (`KeySearch.qml`): each word typed
must be in the keys, the explanation or the box title ("move group" finds
"Move window into the group..."). ↓ ↑ move while typing; Enter ends typing,
then j / k and g / G move too; Enter on a result opens its page, scrolled to
the box, with the shortcut marked; Esc clears. The filter and the typing are
shared with the Packages tab (`Search.js`). Check without looking:
`qs ipc call cheatsheet find "group"`, `... status`, `... press j`.

## Clipboard history

`apps/Clipboard/`: the last 15 copies, the pinned ones first. The chosen entry
is shown beside the list with its own lines, as a picture or as a colour
(below the list on a narrow screen, not at all if that is also very low). cliphist keeps the history; everything about
what is stored and for how long is in `modules/clipboard/README.md`.

| Key | What |
|---|---|
| letters | search at once: the first 1000 characters of each entry, and its kind ("image", "link", "colour", "code", "file") |
| ↓ ↑, Ctrl+j / k (or n / p), Page keys, Ctrl+g / Ctrl+Shift+g (Ctrl+Home / End) | move; it starts on the newest copy, below the pins |
| Shift+↓ ↑, Ctrl+Shift+j / k | scroll the preview |
| Enter, click, tap | copy it back; the window closes when Ctrl+V is ready |
| Delete, the x | remove it (Ctrl+d deletes a typed letter) |
| Alt+P, the pin | pin / unpin: pins survive the limit and "clear all", until logout (or a crash of `cliphist.service`) |
| Alt+S, click on the preview | show / hide what looks like a password (dots until then, and again when another entry is chosen) |
| Alt+Delete, "Clear all" | asks first: y / n, or ← → (h l) and Enter |

| File | What |
|---|---|
| `Clipboard.qml` | the window, the keys, IPC |
| `ClipRow.qml`, `ClipPreview.qml`, `Swatch.qml` | one entry in the list, the chosen one in full, a colour |
| `kinds.js` | what an entry is (link, colour, file, code, ...); only for display |
| `clipboard-data` | reads and changes the history and the pins, copies back byte for byte with the right type |

**Private and not to be trusted:** contents are only in memory while the window
is open, and in RAM files only you can read (`$XDG_RUNTIME_DIR`: pins,
pictures); never in a log or on a command line. Everything is shown as plain
text; control characters, invisible characters and marks that reverse the reading
direction get a visible sign, so a copied command can't look like another one.
What is a picture is decided by the content, not by cliphist's note; pictures
above 60 megapixels are not opened.

IPC `clipboard`: `toggle`, `open TEXT`, `clear` (the question), `close`; `menu TIME WHAT TEXT`
(what `clipboard-menu` calls: too old = ignored, rofi is open by then), and for
checking `type TEXT`, `press KEY`, `status` (kinds and numbers, no contents).

## Workspace overview

`apps/Overview/` (SUPER+E): every workspace in use as a small copy of the
screen, with pictures of its windows in their real places, as big as there is
room; the empty workspaces are a row of numbers below. Keys and mouse:
`docs/shortcuts.md` ("Overview"). Moving = `hl.dsp.window.move` with the
window's address, so it works for windows that are not focused.

| File | What |
|---|---|
| `Overview.qml` | data (`hyprctl -j`), places, selection, keys, drag, actions, IPC, the window |
| `WorkspaceCell.qml` | one workspace: number, title, miniature |
| `WindowBox.qml` | one window in it: picture, icon, title, click / drag |
| `WindowPreview.qml` | the picture of a window (Quickshell's `ScreencopyView`) |

Cost: nothing while closed; while open it reads `hyprctl` every 1.5 s and
takes a new picture of every window once a second. Pictures off (icons and
titles only): `qs ipc call overview previews off`, or `previews: false` in
`Overview.qml` to keep it. They hung the virtual GPU of the VM this was first
built in; on the laptop they work.

IPC: `overview` (`toggle`, `open`, `close`, `status`, `press <key>`,
`at <x> <y>` = the workspace at a screen point, `layout <workspace>` = where
its miniature and window boxes are, `previews on|off`).

## Notifications

`apps/Notifications/`: popups (bottom right, at most five, in the lower half
of the screen) and a centre with the history, on Quickshell's own
notification service. **One program at a time** owns the bus name
`org.freedesktop.Notifications`: Quickshell or swaync. How the switch and the
fallback work, and how to go back: `modules/notifications/README.md`.

- **Popups:** low 5 s, normal 10 s, critical until dismissed (settings), or
  the time the sender asks for. The mouse on one stops its clock. Click = its
  main action (none: just dismissed), right click or × = dismiss, pull it to
  the side = dismiss. A new one never moves the others under the mouse.
- **Not shown as popup, only kept in the centre:** with do not disturb, over
  a fullscreen window (unless "Popups over fullscreen" is on), and when one
  app sends more than 8 in 10 s, or five critical ones are on the screen.
  **Critical ones always show** (low battery).
- **Transient ones** (volume, brightness) are never kept.
- **Centre:** grouped by app, newest first. Up to 100, at most 40 per app;
  critical ones are dropped last. Only in memory: gone when Quickshell
  restarts (a reload of its files keeps them). Images are copied to
  `$XDG_RUNTIME_DIR` (readable only by you) while their notification is kept.
- **What apps send is not trusted:** plain text only (markup is removed), long
  texts are cut, no picture is loaded from the network, a link is a button
  that shows its host (http / https only) and opens only when pressed.
  Pictures are only shown as copies that `notes-data` has checked and written:
  drawing pixels whose size is a lie crashes Quickshell 0.3.
- **Web apps with their own look:** WhatsApp in Brave shows as "WhatsApp" in
  green with its logo, without Brave's name and the site's address; a click
  goes to its own window. Another web app: one line in `SITES` in `text.js`.
- Do not disturb is saved in swaync's own setting, so both agree on it.

| File | What |
|---|---|
| `Notes.qml` | the list, the service, limits, do not disturb, the handover, IPC |
| `NoteItem.qml` / `Note.qml` | one notification / its card |
| `Popups.qml` / `Centre.qml` / `Slide.qml` | the two windows / pulling a card away |
| `text.js` | plain text, login code, link |
| `SwayncWatch.qml` | mirror of swaync's notifications while that is the daemon |
| `WindowFinder.qml` | the window of the app that sent it |
| `notifyctl` | what the keys and bars call; swaync's start check |
| `notes-data` | helper: checks pictures (Python) |

```bash
qs ipc call notifications status     # what is shown, as JSON
qs ipc call notifications press j    # a key in the open centre (for checking)
```

## Quick panel

Quick access in a floating card at the top right, as tall as its content
(scrolls when the screen is too small); the gear opens the
settings app (below). Top to bottom: time + battery with calendar / lock / power menu /
settings buttons (the time, the date or the calendar button opens a month calendar; the
full calendar app opens from the bar's clock: see "Calendar");
a red privacy bar while an app uses the mic, screen or camera
(`modules/privacy/`); toggles (Wi-Fi, Bluetooth, Do not disturb, Night light,
Performance, Battery saver on laptops, Stay awake); brightness (the backlight, or software dimming
through hyprsunset when there is none); sound (volume, output choice, mic: its
icon mutes it, per-app volume); Wi-Fi networks (click to connect,
password field); Bluetooth devices (connect, pair, search); what's playing
(MPRIS); the latest notifications; tools (screenshot, colour picker,
clipboard, theme menu, cheat sheet, system panel, screens / projector).

**Notifications:** the same list as in "Notifications" above, whoever shows
them (`Notes.qml`; while that is swaync, `SwayncWatch.qml` mirrors it by
listening on your session bus).

- The panel shows the **newest four**, newest on top. × (x / Delete)
  dismisses one, and the next older one moves in at the bottom. "Clear all"
  clears everything; "N more in the notification centre" opens the centre.
- **The section does not shrink while the panel is open:** after dismissing,
  the freed room stays empty so nothing jumps under the mouse. It gets its
  real size the next time the panel opens.
- **Click / Enter = go on with it:** with Quickshell its main action (open
  this chat, this file), or when it has none the window of the app that sent
  it (found by the desktop entry or app name = window class, or by the
  sender's process id). While swaync shows them it is always the window:
  swaync has no way to run the action of one chosen notification from
  outside. No window found = the centre opens and nothing is dismissed.
- Notifications swaync got before Quickshell started show only as "N more":
  swaync has no call that lists what it holds.

Data comes from Quickshell's own services (Networking = NetworkManager,
Bluetooth = BlueZ, Pipewire, Mpris, UPower) and from our scripts for the
script-owned toggles (`night-light`, `modectl`,
`stay-awake`), so the bar and the panel always agree.

| File | What |
|---|---|
| `QuickPanel.qml` | the window, most sections, keys, IPC |
| `MediaSection.qml` | what's playing (MPRIS) |
| `NotesSection.qml` / `NoteCard.qml` | the notifications box / one notification |
| `Tile.qml` / `PSlider.qml` / `ListRow.qml` / `IconButton.qml` / `Block.qml` / `Heading.qml` | building blocks |
| `Calendar.qml` | month calendar (Monday first) |
| `PanelFocus.qml` | keyboard focus (j / k through everything, in screen order) |

```bash
qs ipc call quickpanel status     # what is shown / focused, as JSON (for checking)
qs ipc call quickpanel press j    # a key, as if typed (for checking): j k h l x q enter space esc tab delete, arrows
```

## Projector menu

`apps/Projector/Projector.qml`: five cards in the middle of the screen:
Laptop only, Extend, Mirror, External only, Display settings (opens the
settings app's Display page). The layout in use is marked "now"; with one
screen only "Laptop only" and the settings can be chosen.

The app decides nothing. `settingsctl projector <layout>`
(`modules/settings/sctl/projector.py`) works out what each screen has to
change and **tries** it; the menu then asks "Keep this layout?" and counts
down settingsctl's own 15 s timer, which goes back by itself, also when
Quickshell died or no screen shows a picture. The menu is drawn on every
screen, so the question is visible whichever screens the new layout uses.

Keys: h / l (← →, j / k, Tab) choose, 1-5 pick directly, Enter apply,
Esc / q close; while asking: y / Enter keep, n / Esc go back. IPC:
`projector` (`toggle`, `open`, `close`, `status`, `press <key>`).

## Power menu

`apps/PowerMenu/PowerMenu.qml`: large buttons in one row (two rows where the
screen is narrow) for lock, sleep, hibernate, log out, reboot, shut down. The last
three ask No / Yes in the same card, No chosen. It lies above everything, also
fullscreen windows. Keys: `docs/shortcuts.md` ("Power menu").

The app decides nothing: `power-menu list` says which entries exist (hidden in the
settings, can it hibernate), `power-menu do <id>` runs one, detached from Quickshell
(`modules/power-menu/README.md`). It closes before the command starts, so a double tap runs it once;
a held key only moves. Against a second click on the same spot: "Yes" lies over the
buttons that don't ask (or below all of them), "No" or nothing over those that do,
and a press that begins in the first half second of the question never counts.
Closed, nothing runs.

IPC: `powermenu` (`toggle`, `summon <until>`: toggle, but ignored after that time
in ms, used by the script; `open`, `close`, `status`, `press <key>`: a real key
press, `c` locks and `s` sleeps).

## System panel

`apps/System/`: one card under the bar at the right with six pages (Bluetooth: connect and pair; Network, `e`: choose a Wi-Fi network). Every
bar item opens its own page (network, CPU, RAM, battery); storage has no bar
item and is one key away. `system-data` leaves out what a machine lacks
(battery, fan, temperature sensor), and the panel hides it.

| Page | Shows |
|---|---|
| CPU | total load, every core with its last minute (P = fast, E = efficient), last minute, temperature, clock, fan, load, top programs |
| Memory | used / cache / free, last minute, swap, memory shortage, top programs |
| Network | connection, receiving / sending now and in the last minute, response time, lost packets, addresses, speed test |
| Battery | charge, time left, watts in or out, charge and power history (24 hours / 7 days), health, cycles |
| Storage | used / free, a ring of what uses the space with the biggest items of each group, other disks |

| File | What |
|---|---|
| `System.qml` | the window, page row, keys, IPC, the running processes (readings, scan, speed test) |
| `CpuPage.qml` ... `StoragePage.qml` | one page each |
| `Hero.qml`, `Stats.qml`, `Meter.qml`, `Heading.qml` | the big number, a row of facts, a labelled bar, a section title |
| `Chart.qml`, `Donut.qml`, `Programs.qml` | line chart (mouse = values at that moment), ring, program list |
| `system-data` | Python: all numbers, from `/proc`, `/sys`, NetworkManager and UPower (no packages, no root) |

**Light on resources:** `system-data live` runs only while the panel is open
(a reading every second, details only for the shown page) and stops when it
closes. The battery history is UPower's own record.

**Programs:** all processes of one name are one row. Memory shared between
processes is divided among them (PSS), so the numbers can be added up. Ending
asks first; only your own programs can be ended.

**What goes out to the internet:** while the *network* page is shown (also on
hover), a ping every 2 seconds to 1.1.1.1 (Cloudflare). The speed test only
runs when started; it exchanges zeros with speed.cloudflare.com for about 13
seconds, which can be several 100 MB on a fast line: not for a phone hotspot.
The last result is kept in `~/.local/state/system-panel/`. After a lot of data
Cloudflare refuses for a while: the page then says from when it works again.

**Storage:** `du` over the system disk, at most every 10 minutes (r = now).
File sizes are before btrfs compression, so the groups can add up to more than
the used space. Snapshots need root to measure and are in "Other".

Keys: see `docs/shortcuts.md`. IPC: `system` (`toggle <page>`, `open <page>`,
`close`, `status`, `press <key>`; page = cpu, memory, network, battery,
storage or "" for the last one).

## Volume and brightness popup

`apps/Osd/Osd.qml`: a slim popup in the middle of the right edge, on the
focused screen, for 1.5 s after a volume, microphone, audio output,
brightness or keyboard light key. It only shows values;
`modules/media-keys/media` changes them and calls it once per key press, so
sliders elsewhere never open it. The volume's bar goes to 150 %: the line
marks 100 %, the part above it is in the warning colour. It takes neither
keys nor clicks (what is below it stays usable), lies above fullscreen
windows and also shows with do-not-disturb on.

```bash
media volume up                                       # the normal way
qs ipc call -- osd show volume 120 no "" 0            # only the popup: kind, %, muted, text, time stamp
qs ipc call osd status                                # what it shows; `osd close` hides it
```

The time stamp (microseconds) lets it ignore an older value that arrives
late while a key is held (only while it is on screen, and up to 2 s older).

## Devices

`apps/Devices/` (SUPER+CTRL+D): USB sticks, disks, SD cards, encrypted disks
and phones, how full they are, and what can be done with each one now. The app
only shows and asks: `modules/devices/devicectl` finds the devices and does
everything (what and why: its README). Keys: `docs/shortcuts.md` ("Devices").

| File | What |
|---|---|
| `Devices.qml` | the window, the list, keys, IPC, the running actions and their answers |
| `DeviceRow.qml` | one device: details or what is happening, its buttons |
| `PassField.qml` | the passphrase of an encrypted disk |

- `devicectl follow` runs only while the panel is open and sends the list again
  after a change (no polling). Closed: nothing runs, except an eject that is
  not finished; its result then comes as a notification.
- An ejected stick keeps its row ("Safe to remove") until the panel closes, so
  nothing jumps. One that was pulled out while open says so. "Safe to remove" is
  shown only when `devicectl` confirmed it; every other end says what is known
  (table in the module's README).
- When the chosen device disappears, none is chosen: the next key must not hit
  its neighbour. A button counts only if it still belongs to the same device
  when the finger or mouse button comes up.
- The passphrase goes to `devicectl` through a pipe; the field is cleared when it
  is sent and when another disk is asked for. While shown it can't be copied.

IPC: `devices` (`toggle`, `open`, `close`, `unlock <id>` = ask for its
passphrase, `status`, `press <key>`).

## Weather

The forecast card (`apps/Weather/Weather.qml`): click the weather in the bar
(`qs ipc call weather toggle`). Data, icons and texts come from
`modules/weather/weather data`, fetched at start and every 30 minutes, so the
card opens without waiting. Fallback: the bar's tooltip. Details:
`modules/weather/README.md`.

## Media

First tab of the card under the clock (second: Calendar, which comes first when
no player exists). Shows what plays in **any app that speaks MPRIS**: Spotify, a
browser (YouTube), mpv with `mpv-mpris`, ... : cover, title, artist, album,
position to drag, play / pause, next / previous, shuffle, repeat, that app's own
volume, a click on the app's name shows its window. With several players a row of
buttons switches between them; `playerctld` is left out (it repeats another one).
While the card or the quick panel is open the player shown stays, also when it is
paused or another app starts. Else: what plays, then what played last, also after a
restart (`~/.local/state/arch-build/media/last-player`, only the app's name).
A browser may send a new title with the picture of the video before: then no picture.
What a player can't do is dimmed. The colours come from the cover, moved as far
as needed to stay readable (`colors.js`). Keys: `docs/shortcuts.md` ("Media").

**Spotify** adds, through its Web API: playlists (search, start, look inside),
the queue, like / unlike, on which device it plays. The lists open beside the player
only when asked for (the Playlists button, e, 1 / 2 / 3), below it on a screen too
narrow for two columns. Without a login or without
internet everything else works. To connect, once:

1. developer.spotify.com > Dashboard > Create app; Redirect URI
   `http://127.0.0.1:3000/callback`, API: Web API. Personal use is free.
2. Put its Client ID (no secret is needed) into a file:
   `~/.config/arch-build/media/spotify-client-id`, mode 600. Never into this repo.
3. "Connect Spotify" in the card (or c), read what is asked for, then "Open Spotify's
   page" and allow it in the browser. Same in a terminal:
   `~/.config/quickshell/apps/Media/media-data login`; `... logout` forgets it.

Spotify ends a login after 6 months; the card then says "Connect Spotify again".
Starting playlists needs Spotify Premium; without it the Spotify app is asked to
open the playlist. **Liked Songs** comes first in the list; it is no playlist for
Spotify's API, so its songs are sent as a list. Some playlists
(Spotify's own) can be started but not looked into: the card says so.

**Order:** the playlists played most come first: songs of the last half year, counted
from Spotify's history (all devices; it only holds the last 50 songs, so it is read
when the card opens and after every 25 songs here). An older login lacks the
permission: "allow it once" below the list (or c); until then only playlists started
here count. Inside a playlist the **newest song is on top**, and without shuffle it
also plays from there down: Spotify itself only goes from old to new, so the songs
are sent as a list (at most 500). With shuffle the playlist itself is started. All
songs are read, page by page from the end, and kept in `~/.cache/arch-build/media/songs`
until the playlist changes.

**Light and safe:** closed, nothing runs: the helper `media-data` lives only while
the media tab is open. No polling of Spotify: it is asked when the card opens, when
the song changes and after an action; playlists are kept for 10 minutes, covers in
`~/.cache/arch-build/media`; "wait" answers (429) are obeyed. The login is PKCE; the
tokens are in `~/.local/state/arch-build/media/` (mode 600), never printed and never
on a command line. The page that takes the browser's answer listens on 127.0.0.1
only, for one answer with the right `state` (others get an error and change nothing),
at most 3 minutes. The browser is started with a local address that works once and
sends it on to Spotify, so the login address is in no process list or journal. Covers must be https
or a local file, a real picture and under 5 MB.

**Volume:** Spotify and mpv obey MPRIS; browsers accept it and do nothing (measured
with Brave), so theirs is changed in Pipewire, which only works while they make sound.
A browser has one sound stream per tab: the one named like the video is changed; if
that is not clear, all of them together, and the card says so.

Looked at for ideas (own code, nothing copied): KDE Plasma's Media Player (a button
per player, its keys), GNOME's media controls (in the clock's menu, a click shows the
app), DankMaterialShell (MIT; leaving `playerctld` out).

| File | What |
|---|---|
| `MediaPage.qml` | the tab: the player, colours, keys |
| `SpotifyPanel.qml` / `SpotifyRow.qml` | playlists, queue, devices, connecting / one line of a list |
| `Spotify.qml` | what Spotify's API said, when to ask again; runs `media-data` |
| `media-data` | Python, standard library only: the API, the login, checked covers |
| `Volume.qml` | MPRIS, Pipewire or Spotify's API: whichever works for the player |
| `Slider.qml` / `MediaButton.qml` / `colors.js` | building blocks |

IPC `media`: `toggle`, `open`, `close`, `status` (JSON), `press <key>`.

## Calculator

`apps/Calculator/`, with qalc (libqalculate) behind it. Keys: `docs/shortcuts.md`
("Calculator"). The history holds 50 calculations, only in memory: it is gone when
Quickshell ends.

`common/qalc.js` turns what is typed into what qalc understands, for the launcher's
`=` too. A sum that can be read in two ways is asked back or explained under the
result ("read as ..."), never answered silently:

- **Comma and dot** are both a decimal sign: `1,5+1` = 2.5; `1.234,5` and `1 234,5`
  are 1234.5. `1,000` and `1.000` are 1, and the line below says so. `1'000` is 1000. In a function with several
  values, `;` or a comma with a space stands between them; `max(1,5)` is asked back.
- `15% of 80`, `80+15%` = 92, `100/10%` = 1000; `10%3` is the remainder.
- `8/2(2+2)` = 16, from left to right. `log` is the natural logarithm in qalc: it
  says so; `log10` is the other one. Angles are radians without `°`.
- `12:4` divides; h:mm with two digits (`10:30`, `1h30m`) is a time, which the line
  below says. `2026-12-24` and `24.12.2026` are days: `2026-12-24 - today`.
- `20 C + 5 C` is about degrees; `68 °F + 1` asks for the unit.
- Polish habits: `15% z 80`, `2 mln`, `3 tys`, `tg`, `ctg`, `NWD`, `NWW`, `zł`.
- Unknown words are an error (qalc alone reads `foo` as femto-byte-byte).

Going on after Enter (and Tab, "ans") uses the number only when it is shown in full,
otherwise the sum in brackets: `1/3`, then `*3`, is `(1/3)*3` = 1.

**Security:** qalc has functions that run programs and read or write files, and
others that build such a call from pieces of text. So there are two barriers, both in
`common/qalc.js`: only the functions in `FUNCTIONS` pass, and no quoted text; and qalc
runs in a closed box (bubblewrap) without home folder, network and desktop, read-only.
Without bubblewrap there is no result. What is typed is one argument, never a shell
command. qalc gets 2 seconds and 700 MB, and stops when you type on or close the window
(only an Enter still waiting for its result is finished, and copied).
**Exchange rates** are the ones on this computer, with their date; nothing is
downloaded by itself. New ones when you want them: `qalc -e 1` (goes online,
to the European Central Bank).

IPC `calculator`: `toggle`, `open <text>`, `summon <until ms> <text>`, `close`, `type <text>`, `press <key>`,
`button <label>`, `status` (JSON).

## Calendar

**Card** (`apps/Clock/ClockCard.qml`): click the clock in the bar (`qs ipc
call calendar toggle`), its Calendar tab (`qs ipc call calendar open`). Time, date with ISO week number, the month with week
numbers and a dot on days with events, the next four events. h / l (← →)
change the month, t goes back to today; a second click, a click elsewhere,
Esc or q close it. **Enter, c or a click on a day opens the app.**
Fallback: Waybar's calendar tooltip on hover.

**App** (`CalendarApp.qml`, `qs ipc call calendar app`): month, week and
agenda views (m / w / a), the selected day's events with their details on
the right, a "New event" form (n). Keys: `docs/shortcuts.md` ("Calendar").

**Events** are iCalendar files: `~/.local/share/calendars/<calendar>/*.ics`
(one folder per calendar; one event per file or many, both work).
`calendar-data` (Python, standard library only) reads them; the app shows
about 16 months around the day you look at.

- Everything is **read-only**, except `calendars/local/`: the form writes one
  `.ics` file per new event there (private, mode 0600), and x x removes only
  such an event. To change an event, edit or delete its file.
- Repeating events: daily, weekly (on chosen weekdays), monthly (same day,
  or e.g. "2nd Tuesday"), yearly; with interval, count, end date, left-out
  dates and single moved dates. A rule it doesn't know is shown once, on its
  first day, and the bottom line says so.
- Times with a time zone are shown in this machine's time. Events made here
  have no zone ("floating": 10:00 means 10:00 wherever the laptop is).
- Texts from the files are always shown as plain text (no markup, no links
  followed, nothing fetched).
- Colours: a calendar folder's `color` file (`#rrggbb`), else a theme colour
  per calendar. Name: its `displayname` file, else the folder name.

**Syncing (not set up; the hook is the folder layout).** The folders are the
"vdir" format, so [vdirsyncer](https://vdirsyncer.pimutils.org) (official
repos; add it to `packages.txt` when you start using it) can keep them in
step with a CalDAV server (Nextcloud, Radicale, Fastmail...), both
directions, including `local/`:

```ini
# ~/.config/vdirsyncer/config (per machine, never in this repo: it names your account)
[general]
status_path = "~/.local/state/vdirsyncer/"

[pair calendars]
a = "calendars_local"
b = "calendars_remote"
collections = ["from a", "from b"]
metadata = ["color", "displayname"]

[storage calendars_local]
type = "filesystem"
path = "~/.local/share/calendars/"
fileext = ".ics"

[storage calendars_remote]
type = "caldav"
url = "https://example.org/dav/"
username = "me"
password.fetch = ["command", "secret-tool", "lookup", "service", "caldav"]   # from the keyring, never typed here
```

Then `vdirsyncer discover && vdirsyncer sync`; for a schedule, see whether
the package brought a user timer (`systemctl --user list-unit-files
'vdirsyncer*'`). Not tried here: no account in the VM. The calendar app
needs nothing more: press r, or open it again. `khal` (terminal) reads the
same folders.

| File | What |
|---|---|
| `ClockCard.qml` | the card with its two tabs; owns the events, the app and the `calendar` and `media` IPC |
| `CalendarPage.qml` | the calendar tab |
| `CalendarApp.qml` | the app's window, views, keys |
| `MonthView.qml` / `WeekView.qml` / `AgendaView.qml` | the three views (the card uses the month view in its compact form) |
| `DayPanel.qml` | the selected day's events (right side) |
| `EventDialog.qml` | the "New event" form |
| `Events.qml` | runs `calendar-data`, keeps the events by day |
| `Dates.js` | day arithmetic, ISO week numbers |
| `calendar-data` | reads the `.ics` files (`list <from> <to>`), `add`, `delete` |

IPC `calendar`: `toggle`, `open`, `close` (card), `app`, `day <YYYY-MM-DD>`,
`add <day> <start> <end> <title> <place>`, `status`, `press <key>`.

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

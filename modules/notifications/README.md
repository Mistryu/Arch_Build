# Module: notifications (Quickshell, swaync)

Two programs can show notifications; one at a time does:

| | |
|---|---|
| **Quickshell** (`config/quickshell/apps/Notifications/`) | popups and centre in this desktop's look, once chosen |
| **swaync** | the fallback; also what runs until you choose |

```bash
settingsctl notifications               # which one is chosen, which one shows them now
settingsctl notifications quickshell
settingsctl notifications swaync        # go back
```

Also Settings > Notifications > Shown by. The choice is the setting
`notify.app`, written to `~/.config/arch-build/overrides/notifications.json`.
**No such file = swaync:** pulling this repo changes nothing on a machine
that is already set up, and running the installer again doesn't either. Only a
new installation (nothing of ours in `~/.config` before) starts with Quickshell.
Resetting settings never switches the program: it keeps the one in use.

## The switch

- **To Quickshell:** it waits until swaync holds no notification any more and
  has been quiet for 12 s, then stops swaync and takes the name. Dismiss or read
  what is there (SUPER+SHIFT+comma) and it happens by itself.
- **Quickshell ends** (crash, stop, does not load): `quickshell.service` calls
  `notifyctl gone`, which starts `swaync.service` at once (not when the session
  ends). swaync's start check (`swaync.service.d/quickshell-first.conf` ->
  `notifyctl may-start`) waits only while Quickshell is about to come back
  after a crash, 8 s at most. The bus keeps notifications meanwhile and
  Quickshell shows them. It starts at once when Quickshell was stopped or
  its files don't load. Any problem with the check also means: start.
- **Quickshell back:** as in the first point.
- **To swaync:** Quickshell cannot let go of the name, so it is restarted
  (open panels close, the list is emptied).
- Lost in a crash: the history (memory only). A Quickshell that *hangs*
  without ending keeps the name: `systemctl --user kill -s KILL quickshell`
  (it starts again). Before the critical battery warning `powerctl` checks for
  that and does it by itself.
- After too many crashes in a row systemd gives up on Quickshell (swaync stays):
  `systemctl --user reset-failed quickshell; systemctl --user start quickshell`

**What can still be lost:** swaync 0.12.7 takes the bus name a moment before it
can show anything, and drops what the bus had kept for it; the sender hears
nothing. `notify-send` and our scripts are safe (they ask the server
something first), programs that send at once (browsers, some apps) are not.
Measured with 10 such messages per second, lost:

| | before | now |
|---|---|---|
| Quickshell stopped | 17 | 2 (about 0.2 s) |
| Quickshell crashed or killed, restarted | 0 | 0 |
| Quickshell restarted, its files don't load | not measured | 3 to 4 (about 0.4 s) |
| crashed **and** its files don't load | 31 (all) | 23 to 26 (about 2.5 s: until the restart fails) |
| swaync chosen | 2 | 2 to 3 |
| login with Quickshell | not measured | 0 |
| logout | | what comes while the session ends is lost, nothing can show it |
| several quick restarts of Quickshell in a row | | a few: swaync may step in between |
| Quickshell reloads its changed files (33 per second) | | 0 to 2 of 80: its own handover, not ours |

**Known limit:** a program that sends a picture with the wrong data type
(`image-data`) crashes Quickshell 0.3.2, and swaync too.

Go back by hand, without settingsctl:

```bash
rm ~/.config/arch-build/overrides/notifications.json
systemctl --user restart quickshell.service
systemctl --user start swaync.service
```

`notifyctl` (`config/quickshell/apps/Notifications/`) is what the keys, both
bars and the settings app call; it asks whichever program is there, and
gives Waybar's bell its state (`notifyctl feed`). When Quickshell has the name
but does not answer (after a changed file could not be loaded), it says so on
the screen: `systemctl --user restart quickshell`.

# swaync

| File | Linked to | What |
|---|---|---|
| `swaync/config.json` | `~/.config/swaync/` (folder link) | settings |
| `swaync.service.d/` | `~/.config/systemd/user/swaync.service.d` | start check, settings app's config |

The fullscreen hook lives in `config/hypr/windows.lua`, the keys in
`config/hypr/bindings.lua`. Package: `swaync` (`@stage base`, its systemd
unit enabled by `install-base.sh`).

`swaync/config.json` is the package default
(`/etc/xdg/swaync/config.json`) with the changes below. swaync's JSON allows
**no comments**, so the notes live here. All options:
`/etc/xdg/swaync/configSchema.json`. Apply changes: `swaync-client -R`.
`style.css`: package default until the theme module.

## Changed from the default

| Option | Value | Default | Why |
|---|---|---|---|
| `positionY` | `bottom` | `top` | Popups and centre bottom right, away from the bar. |
| `layer` | `top` | `overlay` | Below fullscreen windows. Not enough on its own: Hyprland puts a popup that *appears* during fullscreen above it. |
| `notification-grouping` | `true` | `false` | Grouped by app, the same as Quickshell's centre (Settings > Notifications > Group by app). |
| `notification-visibility` | removed | example rule | The package only ships an example entry there. |

## No popups over fullscreen

A hook in `config/hypr/windows.lua` adds a swaync **inhibitor** named
`fullscreen` while the focused window is fullscreen and removes it otherwise
(checked on every fullscreen and focus change). While inhibited, new
notifications skip the popup and go straight to the notification centre (the
bar's bell still counts them). To see popups over fullscreen instead: delete
that hook and set `layer` back to `overlay`.
Check: `swaync-client -I` prints `true` while a fullscreen window is focused.

## Kept on purpose

- Timeouts: normal 10 s, low 5 s, critical until dismissed.
- `notification-2fa-action: true`: when a notification's text contains a
  code (3-8 digits, or `123 456` / `123-456`), it gets a `COPY "123456"`
  button. The code is copied like any normal copy, so it also lands in the
  clipboard history (cliphist keeps 15 entries and is wiped at every login).
- History lives in memory only: gone after logout.

## Keys (config/hypr/bindings.lua), for both programs

| Keys | Action |
|---|---|
| SUPER+comma | Dismiss newest |
| SUPER+SHIFT+comma | Dismiss all |
| SUPER+ALT+comma | Run newest notification's main action |
| SUPER+CTRL+comma | Notification centre (history, DND switch) |
| SUPER+CTRL+ALT+comma | Do not disturb on / off |

The bar's bell: left click = centre, right click = DND.

## Check / debug

```bash
systemctl --user status swaync
journalctl --user -u swaync -b      # "Parse error" = broken config.json
qs log                              # Quickshell's messages
qs ipc call notifications status    # Quickshell: owner, list, popups
notify-send "Test" "Hello"
```

## Settings app

Position, timeouts and widths can be changed in the settings app
(Notifications page). swaync's JSON has no include, so `settingsctl`
(modules/settings) writes a full copy of `config.json` with the changes
merged in to `~/.config/arch-build/overrides/swaync.json`, and the drop-in
`swaync.service.d/settings-override.conf` (linked to
`~/.config/systemd/user/swaync.service.d`) starts swaync with that file
while it exists. Nothing changed there = this folder's `config.json`.
After editing `config.json` by hand while overrides exist: `settingsctl apply`.

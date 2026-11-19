# Module: lock

Lock screen (hyprlock) and idle handling (hypridle). Security-relevant.

## Files

| File | Linked to | What |
|---|---|---|
| this folder | `~/.config/lock` (folder link) | configs read from there |
| `hyprlock.conf` | (via the folder) | the lock screen |
| `hypridle.conf` | (via the folder) | idle timeline, lock before sleep |
| `stay-awake` | `~/.local/bin/stay-awake` | pause the timeline: `toggle` / `on` / `off` / `status` (bar eye, quick panel) |
| `lock-screen` | `~/.local/bin/lock-screen` | lock now (SUPER+CTRL+L, power menu): through hypridle, or hyprlock directly when hypridle isn't running; `--wait` returns once locked (used before Sleep) |
| `hypridle.service.d/` | `~/.config/systemd/user/hypridle.service.d` | drop-in: start hypridle with `-c ~/.config/lock/hypridle.conf` |

`hypridle.service` is enabled by `install-config.sh` (`USER_UNITS`).
Packages: `hyprlock`, `hypridle`, `brightnessctl` (`@stage base`).

## Timeline (idle = no keyboard / mouse input)

| Plugged in | On battery | Step |
|---|---|---|
| 2.5 min | 1.5 min | Dim screen, keyboard backlight off (laptop) |
| 5 min | 5 min | **Lock**, with a **10 s grace period** (input in the first 10 s unlocks without password) |
| 5.5 min | 5.5 min | Screen off |
| 30 min | 15 min | **Sleep** (suspend to RAM; never shut down) |

A machine without a battery always uses the "plugged in" column. How the
two columns work: dim, screen off and sleep each have two listeners in
`hypridle.conf`, and each runs `powerctl idle <step> ac|battery`
(`modules/power`), which does the step only on that power source. Set a
"plugged in" time to never in the settings app to sleep only on battery.
**The lock listener does not go through powerctl**: locking never depends
on another script.

"Stay awake" pauses all of it: the eye in the bar or the quick panel
(SUPER+A). Both run `stay-awake`, which starts a `systemd-inhibit --what=idle`
in a user unit; hypridle respects it. While on, the screen doesn't lock by
itself (lid / suspend / SUPER+CTRL+L still lock). It ends at log out.

**Locks without grace:** SUPER+CTRL+L, power menu → Lock, closing the lid,
power menu → Suspend: they all run `loginctl lock-session` → hypridle's
`lock_cmd`. hypridle also locks **before every suspend** (`before_sleep_cmd`),
so the machine never wakes up unlocked.

## Security decisions

- **Background is a wallpaper, not a desktop screenshot**: a blurred
  screenshot still hints at what's open. It's the current desktop wallpaper
  (`~/.local/state/wallpaper/current`, modules/wallpaper), blurred and
  darkened. Colours come from the active theme (`source =` the file
  themectl generates, modules/theme).
- **Testing the look without typing the password:** `pkill -USR1 hyprlock`
  unlocks (hyprlock's documented signal). It takes a second to exit.
- **Grace only on the idle lock.** A manual lock means "I'm leaving now".
- **`misc:allow_session_lock_restore` stays `false`** (Hyprland's default).
  While locked, Hyprland refuses any second lock client. With `true`, after a
  hyprlock crash any program running as you could connect as a "new lock
  screen" and unlock without a password.

## If hyprlock crashes

The session **stays locked**: Hyprland shows its "lockscreen app died" screen.
To get back in (the password is still needed, on the console):

1. Ctrl+Alt+F3, log in.
2. `hyprctl --instance 0 eval 'hl.clear_crashed_lockscreen()'`
   (if that doesn't help: `killall -9 hyprlock`, then run it again)
3. Ctrl+D to log out of the console, Ctrl+Alt+F1 or F2 back to Hyprland.

## Check / debug

```bash
systemctl --user status hypridle       # running, with -c ~/.config/lock/...
loginctl lock-session                  # lock now
journalctl --user -u hypridle -b
```

## Settings app

The timeline's times are variables at the top of `hypridle.conf`
(`$dim_after`, `$lock_after`, `$lock_grace`, `$screen_off_after`,
`$suspend_after`, and `$dim_after_battery`, `$screen_off_after_battery`,
`$suspend_after_battery`): the shared defaults. The settings app (Power & Lock;
`settingsctl set idle.lock 600`, modules/settings) redefines them in
`~/.config/arch-build/overrides/hypridle.conf`, which the config sources.
The idle lock can be moved (1 to 60 min) but not switched off there.

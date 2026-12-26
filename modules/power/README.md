# Module: power

Laptop power: battery warnings, what happens when the battery is nearly
empty, the power profile by charger, and idle steps that come sooner on
battery. On a machine without a battery all of it stays quiet.

| File | Linked to | What |
|---|---|---|
| `powerctl` | `~/.local/bin/powerctl` | `watch` (the service), `check`, `source`, `percent`, `profile`, `status`, `idle <step> [ac\|battery]` |
| `power-watch.service` | `~/.config/systemd/user/power-watch.service` | runs `powerctl watch`; enabled by `install-config.sh` (`USER_UNITS`) |

Packages: none of its own. It uses `brightnessctl` and
`power-profiles-daemon` (`@stage base`), bash and systemd.

## What it does

| When | What |
|---|---|
| Battery at 15 % (not charging) | notification "Battery low", once |
| Battery at 5 % | critical notification (stays); **30 s later** the action: sleep (default), hibernate, shut down, or nothing. Plugging in within the 30 s cancels it |
| Charger plugged in / pulled | `modectl power`: Normal mode gets the "plugged in" or the "on battery" profile (balanced / power-saver). Performance mode and Battery saver keep theirs |
| Battery at the "Battery saver by itself" level (off by default) | `modectl saver`; back to Normal with the charger |
| Idle | dim, screen off and sleep have their own times on battery (`modules/lock/hypridle.conf`) |

**It does not depend on Quickshell, Waybar or UPower.** The battery is read
from `/sys/class/power_supply`; events come from `udevadm monitor` (plug,
unplug, a new percentage), plus one look a minute for batteries that report
nothing while draining. The warnings go through `notify-send` *and* the
journal (`journalctl -t powerctl`); the critical action only needs systemd.

Sleep and hibernate **lock first** (`lock-screen --wait`, as the power menu
does). If locking fails the laptop is left running rather than put to sleep
unlocked. Hibernate needs swap and a resume setup; where logind says it
can't, powerctl sleeps instead (and says so in the journal). After waking
up still unplugged and still critical, it warns and acts again.

## Who owns what

- **modectl** (`modules/mode`) is the only script that sets a power profile.
  It asks `powerctl profile` which one Normal mode gets right now.
- **powerctl** knows the power source and the battery, and tells modectl
  when the source changed.
- **settingsctl** (`modules/settings`) keeps the settings and writes them to
  `~/.config/arch-build/overrides/power.conf`, which powerctl reads at every
  look (no restart needed).
- **hypridle** (`modules/lock`) owns the idle timeline; its dim / screen off
  / sleep steps call `powerctl idle <step> ac|battery`, which does the step
  only on that power source. The **lock** step does not go through powerctl.

## Settings (settings app > Power & Lock)

| Key | Default | |
|---|---|---|
| `power.low` | 15 | % for the "low" notification |
| `power.critical` | 5 | % for the critical notification and action |
| `power.critical_action` | `suspend` | `none`, `suspend`, `hibernate`, `poweroff` |
| `idle.sleep_mode` | `suspend` | what the idle sleep step (`powerctl idle suspend`) does: `suspend`, `suspend-then-hibernate`, `hibernate`; plain sleep where hibernating is not set up |
| `power.auto_profile` | true | profile follows the charger (Normal mode) |
| `power.profile_ac` / `power.profile_battery` | `balanced` / `power-saver` | the two profiles |
| `power.saver_at` | 0 (never) | % at which Battery saver switches itself on |
| `idle.battery_dim` / `_screen_off` / `_suspend` | 90 / 330 / 900 s | idle steps on battery (0 = never) |

Without the app: `settingsctl set power.low 20`. "Battery saver" itself is a
mode of modectl (`modectl saver`, right click on the bar's gauge, a switch
in Power & Lock): the effects of Performance mode off, profile power-saver.

## Check / debug

```bash
powerctl status                         # source, charge, profile for Normal mode
systemctl --user status power-watch     # "active (exited)" = no battery here; "active (running)" on a laptop
journalctl -t powerctl                  # every warning and action
```

Before the critical warning powerctl asks Quickshell for an answer (2 s, only
when it shows the notifications): one that hangs is ended, so the warning is
seen (modules/notifications).

### Trying it without a battery (or without draining one)

`POWER_SUPPLY_DIR` points powerctl at a folder that looks like
`/sys/class/power_supply`; `POWERCTL_DRY_RUN=1` prints the critical action
and the profile switch instead of doing them (the notifications are real):

```bash
d=$(mktemp -d); mkdir "$d/BAT0"
echo Battery > "$d/BAT0/type"; echo Discharging > "$d/BAT0/status"; echo 4 > "$d/BAT0/capacity"
POWER_SUPPLY_DIR=$d POWERCTL_DRY_RUN=1 powerctl check     # critical notification, "[dry-run] lock, then systemctl suspend"
rm -f "$XDG_RUNTIME_DIR/powerctl.state"                   # forget the pretend state afterwards
```

The real-hardware checks are in `docs/real-machine-tests.md`.

Fallback: the bar's battery item still shows the charge (red under 10 %);
`powerprofilesctl set power-saver`; `systemctl suspend`.

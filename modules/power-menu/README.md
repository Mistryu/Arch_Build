# Module: power-menu

Lock, sleep, hibernate, log out, reboot, shut down.

| File | Linked to | What |
|---|---|---|
| `power-menu` | `~/.local/bin/power-menu` | The script: opens the menu, knows the entries, runs them |
| `config/quickshell/apps/PowerMenu/` | | The menu: buttons, the No / Yes question |

Key: **SUPER+ESCAPE** (`config/hypr/bindings.lua`). Without Quickshell the same
entries open in rofi. Packages: `quickshell`, `rofi`, `hyprshutdown`.

| Entry | Id | Runs | Asks? |
|---|---|---|---|
| Lock | `lock` | `lock-screen` (hypridle's lock_cmd, see `modules/lock`) | no |
| Sleep | `sleep` | `lock-screen --wait`, then `systemctl suspend` | no |
| Hibernate | `hibernate` | `lock-screen --wait`, then `systemctl hibernate`: apps saved to the encrypted disk, power off | no |
| Log out | `logout` | `hyprshutdown` (closes apps gracefully, ends Hyprland) | No / Yes |
| Reboot | `reboot` | `hyprshutdown -p "systemctl reboot"` | No / Yes |
| Shut down | `shutdown` | `hyprshutdown -p "systemctl poweroff"` | No / Yes |

"No" is chosen first, so an accidental Enter does nothing. "Yes" lies where
Lock, Sleep and Hibernate were (below all buttons when those are hidden), never
where a button that asks was. Hibernate is only
shown when the machine can do it (swap + resume). Entries can be hidden in
Settings > Power & Lock; of the file written there (`overrides/power-menu.conf`)
only the `hide=` line is read, nothing in it is run.

- **If locking fails, it does not sleep**: a notification says so.
- `power-menu list` prints the entries (`id|icon|name|ask`), `power-menu do <id>`
  runs one **without asking**: both are for the menus. One at a time: a second
  call while the script still works on the first is refused with a notification.
  Lock never waits. `hyprshutdown` goes to the background at once, so for the last
  three entries this covers only its start, not the closing of the apps after it.
- `do` runs in a systemd scope of its own (`systemd-run --user --scope`).
  Otherwise it would be part of `quickshell.service`, which ends with the
  session: the reboot after the log out could be killed with it.
- Every action leaves a line in the journal: `journalctl -t power-menu`.

Keys: `docs/shortcuts.md` ("Power menu"). In rofi (`config/rofi/menu.rasi`, no search
box): j / k (↓ ↑) move, Enter / l choose, Esc / h / q cancel.

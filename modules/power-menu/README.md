# Module: power-menu

Lock, sleep, hibernate, log out, reboot, shut down, from a small rofi list.

| File | Linked to | What |
|---|---|---|
| `power-menu` | `~/.local/bin/power-menu` | The script |

Key: **SUPER+ESCAPE** (`config/hypr/bindings.lua`). Packages: `rofi`,
`hyprshutdown` (`@stage base`).

| Entry | Runs | Confirm? |
|---|---|---|
| Lock | `loginctl lock-session` (hypridle's lock_cmd, see `modules/lock`) | no |
| Sleep | `systemctl suspend` (hypridle locks first) | no |
| Hibernate | `systemctl hibernate` (locks first): apps saved to the encrypted disk, power off | no |
| Log out | `hyprshutdown` (closes apps gracefully, ends Hyprland) | No / Yes |
| Reboot | `hyprshutdown -p "systemctl reboot"` | No / Yes |
| Shut down | `hyprshutdown -p "systemctl poweroff"` | No / Yes |

"No" is listed first, so an accidental Enter does nothing. Hibernate is only
listed when the machine can do it (swap + resume).

No search box: `config/rofi/menu.rasi`. j / k (↓ ↑) move, Enter / l choose,
Esc / h / q cancel.

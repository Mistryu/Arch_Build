# devices

Notices new devices and offers what to do with them. Nothing is opened or
mounted by itself.

| Device | Notification | Buttons |
|---|---|---|
| USB stick, disk, SD card | name, size, format | **Open**, **Read only**, **Eject** |
| Encrypted (LUKS) disk | the same | **Unlock…** (asks for the passphrase in a terminal), **Eject** |
| Phone, camera | name | **Show files** (without a choice it only charges) |
| Keyboard, mouse, headset, webcam ... | what it is | none; a keyboard comes with a warning: a harmful stick can pretend to be one |

After opening a disk, its notification offers **Eject**. Pulling it out while
it is still open gives a warning.

**Keys:** SUPER+CTRL+D lists what is connected, with the same choices.

| File | What |
|---|---|
| `devicectl` | everything: `watch`, `menu`, `list`, `open`, `view`, `unlock`, `eject` |
| `device-watch.service` | runs `devicectl watch` in the Hyprland session |

**How:** `udevadm monitor` tells when something changes (no polling),
`lsblk` what is there, udisks2 mounts it under `/run/media/<user>/` without
root, notifications go through swaync, the menu is rofi.

**Good to know**
- Only removable devices are shown, never the built-in disk (or a Windows on it).
- Mounted with `noexec`: a program on a stick has to be copied before it can run.
- *Read only* is right for sticks from others and for backups: nothing on them can change.
- A device plugged in before login is announced after login (disks only).

**Test:** `devicectl list`, `journalctl --user -u device-watch`.
**Switch off:** `systemctl --user disable --now device-watch`.

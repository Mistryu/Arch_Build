# devices

Notices new devices and offers what to do with them. Nothing is opened or
mounted by itself.

| Device | Notification | Buttons |
|---|---|---|
| USB stick, disk, SD card | name, size, format | **Open**, **Read only**, **Eject** |
| Encrypted (LUKS) disk | the same | **Unlock…** (asks for the passphrase in the panel; without Quickshell in a terminal), **Eject** |
| Phone, camera | name | **Show files** (without a choice it only charges) |
| Keyboard, mouse, headset, webcam ... | what it is | none; a keyboard comes with a warning: a harmful stick can pretend to be one |

A Linux install stick has its files on a partition: that one is listed and
opened. It is always read only, so there is no separate button for that.

After opening a disk, its notification offers **Eject**. Pulling it out while
it is still open gives a warning.

**Keys:** SUPER+CTRL+D opens the devices panel (`config/quickshell/apps/Devices/`):
what is connected, how full it is, and the same choices. Without Quickshell the
same key opens them in rofi.

| File | What |
|---|---|
| `devicectl` | everything: `watch`, `menu`, `list`, `open`, `view`, `unlock`, `eject`; for the panel `list --json`, `follow`, `do` |
| `device-watch.service` | runs `devicectl watch` in the Hyprland session |

**How:** `udevadm monitor` tells when something changes (no polling),
`lsblk` what is there, udisks2 mounts it under `/run/media/<user>/` without
root, notifications go through swaync. The panel only shows and asks: `follow`
sends it the list, `do <action> <id>` does one thing and tells how it goes. `do`
refuses everything that is not in the list at that moment.

**Eject** closes every partition of the disk, locks what was encrypted, looks
again that nothing on it is open, and switches it off. "Can be removed" comes
only when every step said yes about this very disk; it is known by its name and
the kernel's disk number (`/dev/disk/by-diskseq/`), so a stick swapped in quickly
is never taken for it. Everything else says what is known:

| What happened | "Can be removed"? | Message |
|---|---|---|
| Closed, last data written, switched off | yes | Safe to remove. Everything is written. |
| The same, but it can't be switched off (SD card reader without USB, or the kernel refuses the last switch in `/sys`) | yes | Safe to remove. Everything is written. |
| Every step worked, but writing to this disk failed before | no | Closed and switched off. Check the files on it: an earlier write failed. |
| Every step worked, but how an eject before it ended is not known | no | Closed and switched off. Check the files on it: how an earlier eject ended is not known. |
| A program still uses a file on it | no | Not ejected. Close ... and eject it again: still in use. |
| Closing it fails (read / write error) | no | Not ejected. Check the files on it: writing the rest failed (...). |
| Another user mounted it, password not given | no | Not ejected. Eject it again and give the administrator password: writing the rest needs it. |
| Switching it off needs the password, not given | no | Not ejected. Eject it again and give the administrator password: switching it off needs it. |
| An encrypted disk can't be locked again | no | Not ejected. Close what uses it and eject it again: it could not be locked. |
| Opened again meanwhile | no | Not ejected. Eject it again: something opened it meanwhile. |
| A program or a volume group uses the disk itself | no | Not ejected. Close the program or volume group that uses the whole disk, then eject it again. |
| Error while the last data is written | no | Not ejected. Check the files on it: writing the last data failed (...). |
| Another disk in the same reader or case is open | not confirmed | Not confirmed. Eject the other disk in the same reader or case first (...), then this one again. This one is closed. |
| Any other error while switching off | not confirmed | Not confirmed. Wait until its light stops blinking, then eject it again. It is closed, but switching it off failed (...). |
| udev has no link with the disk's number | not confirmed | Not confirmed. Remove it only when its light has stopped blinking. It is closed, but not switched off: ... |
| No answer for 10 minutes | not confirmed | Not confirmed. Wait until its light stops blinking, then eject it again: ... is not finished after 10 minutes. |
| Quickshell or the session ends meanwhile | not confirmed | Not confirmed. Wait until its light stops blinking, then eject it again: it was interrupted. |
| Pulled out while it was being closed | no | Pulled out too early. Check the files on it: the last changes may be missing. (Read only: no changes are missing.) |
| Pulled out while it was being switched off | not confirmed | Pulled out too early. Check the files on it: it was closed, but it is not confirmed that everything is written. |

udisks does not notice when that last switch in `/sys` is refused: the stick may
then keep its power (its light stays on). Everything is written all the same.

The kernel reports a write error only once, so the next eject works as if nothing
had been. That is why `devicectl` remembers it, in a small file per disk in
`$XDG_RUNTIME_DIR/devicectl/`, until the disk is plugged in anew (it then has a
new number) or the session ends.

What nobody can check from here: whether a stick really empties its own memory
when it is told to. udisks asks it to, and goes on when the stick refuses.

**Passphrase:** typed in the panel, handed on from pipe to pipe (`udisksctl
--key-file /dev/stdin`): never in an argument, a file, a log or the environment.
Only the memory of Quickshell can't be wiped for certain.

**Good to know**
- One thing at a time per disk: a second eject waits for nothing, it says that the first one is not finished.
- Only removable devices are shown, never the built-in disk (or a Windows on it),
  and never a disk the running system is on, also when that one hangs on USB.
- Mounted with `noexec`: a program on a stick has to be copied before it can run.
- *Read only* is right for sticks from others and for backups: nothing on them can change.
- A device plugged in before login is announced after login (disks only).

**Test:** `devicectl list`, `journalctl --user -u device-watch`.
**Switch off:** `systemctl --user disable --now device-watch`.

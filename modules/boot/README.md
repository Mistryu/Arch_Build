# boot: the start menu, with old snapshots to start from

Limine's menu with our look, and the last 8 snapshots made before an update.
If an update breaks something, start the system as it was before it.

Run `./setup` by hand (`--dry-run` shows every change). install-config.sh does
not run it: it changes how the computer starts. Needs Limine, btrfs with the
system in a subvolume (`@`), kernels built as one file (UKI), and snapper.

## When an update broke something
1. Restart, choose **Snapshots** in the menu, then the newest "before: ...".
2. Look around. This is a **try**: changes to the system live in memory and are
   gone after a restart. `/home` is the real one: what you change there stays.
   `boot-menu status` says which system is running.
3. Not the cause? Restart normally, nothing has changed.
   It works? `sudo boot-menu restore`, type `yes`, restart. That snapshot is now
   the system; the broken one is kept as `@-replaced-<date>`.
4. Some days later: `sudo boot-menu clean` deletes it, after asking.

Only the system goes back, not `/home`, logs, Docker's data or downloaded
packages. Don't install anything during a try: it would be lost.

## How it works
| File | What |
|---|---|
| `boot-menu` | the tool: writes the menu, keeps kernels, restores |
| `look.conf` | waiting time and colours (the top of `limine.conf`) |
| `background.svg` | the picture behind the menu |
| `04-boot-menu-keep.hook` | pacman, before a kernel update: keep the old kernel |
| `zzz-boot-menu.hook` | pacman, after every change: write the menu |
| `boot-menu.path`, `.service` | write the menu when snapper makes or deletes a snapshot |
| `mkinitcpio.conf` | adds `sd-volatile` to the kernel files: changes in memory only |
| `mkinitcpio-post` | after each kernel build: puts the snapshot starts into the kernel file |
| `not-in-a-try.conf` | leaves `/efi` out during a try |

- Every kernel file holds nine sets of start options: the normal one, and one for
  each of eight fixed places on the disk, `@boot-menu/1` to `8`. The snapshots in
  the menu are copied there (btrfs copies take no space). So the menu only says
  `@3`, and the options are inside the kernel file, where a signature can protect
  them (Secure Boot).
- A snapshot only starts with the kernel it was made with. Replaced kernels are
  kept in `/efi/EFI/Linux/old` while a snapshot in the menu needs them. If the
  boot partition gets too full, the oldest go first, and their snapshots
  disappear from the menu.
- During a try `/efi` is left out, so nothing can change the real kernels.
- `setup` copies the tool to `/usr/local`: it runs as root, so it must not stay
  in a folder that your own programs can change. After a change here: `./setup`.
- Hourly snapshots are not in the menu, and neither are snapshots from before this
  tool was set up; use btrfs-assistant for single files.

## If something goes wrong
- **The menu looks wrong:** the last one is beside it, `limine.conf.before`, and
  the very first as `limine.conf.original` (both in `/efi/EFI/limine`).
- **Nothing starts:** start from the Arch USB stick, or Windows through the
  firmware's boot menu. The kernels are ordinary files in `/efi/EFI/Linux`.
- **A restore was cut off (power):** `@.new` is left and the next restore says
  so. `/var/lib/docker` may already be in there: move it back before deleting it.

## Undo
    sudo systemctl disable --now boot-menu.path
    sudo rm /etc/pacman.d/hooks/04-boot-menu-keep.hook /etc/pacman.d/hooks/zzz-boot-menu.hook
    sudo rm /etc/mkinitcpio.conf.d/boot-menu.conf /etc/initcpio/post/boot-menu && sudo mkinitcpio -P
    sudo rm /etc/systemd/system/efi.mount.d/boot-menu.conf /etc/systemd/system/systemd-remount-fs.service.d/boot-menu.conf
    sudo cp /efi/EFI/limine/limine.conf.original /efi/EFI/limine/limine.conf

Tested 2027-01-01 in a virtual machine with an encrypted disk and the same
subvolumes: kernel update, start from a snapshot, restore, a restore that fails
in the middle, full boot partition, deleted snapshots; the same with Secure Boot on.

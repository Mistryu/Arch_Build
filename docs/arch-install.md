# Installing Arch for this build (by hand, before the scripts)

What the Arch install itself must set up, because no script of this repo
does it. Decided for the laptop (2026-12-22): **Limine** boot loader,
**hibernation**. Follow the Arch wiki pages named here for the commands;
this list is about what this build expects.

1. **btrfs subvolumes:** `@` at `/`, `@home` at `/home`, `@snapshots` at
   `/.snapshots`, `@swap` at `/swap` (if you use a swap file); `@log`
   (`/var/log`) and `@pkg` (`/var/cache/pacman/pkg`) are optional, they keep
   logs and the package cache out of snapshots. All in `/etc/fstab`.
   `install-config.sh` (modules/updates) sets snapper up on this layout.
2. **EFI partition mounted at `/boot`** (FAT32): Limine reads only FAT, not
   btrfs, so the kernel and initramfs live there. Snapshots of `/` don't
   contain `/boot`: after undoing a kernel update with snapper, reinstall
   `linux` so kernel and modules match again.
3. **Microcode:** `intel-ucode` or `amd-ucode`; in `limine.conf` its
   `module_path: boot():/intel-ucode.img` line comes **before** the
   initramfs line.
4. **Limine** (wiki "Limine"): `limine` + `efibootmgr`, copy `BOOTX64.EFI`
   to the EFI partition, add the boot entry, and the pacman hook that copies
   it again on every `limine` update.
5. **Swap for hibernation:** at least the size of the RAM. A swap partition,
   or `btrfs filesystem mkswapfile --size <RAM>g /swap/swapfile` in `@swap`.
   **Never a swap file inside `@`:** btrfs can't snapshot a subvolume with an
   active swap file, so every snapshot (hourly, before / after updates) fails.
6. **Resume** (wiki "Power management/Suspend and hibernate"): with the
   `systemd` hook in `/etc/mkinitcpio.conf` nothing more is needed there;
   with `udev`, add `resume` after `udev`. `mkinitcpio -P`. In the
   `limine.conf` cmdline: `resume=UUID=<UUID of the swap partition, or of
   the btrfs filesystem>` and, for a swap file, `resume_offset=` from
   `btrfs inspect-internal map-swapfile -r /swap/swapfile`.
7. **Network:** enable nothing yourself. `install-base.sh` enables
   NetworkManager; iwd or systemd-networkd from the live ISO would fight it.
8. **NVIDIA (hybrid laptops only):** `install-base.sh` only warns. Decide
   before the first Hyprland login: `nvidia-open` (+ Hyprland's NVIDIA
   variables in `config/uwsm/env`, `nvidia_drm.modeset=1` on the cmdline)
   or stay on nouveau.
9. A normal user in the `wheel` group with sudo, then this repo's
   [README](../README.md) "Usage": `install-base.sh`, the private security
   stage, `install-config.sh`.
10. **Optional, after hibernation works:** suspend-then-hibernate for the
    lid and idle sleep (`HibernateDelaySec` in `/etc/systemd/sleep.conf.d/`),
    so a sleeping laptop doesn't run flat overnight.

Check afterwards: "Boot and hibernation" in
[real-machine-tests.md](real-machine-tests.md).

# One cursor in a Hyprland VM (virt-manager + virtio GPU + SDDM)

**VM only.** Nothing here is installed by `install-base.sh` or
`install-config.sh`; each fix is applied by hand. Listed in
[`../vm-tweaks.md`](../vm-tweaks.md).

## Decision (2026-10-31): live with it

**No fix is applied.** The X is a quirk of the host's viewer, not of the
build, and it doesn't exist on real hardware. Hyprland's black arrow is the
real pointer; ignore the X. Both fixes below were tried and are **off**; they
stay here as a record.

## The problem

After logging in through SDDM there are two pointers: Hyprland's black arrow,
lagging behind the mouse, and a big **X** on top, following the mouse instantly.

## Why (best current explanation)

1. virt-manager's SPICE viewer draws the guest's **cursor image** (from the
   virtual GPU's cursor plane) on the host. When the guest never sets one, it
   shows a placeholder: the X.
2. Hyprland's normal **atomic** DRM interface isn't offered the cursor plane
   on virtio (the Hyprland log lists only the primary plane:
   `drm: Plane 35 has type 1`), so it never sets one and draws its own arrow
   into the picture instead: that's the one that lags.
3. First theory, **disproved**: that SDDM's X server leaves the X behind. With
   a Wayland login screen (fix B, no X server at all) the X was still there,
   already on the login screen.
4. With 3D acceleration + OpenGL off, there was no X at boot, but it came back
   after login (with the X login screen; not tested with fix B).

Tried, did **not** help (2026-10-27/31): `cursor:no_hardware_cursors = 1`,
turning off 3D acceleration and OpenGL, stopping `spice-vdagent`, setting a
cursor theme, blanking the cursor plane before switching to a software cursor.

## Fix B: Wayland login screen (EXPERIMENTAL, did NOT help, off)

Tried 2026-10-31: SDDM's login screen ran inside Hyprland (no X server at
all), the X was still there. Kept as a record and for a possible later look
at Wayland login screens on real hardware.

- SDDM's manual (`man sddm.conf`) labels `DisplayServer=wayland`
  **experimental**. Omarchy ships it to all users; for now it's a VM-only test.
- Side benefit: no X server running as root at login (the greeter runs as the
  unprivileged `sddm` user). `xorg-server` stays installed: `sddm` depends on it.
- Files: [`sddm-wayland/`](sddm-wayland/).

Apply (keep Fix A off):

```bash
# from the repo folder extras/vm-cursor/
sudo install -Dm644 sddm-wayland/10-wayland-greeter.conf /etc/sddm.conf.d/10-wayland-greeter.conf
sudo install -Dm644 sddm-wayland/hyprland.lua           /etc/sddm/hyprland.lua
sudo reboot
```

Undo, also if the login screen doesn't come up (Ctrl+Alt+F3, log in on the
text console):

```bash
sudo rm /etc/sddm.conf.d/10-wayland-greeter.conf
sudo systemctl restart sddm
```

## Fix A: legacy DRM interface (one cursor, but the pointer glitches over Waybar; off)

| Setting | Where | Why there |
|---|---|---|
| `AQ_NO_ATOMIC=1` | `~/.config/uwsm/env-hyprland` (copy of [`env-hyprland`](env-hyprland)) | Must be set **before** Hyprland starts; uwsm reads this file for `AQ_*` / `HYPR*` variables. Hyprland then uses the **legacy** DRM interface, gets the cursor plane and replaces the X with its own pointer. No lag. |
| `cursor = { use_cpu_buffer = 1 }` | `config/hypr/local.lua` (per machine, not in git) | With the legacy interface the GPU-made cursor image arrives upside down; a CPU-made image is the right way up. |

**Known problem:** pointer images sent by apps (Waybar, kitty's text cursor)
seem to lose their hotspot, so the pointer jumps around over the bar and
clicks miss. Never use `AQ_NO_ATOMIC` on real hardware: real GPUs don't need
the legacy interface and it can cost features there.

```bash
# from the repo folder extras/vm-cursor/
install -Dm644 env-hyprland ~/.config/uwsm/env-hyprland
# then uncomment the export line in ~/.config/uwsm/env-hyprland
# and add to config/hypr/local.lua:
#   hl.config({ cursor = { use_cpu_buffer = 1 } })
```

Log out and back in. Undo: comment the line out again, remove the
`use_cpu_buffer` line, log in again. If the session doesn't start: Ctrl+Alt+F3,
`rm ~/.config/uwsm/env-hyprland`, log in again.

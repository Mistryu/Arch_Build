# One cursor in a Hyprland VM (virt-manager + virtio GPU + SDDM)

**VM only.** Never apply this on real hardware: `AQ_NO_ATOMIC=1` switches Hyprland to the old (legacy) DRM interface, which real GPUs don't need and which can cost features there. That's why the line in [`env-hyprland`](env-hyprland) is commented out, and nothing in `install-config.sh` installs it. Listed in [`../vm-tweaks.md`](../vm-tweaks.md).

## The problem

After logging in through SDDM there were two pointers: Hyprland's black arrow, lagging behind the mouse, and a big **X** on top, following the mouse instantly.

## Why

1. SDDM's greeter runs on a small X server. It sets the virtual GPU's **cursor plane** (a separate layer the viewer on the host draws) to X11's default pointer: the X.
2. Hyprland takes over the screen with the modern **atomic** DRM interface. On virtio the kernel doesn't offer the cursor plane to atomic clients that don't announce cursor hotspot support, so the Hyprland log lists only the primary plane (`drm: Plane 35 has type 1`). Hyprland never replaces the X and draws its own arrow into the picture instead. That's the one that lags.
3. The viewer keeps moving the stale X with the host mouse.

Distros that log in automatically (Omarchy) never show the X greeter, so they don't hit this.

Things that did **not** help (tested 2026-10-27): `cursor:no_hardware_cursors = 1`, turning off 3D acceleration and OpenGL, stopping `spice-vdagent`, and setting a cursor theme.

## The fix (two settings)

| Setting | Where | Why there |
|---|---|---|
| `AQ_NO_ATOMIC=1` | `~/.config/uwsm/env-hyprland` (copy of [`env-hyprland`](env-hyprland)) | Must be set **before** Hyprland starts; uwsm reads this file for `AQ_*` / `HYPR*` variables. Hyprland then uses the **legacy** DRM interface, gets the cursor plane and replaces the X with its own pointer. No lag: the viewer draws it. |
| `cursor = { use_cpu_buffer = 1 }` | `config/hypr/local.lua` (per machine, not in git) | With the legacy interface the GPU-made cursor image arrives upside down; a CPU-made image is the right way up. |

Install on a new VM:

```bash
# from the repo folder extras/vm-cursor/
install -Dm644 env-hyprland ~/.config/uwsm/env-hyprland
# then uncomment the export line in ~/.config/uwsm/env-hyprland
# and add to config/hypr/local.lua:
#   hl.config({ cursor = { use_cpu_buffer = 1 } })
```

Log out and back in. Check: one pointer, and `hyprctl monitors | grep -i hardware` shows `hardwareCursorsInUse: true`.

## Undo / if the session doesn't start

From a TTY (Ctrl+Alt+F3): `rm ~/.config/uwsm/env-hyprland`, then log in again.

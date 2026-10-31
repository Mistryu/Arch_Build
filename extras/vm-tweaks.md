# VM tweaks

Everything this build changes **only because it runs in a VM**
(virt-manager, SPICE display, virtio GPU). None of it belongs on real
hardware, and `install-base.sh` / `install-config.sh` install none of it:
each tweak is applied by hand on the VM, from the folder listed here.

When moving to the real machine: skip everything on this page, and start
`config/hypr/local.lua` empty (or don't create it).

| Tweak | What it fixes | Where it lives on the VM | Repo folder |
|---|---|---|---|
| Clipboard bridge | Copy/paste between host and VM, both directions | `~/.local/bin/spice-clipboard-bridge`, `~/.config/systemd/user/spice-clipboard.service` (+ packages `spice-vdagent`, `xclip`) | [`vm-clipboard/`](vm-clipboard/) |
| Legacy DRM interface (`AQ_NO_ATOMIC=1`) | Second (X) cursor left over by SDDM | `~/.config/uwsm/env-hyprland` (commented out in the repo copy) | [`vm-cursor/`](vm-cursor/) |
| CPU cursor buffer (`cursor.use_cpu_buffer = 1`) | Upside-down cursor caused by the line above | `config/hypr/local.lua` (not in git) | [`vm-cursor/`](vm-cursor/) |
| Screen size 1920x1080 | The virtual screen prefers 1280x800 | `config/hypr/local.lua` (not in git) | – |

## Side effects to know

- Clipboard bridge: text copied on the host arrives in the VM as plain
  data, so a password copied on the host *is* stored in the VM's clipboard
  history (cliphist). The "sensitive" mark only exists inside one machine.

## Rules for adding a tweak

- It goes on this page, with what it fixes and where it lives.
- Anything that could hurt a real system is **commented out** in the repo
  and only enabled by hand on the VM.
- Per-machine Hyprland settings go in `config/hypr/local.lua`, never in the
  shared topic files.

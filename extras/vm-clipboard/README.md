# Host ↔ VM clipboard for Hyprland guests (virt-manager + SPICE)

## Why it doesn't just work

`spice-vdagent` (already installed on the VM) syncs the clipboard with the host, but it only understands **X11**. Under Hyprland it talks to Xwayland:

- **Guest → host:** a copy in a Wayland app (kitty, Brave, Dolphin) never reaches the X clipboard, so spice-vdagent never sees it.
- **Host → guest:** spice-vdagent writes the host's text into the X clipboard, but Hyprland only adopts the X clipboard while an X *window* has focus. spice-vdagent has no window, so Wayland apps never see it (tested 2026-10-27: `xclip` showed the text, `wl-paste` said "Nothing is copied").

The fix is a small bridge script with two halves:
- `wl-paste --watch` copies each new Wayland clipboard entry into X with `xclip` (same idea as [wayland-spice-clipboard-fix](https://github.com/chrisbelson/wayland-spice-clipboard-fix)).
- A loop checks the X clipboard once a second and copies new text into Wayland with `wl-copy`. (There is no "X clipboard changed" event to wait for without an extra AUR tool.)

Each half compares the text with the other clipboard before copying, so nothing bounces back and forth. Text only; images are not bridged.

It only works inside a **graphical session**. On the bare TTY console there's no clipboard at all, so SSH is still the copy/paste route until Hyprland is running.

Status: guest → host tested and working; host → guest added 2026-10-27.

## Host side (virt-manager, once per VM)

- Display must be **Spice** (not VNC).
- Under VM details there must be a **Channel (spice)** device with target name `com.redhat.spice.0`. virt-manager normally adds it. If it's missing, use **Add Hardware → Channel → com.redhat.spice.0**.

## Guest side: install from the repo

Works with any compositor started through **uwsm** (ML4W and Omarchy both use it), because the service hooks into `graphical-session.target`. The files don't belong to any dotfiles preset, so presets won't overwrite them.

```bash
sudo pacman -S --needed spice-vdagent wl-clipboard xclip
# from the repo folder extras/vm-clipboard/
install -Dm755 spice-clipboard-bridge ~/.local/bin/spice-clipboard-bridge
install -Dm644 spice-clipboard.service ~/.config/systemd/user/spice-clipboard.service
systemctl --user daemon-reload
systemctl --user enable spice-clipboard.service
```

Then check that the system half of the agent is ready:

```bash
systemctl status spice-vdagentd.socket
```

It should be `active (listening)`. The `spice-vdagentd.service` itself showing `inactive (dead)` is normal: it's socket-activated and starts the moment spice-vdagent connects inside a graphical session. Nothing needs enabling.

## Test (inside Hyprland)

1. Copy text on the host and press `Ctrl+Shift+V` in kitty in the VM.
2. Copy text in kitty with `Ctrl+Shift+C` and paste it on the host.
3. If either one fails, run:
   ```bash
   systemctl --user status spice-clipboard
   pgrep -a spice-vdagent
   echo $DISPLAY
   ```
   `DISPLAY` should be `:0` or `:1`.

After changing the script, copy it again and restart the bridge:
```bash
install -Dm755 spice-clipboard-bridge ~/.local/bin/spice-clipboard-bridge
systemctl --user restart spice-clipboard
```

## Reuse in every build

These files live in `~/.local/bin` and `~/.config/systemd/user`, which dotfiles presets don't touch. Install them once on top of `base-clean`, shut down, and take a new snapshot called **base-clipboard**. Every preset you try from that snapshot then gets clipboard sharing for free.

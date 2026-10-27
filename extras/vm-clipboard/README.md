# Host ↔ VM clipboard for Hyprland guests (virt-manager + SPICE)

## Why it doesn't just work

`spice-vdagent` (already installed on the VM) syncs the clipboard with the host, but it only understands **X11**. Under Hyprland it talks to Xwayland:

- **Host → guest** usually works by itself, because Hyprland mirrors the X clipboard into Wayland.
- **Guest → host** doesn't. A copy in a Wayland app (kitty, Firefox, Nautilus) never reaches the X clipboard, so spice-vdagent never sees it.

The fix is a small bridge: `wl-paste --watch` copies each new Wayland clipboard entry into X with `xclip`. That's the same idea as [wayland-spice-clipboard-fix](https://github.com/chrisbelson/wayland-spice-clipboard-fix), reduced to a few lines with loop protection.

It only works inside a **graphical session**. On the bare TTY console there's no clipboard at all, so SSH is still the copy/paste route until Hyprland is running.

Status: written from how the pieces work and **not yet tested on the VM**.

## Host side (virt-manager, once per VM)

- Display must be **Spice** (not VNC).
- Under VM details there must be a **Channel (spice)** device with target name `com.redhat.spice.0`. virt-manager normally adds it. If it's missing, use **Add Hardware → Channel → com.redhat.spice.0**.

## Guest side: one paste over SSH

Works with any compositor started through **uwsm** (ML4W and Omarchy both use it), because the service hooks into `graphical-session.target`. The files don't belong to any dotfiles preset, so presets won't overwrite them.

```bash
sudo pacman -S --needed spice-vdagent wl-clipboard xclip
mkdir -p ~/.local/bin ~/.config/systemd/user

cat > ~/.local/bin/spice-clipboard-bridge <<'EOF'
#!/usr/bin/env bash
# Copies the Wayland clipboard into the Xwayland clipboard, where spice-vdagent
# can see it and pass it to the host. The comparison stops a feedback loop.
exec wl-paste --type text --watch sh -c '
  new=$(cat)
  [ "$new" = "$(xclip -o -selection clipboard 2>/dev/null)" ] && exit 0
  printf %s "$new" | xclip -selection clipboard
'
EOF
chmod +x ~/.local/bin/spice-clipboard-bridge

cat > ~/.config/systemd/user/spice-clipboard.service <<'EOF'
[Unit]
Description=SPICE clipboard sharing (spice-vdagent + Wayland bridge)
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStartPre=/bin/sh -c 'pgrep -u "$USER" -x spice-vdagent || spice-vdagent'
ExecStart=%h/.local/bin/spice-clipboard-bridge
Restart=on-failure
RestartSec=2

[Install]
WantedBy=graphical-session.target
EOF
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

## Reuse in every build

These files live in `~/.local/bin` and `~/.config/systemd/user`, which dotfiles presets don't touch. Install them once on top of `base-clean`, shut down, and take a new snapshot called **base-clipboard**. Every preset you try from that snapshot then gets clipboard sharing for free.

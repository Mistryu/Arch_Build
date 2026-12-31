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
| Second (X) cursor: **no fix, live with it** (decided 2026-10-31) | Host viewer shows an X next to Hyprland's arrow; ignore the X | nothing applied; fixes A and B tried, both off | [`vm-cursor/`](vm-cursor/) |
| QEMU guest agent | The host can shut down / reboot the VM cleanly (virt-manager's buttons) | package `qemu-guest-agent` (installed by hand, not in packages.txt) | – |
| Screen size | The virtual screen prefers 1280x800 | Settings > Display (offers laptop sizes such as 2880x1800 for a virtual screen), or `config/hypr/local.lua` (not in git) | – |

## Side effects to know

- Snapshots (modules/updates): `modules/updates/setup` **skips snapper in a
  VM** (decided 2026-11-09: no rollback here, save disk space; the VM has
  virt-manager snapshots). snapper / snap-pac are installed but have no
  config, so pacman runs make no snapshots. `sysup` says so and goes on.
  Test the setup anyway: `SNAPSHOTS_IN_VM=1 modules/updates/setup`.

- Night light (modules/night-light) has **no visible effect** in the VM: the
  virtual GPU has no colour-matrix (CTM) support (Hyprland log: `failed to
  commit ctm: no ctm prop support`). The schedule, toggle and Waybar icon
  still work; check the colour on real hardware.

- Clipboard bridge: text copied on the host arrives in the VM as plain
  data, so a password copied on the host *is* stored in the VM's clipboard
  history (cliphist). The "sensitive" mark only exists inside one machine.

## VM very slow, wallpaper missing (virgl failed at boot)

Seen 2026-11-12. Everything is sluggish, Hyprland uses most of a CPU core,
and `hyprpaper.service` keeps crashing (segfault in libhyprtoolkit while
creating a buffer). Cause: the VM's 3D acceleration (virgl) did not come up:

    journalctl -b -k | grep capset      # "timed out waiting for cap set 0"
    grep "Renderer:" "$XDG_RUNTIME_DIR"/hypr/*/hyprland.log
                                        # llvmpipe = software rendering (bad), virgl = good

Fix: shut the VM down completely and start it again (a reboot from inside
may not reset the virtual GPU). A host-side problem, not this config.
Real hardware: does not apply.

## Login screen scrambled into small tiles (new Intel graphics)

Seen 2026-12-31 with 3D acceleration (SPICE, OpenGL on) on an Intel Core Ultra
200V laptop; the Hyprland desktop in the same VM looked fine. SDDM runs on
Xorg there, and the VM's window seems to read Intel's tiled picture as plain
lines. In the VM (Send Key > Ctrl+Alt+F3 when nothing is readable), turn off
graphics acceleration for Xorg only:

    sudo mkdir -p /etc/X11/xorg.conf.d
    printf 'Section "Device"\n  Identifier "VM"\n  Driver "modesetting"\n  Option "AccelMethod" "none"\nEndSection\n' \
        | sudo tee /etc/X11/xorg.conf.d/20-vm-login.conf
    sudo systemctl restart sddm

Hyprland doesn't read this file and stays fast; a video on the login screen may
stutter. Undo: remove the file. Real hardware: does not apply.

## Rules for adding a tweak

- It goes on this page, with what it fixes and where it lives.
- Anything that could hurt a real system is **commented out** in the repo
  and only enabled by hand on the VM.
- Per-machine Hyprland settings go in `config/hypr/local.lua`, never in the
  shared topic files.

# Tests for the real machine

Things the VM can't test (no battery, touchpad, Bluetooth, real GPU, lid,
monitors) or that need a final check on hardware. Tick them off on the
laptop; anything that fails becomes a fix in its module.

## Before anything else

- [ ] `config/hypr/local.lua` empty or absent: none of `extras/vm-tweaks.md`
      applied. One cursor, no second "X".
- [ ] `hyprctl configerrors` empty; `systemctl --user --failed` empty.

## Lock and idle (modules/lock), security-relevant

- [ ] SUPER+CTRL+L locks; wrong password turns the field red; right one
      unlocks. Clicking "US" on the lock screen switches to PL.
- [ ] Power menu → Sleep, wake up: comes back **locked**.
- [ ] **Lid close** → locks and sleeps; opening it: locked.
- [ ] Idle 5 min → locks; input within 10 s unlocks without password (grace);
      after 10 s the password is needed.
- [ ] 2.5 min idle dims the screen and turns off the keyboard backlight;
      input restores both. 5.5 min: screen off. 30 min: sleeps.
- [ ] Waybar "stay awake" on → none of the above happens.
- [ ] **Crash test:** lock, Ctrl+Alt+F3, log in, `pkill -9 hyprlock`, back to
      Hyprland: the "lockscreen app died" screen, **never the desktop**.
      Recover: `hyprctl --instance 0 eval 'hl.clear_crashed_lockscreen()'`.
- [ ] **Decide: power button.** logind's default is shut down
      (`HandlePowerKey=poweroff`). Sleep instead? (System setting in
      `/etc/systemd/logind.conf.d/`, would go into `install-base.sh`.)

## Login screen (modules/login)

- [ ] **Redo the login screen for the new screen** (now: black-white-samurai,
      float style). Tune shift / shade / colours in `modules/login/backgrounds.conf`
      with `login-theme test`; maybe make an own wallpaper for it. OLED: darker
      backgrounds, lower shade.
- [ ] `login-theme set <file>`, then log out: the own login screen shows;
      a video background plays smoothly (VM: software decoding).
- [ ] Wrong password: red border + shake; right one logs in. ←/→ switches
      user; layout click switches US/PL; restart / shut down buttons work.

## Input (config/hypr/input.lua)

- [ ] Touchpad: tap to click (1/2/3 fingers = left/right/middle), natural
      scroll off.
- [ ] **Palm rejection while typing** (`disable_while_typing`, input.lua):
      type a long paragraph with palms resting on the touchpad: no stray
      clicks or pointer jumps; the touchpad works again right after typing
      (never stuck off). Untestable in the VM: it has no touchpad, the host
      passes it in as a tablet. If still bad: libinput quirks / palm size.
- [ ] `follow_mouse = 2`: pointer drifting over another window doesn't move
      keyboard focus; a click does.
- [ ] 3-finger horizontal swipe switches workspace.
- [ ] Mouse: flat acceleration feels right.
- [ ] Spare key (e.g. Copilot) usable for SUPER+ALT combos? (idea from
      module 4)

## Hardware keys (modules/media-keys)

- [ ] Fn + volume up/down (popup with bar, up to 150 %), mute, mic mute, SHIFT+mute switches output (with headphones / HDMI).
- [ ] Fn + brightness up/down (popup), ALT 1 %, SHIFT max / min.
- [ ] Keyboard backlight keys, if the laptop has them.
- [ ] Play/pause, next, previous with a player open; earbud buttons.

## Waybar (config/waybar)

- [ ] Battery: % and icon, charging icon, warning colour at 20 %, critical at 10 %.
- [ ] Bluetooth icon (on/off/connected); click opens blueman.
- [ ] Wi-Fi icon and tooltip; tray drawer shows nm-applet and blueman.
- [ ] Mode (modules/mode): SUPER+CTRL+P / the gauge sets the power profile
      to performance and back to balanced (`powerprofilesctl get`); the VM
      has no performance profile. Feel the difference in a game / video call.
- [ ] Mode ideas to decide: Battery saver as a third mode; switch
      automatically when unplugged / plugged in.
- [ ] Mic icon goes yellow (privacy module) during a call or recording.
- [ ] Fullscreen (SUPER+F) covers the bar.

## Night light (modules/night-light)

- [ ] The screen actually turns warmer (SUPER+CTRL+ALT+N); at 20:00 it
      switches on by itself, at 07:00 off.

## Notifications (modules/notifications)

- [ ] In fullscreen (video, game): no popups; they appear in the centre.

## Clipboard (modules/clipboard)

- [ ] With the chosen **password manager**: copy a password, then
      `cliphist list`. It must **not** be there (marked "sensitive").

## Screenshots (modules/screenshot)

- [ ] PRINT crop, CTRL+PRINT window on the laptop's scale (HiDPI) and with
      an external monitor.

## Look and animations (config/hypr/looknfeel.lua, config/kitty)

- [ ] Opening / closing windows feels quick, not sluggish (the VM's software
      rendering may be the cause). If slow, try live:
      `hyprctl eval 'hl.animation({ leaf="windows", enabled=true, speed=3, spring="easy" })'`
      or `hyprctl eval 'hl.animation({ leaf="windowsMove", enabled=true, speed=2.5, bezier="easeOutQuint" })'`
- [ ] Rotating border gradient, scratchpad drop-down, notification slide:
      smooth, no stutter.
- [ ] kitty cursor trail and blinking look right.
- [ ] Interface font (JetBrains Mono 10) readable in Dolphin, dialogs,
      LibreOffice menus on the laptop's screen; adjust `font_size` if not.
- [ ] Mouse cursor (Breeze_Light 25) is sharp and big enough on the laptop's
      screen (HiDPI may need 32 or 48); same cursor in Dolphin, Brave, kitty.

## Terminal apps for Waybar (Omarchy's, to try)

Now: nm-applet / nm-connection-editor, blueman, pavucontrol. Try these on
real hardware (the VM has no Wi-Fi or Bluetooth) and decide whether Waybar's
clicks open them instead (floating kitty window, like Omarchy).
- [ ] **bluetui** (Bluetooth): scan, pair, connect earbuds. Compare with blueman.
- [ ] **wiremix** (audio): outputs, inputs, per-app volume. Compare with pavucontrol.
- [ ] Wi-Fi: **impala needs iwd**, but this system uses NetworkManager. Options:
      `nmtui` (already installed, works with NetworkManager), or switch
      NetworkManager to the iwd backend (a base-system change: decide first).

## Updates and snapshots (modules/updates), untested: VM skips snapper

Only the update itself was tested in the VM. Everything about snapshots
runs for the first time here.

- [ ] `install-config.sh` → `modules/updates/setup` creates the snapper
      config (`sudo snapper -c root list` shows snapshot 0); timers on
      (`systemctl list-timers 'snapper*'`); `/.snapshots` in
      `PRUNENAMES` of `/etc/updatedb.conf`.
- [ ] `sysup`: a pre + post snapshot appears for the update.
- [ ] btrfs-assistant opens, lists and diffs snapshots.
- [ ] After a day: hourly / daily snapshots exist and old ones get cleaned.

- [ ] Btrfs layout on the laptop: separate `@home` (and `@snapshots`)
      subvolumes, so undoing a system update never touches personal files.
      In the VM `/home` sits inside `@`: a snapshot of / contains it.
- [ ] Boot loader: systemd-boot (now) can't boot a snapshot. Decide: keep
      it (restore from the running system or a live USB) or GRUB +
      grub-btrfs / Limine to pick a snapshot in the boot menu.
- [ ] Full `sysup` run, then undo one update with
      `sudo snapper -c root undochange PRE..POST` and check it worked.
- [ ] Snapshot space on the real disk: `sudo btrfs filesystem du -s /.snapshots/*/snapshot`;
      adjust the limits in `modules/updates/setup` if needed.
- [ ] Firmware updates (fwupd: BIOS, SSD, dock, Thunderbolt): discuss and
      decide whether `sysup` should include them.

## Monitors (module 12)

- [ ] External monitor / projector via HDMI and Thunderbolt dock.

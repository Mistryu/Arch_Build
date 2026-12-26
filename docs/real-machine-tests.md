# Tests for the real machine

Things the VM can't test (no battery, touchpad, Bluetooth, real GPU, lid,
monitors) or that need a final check on hardware. Tick them off on the
laptop; anything that fails becomes a fix in its module.

## Before anything else

- [ ] `config/hypr/local.lua` empty or absent: none of `extras/vm-tweaks.md`
      applied. One cursor, no second "X".
- [ ] `hyprctl configerrors` empty; `systemctl --user --failed` empty.

## Boot and hibernation (decided 2026-12-22: Limine, hibernation wanted)

Set up in the Arch install itself, before this repo: Limine as the boot
loader, and swap at least as big as the RAM (swap partition or swap file on
btrfs) with the `resume` hook / kernel parameter, so the laptop can hibernate.

- [ ] Limine boots the system; a kernel update (`sysup`) still boots after
      the next reboot.
- [ ] `systemctl hibernate`: the laptop turns off; on power-on it comes back
      **locked**, with the open apps.
- [ ] `busctl call org.freedesktop.login1 /org/freedesktop/login1
      org.freedesktop.login1.Manager CanHibernate` says "yes"; the settings
      app's Power page then offers Hibernate (critical battery action too).
- [ ] Critical battery action = hibernate: works with a nearly empty battery
      (`POWERCTL_DRY_RUN=1` first, see modules/power).

## Never seen on screen (VM, 2026-11/12): first look on the laptop

Everything below was built and checked by scripts only. Most items have a
detailed test in the sections further down; these are the ones that don't.

- [ ] Settings app (SUPER+CTRL+S): look and navigation (h j k l), Apply /
      Cancel, the "keep these settings?" countdown (keep once, let it
      revert once), pickers, keyboard layouts, Sound page.
- [ ] Weather card (click the weather): closes when you click elsewhere;
      a second click on the weather closes it.
- [ ] Calendar card (click the clock) and the calendar app: month / week /
      agenda, add and delete an event.
- [ ] Cheat sheet key search: SUPER+/, then / and type.
- [ ] `diagnose` in a terminal: nothing red.
- [ ] Launcher prefix `#` (clipboard): SUPER+SPACE, type `#` and a word,
      Enter: the clipboard menu opens, filtered (was broken, fixed 2026-11-19).
- [ ] Battery / screen notifications also appear in the quick panel list;
      layout (SUPER+Y) and mode popups do not.
- [ ] SUPER+Y cycles layouts; on a scratchpad workspace it says it can't.
- [ ] PRINT region: satty opens; Ctrl+S saves to ~/Pictures/Screenshots.
- [ ] Theme menu: switch theme twice; every app follows, nothing half-themed.
- [ ] Clipboard with images after more than 15 copies: old thumbnails gone
      (`ls $XDG_RUNTIME_DIR/cliphist-thumbs`).
- [ ] Waybar camera item while a camera app is open.
- [ ] Projector menu: Laptop only -> keep -> External only -> keep, and
      back (was refused before 2026-11-19).
- [ ] SUPER+T on a scaled screen (scale > 1): the floating window fits.

## Lock and idle (modules/lock), security-relevant

- [ ] Lock fallback: `systemctl --user stop hypridle`, then SUPER+CTRL+L
      still locks (hyprlock started directly; `journalctl -t lock-screen`
      shows it). Power menu > Sleep with hypridle stopped: locks first, then
      suspends; wakes up locked. Start hypridle again afterwards.
- [ ] Power menu > Log out / Reboot / Shut down, answer "No": nothing
      happens, no error.

- [ ] Power menu as a Quickshell app (SUPER+ESCAPE; the VM and hidden desktop
      only ran fake commands): Lock, Sleep, Hibernate, then Log out, Reboot and
      Shut down with "Yes": each does its job once, and after the log out the
      machine really reboots / turns off. `journalctl -t power-menu` has one
      line for each. A finger on every button; a double tap on Reboot, quick
      or slow, asks or closes the menu but never reboots.
- [ ] Power menu with Quickshell stopped (`systemctl --user stop quickshell`):
      SUPER+ESCAPE opens the rofi list, Sleep locks first.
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
- [ ] The popup is at the right edge: hold volume up from 0 to 150 % (smooth,
      ends at the right number), over a fullscreen video, with do-not-disturb
      on, on a second screen (pull its cable while the popup shows, press again:
      it is on the laptop); a click on it reaches the window below.
- [ ] No popup when a slider (quick panel, settings, media card) changes the
      volume, and none at login.
- [ ] Keyboard light keys show it too (some laptops do this in firmware: then
      no key arrives and nothing shows).
- [ ] `systemctl --user stop quickshell`, volume up: the old notification.
- [ ] Play/pause, next, previous with a player open; earbud buttons.

## Waybar (config/waybar)

- [ ] Battery: % and icon, charging icon, warning colour at 20 %, critical at 10 %.
- [ ] Bluetooth icon (on/off/connected); click opens the system panel's Bluetooth
      page: disconnect, connect, search and pair a new device, one with a code.
- [ ] Wi-Fi icon and tooltip; tray drawer shows nm-applet and blueman.
- [ ] Mode (modules/mode): SUPER+CTRL+P / the gauge sets the power profile
      to performance and back to balanced (`powerprofilesctl get`); the VM
      has no performance profile. Feel the difference in a game / video call.
- [ ] Mode ideas to decide: Battery saver as a third mode; switch
      automatically when unplugged / plugged in.
- [ ] Mic icon goes yellow (privacy module) during a call or recording.
- [ ] Fullscreen (SUPER+F) covers the bar.

## Night light (modules/night-light)

- [ ] Switch the night light by hand during the day, wait past 20:00 (or set
      the times close to now in the settings app): within a minute after the
      scheduled switch the bar icon follows the schedule again.

- [ ] The screen actually turns warmer (SUPER+CTRL+ALT+N); at 20:00 it
      switches on by itself, at 07:00 off.

## Notifications (modules/notifications)

- [ ] In fullscreen (video, game): no popups; they appear in the centre.

### Quickshell notifications (`settingsctl notifications quickshell`)

The hidden test desktop had no real systemd user units and another bus program
(dbus-daemon, here it is dbus-broker), so the switch must be tried here:

- [ ] Before choosing: `systemctl --user daemon-reload`, `systemctl --user
      restart swaync`, `notify-send hi`: swaync shows it as always.
- [ ] `settingsctl notifications quickshell`, SUPER+SHIFT+comma; about 12 s
      later `settingsctl notifications` says "showing: quickshell".
      `notify-send hi` looks new; `systemctl --user status swaync`: not
      running, not failed.
- [ ] **Crash:** `systemctl --user kill -s KILL quickshell; notify-send -u
      critical "after a crash"`: shown within about 5 s, by Quickshell.
- [ ] **Gone:** `systemctl --user stop quickshell; notify-send -u critical
      "no Quickshell"`: swaync shows it at once. The five keys work.
      `systemctl --user start quickshell`, dismiss all: Quickshell has them
      again after about 12 s.
- [ ] Log out and in: Quickshell shows the notifications, swaync is not failed
      (`diagnose`). In Plasma: Plasma's own.
- [ ] **Hang:** `systemctl --user kill -s STOP quickshell`, wait 5 s, `systemctl
      --user stop quickshell`: done within 5 s, swaync takes over.
- [ ] A chat or mail app: picture, buttons, click opens the right chat.
- [ ] Finger: tap a button, pull a popup and a card in the centre to the side.
- [ ] `settingsctl notifications swaync`: swaync shows `notify-send hi`.

## Clipboard (modules/clipboard)

- [ ] With the chosen **password manager**: copy a password, then
      `cliphist list`. It must **not** be there (marked "sensitive").
- [ ] Clipboard window (SUPER+CTRL+V): copy text, a link, a colour, a
      screenshot, a file in Dolphin; each looks right, Enter then Ctrl+V pastes
      it (picture into satty / a chat, text into kitty with Ctrl+Shift+V).
- [ ] Pin one (Alt+P), copy 16 other things: still there. Clear all (Alt+Delete,
      y): still there. Log out and in: gone (`ls $XDG_RUNTIME_DIR/clipboard-pins`).
- [ ] The same with a finger in touch mode: tap copies, the pin and x buttons,
      the on-screen keyboard searches.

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

## Wallpaper picker and theme menu (SUPER+CTRL+SPACE, SUPER+CTRL+SHIFT+SPACE)

In the VM they were only checked through IPC, logs and `hyprctl layers`
(screenshots hang the VM's GPU), so nobody has LOOKED at them yet.
- [ ] Look of the carousel: slanted cards, big middle card with the accent
      frame, neighbours smaller / darker / half behind it, clean edges; text
      upright; the "✓ current" mark and the theme menu's bar ends not cut by
      the slant. Tune in `config/quickshell/common/CoverFlow.qml` (`slant`,
      `sideScale`) and the two apps (`cardW` / `cardH`).
- [ ] Scrolling is smooth with many (50+) wallpapers; mouse wheel, drag, click.
- [ ] The change effect (`wallpaper set <file>`): the new picture spreads in
      small squares from a few points, edges glow in the accent colour, no
      flash or jump at the start or the end. `qs ipc call wallpaperfx status`
      shows "shader" and about 60 frames per second of effect (1.8 s).
      Tune in `apps/Wallpaper/WallpaperFx.qml` (`spreadMs`, `cellPx`, `glow`).
- [ ] Two monitors, different sizes / scales: the effect covers both and the
      picture sits exactly like hyprpaper's (no shift when the layer leaves).
- [ ] Laptop on battery / integrated GPU: the effect stays smooth.
- [ ] "Select picture…": the file dialog opens on top, a chosen picture is
      copied into `~/Pictures/Wallpapers/` and applied.

## Quick panel (SUPER+A, config/quickshell/apps/QuickPanel)

The VM has no Wi-Fi, Bluetooth, backlight or battery: these parts are untested.

- [ ] Wi-Fi tile on / off; the network list fills; connect to a saved
      network; a new one asks for the password and connects; disconnect.
- [ ] Bluetooth tile on / off; paired devices connect / disconnect; search
      finds a new device, pairing works; headphone battery shows.
- [ ] Brightness (own box under the toggles, heading "Brightness"): the slider
      changes the real laptop backlight (brightnessctl); drag, click, scroll,
      and h / l with keyboard focus all work; it never goes fully dark.
- [ ] The slider and Fn + brightness keys agree: change one, reopen the panel,
      the other shows the new value.
- [ ] Brightness without a backlight (external monitor only, laptop lid
      closed): heading says "software dimming", the screen really dims
      (hyprsunset gamma; the VM's virtual GPU can't show it), never below 20 %.
- [ ] Software dimming resets to 100 % at 07:00 and when the night light is
      switched: expected; decide whether that is acceptable.
- [ ] Laptop + external monitor together: the slider only changes the laptop
      screen. Decide if the external one needs its own control: `ddcutil`
      (DDC/CI, real monitor brightness, needs i2c) or per-monitor dimming.
- [ ] hypridle's dim step (dims after idle, restores on activity) brings back
      the brightness that was set before.
- [ ] Battery % and time left in the header.
- [ ] Output choice: speakers ↔ headphones ↔ HDMI (the VM has one output;
      tested there with a temporary null sink only).
- [ ] Notifications with the mouse (the VM tests used the keyboard / IPC):
      click a card, the × on hover, "Clear all"; after dismissing, the box
      keeps its height and nothing moves under the pointer.
- [ ] Click a notification of a real app (browser, chat, mail): its window
      gets the focus, also on another workspace, and the notification is
      gone in swaync. An app that sets neither a desktop entry nor a matching
      name is found by its process id: check one (sandboxed / Flatpak apps
      may not be found; then swaync's centre opens).
- [ ] Media box with a real player (browser, a music app): cover picture,
      title, previous / play / next. (VM: tested with a stand-in MPRIS
      player; mpv has no MPRIS without a plugin.)
- [ ] Privacy bar click: opens Settings > Sound > "Apps using the
      microphone" (mouse only).
- [ ] Power menu button, screenshot, colour picker and clipboard tools
      from the panel (not run in the VM tests).

## Privacy indicator (modules/privacy)

- [ ] Camera in Brave (a camera test page): red camera in the bar and in the
      panel, tooltip names the app; gone a few seconds after closing it.
- [ ] Screen share in Brave (a meeting test page, portal picker): screen
      icon in the bar and "Screen shared with" in the panel.
- [ ] Mic in a call: mic icon; pavucontrol's level bars alone do NOT show it.
- [ ] Camera through Pipewire (Firefox with its Pipewire camera, or an app
      using the camera portal): shows, but as the **screen-share** icon in
      the bar and "Screen shared with" in the panel (known wrong label).
      If that happens, decide: fix the panel label (Pipewire tells camera
      from screen) and replace Waybar's screen-share item with
      `privacy` so the bar tells them apart too.
- [ ] `privacy camera` stays fast (`time privacy camera` well under 0.1 s).

## KDE Plasma fallback (modules/plasma), if installed

- [ ] SDDM lists "Plasma (Wayland)"; log in: plain Plasma look (Breeze,
      default colours, Konsole as terminal), **one** panel: no Waybar, no
      Quickshell, Plasma's own notifications (`notify-send hi`), no blueman
      icon. `systemctl --user --failed` empty.
- [ ] Plasma: Wi-Fi, Bluetooth, volume, display settings, lock (Meta+L),
      sleep / wake locked, a saved Brave / Wi-Fi password still works (gnome-keyring).
- [ ] Log out, back into Hyprland: everything as before (bar, panels,
      Dolphin in the theme colours, kitty from Dolphin's F4).
- [ ] Break Hyprland on purpose (`hyprctl` can't load: a typo in local.lua),
      log in to Plasma, fix it there, log back in to Hyprland.

## Monitors (module 12)

- [ ] External monitor / projector via HDMI and Thunderbolt dock.
- [ ] **Hotplug** (config/hypr/monitors.lua, `settingsctl hotplug`): plug a
      monitor in: it comes up (preferred mode, right of the laptop), a
      notification names it. Move workspace 3 onto it, pull the cable: the
      notification says so, workspace 3 is on the laptop. Plug in again:
      workspace 3 is back on the monitor. (VM: tested with
      `hyprctl output create headless`.)
- [ ] **Projector menu** (SUPER+SHIFT+P, and the laptop's display key
      `XF86Display` if it has one: check with `wev`): each of Laptop only /
      Extend / Mirror / External only with a real monitor; "Keep this
      layout?" shows on every screen that is on; no answer goes back after
      15 s; `y` keeps it and it survives a re-login.
- [ ] **External only, then pull the cable:** the laptop panel comes back
      on by itself (notification "... was switched on again"). Plug in again:
      external only again (the kept layout).
- [ ] Mirror with two different resolutions (laptop 16:10, projector 16:9):
      what the picture looks like; if it is wrong, set the projector's mode
      in Settings > Display.
- [ ] The same menu with Quickshell stopped (`systemctl --user stop
      quickshell`): the rofi list, then "Go back / Keep".
- [ ] A dock with two monitors: Extend puts both next to the laptop; the
      order may need Settings > Display.

## Laptop power (modules/power, modules/mode, modules/lock): needs a battery

- [ ] `systemctl --user status power-watch`: active (running) on the laptop.
      `powerctl status` shows the right source and charge.
- [ ] Pull the charger: within a second or two the bar's gauge tooltip says
      "power-saver"; plug in: "balanced". In Performance mode
      (SUPER+CTRL+P) it stays "performance" both ways.
- [ ] Settings > Power & Lock: "Switch the profile with the charger" off:
      the profile no longer changes on unplug.
- [ ] Low warning: set "Warn at" just above the current charge
      (`settingsctl set power.low 50`), unplug: one "Battery low"
      notification, not repeated every minute. Reset: `settingsctl unset power.low`.
- [ ] Critical: `settingsctl set power.critical 25` with the charge below
      it (and "When critical" = Sleep), unplug: critical notification, 30 s
      later the screen locks and the laptop sleeps; it wakes up locked.
      Repeat and plug in within the 30 s: nothing happens. Reset the key.
- [ ] Critical with Quickshell and Waybar stopped: same result (the service
      needs neither). `journalctl -t powerctl` shows every step.
- [ ] Hibernate as the critical action, if swap + resume are set up
      (otherwise the journal says "sleeping instead").
- [ ] Battery saver: right click the gauge: leaf icon, effects off,
      profile power-saver; again: Normal. "Battery saver by itself at 30 %":
      switches on when the charge passes it, off with the charger.
- [ ] Idle on battery: dims after 1.5 min (2.5 min plugged in), sleeps
      after 15 min (30 min plugged in). Brightness comes back to what it
      was after a key press, also when the charger was plugged in while dimmed.
- [ ] "Sleep after: never" (plugged in) with the battery value kept: the
      laptop sleeps only on battery.
- [ ] Does the battery report changes by itself (udev)? `udevadm monitor
      --udev --subsystem-match=power_supply` while unplugged; if not, the
      once-a-minute look still catches it.
- [ ] Two batteries (some ThinkPads): `powerctl percent` matches the bar.

## Quickshell bar (config/quickshell/apps/Bar), the default bar

Tested in the VM (2026-12-22, one virtual screen, no battery / Bluetooth /
camera): the switch both ways, one bar layer (`quickshell-bar`) and its
reserved space, position / height from the settings, hide / show, the data
of every item (`qs ipc call bar status`), refresh from the scripts, peeks by
IPC, the fallbacks (crash, broken config, Quickshell stopped). Not testable
there: the mouse (the VM could not move it for the test, so hover was never
seen), anything on screen (no screenshots in the VM), and the hardware below.
Back to Waybar at any time: `settingsctl bar waybar` (also from CTRL+ALT+F3).

- [ ] Fresh install: after the first login the Quickshell bar is there (the
      default), Waybar is off (`settingsctl bar status`: chosen quickshell
      (the default), running quickshell).
- [ ] Fallback: `pkill -9 quickshell`: Waybar appears within a second, the
      Quickshell bar takes over again when it restarts.

- [ ] Looks like Waybar: same height, icons, colours, the line under the bar,
      the active workspace underlined; text not cut, vertically centred.
      Switch themes (SUPER+CTRL+SHIFT+SPACE): the bar recolours.
- [ ] **Hover cards:** rest the mouse on the clock, the weather, CPU, RAM:
      the card appears after a moment, typing still goes to the window,
      moving into the card keeps it, leaving both closes it. Clicking the
      item pins it (keys work, Esc closes). Moving quickly along the bar opens
      nothing. A pinned card blocks new peeks.
- [ ] Clock: scroll while the card is open (Calendar tab) changes the month (direction
      right?); right click time <-> date.
- [ ] Tooltips on the other items appear under the bar and go away.
- [ ] Workspaces: click switches; numbers 6+ appear while used; active one
      underlined per screen.
- [ ] Tray drawer: hover the arrow, icons slide out; left / right / middle
      click on nm-applet and blueman (menus open in the right place); the
      drawer stays open while a tray menu is open? (note if it closes).
- [ ] Speaker / mic: scroll changes volume in 5 % steps (touchpad too: not
      too fast), right click mutes (orange), left opens Settings > Sound.
- [ ] **Battery:** icon and % match `upower -i`, charging icon, orange at
      20 %, red at 10 %, tooltip "time left / until full"; click opens the
      quick panel.
- [ ] **Bluetooth:** hidden without an adapter, icon for off / on /
      connected, tooltip names the connected devices.
- [ ] **Wi-Fi:** signal icon changes with strength; tooltip SSID, %, GHz,
      address; Ethernet shows its icon instead.
- [ ] Privacy: a call / screen share shows the red mic / screen icon with
      the app names; the camera icon while an app uses it.
- [ ] **Multi-monitor:** one bar on every screen (`hyprctl layers -j`:
      one `quickshell-bar` per monitor), each with its own workspaces;
      hovering on the second screen opens the card on that screen; plug /
      unplug a screen: bars come and go, no orphan card stays open.
- [ ] **HiDPI / scale 1.25-2:** bar height, icons and the cards look sharp
      and in place; tray icons sharp.
- [ ] Fullscreen (SUPER+F) covers the bar, like Waybar.
- [ ] Login with the Quickshell bar chosen: no Waybar flash (or a short one),
      `systemctl --user --failed` empty, `diagnose` happy.
- [ ] CPU / RAM percentages roughly match Waybar / btop.

## Media card (config/quickshell/apps/Media)

Tested by command on the laptop: keys, several players, live streams, missing and
bright covers, touch sizes, a 900 px bar, and the whole Spotify part against a fake
server (login, playlists, queue, devices, likes, 401, 429, offline). To do by hand:

- [ ] Click the clock: Media first; Tab / the tab names switch; with every player
      closed Calendar comes first. SUPER+M opens and closes it.
- [ ] Mouse: drag the position and the volume; leave the card while dragging in a
      hover preview: it stays until you let go.
- [ ] Finger (touch mode): every button on the first tap, dragging both bars, the
      search field brings up the on-screen keyboard.
- [ ] YouTube in Brave: cover, title, next / previous; the volume while it plays;
      a live stream says "live".
- [ ] **Connect Spotify** for real: the page asks for the listed rights only, the
      card then shows the playlists; `ls -l` of the token file says 600.
- [ ] Start a playlist, a song inside one, a song of the queue; like and unlike.
- [ ] Play on a phone: Devices shows it, the volume changes the phone's, Enter on
      this computer brings the music back.
- [ ] Liked Songs (first in the list): starts, and goes on with the next liked song.
- [ ] Look into one of Spotify's own playlists: songs, or the line that they are not shown.
- [ ] A call in one Brave tab, a video in another: the card's volume leaves the call
      alone, or says that it changes all of Brave.
- [ ] Next video in Brave: never the picture of the one before.
- [ ] Without Wi-Fi: the card opens at once, Spotify's part says it can't be reached.
- [ ] Six months later: "Connect Spotify again".

## System panel (config/quickshell/apps/System)

Tested on the laptop by command: every page opens, keys, page switch, hover
card, ending a process, speed test start / stop, nothing keeps running after
closing. To look at with mouse and eyes:

- [ ] Click network, CPU, RAM, battery in the bar: the right page opens; the
      same item again closes it. Right click: editor, btop, btop, quick panel.
- [ ] Rest the mouse on each of them, move from one to the next: no flicker.
- [ ] CPU: core bars move smoothly; temperature and clock match btop.
- [ ] Network: speed test close to speedtest.net; Wi-Fi off = "Not connected".
- [ ] Battery: plug in the charger: "Charging", watts, green line; after some
      days the 7-day history fills up.
- [ ] Storage: point at the ring: the list follows; plug in a USB stick: it
      is listed below.
- [ ] `x` on a program asks, y ends it; on a system process it says so.
- [ ] A computer with 16+ cores or without a battery: layout still fine.

## Devices (modules/devices)

Tested by command with simulated devices, and reading a real stick. By hand:

- [ ] `systemctl --user status device-watch`: active (running).
- [ ] Plug in a stick: one notification with Open / Read only / Eject; each works.
- [ ] Eject: "can be removed", and the stick's light goes off.
- [ ] Pull a stick out while it is open: a red warning.
- [ ] Encrypted (LUKS) stick: Unlock… opens a terminal that asks for the passphrase.
- [ ] Phone (USB, file access allowed): Show files opens it in Dolphin.
- [ ] USB keyboard, mouse, headset: a notice that says what it is.
- [ ] SD card, USB hub, dock: nothing announced twice; after sleep no new notes.

The panel (SUPER+CTRL+D), tested with a simulated udisks2:

- [ ] Plug in and pull out while it is open: the list follows within a second.
- [ ] Eject right after copying a big file: "Writing the rest", then "Safe to
      remove", the light goes off, and no "pulled out" warning comes.
- [ ] Eject while a terminal is in a folder of the stick: "Not ejected. Close ...".
- [ ] Encrypted stick: a wrong passphrase asks again, the right one opens it;
      after ejecting and plugging in it is locked again.
- [ ] SD card: after ejecting it stays in the list, "Safe to remove".
- [ ] Pull a stick out while "Writing the rest" is shown: "Pulled out too
      early", never "Safe to remove".
- [ ] `ls /dev/disk/by-diskseq/` lists the plugged-in stick and its partitions
      (without that link an eject ends with "not confirmed").
- [ ] A disk mounted with sudo: Eject closes the panel and asks for the password.

## Touch mode (modules/touch)

Tested by command: the state changes, the way back (every start key, too
short, too few keys, an extra key), a blocked and an unblocked keyboard, the
swipes with simulated touches, and the look. By hand:

- [ ] SUPER+CTRL+T: everything bigger, dock at the bottom; again: back.
- [ ] Tap every dock button; "Hold: close" does nothing on a short tap.
- [ ] The five swipes (docs/shortcuts.md), and that normal use never sets one off.
- [ ] Fold the screen over: touch mode starts, keyboard and touchpad are off
      (at which angle?). Unfold: everything back.
- [ ] Not folded, dock "Keys on" (turns them off): Esc + Backspace + Space, 2 s.
- [ ] The same while folded, after installing libinput-overrides.quirks. Does
      nothing? Then HP cuts the keyboard in hardware: say so in the README.
- [ ] Settings, quick panel, calendar with the on-screen keyboard open: both visible.
- [ ] On-screen keyboard: comes by itself in Brave, kitty and the launcher; types ą ę with PL.
- [ ] After `sensor-firmware install` and a full shutdown: `touch-sensors --once`
      shows a hinge angle and HasAccelerometer true; also after sleep.
- [ ] Turn the laptop in touch mode: the picture follows the right way round
      (wrong way: swap 1 and 3 in TURN, modules/touch/touch-sensors).
- [ ] Folded all the way over (hinge past 360), turn it every way: touch mode stays on.
- [ ] Dock "Turn: auto" locks and unlocks it.
- [ ] Rotate: touches still land under the finger in all four positions.
- [ ] Lock while folded: unfolding lets you type the password.
- [ ] Dock and bar: a quick, a slow and an unsteady tap all count at once.
- [ ] YouTube double-tap (add-on, modules/touch/README.md): left / right 10 s, middle full screen.
- [ ] System panel > Network > e: connect to a saved, a new and an open network;
      a wrong password asks again; with nothing connected the list opens by itself.
- [ ] Pen (none yet): hover, tap, pressure, side buttons, palm on the screen.

## Settings app (config/quickshell/apps/Settings, modules/settings)

Tested in the VM: every page opens, search, keys, Apply / Cancel / default
back, the "unapplied changes" question, "Keep?" with keep / go back /
timeout for the screen, keyboard layouts and pointer speed, the revert timer
with Quickshell stopped, polkit prompt appears and cancelling it is handled.
Not testable there (and never looked at: no screenshots in the VM, so the
LOOK of every page needs one pass by eye):

- [ ] **Look:** drop-down lists open under their box (above it at the bottom
      of the window), are as wide as their longest entry, scroll, and close
      on a click elsewhere; the yellow "changed" bar and the undo arrow; the
      Apply / Cancel / Defaults buttons; both questions; the wallpaper
      preview row.
- [ ] **Keyboard layouts:** drag a layout by its handle above / below another
      one; "Set as primary"; add a variant (e.g. "English (Dvorak)"); choose
      "Go back" and check typing is as before. With a layout you can't
      type on: wait 15 s, the old one returns.
- [ ] **Pointer speed** at -1 / +1 on a real mouse, then let it time out.
- [ ] **Keep? while Quickshell dies:** Apply a screen change, then
      `systemctl --user stop quickshell` from a terminal: the screen goes
      back after 15 s.

- [ ] **Display, two screens:** laptop + external monitor: "Place it" left /
      right / above / below gives the expected arrangement; mirror shows the
      same picture; switching the external one off and on; the arrangement
      preview matches reality. Apply, then waiting 15 s goes back by itself;
      "Keep" survives a log out. Unplug / replug: the saved layout returns.
- [ ] **Display, scale:** 125 % / 150 % on the laptop panel: sharp, bar and
      panels the right size; the offered scales are all accepted (no
      "invalid scale" popup from Hyprland).
- [ ] **A mode the screen can't show** (pick an odd one): black screen,
      then back after 15 s without touching anything.
- [ ] **Brightness** slider on the Display page moves the real backlight.
- [ ] **Wi-Fi:** list, connect to a known network, a new one with password,
      wrong password shows "could not connect", disconnect, Wi-Fi off / on.
- [ ] **Bluetooth:** on / off, search, pair, connect / disconnect, battery
      level of a headset.
- [ ] **Sound:** output switch speakers ↔ headphones ↔ HDMI, microphone
      choice, per-app volume while something plays.
- [ ] **Touchpad** rows (tap to click, natural scroll, off while typing,
      scroll speed, clickfinger) take effect on Apply.
- [ ] **Power profile** row shows three profiles and switches; battery line.
- [ ] **Idle times:** set dim 1 min / lock 2 min: they happen at those
      times; "never" for screen off and sleep really never; grace 0 asks for
      the password at once. Default back with `u`.
- [ ] **Lid and power button** (never run in the VM: it needs the password):
      choose "Lock" for the lid, type the password in the polkit prompt, close
      the lid: locks without sleeping. `cat /etc/systemd/logind.conf.d/50-arch-build-settings.conf`.
      Then back to "Sleep". Same for the power button → "Sleep".
- [ ] **Time zone / language** with the password typed: zone changes at once
      (bar clock), language at the next login.
- [ ] **Login screen:** Preview opens the test window and the app comes back
      when it closes; Install (sudo in kitty), log out: the new screen.
- [ ] **Cursor size / theme:** new windows at once, everything after the
      next login (GTK, Qt, XWayland apps).
- [ ] **Drop-down terminal height** with a second, scaled or rotated
      screen: 100 % fills exactly the area under the bar.
- [ ] **Night light:** warmth slider changes the colour while it is on;
      new start / end times switch at those times.
- [ ] **Updates:** snapshot line says "set up" (snapper is skipped in the VM).

## Overview, calendar, floating (config/quickshell/apps/Overview, apps/Clock)

- [ ] **Overview with the mouse** (SUPER+E; the VM tests used the keyboard /
      IPC): click a window, click an empty workspace, drag a window onto
      another workspace and onto the scratchpad; the box under the pointer
      and the highlighted target follow the drag.
- [ ] **Overview: live window pictures.** Never run in the VM (screen capture
      hangs its virtual GPU). Open the overview, then
      `qs ipc call overview previews on`: every box shows its window, live;
      watch CPU / GPU (`btop`) and `qs log`. Closing the overview must stop
      the capturing. If it works well: `previews: true` in `Overview.qml`.
      If not: leave it off (icons).
- [ ] Overview with two monitors: windows of the second screen sit in the
      right place in their miniature; a rotated or scaled screen too.
- [ ] Overview with real apps (browser, Flatpak apps): the right icon, not
      the generic one.
- [ ] **Calendar** (click the clock, Enter): month, week and agenda with a
      real, full calendar (the VM had a handful of test events): long
      titles, many events on one day, the fade at the list edges.
- [ ] Calendar "New event" form with the real keyboard: typing, Tab between
      the fields, Polish letters, Enter saves, the event shows at once.
- [ ] Calendar sync: set up vdirsyncer for one CalDAV calendar
      (config/quickshell/README.md, "Calendar"); its events show after `r`.
      Time zones and repeating events match the phone's calendar.
- [ ] **SUPER+T** on a second, scaled or rotated screen: the window floats
      at 60 % of *that* screen, centred.
- [ ] `diagnose` on the laptop right after `install-config.sh`: no false
      alarms (GPU renderer line, portals, disk), exit code 0.

## Launcher and screen tools (modules/launcher, modules/screenshot)

- [ ] **OCR** (CTRL+SHIFT+PRINT): drag over a paragraph in a browser and in a
      terminal; the clipboard holds the text, the notification a preview.
      Check quality at 1x and on a scaled screen; try `SCREENSHOT_OCR_LANGS=eng+pol`.
- [ ] **Launcher prefixes:** SUPER+SPACE, type `=2+2` Enter: the calculator opens
      with 4 (Enter copies). Same for `:smile`, `@kitty`, `#`, `>lock`.
      A normal app search still launches apps as before.
- [ ] **Calculator** (SUPER+CTRL+C): `15% of 80` = 12; Enter, then paste. `1,5+1` = 2.5.
      The key again closes it; the history is still there the next time.
- [ ] Calculator in touch mode: the number buttons with a finger; no on-screen
      keyboard until the field is tapped, then the buttons make room for it.
- [ ] **Window switcher** (SUPER+CTRL+W): lists windows of other workspaces with
      icons; Enter jumps there. Also windows in the scratchpad.
- [ ] Recording with OBS: the bar's privacy indicator (screen share) shows while it records.

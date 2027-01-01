# Module: plasma

KDE Plasma as an optional **second desktop**: a fallback when Hyprland
breaks (a bad update, a config error). Pick it at the login screen (SDDM
lists "Plasma (Wayland)" next to Hyprland; it remembers the last choice).

`install-config.sh` asks once: "Also install KDE Plasma as a fallback
desktop?". When Plasma is installed already it isn't asked again and its
packages (`@stage plasma` in packages.txt) stay up to date. Plasma keeps
**its own defaults**; theming it is for later.

## Files

| File | What |
|---|---|
| `hyprland-only.conf` | systemd drop-in: a service starts only when `XDG_CURRENT_DESKTOP=Hyprland` |
| `setup` | blueman hidden in Plasma, KWallet off, one-time move of the theme's KDE keys |
| `onscreen-keyboard.desktop` | button for Plasma's panel (pin it there): opens the on-screen keyboard by hand, for kitty |

Installed even without Plasma: it changes nothing in Hyprland, and adding
Plasma later needs no other step.

On-screen keyboard (`plasma-keyboard`): choose it once in System Settings >
Keyboard > Virtual Keyboard. KWin runs it only in Plasma, and shows it only
after a finger or pen touched a text field, never after a mouse click. In
Hyprland it is squeekboard, only in touch mode (modules/touch).

## How the two desktops stay apart

| Shared thing | Problem in Plasma | What keeps it out |
|---|---|---|
| Services: hyprpolkitagent, swaync, cliphist, waybar, hypridle, hyprpaper, hyprsunset, quickshell, power-watch, device-watch, touch-sensors | Plasma starts the same `graphical-session.target`: a second bar, swaync takes the notifications, hyprlock, two polkit agents, two power managers | `hyprland-only.conf`, linked as `~/.local/share/systemd/user/<unit>.service.d/hyprland-only.conf` |
| Tray icons from autostart | blueman next to Plasma's Bluetooth applet | `~/.config/autostart/blueman.desktop` with `NotShowIn=KDE;` (nm-applet has it already) |
| `~/.config/kdeglobals`, `kcminputrc` | themectl's colours, fonts, icons, cursor and the kitty terminal would theme Plasma too | themectl / default-apps write `~/.local/state/theme/xdg/` instead; only the Hyprland session reads it (`XDG_CONFIG_DIRS` in `config/uwsm/env`) |
| Passwords (Secret Service) | KWallet and gnome-keyring would both claim it | KWallet off (`kwalletrc`); gnome-keyring in both, so Wi-Fi, Brave and git passwords are the same. Brave is told so in `brave-flags.conf`, its web apps by `brave-web-apps.sh`; without that, websites log you out |
| Qt theme (`QT_QPA_PLATFORMTHEME=qt6ct`), cursor variables | would override Plasma's | already only in `config/uwsm/env`, which Plasma doesn't read |

Waybar has a second drop-in, `bar-choice.conf` (modules/settings: Waybar or
the Quickshell bar). systemd checks `hyprland-only.conf`'s condition first,
so in Plasma Waybar stays off without asking Quickshell.

Still shared on purpose: default apps (`mimeapps.list`), Dolphin's settings,
the update timer (`sysup-check.timer`), the keyring, NetworkManager and
Bluetooth pairings.

GTK apps have one look for both desktops, themectl's: `setup` switches off
Plasma's service that would overwrite it (`gtkconfig` in `~/.config/kded6rc`).

Colours, icons, fonts and cursor chosen in Plasma go to `~/.config/kdeglobals`
and `kcminputrc`. Hyprland doesn't follow them: `themectl` marks its own values
with `[$i]` ("immutable"), so they win there.

## Check

```bash
systemctl --user show waybar -p ConditionResult   # in Plasma: "no"; in Hyprland: "yes"
systemctl --user show-environment | grep XDG_CURRENT_DESKTOP
kreadconfig6 --file kwalletrc --group Wallet --key Enabled   # false
```

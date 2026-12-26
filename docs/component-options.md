# Component options

Every "slot" of the desktop that still needs an owner, with the options,
their trade-offs, and the default that `packages.txt` installs now
(marked `[CHOICE]` there). One owner per job: to switch, replace the
name in `packages.txt` and remove the old package.

All packages below are in the official repos unless marked **AUR**.
Checked on archlinux.org, 2026-10-26.

Already decided in my notes, so not repeated here: Waybar + Quickshell,
kitty, Neovim + LazyVim, hyprlock + hypridle, hyprpaper, hyprsunset,
hyprpolkitagent, cliphist, matugen, Brave (the browser itself).

---

## Quick summary

| Slot | Default installed | Main alternative | Decide when |
|---|---|---|---|
| Notifications | own Quickshell popups + centre once chosen (2026-12-25); `swaync` = fallback | `mako`, Quickshell | Revisit with the Quickshell sidebar |
| Launcher / menus | `hyprlauncher` + `rofi` (comparing) | `fuzzel` | Before the launcher button on the bar |
| Audio mixer | own Quickshell panel: Settings > Sound (2026-11-15); `pavucontrol` = fallback without Quickshell | `hyprpwcenter` | Any time |
| Network UI | `nm-applet` + `nm-connection-editor` (for now) | own Quickshell panel | Later, with Quickshell |
| Bluetooth UI | `blueman` (for now) | own Quickshell panel | Later, with Quickshell |
| Screenshot editor | `satty` | `swappy` | Any time |
| File manager | `dolphin` (decided 2026-10-26) | `nautilus` | |
| Monitor GUI | `nwg-displays` | `kanshi` (no GUI) | Monitor work (checklist 3) |
| Login screen | `sddm` (decided 2026-10-26) | | Theme in a later stage |
| Session start | `uwsm` (decided 2026-10-26) | | |
| Brave source | AUR `brave-bin` (decided 2026-10-26) | Flatpak | |
| OSD (volume popup) | Quickshell (`apps/Osd`), else swaync progress | `swayosd` | |

---

## Notification daemon

Needs: DND toggle (checklist 5), a Waybar indicator, works with `notify-send`.

| Option | Good | Bad |
|---|---|---|
| **swaync** | Notifications **and** a slide-out centre with history, DND, buttons and sliders. DND state is easy to read from Waybar (`swaync-client -swb`). Styled with GTK CSS. | Biggest of the three. Its control centre overlaps with the Quickshell sidebar you plan, so later you may keep only its notifications. |
| **mako** | Tiny, fast, plain text config. DND via modes (`makoctl mode -a do-not-disturb`). Popular on Hyprland. | No history panel; you'd draw one yourself. Waybar DND needs a small script. |
| **dunst** | Very mature, rich rules, has pause (DND) and history. | Started on X11; Wayland works but feels less native. |
| **Quickshell** (later) | Your own popups in the same toolkit as your panels. | Real work; notifications are critical, and you wanted only non-critical things in Quickshell. |

**Decided 2026-10-26: swaync for now**, expected to be replaced. Gives DND and history now with no code. If the
Quickshell sidebar later replaces its centre, `mako` is the clean fallback.

## Launcher (+ menus and clipboard picker)

Needs: app search from a bar button and a key, a dmenu mode for scripts,
and clipboard history **with image previews** (checklist 5).

| Option | Good | Bad |
|---|---|---|
| **rofi** (2.0, native Wayland) | One tool for apps, dmenu menus, window switcher, emoji. Can show images as icons, so cliphist image previews work (verify the exact script). Huge theme base. | Theming is its own `.rasi` language. |
| **hyprlauncher** | Hypr ecosystem (your "Hyprland wiki first" rule). | Version 0.1.x: young. Check its dmenu mode and image support before relying on it. |
| **fuzzel** | Tiny, fast, simple ini config, dmenu mode. | No image previews: clipboard images show as text. |
| **walker** (AUR) | Modern, plugins, clipboard with previews built in. | AUR + it needs its `elephant` backend. ML4W downloaded it without checksums. |

**Recommendation: rofi** now, because it covers launcher, menus and image
clipboard in one owner. Try `hyprlauncher` in the VM; switch if it does dmenu
and previews well.

## Audio mixer

Needs: switch outputs, volume over 100 %, per-app volume, mic (checklist 2).
The Waybar `wireplumber` module handles the icon and scroll-to-change.

| Option | Good | Bad |
|---|---|---|
| **pavucontrol** | Does everything on the list, very stable. Works with PipeWire through pipewire-pulse. | Plain GTK look. |
| **hyprpwcenter** | Hypr ecosystem, native PipeWire. | Version 0.1.x; check it covers per-app and >100 %. |
| Own Quickshell panel | Omarchy-style popup (`Quickshell.Services.Pipewire`). | Work; a candidate for one of your 1-2 Quickshell apps. |

**Recommendation: pavucontrol** as the "full settings" window behind a
right-click, later a small Quickshell panel for the quick controls.

## Network and Bluetooth UI

**Decided 2026-10-26 (for now):** the common tools, made to work first;
Omarchy-style Quickshell panels replace them later.

- **Wi-Fi:** `nm-applet` (package `network-manager-applet`) puts a Wi-Fi icon
  in Waybar's tray with a menu of networks. `nm-connection-editor` is the full
  settings window (certificates, 802.1X, VPN). `nmtui` still works from a TTY.
- **Bluetooth:** `blueman`: tray icon + a manager window to pair, connect and
  trust devices.
- Both need Waybar's `tray` module. Started from Hyprland's autostart in stage 2.
- **Later:** Quickshell panels (`Quickshell.Networking`, `Quickshell.Bluetooth`)
  opened from the Waybar icons, then remove the two applets (one owner per job).

## Screenshot annotation

`grim` + `slurp` take the shot; this slot is the editor after it.

| Option | Good | Bad |
|---|---|---|
| **satty** | Modern, fast, save and copy in one step, good keyboard use. | Fewer tools than a real image editor (fine for screenshots). |
| **swappy** | Older, very simple. | Less maintained, plainer. |

satty's tools: arrow, line, rectangle, ellipse, text, numbered markers,
highlighter, freehand brush, **blur** (pixelate a region), and crop, with
save, copy to clipboard or both. Close to KDE Spectacle's annotation mode.

**Recommendation: satty.** Your flow (region → save to `~/Pictures` → copy)
is one `grim -g "$(slurp)" - | satty ...` line.

## File manager: Nautilus vs Dolphin in depth

Both are excellent; the difference is philosophy. Nautilus (GNOME "Files")
removes options to stay simple. Dolphin (KDE) exposes nearly everything.

| | Nautilus | Dolphin |
|---|---|---|
| **Look** | GTK4 / libadwaita, follows the GNOME look. Very clean, big icons. Dark mode works out of the box with your GTK settings. | Qt, KDE look. Needs `qt6ct` + a Qt style (e.g. Breeze) or it looks unstyled outside Plasma. |
| **Split view** | No. Two windows side by side (easy in Hyprland tiling). | Yes, F3. Drag between panes. |
| **Tabs** | Yes. | Yes. |
| **Built-in terminal** | No (an "Open in terminal" entry can be added). | Yes, F4: a terminal panel that follows the folder you're in. |
| **Path bar** | Breadcrumbs; Ctrl+L to type a path. | Breadcrumbs or editable, your choice. |
| **Previews / thumbnails** | Good for images/videos/PDFs (GNOME thumbnailers). Space = quick preview with `sushi`. | Very good, many formats through KDE plugins; info panel (F11) with metadata. |
| **Search** | Fast, uses `localsearch` (indexer) if installed; otherwise plain search. | Uses Baloo indexer if present; filter-as-you-type (Ctrl+I) is great. |
| **Network / phones** | `gvfs`: SMB, SFTP, MTP phones, trash. | KIO: SMB, SFTP, MTP (`kio-extras`), more protocols, `fish://`. |
| **Right-click actions** | Few; extend with scripts in `~/.local/share/nautilus/scripts`. | Many "service menus" (compress, open as root via polkit, etc.); easy to add your own. |
| **Batch rename** | Yes, simple. | Yes (via KRename or built-in F2 on several files). |
| **Settings** | Very few by design. | Almost everything: views per folder, columns, panels, toolbar. |
| **Size on a Hyprland system** | Small-ish: GTK4 + libadwaita, which other GNOME-ish apps already use. | Pulls KDE Frameworks (~100+ MB of Qt/KDE libraries) unless you already have KDE apps (e.g. KDE Connect, Okular). |
| **Integration** | Omarchy's choice; matches GTK portal file dialogs. | Matches KDE apps you may keep (Okular, KDE Connect, Gwenview). |

**When to pick which**
- **Nautilus** if you want it to just work, match the GTK file dialogs, and
  stay small. The cost: no split view, no terminal panel, few settings.
- **Dolphin** if you lean on split view, the F4 terminal and power-user right-click
  menus as you did on KDE. The cost: KDE libraries and Qt theming work.

**Decided 2026-10-26: Dolphin**, because of easy right-click service menus
(`~/.local/share/kio/servicemenus/*.desktop`), Shift+F4 terminal (set to kitty)
and full theming through qt6ct + Breeze + a matugen KDE colour scheme. Nautilus
stays the alternative. A barebones KDE session as a fallback desktop may come
later, which would share Dolphin's KDE libraries anyway.

**Earlier take:** you came from KDE and keep KDE apps on the list
(KDE Connect, maybe Okular), so the extra libraries may be there anyway. Install
both for a week in the VM (`sudo pacman -S dolphin`), do your real daily work in
each, then remove one. If you never miss split view, keep Nautilus.

## Monitor GUI

Needs: any monitor/projector just works, settings remembered per monitor,
a GUI, and a quick mirror key for presenting (checklist 3).

| Option | Good | Bad |
|---|---|---|
| **nwg-displays** | Drag-and-drop layout, writes Hyprland monitor rules. Works with the catch-all `preferred` rule. | Must check it writes the Lua config file your `hyprland.lua` loads. |
| **kanshi** | Automatic profiles by connected set of monitors. | No GUI; a second owner next to Hyprland's own rules. |

**Recommendation: nwg-displays** + Hyprland's own rules + the small
`monitoradded` script in your plan. Installed now: `ddcutil` (external monitor
brightness) and `bolt` (Thunderbolt dock authorisation).

## Login screen

**Decided 2026-10-26: SDDM** (trusted, widely used, themeable).

- It shows "Hyprland (uwsm-managed)" in its session list; pick it once and
  SDDM remembers it. No autologin.
- Its greeter runs on X11 by default (`xorg-server` comes as a dependency) and
  only while the login screen is up. A Wayland greeter is possible later.
- **Making it pretty** (later stage): themes are QML folders in
  `/usr/share/sddm/themes/`, chosen in `/etc/sddm.conf.d/*.conf` (`[Theme] Current=`).
  The good-looking ones (e.g. Catppuccin, sddm-astronaut, SilentSDDM) are on
  GitHub/AUR, not in the official repos, so each needs a review first. A theme
  only draws the screen; PAM still does the password check.

## Session start

| Option | Good | Bad |
|---|---|---|
| **uwsm** | Hyprland wiki's recommended way; each app can get its own systemd unit (`uwsm app --`); env vars handled for you. ML4W and Omarchy both use it. | One more layer to learn. |
| `hyprland-session.target` | Simpler, built in. | You manage env and app units yourself. |

**Decided 2026-10-26: uwsm** (set as tuigreet's default command).

## Brave

**Decided 2026-10-26: AUR `brave-bin`**, installed with the AUR helper `paru`.

- Brave's own install page recommends its native packages over the Flatpak:
  the Flatpak "modifies Chromium sandboxing in ways which have not been
  vetted by the Brave or Chromium security teams".
- `brave-bin` is maintained by Brave Software (`aur-release@brave.com`) and
  repacks Brave's official GitHub release zip, pinned with sha256 sums.
  Reviewed 2026-10-26 (version 1.98.60). Note: it marks `chrome-sandbox`
  setuid root (Chromium's fallback sandbox).
- Managed policies for hardening go in `/etc/brave/policies/managed/`.
- `paru` (by Morganamilo, an Arch developer) is built from its source
  tarball (sha256-pinned). It shows every PKGBUILD, and the diff on updates,
  before building. Note: its `prepare()` runs `cargo update` for two crates,
  so those come from crates.io at build time.

## On-screen display (volume / brightness popup)

Own Quickshell popup (`config/quickshell/apps/Osd`), swaync's progress-bar
notification as its fallback. Alternative: `swayosd` (small, official,
Omarchy 3 used it).

# Arch_Build

My own Arch Linux + Hyprland setup, built from a clean Arch install.

## Layout

```
Arch_Build/
├── install-base.sh           Stage 1: packages + basic system config
├── install-config.sh         Stage 2: config packages + links config/ into ~/.config
├── packages.txt              Every package of the build, by stage, one comment each
├── CLAUDE.md                 Rules for AI agents working in this repo
├── .gitignore                Per-machine files that are never committed
├── config/                   App settings, symlinked into ~/.config
│   ├── hypr/                 Hyprland (Lua): hyprland.lua loads one file per topic;
│   │                         all keybindings live here (bindings.lua);
│   │                         local.lua = per-machine overrides, not in git
│   ├── waybar/               The fallback bar (the default is the Quickshell bar: settingsctl bar)
│   ├── rofi/                 Launcher settings
│   ├── nvim/                 LazyVim (Neovim) config + plugin lock file
│   ├── kitty/                Terminal (colours from the theme)
│   └── quickshell/           Own non-critical apps (settings, quick panel, cheat sheet, clock, weather, wallpaper picker, optional bar...), each with a fallback
├── modules/                  One folder per feature: its scripts, configs, README
│   ├── clipboard/            History (cliphist), picker (SUPER+CTRL+V)
│   ├── default-apps/         Which app opens which file type; terminal for terminal apps
│   ├── diagnose/             diagnose: read-only "what is missing / won't start" report
│   ├── dolphin/              File manager settings (views, previews, right-click menu)
│   ├── layouts/              Tiling layout per workspace: tiles / scrolling / monocle (SUPER+Y)
│   ├── lock/                 Lock screen (hyprlock) + idle (hypridle)
│   ├── login/                Login screen (SDDM theme): image or video, frosted panel
│   ├── media-keys/           Volume, brightness, media keys + on-screen popup
│   ├── mode/                 Normal / Performance / Battery saver mode: effects + power profile (SUPER+CTRL+P)
│   ├── power/                Laptop: battery warnings, critical-battery action, profile by charger
│   ├── plasma/               Optional KDE Plasma fallback desktop, kept apart from Hyprland
│   ├── privacy/              mic / screen share / camera in use: bar + quick panel
│   ├── night-light/          Warm screen in the evening (hyprsunset) + toggle
│   ├── notifications/        swaync settings
│   ├── devices/              New USB sticks, disks, phones: ask what to do
│   ├── power-menu/           Lock / sleep / log out / reboot / shut down (Quickshell, rofi without it)
│   ├── launcher/             App launcher with prefixes; calculator, window switcher
│   ├── screenshot/           PRINT keys, satty, text from the screen (OCR)
│   ├── settings/             settingsctl: owner of the settings app's choices (SUPER+CTRL+S);
│   │                         they are kept outside the repo, in ~/.config/arch-build
│   ├── shell/                zsh, prompt, fzf / zoxide / eza, yazi, git diffs
│   ├── theme/                Theme presets + themectl: one palette recolours every app
│   ├── updates/              sysup: safe full update, snapshots (snapper), bar count
│   ├── wallpaper/            Desktop wallpaper (hyprpaper), picker, the effect when it changes
│   └── weather/              Weather for Waybar
├── extras/                   VM-only tweaks, applied by hand (never on real hardware)
│   ├── vm-tweaks.md          List of every VM tweak and where it lives
│   ├── vm-clipboard/         Host <-> VM clipboard bridge
│   └── vm-cursor/            Fix for a second (X) cursor in the VM
└── docs/
    ├── component-options.md  Options for the parts not decided yet
    ├── config-roadmap.md     Order of the stage-2 configuration work
    ├── update-notes.md       Young (pre-1.0) parts of the build and how to update them
    ├── real-machine-tests.md Checks to do on the laptop (things a VM can't test)
    ├── settings-menu.md      Every setting of the settings app and where it is stored
    ├── shortcuts.md          Every key and click to learn (future cheat sheet / manual)
    ├── package-guide.md      What each package I use is for, with common commands
    └── apps-from-debian.md   Apps from my old system, for later stages
```

Updates: `sysup` (modules/updates) is the safe full-update script.
`install-config.sh` grows with each module of `docs/config-roadmap.md`.

## Pictures and videos are not included

Wallpapers, live wallpapers (videos for the login screen) and screenshots
are **never** committed: they are often not ours to share, and big.
`.gitignore` blocks image and video files everywhere in the repo. One default
wallpaper comes with it, drawn for this repo (`modules/wallpaper/default.svg`).
After installing, download your own into:

| Folder | For |
|---|---|
| `~/Pictures/Wallpapers/` | desktop wallpapers (SUPER+CTRL+SPACE picker; modules/wallpaper) |
| `~/Pictures/Live_wallpapers/` | videos / images for the login screen (`login-theme`, modules/login) |

`install-config.sh` creates both folders, puts the default wallpaper into the
first one and reminds you when one is empty.

## Usage

After a fresh Arch install (with a normal user in the `wheel` group and
working internet; what the install itself must set up, such as the btrfs
subvolumes, Limine and hibernation, is in `docs/arch-install.md`):

```bash
git clone <this repo> ~/Arch_Build
cd ~/Arch_Build
./install-base.sh --dry-run   # see exactly what would change
./install-base.sh             # do it
sudo reboot
```

The script is safe to re-run: it skips anything already done. Each run is
logged to `~/.local/state/arch-build/`.

Then, as your normal user (inside or outside Hyprland), install the
packages of the config stages and link `config/` and `modules/` into `~/.config`:

```bash
./install-config.sh --dry-run   # print every change (it only writes a log)
./install-config.sh             # packages, links, user services
./install-config.sh uninstall   # remove the links again (backups stay)
```

## packages.txt

One list for the whole build, split into stages (`@stage base`,
later `@stage config`, `@stage quickshell`...). Each script installs only
its own stage, but every package of the build is in this file with a
one-line description, so it doubles as the manual of what is installed and why.

## Rules this build follows

- **Security first.** No SSH server, no autologin, no services that aren't
  used. Hardening (firewall and the rest) is applied by a separate, private
  security stage right after `install-base.sh`.
- **Package sources:** official repos → Flatpak → AUR last (reviewed, allow-listed).
- **One owner per job:** one bar, one notification daemon, one launcher...
- **Two stages:** stage 1 only installs and does system-level basics;
  everything in `~/.config` belongs to stage 2.

## What stage 1 configures

| What | How |
|---|---|
| Services | NetworkManager, Bluetooth, power-profiles-daemon, timesyncd, weekly TRIM, package cache cleanup |
| Mirrors | reflector: HTTPS only, refreshed weekly; countries from `MIRROR_COUNTRIES` (default: fastest worldwide) |
| Login | SDDM (theme later), session "Hyprland (uwsm-managed)" |
| GPU | Vulkan driver for Intel / AMD (NVIDIA: warning only) |
| AUR | paru (AUR helper, built after you read its PKGBUILD), then Brave (`brave-bin`) |
| Folders | `~/Documents`, `~/Downloads`, ... (xdg-user-dirs) |

## Licence

MIT (see `LICENSE`): use, copy, change and share it freely; keep the
copyright notice. That includes the default wallpaper; other wallpapers and
login videos are not part of the repo and keep their own licences. Ideas taken from other setups (pocket-dots, end-4,
Omarchy) were rewritten here; no code was copied from them.

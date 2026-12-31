# Config roadmap (stage 2: `install-config.sh`)

Stage 2 is about configuration and looks. Work through the steps **in
order**: each one builds on the one before. After each step: test it in the
VM, take a snapshot, commit.

Rules for every step
- Every config file lives in `Arch_Build/config/...` and is **symlinked** into
  `~/.config` by `install-config.sh`. Never edit only in `~/.config`, or
  the change is lost on the next machine.
- Hyprland 0.55 config is **Lua**. Split by topic and load with `require`,
  like Omarchy 4.
- New package needed? Add it to `packages.txt` in the right `@stage`, with a
  one-line comment.
- Services start through systemd user units (uwsm), not `exec-once` lists,
  wherever a unit exists.

---

## 0. Before starting
- Snapshot the VM: **base-installed**.
- **Clipboard bridge** host ↔ VM (you want it in every build):
  recipe in `extras/vm-clipboard/` (VM only). Do this first, so you can paste
  into the VM while working with the other agent.
- Give the agent in the VM `Arch_Build/CLAUDE.md` (the rules) and this file.

## 1. Skeleton + `install-config.sh`
Create the layout before any real config, so every later step lands in the repo:

```
Arch_Build/config/
├── hypr/
│   ├── hyprland.lua     loads the files below, in this order
│   ├── monitors.lua
│   ├── input.lua
│   ├── looknfeel.lua
│   ├── bindings.lua
│   ├── autostart.lua
│   └── local.lua        per-machine overrides, NOT in git (pcall(require))
├── waybar/  rofi/  swaync/  hypr(lock|idle|paper).conf  ...
```

`install-config.sh` (written; see its header): symlinks per entry,
backup of anything it replaces (`~/.local/state/arch-build/backups/<time>/`),
`--dry-run`, `restore <time>`, `uninstall`, a log. Compare with GNU Stow
before writing it; Stow may be enough.

## 2. Monitors (resolution first)
- Catch-all rule: any monitor gets its preferred mode, auto position
  (`hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })`).
- The VM's 1920x1080 goes in `local.lua`, not `monitors.lua`: it's a VM fact,
  real hardware uses `preferred`.
- Projector / second monitor / nwg-displays come later (step 12).

## 3. Input
Keyboard layout(s) and switching, repeat rate, touchpad (natural scroll,
tap to click), mouse sensitivity. Find key names with `wev` (add to packages).

## 4. Keybindings: Omarchy's set
- Source: Omarchy 4 `default/hypr/bindings/` (`tiling.lua`,
  `applications.lua`, `utilities.lua`) on GitHub (basecamp/omarchy).
  Copy the **keys**, not the `omarchy-*` scripts.
- Map the apps: terminal → kitty, launcher → `rofi -show drun`, files →
  dolphin, browser → brave, activity → `kitty -e btop`.
- Native ones work right away: focus/move, workspaces, floating (T), split
  toggle (J), groups (G), scratchpad (S / Alt+S), resize (- / =).
- Done since: layout per workspace is `modules/layouts` (layoutctl, SUPER+Y);
  pop window (SUPER+O) is a small function in `bindings.lua`.
- Every bind gets a description (for the SUPER+/ cheat sheet).
- Bind launches through `uwsm app -- <app>`.

## 5. Session services and autostart
The polkit agent, swaync and gnome-keyring are enabled by `install-config.sh`
(USER_UNITS), not by stage 1.
Add: clipboard history watcher (`wl-paste --watch cliphist store`, text and
images), `hyprpaper`, `hypridle`, `waybar`: as systemd user units where the
package ships one, otherwise in `autostart.lua`.

## 6. Look and feel (done 2026-11-09)
No gaps, 2px border with a rotating theme gradient, square corners, shadow
on, no dimming. Windows slide in / out; springy moves; workspaces cross-fade;
scratchpad drops from the top (SUPER+S, send with SUPER+SHIFT+S); menus
fade, notifications slide from the right. kitty: JetBrains Mono 11, beam
cursor that blinks ~4 times, cursor trail. Waybar design B, 30px.

## 7. Waybar (your first big item)
Top, thin (~26 px like Omarchy), opaque, plain icons. Left: launcher button +
all workspaces. Centre: clock (calendar popup) + weather. Right: tray
(nm-applet, blueman), audio, mic, Bluetooth, network, battery/power.
Module clicks open pavucontrol, nm-connection-editor, blueman. Hide toggle
key. Make sure fullscreen covers it.

## 8. The everyday tools
One at a time, each with its keybind:
1. **Notifications**: swaync style, DND toggle + Waybar indicator, test with `notify-send`.
2. **Rofi**: theme, app launcher, power menu (lock / logout / reboot / shutdown via hyprshutdown).
3. **Clipboard**: rofi picker over cliphist, with image previews.
4. **Screenshots**: region / window / screen → `~/Pictures/Screenshots` + clipboard, annotate with satty.
5. **Lock and idle**: hyprlock look; hypridle dim → lock ≤ 5 min → screen off (dpms), lock on suspend / lid.
6. **Wallpaper**: hyprpaper + a small wallpaper script.
7. **Night light**: hyprsunset toggle.
8. **Media / volume / brightness keys**: wpctl, playerctl, brightnessctl.
9. **Launcher and screen tools (done 2026-11-15)**: OCR (`screenshot ocr`),
   calculator, window switcher, launcher prefixes (`modules/launcher`). Screen
   recording is left to OBS (not in this repo).

## 9. Theming pipeline (done 2026-11-09)
`modules/theme/`: `themectl` + one palette per theme (Tokyo Night default,
Catppuccin Mocha, Everforest, Kanagawa, Nord, Rosé Pine) + "from wallpaper"
(matugen). Templates recolour Hyprland, kitty, Neovim, Waybar, rofi, swaync,
hyprlock, GTK (adw-gtk3), KDE / Qt (kdeglobals + qt6ct), Quickshell. Theme
menu in Quickshell (SUPER+CTRL+SHIFT+SPACE, live mini-desktop previews).
Breeze icons, Breeze_Light cursor 25, JetBrains Mono everywhere. Login
screen: own SDDM theme (`modules/login/`, video background, float style;
redo on real hardware).

## 10. Apps and defaults
`xdg-mime` defaults (Brave for links and PDFs until a viewer is chosen,
Dolphin for folders, Neovim for text). Dolphin: Shift+F4 → kitty, own
service menus (compress / extract with 7z, open in Neovim).

## 11. Shell and editor stages
`@stage shell` → `modules/shell/` (decided 2026-11-08): **zsh** (not bash)
with zsh-autosuggestions + zsh-syntax-highlighting from the repos, starship,
eza (ls aliases), bat (cat alias), zoxide (replaces cd), fzf keys, tealdeer,
plocate, git-delta, github-cli, yazi. Own aliases / functions later.
`@stage lazyvim` → `config/nvim/` (done 2026-11-09): LazyVim starter, default
keys, tokyonight until theming. Language tools via Mason (auto-download).
Extras in `lazyvim.json`: json, markdown, yaml, toml, python, docker, clangd,
git, util.dot (bash, hyprlang, rasi). `config/hypr/.luarc.json` gives the Lua
server Hyprland's own `hl` types. Kitty config from its own repo.

## Waiting on upstream
- **Waybar workspace clicks** (module 7): needed Waybar ≥ 0.16 (Lua IPC fix,
  PR #5013). Waybar 0.16 is installed now, so nothing waits any more; after
  each Waybar update: `waybar --version`, then click a workspace number.
  Nothing to change in the config when it works.

## 12. Later
Open: yazi as file picker
(AUR, later), a spare laptop key (e.g. Copilot) for SUPER+ALT combos.
Still open from the baseline / all-Quickshell plan: one command that switches
every job at once (bar done, below; menus rofi <-> Quickshell, notifications
swaync <-> Quickshell to come).

Done 2026-12-22: **System panel** (`config/quickshell/apps/System`,
SUPER+CTRL+M), in place of the older health panel: five pages (CPU, memory,
network with a speed test, battery with history, storage as a ring) that open
from their bar items.

Done 2026-12-22: **Quickshell bar** (`config/quickshell/apps/Bar`), the
bar part of the "baseline vs all-Quickshell" switch. Every Waybar item, in
the same order, with the same clicks and scripts, plus real hover cards
(calendar on the clock, forecast on the weather, system panel on network, CPU, RAM and battery; small
tooltips elsewhere). `settingsctl bar quickshell | waybar | status`
(also Settings > Appearance > Bar program). The Quickshell bar is the default
(decided 2026-12-22); Waybar is the fallback and starts by itself whenever the Quickshell bar is missing, crashed or broken
(`modules/settings/waybar.service.d`, `OnFailure=` / `ExecStartPost=` in
`quickshell.service`). Hardware checks: `docs/real-machine-tests.md`
("Quickshell bar").

Done 2026-11-15 (laptop and screens; most of it still needs the checks in
`docs/real-machine-tests.md`): **laptop power** (`modules/power/`,
`powerctl` + `power-watch.service`, no Quickshell needed): low / critical
battery warnings and a critical action, power profile by charger (set by
`modectl`, which got a third mode, **Battery saver**), idle times of their
own on battery; all settings in Power & Lock. **Monitor hotplug**
(`config/hypr/monitors.lua` + `settingsctl hotplug`): notification,
workspaces return to their screen, never without a picture. **Projector
menu** (Quickshell, SUPER+SHIFT+P; rofi fallback): laptop only / extend /
mirror / external only, through `settingsctl projector` with the 15 s
"keep?" trial. **Health panel** (now the system panel):
cores, memory, disks, GPU, network, battery health, processes (end one
after a question); btop stays on right click and as the fallback.

Done 2026-11-09: SUPER+/ cheat sheet with a Packages tab (Quickshell),
Dolphin setup (`modules/dolphin/`), keybindings round 2: Vim keys
SUPER+H/J/K/L next to the arrows, SUPER+O pop window out, SUPER+Y layout per
workspace (dwindle / scrolling / monocle, `modules/layouts/`), SUPER+` drop-down
terminal; split moved to SUPER+V, cheat sheet to SUPER+/.
Update script (`modules/updates/`, `sysup`): Arch news, warnings for
young software, arch-audit, snapper + snap-pac snapshots, AUR, Flatpak,
LazyVim + Mason, post-update checks; timer + bar count.
Done 2026-11-10: Normal / Performance mode (`modules/mode/`, SUPER+CTRL+P,
bar gauge): animations, blur, shadows off + power profile.
Quick panel (Quickshell, SUPER+A, sliders icon in the bar): toggles, sound,
Wi-Fi, Bluetooth, media, latest notifications (read-only bus mirror of
swaync), calendar, privacy indicator (mic / screen / camera, also in the
bar: `modules/privacy/`), tools; `stay-awake` script shared with the bar.
Done 2026-11-15 (desktop extras; ideas from pocket-dots, own code):
**calendar app** (Quickshell; click the clock, then Enter: month / week /
agenda, ISO weeks, events from `~/.local/share/calendars/*/*.ics`, new
events into `calendars/local/`; the folder layout vdirsyncer syncs),
**workspace overview** (Quickshell, SUPER+E: every workspace to scale; go
to, drag or Shift+h j k l-move windows; live window pictures are written
but off until tested on real hardware), **`diagnose`** (`modules/diagnose/`:
read-only "what is missing / won't start" report), **search in the cheat
sheet** (`/` over every page), **SUPER+T floats at 60 %, centred**, and
**ScrollFade** (`config/quickshell/common/`: lists fade at their edges).

---

### Packages still to add for stage 2
`wev` (find key names) was the only one at first and is in packages.txt now.
More came with step 11 (`@stage shell`, `@stage lazyvim`)
and step 12.

Done 2026-11-12: **settings app** (Quickshell, SUPER+CTRL+S, the quick
panel's gear, "Settings" in the launcher): 16 pages after KDE's System
Settings (display, appearance, windows, input, shortcuts, sound, network &
Bluetooth, power & lock, notifications, default apps, startup, login screen,
regional, updates, accessibility, about), search, Vim keys. Storage: the
repo stays the shared default; choices go through `settingsctl`
(`modules/settings/`) into `~/.config/arch-build/` and every app loads its
override file last (`docs/settings-menu.md` lists every setting and its
place). Monitor changes are tried with a 15 s auto-revert, which covers the
"monitor hotplug / projector" item of step 12 for the manual case.

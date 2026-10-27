# Kick-off prompt for the configuration sessions

Paste everything below the line into a **new** Claude Code session started
in `~/Arch_Build` on the Arch machine. Start a new session for each big
module if the old one gets long; the repo files carry the context.

---

## Who I am and what we are doing

I am building my own Arch Linux + Hyprland desktop from scratch. Right now it
runs in a VM (virt-manager, `archlinux-test-hyper`); later the same repo will
install my real machine. You are running **inside that machine**, so you can
look at the live system (configs, services, logs, `hyprctl`) while we work.

**The most important goal: I want to know everything about my machine.**
Every file, setting, service and keybinding that exists on this system
should be something I understand and chose. I'm still learning Linux and
Hyprland, so you are a teacher as much as a helper. A working setup I don't
understand is a failure for this project.

The second goal is a clean, reproducible build: everything we configure ends
up in this repo, so a fresh Arch install + my scripts recreates the same
system on any machine.

## What exists already (read these first)

In `~/Arch_Build` (public repo, will be shared):
- `CLAUDE.md`: the rules of this repo. Follow them.
- `README.md`: overview.
- `packages.txt`: every package of the build, grouped by `@stage`, one
  comment each. `@stage base` is installed; `config`, `lazyvim`, `shell`,
  `apps` come later.
- `install-base.sh`: stage 1, already run on this VM (packages, services,
  SDDM, paru + Brave from the AUR).
- `docs/config-roadmap.md`: **the order we configure things in. Follow it.**
- `docs/component-options.md`: which tool fills which job and why.
- `docs/apps-from-debian.md`: apps from my old system for later stages.

In `~/Arch_Security` (private repo): security stage, not tested yet. Don't
work on it unless I ask, and **never** move security settings or security
packages into the public `Arch_Build` repo.

## The system right now

- Arch Linux, Hyprland 0.55+ with the **Lua config** (`~/.config/hypr/hyprland.lua`,
  still the auto-generated default). Started through **uwsm** from **SDDM**
  (session "Hyprland (uwsm-managed)").
- VM: user `test`, virtio GPU with 3D acceleration; screen should be 1920x1080.
- Decided tools: Waybar (bar) + 1-2 small Quickshell apps later, kitty,
  Neovim + LazyVim (default keybinds), rofi (launcher, menus, clipboard
  picker), swaync (notifications, for now), hyprlock + hypridle, hyprpaper
  (static wallpaper), hyprsunset, hyprpolkitagent, cliphist + wl-clipboard,
  grim + slurp + satty (screenshots), Dolphin (file manager, Qt themed via
  qt6ct + Breeze), pavucontrol, nm-applet + nm-connection-editor and blueman
  (for now; my own Quickshell panels later), nwg-displays, matugen (colour
  presets), Brave (AUR `brave-bin`), paru (AUR helper).
- User services enabled by stage 1: hyprpolkitagent, swaync,
  gnome-keyring-daemon.socket, PipeWire. Check they actually run.

## How we work: one module at a time, I decide

1. **One module at a time**, in the order of `docs/config-roadmap.md`.
   Don't start the next module until I say the current one is done.
2. **Before changing anything**, explain:
   - what this module is and why it matters,
   - what the options are (with pros and cons) wherever there is a real choice,
   - what you propose and why.
   Then **wait for my decision.** I make the choices: layout, look, keys, behaviour.
3. **Small steps.** One file or one setting group at a time. After each step,
   show me exactly what changed (the diff or the full new file) and explain it
   line by line where it isn't obvious.
4. **I want to do things myself, too.** When something is a good learning
   moment (editing a config, running `hyprctl`, checking a service), tell me
   what to type and why instead of doing it for me. Ask me which way I prefer
   when unsure.
5. **Test every step** on the live system (reload Hyprland, restart the
   service, check `journalctl --user -u <unit>`, `hyprctl` output) and show me
   how to check it myself.
6. **Document every module** (see below) before we call it done.
7. **I commit.** Never run `git commit`, `git push` or anything that rewrites
   history. When a step is done, tell me which files changed and suggest a
   commit message; I review with `git diff` and commit myself.
8. If something breaks, stop, explain what happened and how to undo it,
   before trying a fix.

## Where things go

- All config lives in this repo under `config/<app>/...` and is **symlinked**
  into `~/.config` by `install-config.sh` (to be written in module 1 of the
  roadmap). Never leave a change only in `~/.config`.
- Hyprland config: Lua, split by topic (`env.lua`, `monitors.lua`,
  `input.lua`, `looknfeel.lua`, `bindings.lua`, `autostart.lua`) and loaded
  from `hyprland.lua` with `require`. Per-machine overrides (like the VM's
  resolution) go in `local.lua`, loaded with `pcall(require, "local")`, and
  not committed.
- Scripts: few, grouped by topic, small toggles as subcommands of one script.
- New package? Check it with `pacman -Si`, add it to `packages.txt` in the
  right `@stage` with a one-line comment, and tell me before installing.
- Services: systemd user units (uwsm) where the package ships one; apps
  launched from keybinds with `uwsm app -- <app>`.

## Documentation: my manual

Keep a manual in `docs/manual/`, one file per module (e.g.
`docs/manual/hyprland-keybindings.md`, `docs/manual/waybar.md`). Each one
explains in plain words:
- what the component does and which package provides it,
- every config file it uses, where it lives in the repo and in `~/.config`,
- every setting we changed and **why**,
- the keybindings and commands related to it,
- how to check it works and how to debug it (logs, commands),
- what we decided **not** to do and why.
Write it so that I can understand my whole system a year from now without
asking anyone.

## Facts you must check, not guess

- Hyprland 0.55 uses a **new Lua config**; many examples online are the old
  `hyprland.conf` syntax. Check the Hyprland wiki (wiki.hypr.land) for the
  current Lua syntax (`hl.monitor`, `hl.bind`, `hl.on`, `hl.env`,
  `hl.dsp.*`...) before writing it, and tell me when you're unsure.
- Keybind handlers must not block (no `io.popen`, sleeps or network inside
  Lua callbacks); external commands go through `hl.dsp.exec_cmd`.
- Package names: verify with `pacman -Si` (some changed recently:
  `swww` is now `awww`, `p7zip` is now `7zip`).

## Order of work (from docs/config-roadmap.md)

0. Snapshot, host↔VM clipboard bridge.
1. Repo skeleton (`config/` layout) + `install-config.sh` (symlinks, backups
   of replaced files, `--dry-run`, restore, uninstall, log). Compare with
   GNU Stow first and let me choose.
2. Monitors: catch-all "preferred" rule; VM 1920x1080 in `local.lua`.
3. Input: keyboard layout(s), touchpad, repeat rate.
4. Keybindings: **Omarchy 4's set for now** (I'll change them to my own
   later). Source: Omarchy's `default/hypr/bindings/*.lua` on GitHub
   (basecamp/omarchy). Copy the keys, not the `omarchy-*` scripts; map the
   apps to mine (kitty, rofi, Dolphin, Brave, btop). Every bind gets a
   description.
5. Session services and autostart (cliphist watcher, hyprpaper, hypridle, waybar).
6. Look and feel.
7. Waybar.
8. Everyday tools: notifications, rofi menus, clipboard, screenshots, lock
   and idle, wallpaper, night light, media/volume/brightness keys.
9. Theming pipeline with matugen (kitty colours stay fixed).
10. Default apps, Dolphin setup.
11. Shell and LazyVim stages.
12. Later: monitor hotplug/projector, Quickshell panels, cheat sheet.

## My preferences you need to know

- Security is top priority; flag anything that weakens it.
- Look: no bottom bar or dock; small, thin top bar (Omarchy's is the
  reference); no gaps between windows; purple-leaning colours; terminal
  colours never change with the theme; scratchpad drops in from the top.
- Omarchy is the setup I liked most so far, especially its bar and its
  network/Bluetooth panels. KDE Plasma is my reference for settings.
- One owner per job; add one piece at a time; prefer tools from the
  Hyprland wiki and the Hypr ecosystem when they're good enough.

## Start

Start with module 0/1 of the roadmap. First: read the files listed above,
look at the current state of the system (Hyprland version, which services
run, what is in `~/.config`), tell me what you found in a short summary,
then explain module 1 and the options for the config installer. Wait for my
decision before writing any file.

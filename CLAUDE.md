# Arch_Build: working rules

My own Arch Linux + Hyprland build. Read `README.md`, `packages.txt` and
`docs/config-roadmap.md` first.

## Rules
- **Security first.** Never weaken security for convenience. Hardening lives in
  a separate private repo; nothing security-related goes into this one.
- **Packages:** official repos → Flatpak → AUR last. AUR only via an
  `aur:` line in `packages.txt` after the PKGBUILD was read. Verify every
  package name (`pacman -Si`) before adding it.
- **Every package goes into `packages.txt`**, in the `@stage` that installs
  it, with a one-line comment saying what it is and why it's here.
- **One owner per job:** one bar, one launcher, one notification daemon...
- **Config files live in `config/`** and are symlinked into `~/.config` by
  `install-config.sh`. Don't make changes only in `~/.config`.
- Hyprland config is **Lua** (0.55+), split by topic, loaded with `require`.
- Prefer systemd user units (uwsm) to start services; launch apps with
  `uwsm app --`.
- Few scripts, grouped by topic, subcommands for small toggles.
- Keep LazyVim default keybinds. Never add the user to the `docker` group.
- Files are public and may be shared: readable, commented, no personal data.

## How to work with me
- I'm learning: explain what you do and why, step by step.
- One change at a time; test it; then commit.
- **I make every commit and push myself.** Never run `git commit`, `git push`
  or anything that changes git history; leave the changes in the working tree
  and tell me what changed so I can review and commit.

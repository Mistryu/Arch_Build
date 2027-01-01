# Module: updates

One command updates everything safely: `sysup`. A timer counts waiting
updates and the bar shows them (red when one fixes a known vulnerability).
Rules it follows: `docs/update-notes.md`.

| File | Linked to / used by | What |
|---|---|---|
| `sysup` | `~/.local/bin/sysup` | The update, `check`, `status`, `news` |
| `aur-check` | `~/.local/bin/aur-check` | Looks at an AUR package before paru builds it (below) |
| `aur-check-prompt.md` | read by `aur-check` | What Claude is asked to look for |
| `mason-update.lua` | run by `sysup` | Updates Neovim's Mason tools without a window |
| `sysup-check.service` / `.timer` | `~/.config/systemd/user/` | `sysup check` 5 min after login, then every 3 h |
| `setup` | `install-config.sh` (sudo) | pacman options; snapper config for `/`, limits, timers, locate exclusion |
| `paru/paru.conf` | `~/.config/paru/` (folder link) | paru: BottomUp, `aur-check` before every build, 2 days waiting |

## `sysup`: what one run does
1. **Arch news** since the last update. Manual steps are announced there; it stops so you can read them.
2. **What will change** (repos, AUR, Flatpak), with a warning for packages that need care (Hyprland: read the release notes; kernel: reboot; hyprlock: test the lock...).
3. **Security**: `arch-audit -u`, the known vulnerabilities this update fixes. Then
   issues without a released fix, from Arch's own list. That list is often not
   updated after a fix, so an entry only warns when you still have the reported
   version; for a newer one there is just a count ("probably fixed").
4. **Update**: `sudo pacman -Syu` → **snap-pac** makes a snapper snapshot before and after; then `paru -Sua` (`aur-check` reads the packages) and `flatpak update`.
5. **Neovim**: `Lazy! sync` (plugins) and Mason (language tools). If `config/nvim/lazy-lock.json` changed: review and commit it.
6. **Checks**: `.pacnew` files, `hyprctl configerrors`, failed services, Quickshell running, orphans, cache trimmed to 3 versions (like paccache.timer), "reboot" if the kernel changed.

Nothing changes before you answer "Update now?". `sysup check` never needs root.

## pacman and paru options
`setup` switches on in `/etc/pacman.conf`: **Color** (paru's PKGBUILD diffs
are coloured too), **ILoveCandy** (Pac-Man progress bar), **VerbosePkgLists**
(old / new version table), and raises `ParallelDownloads` from 5 to 8 (helps
with many small packages; another number of yours stays). Kept: `CheckSpace`,
`DownloadUser = alpm` (downloads as an unprivileged, sandboxed user).
paru (`paru/paru.conf`): best search match at the bottom, `aur-check` instead
of paru's own review, nothing younger than 2 days (`paru --review -S name`
still opens a package in yazi).

## AUR check
Anybody can upload to the AUR, and packages there have been taken over to
spread malware. `aur-check` runs for every AUR package, in `sysup` and in
`paru -S name`, before anything of the package is run.

1. **Fixed rules** compare it with the version you approved last: new
   maintainer or none, new download address, unverified download, new or
   changed install script (runs as root), hidden files, risky commands, a name
   like an official package. What was there at the last approval is not
   repeated, but only for exactly the same line. It also makes sure that the
   files on the disk are, byte for byte, what the AUR delivered.
2. **Claude** (Sonnet) reads all files and the changes. It has no tools and sees
   nothing of yours (every @ in the text is replaced, because Claude Code would
   read `@/a/file` from your disk); package text that tries to instruct it can at worst get a
   wrong answer. It can make the result stricter, never milder.
3. **Result:** ✓ ok = goes on by itself; ! unusual = asks (`v` shows the files);
   ✗ danger = stops. No internet, no Claude or no terminal never counts as ok.

The first time a package is seen it always asks: there is nothing to compare.
Approved versions: `~/.local/state/aur-check/approved.json`. After reading a
stopped package yourself: `aur-check --approve name` accepts exactly the version
that was stopped. If one package is stopped, `sysup` still updates the others.

**Waiting:** paru takes nothing that changed less than 2 days ago, since attacks
are often found within days (`MinimumReleaseAge`; Brave is exempt, its security
fixes should not wait). Once without it: `paru -S name --nominimumreleaseage`.

**What goes around it:** `makepkg` by hand, `paru -U file` and `paru -B folder`
(or `-Ui`) in a folder you downloaded yourself. Use `paru -S name`.

**What it cannot see:** malware inside the program a package downloads, and
programs that update themselves (Windscribe). The package's text is sent to
Anthropic; it is public anyway. Best protection: few AUR packages.

## Snapshots (snapper + snap-pac)
Runs on the laptop since 2026-12-22; going back is still to be tested
(`docs/real-machine-tests.md`). In a VM `setup` skips snapper.

Btrfs snapshots are instant and only use space for what changed later.
snapper deletes older ones by itself.

| Config | What | Kept | Where |
|---|---|---|---|
| `root` | the system `/` | the last 10 updates (pre + post), 5 hourly, 7 daily | `/.snapshots` |
| `home` | `/home`, when it is its own subvolume | the last 5 updates, 10 hourly, 7 daily, 4 weekly | `/home/.snapshots` |

A folder that is a subvolume of its own is in no snapshot: for what is large and
can be downloaded again, such as games (`btrfs subvolume create ~/Name`, a new,
empty one). **Snapshots are no backup:** they are on the same disk.

| Want to | Command |
|---|---|
| See snapshots | `sudo snapper -c root list`, or btrfs-assistant (GUI) |
| What did update 41..42 change | `sudo snapper -c root status 41..42` |
| Undo it | `sudo snapper -c root undochange 41..42` (then reboot) |
| One file back | btrfs-assistant → Browse, or copy from `/.snapshots/41/snapshot/...` |
| One of your own files back | `sudo cp -a /home/.snapshots/<number>/snapshot/<you>/<file> ~/` |

Only root can use snapshots (no `ALLOW_USERS`): restoring files of `/` is a root action.

**In this VM** `/home` is inside the `@` subvolume, so snapshots contain it and `undochange` could touch personal files: undo only the files you mean (`undochange 41..42 /etc/foo`). The laptop gets a separate `@home` (`docs/real-machine-tests.md`).

**The system doesn't start after an update?** With Limine and `modules/boot` the start menu has the last snapshots: start one, and keep it with `sudo boot-menu restore`. Otherwise: boot the Arch USB, mount, `snapper undochange`, or `pacman -U` the old package from `/var/cache/pacman/pkg`.

## Bar item
`custom/updates` (config/waybar): hidden at 0; left click runs `sysup` in kitty, right click checks now. Refreshed by signal `RTMIN+10`.

Packages: `snapper`, `snap-pac`, `btrfs-assistant`, `arch-audit` (+ `pacman-contrib`, `paru`, `flatpak` from earlier stages).
Fallback: everything by hand: `sudo pacman -Syu`, `paru -Sua`, `flatpak update`, `:Lazy update`.
Later: fwupd (firmware), discussed on the laptop.

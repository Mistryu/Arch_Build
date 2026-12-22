# Update notes: young software in this build

Input for the `sysup` update script (modules/updates) and for every manual update.
Researched 2026-10-31; re-check when versions move.

## Why this matters

Much of the desktop is pre-1.0. A 0.x version doesn't mean "unfinished"
(Neovim and kitty are 0.x and very stable), but it does mean the config or
API **may still change between releases**. No project below has a published
1.0 date.

| Component | Version (2026-10-31) | Risk on update |
|---|---|---|
| Hyprland (+ Lua config) | 0.56.2 | Lua config is new (0.55). Options get renamed/removed between majors; regressions get point releases within days (0.56.1, 0.56.2). Tools around Hyprland lag behind changes (see Waybar). |
| Quickshell | 0.3.2 | Alpha: breaking QML API changes until 1.0 (migration guides promised). |
| Waybar | 0.15.0 | Mature in use, but slow releases (6-9 months), so fixes wait. Workspace clicks needed 0.16 (installed now; roadmap: "Waiting on upstream"). |
| hyprlock / hypridle / hyprpaper | 0.9.6 / 0.1.8 / 0.8.4 | Forum reports: lock screen dying after suspend, crash when the monitor turns off (NVIDIA), hyprpaper failing to start after an update. hyprlock is security-relevant. |
| uwsm, swaync, cliphist, satty, nwg-displays | 0.27 / 0.12 / 0.7 / 0.22 / 0.5 | Small single-purpose tools; normal care. |
| Already 1.x+ | rofi 2.0, xdg-desktop-portal-hyprland 1.4, matugen 4.2, nwg-look 1.2 | Normal care. |

## Rules for updating (and for the update script)

1. **Snapshot first.** Every update starts with a snapshot: snapper +
   snap-pac (chosen 2026-11-09 over Timeshift) make one before and after
   every pacman run. `sysup` (`modules/updates/`) follows all rules below.
2. **Read before updating Hyprland.** If `hyprland` is in the update list,
   show its release notes (GitHub releases / hypr.land news) and stop for
   confirmation. Prefer waiting a few days after a new major (0.x.0) for the
   point release with regression fixes.
3. **After a Hyprland update:** `hyprctl reload` and `hyprctl configerrors`
   must be empty; check `journalctl --user -b` for Waybar, swaync, cliphist.
4. **After a Quickshell update:** start each panel once and check for QML
   errors before relying on it.
5. **After a hyprlock / hypridle update:** test lock, unlock and
   suspend/resume once (security: the screen must stay locked even if
   hyprlock crashes).
6. **After a Waybar update:** check the items under "Waiting on upstream" in
   `config-roadmap.md` (e.g. workspace clicks with Waybar >= 0.16).
7. **Young parts only where nothing critical depends on them.** Quickshell
   may grow (several apps, decided 2026-11-09), but only for non-critical
   parts, each with a fallback (`config/quickshell/README.md` lists them);
   critical things (bar, notifications, lock, launcher) stay on settled
   tools. After a Quickshell update: `systemctl --user restart quickshell`,
   `qs log` for QML errors, open each app once. Breakage is fixed in the QML
   (an agent can do it); the fallback covers the meantime.

8. **Neovim plugins are not pacman's.** LazyVim and its plugins update
   with `:Lazy update` (Space l, then U), language tools with `:Mason`
   (then U). Afterwards `git diff config/nvim/lazy-lock.json` shows what
   moved; commit it so the laptop gets the same versions. If something
   breaks: `:Lazy restore` goes back to the versions in the lock file.

## Sources (2026-10-31)

- Hyprland 0.55 (Lua config): https://hypr.land/news/update55/
- Hyprland 0.56 / 0.56.1 / 0.56.2: https://www.warp2search.net/story/hyprland-056-ships-with-expanded-lua-scripting-motion-blur-and-zero-breaking-changes/ ,
  https://www.warp2search.net/story/hyprland-0561-releases-one-week-after-0560-with-14-regression-fixes/ ,
  https://www.warp2search.net/story/hyprland-0562-released-16-backported-fixes-stabilize-the-056-series/
- Quickshell pre-1.0 breaking changes: https://quickshell.outfoxxed.me/docs/configuration/getting-started
- Waybar release cadence: https://github.com/Alexays/Waybar/discussions/5407
- Hypr tool reports: https://forum.hypr.land/tag/crashes/29 , https://forum.hypr.land/tag/hyprpaper/8

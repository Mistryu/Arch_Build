# Module: wallpaper

Desktop wallpaper (hyprpaper) and a picker for it. The lock screen has its
own image on purpose (`modules/lock/hyprlock.conf`).

## Files

| File | Linked to | What |
|---|---|---|
| this folder | `~/.config/wallpaper` (folder link) | `hyprpaper.conf` is read from there |
| `hyprpaper.conf` | (via the folder) | every monitor shows `~/.local/state/wallpaper/current`, no splash text |
| `hyprpaper.service.d/` | `~/.config/systemd/user/hyprpaper.service.d` | drop-in: start hyprpaper with `-c ~/.config/wallpaper/hyprpaper.conf` |
| `wallpaper` | `~/.local/bin/wallpaper` | the script |

`hyprpaper.service` (ships with the package) is enabled by
`install-config.sh`. Packages: `hyprpaper`, `rofi` (`@stage base`),
`libvips` (`@stage config`, makes the thumbnails).
Key: **SUPER+CTRL+SPACE** (`config/hypr/bindings.lua`).

## How it works

- **Images live in `~/Pictures/Wallpapers/`**, not in the repo (big files,
  often not ours to publish). PNG, JPG, WebP.
- `wallpaper set <file>` links `~/.local/state/wallpaper/current` to the
  image and switches live (`hyprctl hyprpaper wallpaper ",<file>,cover"`).
  hyprpaper reads the link at every start, so the choice survives reboots.
- The picker (SUPER+CTRL+SPACE) lists the folder with thumbnails, docked
  bottom right like the clipboard picker. Thumbnails are made once
  (`vipsthumbnail`, 256 px wide) into `~/.cache/wallpaper-thumbs/`.

- **Theme from wallpaper:** when the active theme is `wallpaper`
  (`themectl wallpaper`, modules/theme), every `wallpaper set` also
  regenerates the colours from the new image. Preset themes ignore it.

## New machine

`~/.local/state/wallpaper/current` doesn't exist yet: put images into
`~/Pictures/Wallpapers/`, then `wallpaper set <one of them>` (or use the
picker). Until then Hyprland's own default wallpaper shows.

## Check / debug

```bash
systemctl --user status hyprpaper       # running, with -c ~/.config/wallpaper/...
hyprctl hyprpaper listactive            # what each monitor shows
readlink ~/.local/state/wallpaper/current
```

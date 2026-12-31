# Module: wallpaper

Desktop wallpaper (hyprpaper), a picker for it (Quickshell, rofi as the
fallback) and the effect shown when it changes. The lock screen shows the
same picture, blurred (`modules/lock/hyprlock.conf`).

## Files

| File | Linked to | What |
|---|---|---|
| this folder | `~/.config/wallpaper` (folder link) | `hyprpaper.conf` is read from there |
| `hyprpaper.conf` | (via the folder) | every monitor shows `~/.local/state/wallpaper/current`, no splash text |
| `hyprpaper.service.d/` | `~/.config/systemd/user/hyprpaper.service.d` | drop-in: start hyprpaper with `-c ~/.config/wallpaper/hyprpaper.conf` |
| `wallpaper` | `~/.local/bin/wallpaper` | the script: the only place that sets the wallpaper |
| `default.svg`, `setup` | (`setup` is run by `install-config.sh`) | the default wallpaper "Lone wolf", drawn for this repo; set when no wallpaper is |
| `pick-file` | (run by `wallpaper choose`) | opens the desktop's file dialog (XDG portal), prints the chosen path |
| `config/quickshell/apps/Wallpaper/` | (part of the Quickshell config) | `Wallpaper.qml` the picker, `WallpaperFx.qml` + `transition.frag` the change effect |

`hyprpaper.service` (ships with the package) is enabled by
`install-config.sh`. Packages: `hyprpaper`, `rofi`, `quickshell`
(`@stage base`); `libvips` (thumbnails), `qt6-shadertools` (compiles the
effect's shader), `python-gobject` (the file dialog) (`@stage config`).
Key: **SUPER+CTRL+SPACE** (`config/hypr/bindings.lua`).

## How it works

- **Images live in `~/Pictures/Wallpapers/`**, not in the repo (big files,
  often not ours to publish). PNG, JPG, WebP.
- `wallpaper set <file>` links `~/.local/state/wallpaper/current` to the
  image and switches live (`hyprctl hyprpaper wallpaper ",<file>,cover"`).
  hyprpaper reads the link at every start, so the choice survives reboots.
  hyprlock and `themectl` read the same link.
- **The picker** (SUPER+CTRL+SPACE runs `wallpaper`): a carousel of slanted
  cards over the dimmed desktop, the chosen picture large in the middle.
  ← → (h l, j k, wheel) choose, g / G first / last, Enter or a click on the
  middle card applies, Esc / q or a click outside closes. Without Quickshell
  the same key opens the rofi list (`wallpaper menu`).
- **"Select picture…"** (the first card, or `wallpaper choose`): the
  desktop's file dialog; the chosen picture is copied into
  `~/Pictures/Wallpapers/` (`wallpaper add <file>`; an existing other file
  of the same name is kept, the new one gets `-2`) and applied.
- **Thumbnails** are made once per image (`vipsthumbnail`, 960x540) into
  `~/.cache/wallpaper-thumbs/`, at Quickshell's start and whenever a picker
  opens; thumbnails of deleted pictures are removed.
- **Theme from wallpaper:** when the active theme is `wallpaper`
  (`themectl wallpaper`, modules/theme), every `wallpaper set` also
  regenerates the colours from the new image. Preset themes ignore it.

```bash
wallpaper                 # the picker (Quickshell, else rofi)
wallpaper set <file>      # set now, with the effect
wallpaper add <file>      # copy into ~/Pictures/Wallpapers, then set
wallpaper choose          # file dialog, then add
wallpaper default         # the picture that comes with this repo
wallpaper current         # which picture is set
```

## The change effect

The new picture spreads over the old one from a few random points, in small
square cells with ragged edges; cells that just changed glow in the theme's
accent colour. About two seconds.

**Why hyprpaper stayed.** hyprpaper can only switch pictures at once. The
usual way to get transitions is another daemon (`awww`, the former `swww`),
but its fade / wipe / grow effects are not this one, and switching would
mean a new owner for the wallpaper, the lock screen link and the autostart.
Instead the effect is drawn by Quickshell, which is already running:

1. `wallpaper set` tells Quickshell the old and the new picture
   (`qs ipc call wallpaperfx play`).
2. `WallpaperFx.qml` loads both and fades in a layer just above hyprpaper
   (below all windows and the bar) showing the **old** picture: nothing
   seems to happen.
3. Once the screen is covered, the script switches hyprpaper underneath,
   unseen, and says so (`wallpaperfx swapped`).
4. The shader `transition.frag` plays the spreading; it ends showing the
   **new** picture, exactly where hyprpaper shows it.
5. The layer fades out and frees the pictures.

So hyprpaper is still the only wallpaper; the effect lives for two seconds
per change. If Quickshell isn't running or a picture can't be loaded, the
wallpaper simply switches at once. If the shader can't
be compiled, a plain cross-fade is used.

The shader is compiled once by `wallpaper shader` (`qsb` from
`qt6-shadertools`) into `~/.cache/wallpaper-fx/`: no compiled file is kept
in the repo. After editing `transition.frag`: restart Quickshell.

Live (video) wallpapers on the desktop are not supported: hyprpaper shows
pictures only. `~/Pictures/Live_wallpapers/` is for the login screen.

## Credit

The picker's design (a cover flow of slanted cards) and the idea of the
"contagion" transition drawn by the shell on a layer above the wallpaper
daemon come from **pocket-dots** by Diego Malagrida
(<https://github.com/diegoMalagrida/pocket-dots>, GPL-3.0). No code was
copied: the QML, the shader and the script here are written for this repo
(pocket-dots precomputes its transition maps in Python and uses awww; this
one computes everything in the shader and keeps hyprpaper).

## New machine

`install-config.sh` draws `default.svg` as
`~/Pictures/Wallpapers/arch-build-default.png` (3840x2400) and sets it, unless
a wallpaper is set already. For your own, put images into that folder and use
the picker (or its "Select picture…" card).

## Check / debug

```bash
systemctl --user status hyprpaper       # running, with -c ~/.config/wallpaper/...
hyprctl hyprpaper listactive            # what each monitor shows
readlink ~/.local/state/wallpaper/current
qs ipc call wallpaper status            # picker: open?, how many pictures, selected
qs ipc call wallpaper press l           # a key, as if typed (h l j k g G enter esc)
qs ipc call wallpaperfx status          # effect: phase, shader or cross-fade, frames of the last run
wallpaper shader                        # (re)compile the shader, print its path
wallpaper list | jq .                   # what the picker gets
```

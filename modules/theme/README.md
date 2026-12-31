# Module: theme

One palette recolours every app. Preset themes now; a theme generated from
the wallpaper later (roadmap step 9, plan phases 1-10).

| File | Linked to / used how | What |
|---|---|---|
| `themectl` | `~/.local/bin/themectl` | the script: `list`, `current`, `set <name>`, `wallpaper [image]`, `preview [name]`, `menu`, `menu-data`, `reload` |
| `matugen/config.toml` | read by `themectl wallpaper` | matugen settings: the terminal colours it harmonizes with the wallpaper |
| `themes/<name>/colors.toml` | read by `themectl` | one palette per theme (keys below) |
| `themes/order.txt` | read by `themectl` | order in the menu and `themectl list` (the rest follow A-Z) |
| `themes/<name>/<file>` | copied instead of rendered | a finished file a theme ships itself: `neovim.lua` = the matching Neovim scheme |
| `templates/<file>.tpl` | rendered by `themectl` | one per app; becomes `~/.local/state/theme/current/<file>` |
| `setup` | run by `install-config.sh` (`MODULE_SETUP`) | renders the active theme (first time: Tokyo Night) |

Generated files live in **`~/.local/state/theme/current/`** (not in git);
`~/.local/state/theme/name` holds the active theme. The apps' configs in
this repo include the generated files, so switching a theme never edits the
repo. Rendering goes into `next/` first and is swapped in at the end: a
broken template stops the switch and the old theme stays.

## Use

```bash
themectl list                 # presets
themectl set tokyo-night      # switch (apps reload where they can)
themectl current
themectl preview nord         # see a palette as swatches (no switch)
themectl wallpaper            # theme from the current wallpaper; follows wallpaper changes
themectl reload               # after editing a template or palette
themectl menu                 # the theme menu (Quickshell), also SUPER+CTRL+SHIFT+SPACE
```

## Presets

Tokyo Night (default), Catppuccin Mocha, Everforest, Nord, Rosé Pine,
Kanagawa. All dark (Catppuccin Latte and Gruvbox were tried and dropped,
2026-11-09). Values from each theme's official
palette (credited at the top of its `colors.toml`).

## Theme from the wallpaper

`themectl wallpaper` runs `matugen` on the image (its most dominant colour,
Material You "tonal spot" scheme, dark mode) and maps the result to the
palette keys (`from_wallpaper()` in the script shows the mapping). The
palette is saved to `~/.local/state/theme/wallpaper-theme/colors.toml` and
rendered like a preset. While it's active, changing the wallpaper
(`wallpaper set`, the picker) regenerates it. Any `themectl set <name>`
leaves this mode.

## What follows the theme so far

| App | Template | How it's used | Reload |
|---|---|---|---|
| Hyprland borders | `hyprland.lua.tpl` | `config/hypr/looknfeel.lua` loads it (`dofile`) | `hyprctl reload` |
| kitty | `kitty-theme.conf.tpl` | `config/kitty/kitty.conf` includes it | SIGUSR1 to every kitty |
| Waybar | `waybar.css.tpl` | `config/waybar/style.css` imports `theme.css` (a link made by `setup`) | SIGUSR2 to waybar |
| rofi (all menus) | `rofi.rasi.tpl` | `config/rofi/theme.rasi` imports it | next time a menu opens |
| swaync | `swaync.css.tpl` | `modules/notifications/swaync/style.css` imports `theme.css` (link) | `swaync-client -rs` |
| Password prompt, "Select what to share" (hyprtoolkit) | `hyprtoolkit.conf.tpl` | `config/hypr/hyprtoolkit.conf` (link) | next time the program starts; password prompt: next login |
| GTK 3 / 4 apps | `gtk.css.tpl` | `~/.config/gtk-{3,4}.0/gtk.css` link to it (`setup`); `gsettings`: dark/light, `adw-gtk3(-dark)`, icons | gsettings live; colours when the app starts |
| KDE apps (Dolphin, Okular, ...) | `kde-colors.txt.tpl` | written into `~/.config/kdeglobals` and `~/.local/share/color-schemes/Themectl.colors` (kwriteconfig6); KDE apps use `[UiSettings] ColorScheme=Themectl` | when the app starts |
| Other Qt apps | `qt6ct-colors.conf.tpl` | qt6ct (`QT_QPA_PLATFORMTHEME=qt6ct`); `~/.config/qt6ct/colors/themectl.conf` links to it (qt6ct only reads its own folder) | when the app starts |
| hyprlock | `hyprlock.conf.tpl` | `modules/lock/hyprlock.conf` sources it | next lock |
| Quickshell apps | `quickshell.json.tpl` | `config/quickshell/Theme.qml` reads it | `qs ipc call theme reload` |
| Neovim (LazyVim) | `neovim.lua.tpl` (wallpaper theme: mini.base16); presets ship `neovim.lua` with their scheme's name | `config/nvim/lua/plugins/theme.lua` | Neovim windows opened afterwards |

## Palette keys (`colors.toml`)

Flat `key = "value"` lines; colours as `#rrggbb`. Names follow Omarchy's
theme files where they overlap, so its themes are easy to port.

| Key | Used for |
|---|---|
| `name`, `mode` | title shown in menus; `dark` or `light` (GTK / Qt / icons follow it) |
| `background` | main background (windows, terminal) |
| `darker_background` | bar, panels, popups |
| `lighter_background` | hovered rows, inactive tabs, input fields |
| `selection` | selected text / items |
| `muted` | comments, hints, inactive text |
| `border` | inactive borders, separators |
| `foreground`, `dark_foreground` | main text, secondary text |
| `accent`, `accent2` | focused / active things; second gradient colour |
| `black` … `white`, `bright_black` … `bright_white` | the 16 terminal colours |
| `orange` | warnings (e.g. battery low) |

## Templates

In a `.tpl` file, `{{ key }}` becomes the value (`#bb9af7`),
`{{ key_strip }}` the hex without `#` (`bb9af7`), `{{ key_rgb }}` the
decimal triple (`187, 154, 247`, for `rgba(...)`). An unknown key stops the
render with an error naming it.

For `kde-colors.txt.tpl` themectl also makes `{{ kde_folder }}`, `kde_side`,
`kde_row`, `kde_text` and `kde_folder_text` from the palette (`add_kde_shades`):
softer folders and lighter side panels in Dolphin and other KDE apps.

## Adding a theme

Copy `themes/tokyo-night/` to `themes/<new-name>/` (lowercase, dashes),
change the colours, `themectl set <new-name>`. For Neovim: add the scheme's
plugin to `config/nvim/lua/plugins/theme.lua` (lazy = true) and put its
name in the theme's `neovim.lua`; without one, delete that file and the
theme gets a scheme generated from its palette (mini.base16).

## Cursor, fonts, text size: `themectl look`

Cursor theme and size, the interface font (Noto Sans; code keeps JetBrains
Mono, `mono_family`) and GTK's text scaling are applied
by `themectl look` (GTK: gsettings; KDE / Qt: kcminputrc, kdeglobals, qt6ct;
Hyprland: `hyprctl setcursor`). The defaults are at the top of `themectl`;
the settings app's choices (`~/.config/arch-build/overrides/look.env`,
modules/settings) win over them, also for the icon sets and for the
"from wallpaper" theme (dark / light, which colour).

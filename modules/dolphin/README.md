# Module: dolphin

Dolphin (the file manager) settings. Dolphin rewrites its own config files,
so they can't be links; `setup` writes only the keys chosen here
(`kwriteconfig6`), and `install-config.sh` runs it (`MODULE_SETUP`).

| File | What |
|---|---|
| `setup` | writes the settings below into `~/.config/dolphinrc`, `kservicemenurc`, `kdeglobals` |

## Settings (decided 2026-11-09)

| Setting | Choice |
|---|---|
| Opening | double-click (KDE default; also for other KDE apps) |
| View | Icons, remembered per folder (KDE defaults); Ctrl+1 / 2 / 3 switch |
| Start | the folders and tabs from last time |
| Folders first, hidden files off, breadcrumb path bar | KDE defaults (Ctrl+H hidden, Ctrl+L type a path) |
| Previews | on for files; **off for folders** (`directorythumbnail`): folder previews were drawn in Breeze's blue, ignoring the theme colour |
| Terminal | Shift+F4 / "Open Terminal Here" = kitty (`kdeglobals`, modules/default-apps). No F4 panel: it needs Konsole, not installed on purpose |
| Right-click menu | shown: Copy / Move to, Compress / Extract (Ark), Makefile actions, Share, Set folder icon, Move to new folder, Activities. Hidden: Mount ISO, Hide, Slideshow, Tags, Move to other split view, View mode |

Colours, icons and font come from the theme (modules/theme).

## Changing a setting

Change it in Dolphin (☰ > Configure Dolphin), then copy the changed key
from `~/.config/dolphinrc` (or `kservicemenurc`) into `setup`, so the next
install has it too.

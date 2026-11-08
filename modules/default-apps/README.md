# Module: default-apps

Which app opens which kind of file or link.

| File | Linked to / used how | What |
|---|---|---|
| `defaults.list` | read by `setup` | "file type → app", one per line, commented |
| `setup` | run by `install-config.sh` (`MODULE_SETUP`) | applies the list with `xdg-mime default` (writes `~/.config/mimeapps.list`) and sets kitty as KDE's terminal (`~/.config/kdeglobals`); safe to rerun |
| `xdg-terminals.list` | `~/.config/xdg-terminals.list` | the terminal `xdg-terminal-exec` uses for terminal apps (Neovim, btop): kitty |

Why a list + script instead of linking `mimeapps.list`: apps write into
that file too (a browser's "make default", URL handlers), so it stays a
normal file. The repo list is the source of truth; rerun `setup` (or the
installer) to put it back.

## Defaults

| Type | App |
|---|---|
| Web links, HTML | Brave |
| PDF, EPUB | Okular (fill forms, notes, signatures); Brave in "Open with". Adobe XFA forms open in no Linux viewer |
| Email links (`mailto:`) | Brave; Gmail / Outlook web registers itself there (Brave asks once on the site) |
| Office (docx, xlsx, pptx, odt, ...) | LibreOffice Writer / Calc / Impress |
| Folders | Dolphin |
| Text, code, config files | Neovim (in kitty) |
| Images | Gwenview (KDE): view, crop, rotate, resize, EXIF, compare |
| Archives (zip, tar, 7z, rar, ...) | Ark |
| Video, audio | mpv; VLC is installed as the second choice ("Open with") for unusual files |

Packages: `libreoffice-fresh` + `hunspell-en_us`, `hunspell-en_gb`, `hunspell-pl`, `hunspell-de` (spell check), `okular`, `gwenview`, `mpv`, `vlc` + `vlc-plugins-all` (all codecs) (`@stage config`).

## Dolphin's right-click entries

KDE's defaults, to be pruned later: `ark` (Compress / Extract entries) and
`dolphin-plugins` (git status, mount ISO, ...), both `@stage config`.
The rest of Dolphin's setup (terminal for Shift+F4, view settings) comes
in its own step later.

## Check / debug

```bash
xdg-mime query filetype some-file.mp4      # its type
xdg-mime query default video/mp4           # what opens it
modules/default-apps/setup                 # reapply the list
```

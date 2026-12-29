# Module: screenshot

Screenshots to the clipboard, with optional annotating and saving in satty.
Self-contained: everything it needs is in this folder.

## Files

| File | Linked to | What |
|---|---|---|
| `screenshot` | `~/.local/bin/screenshot` | The script (subcommands below) |
| `satty/config.toml` | `~/.config/satty/config.toml` (folder link) | satty settings |

Links are made by `install-config.sh`; keys are in `config/hypr/bindings.lua`.

## Packages

`grim` (takes the shot), `slurp` (pick an area), `satty` (annotate),
`wl-clipboard` (copy), `libnotify` (notification), `jq`, `tesseract` +
`tesseract-data-eng`, `tesseract-data-pol` (OCR); all in
`packages.txt` (`@stage base`).

## Keys and flow

Laptops without a PRINT key: F12 works like PRINT everywhere below. On HP
laptops the F12 key alone sends SUPER+SHIFT+S (bound to the area screenshot);
hold Fn for a real F12 and its combinations.

| Keys | Command | What happens |
|---|---|---|
| PRINT | `screenshot region` | The screen freezes and opens in satty with the **crop** tool: drag a frame, then **move it or pull its handles** (like KDE Spectacle). Enter = copy, Ctrl+S = save, Esc = cancel. |
| SHIFT+PRINT | `screenshot screen` | The whole focused monitor. Copied; notification with **Edit**. |
| CTRL+PRINT | `screenshot window` | Click a window. Copied; notification with **Edit**. |
| SUPER+SHIFT+O or CTRL+SHIFT+PRINT | `screenshot ocr` | Drag an area: the text in it is read (OCR) and copied; the notification shows a preview. |

### OCR (`screenshot ocr`)

Runs **locally** with `tesseract`: the picture goes through a pipe, never to
disk, nothing leaves the computer. Only the text lands in the clipboard (so
also in the clipboard history, which is wiped at login; the notification
preview stays in swaync's in-memory history).

Languages: English, and Polish when `tesseract-data-pol` is installed. For
others, install the package (list: `pacman -Ss tesseract-data`) and set the
codes joined with `+` in `config/uwsm/env`
(`export SCREENSHOT_OCR_LANGS=eng+deu`), then log in again.
More languages = slower and a bit less exact, so list only what you use.
Best results: dark text on a light background (or the reverse), text not tiny.

**Nothing is saved by default.** The last shot is kept at
`$XDG_RUNTIME_DIR/screenshot/last.png` (RAM, only readable by you, gone at
logout) so **Edit** can open it.

Why satty for areas: slurp (the usual area picker) ends the moment you release
the mouse; satty's crop frame stays adjustable.

**In satty:** draw (arrow tool first, crop tool for PRINT; toolbar for line, rectangle, text,
numbered marker, highlighter, brush, blur, crop), then

- **Enter**: copy to the clipboard and close
- **Ctrl+S**: save to `~/Pictures/Screenshots/YYYY-MM-DD_HH-MM-SS.png` and close
- **Esc**: close without anything

**Its file windows** (o + click = add a picture, Ctrl+Shift+S = save as) are
separate windows, and satty ignores everything while one is open. A click
beside it used to put the fullscreen satty in front of it: nothing worked any
more. The rule `satty-dialog-in-front` (`config/hypr/windows.lua`) keeps it
focused until it is closed.

Copied screenshots also land in the clipboard history (SUPER+CTRL+V).

## Check / debug

```bash
screenshot region            # run by hand to see errors
journalctl --user -b | grep -i -E 'satty|slurp|grim'
```

## Decided against (for now)

- Saving every screenshot: rarely needed; Ctrl+S in satty when wanted.
- Screen recording: done with OBS instead (not part of this repo).

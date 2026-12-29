# Module: launcher

The app launcher and small menus around it: calculator, window switcher,
system actions. It is a Quickshell app (`config/quickshell/apps/Launcher`);
the `launcher` script opens it, or the same menus in rofi when Quickshell does
not answer.

| File | Linked to | What |
|---|---|---|
| `launcher` | `~/.local/bin/launcher` | The script (subcommands below) |

Links are made by `install-config.sh`; keys are in `config/hypr/bindings.lua`.
Look and the menu keys (Ctrl+j / Ctrl+k, arrows) are in `config/rofi/`.

## Packages

`rofi` (already there), `rofi-calc` + `libqalculate` + `bubblewrap` (calculator); all official repos, in
`packages.txt` (`@stage base`). `jq` reads the window list.

## Keys and prefixes

| Keys | Command | What |
|---|---|---|
| SUPER+SPACE | `launcher` | App launcher |
| SUPER+CTRL+C | `launcher calc` | Calculator (`config/quickshell/apps/Calculator`; rofi-calc without Quickshell) |
| SUPER+CTRL+W | `launcher windows` | Every window on every workspace, with icons; Enter goes there |
| | `launcher actions` | Lock, power menu, settings, themes, wallpaper, ... |

Type to search. It finds names, first letters (`vsc`), words from the app's
description (`browser`), parts of several words (`file man`) and small typing
mistakes (`dolfin`). With two letters it also finds actions and open windows.
What you use most comes first (counted in `~/.local/state/launcher/used.json`).

| Start with | What | Example |
|---|---|---|
| `=`, or just a sum | calculator, result at once; Enter copies it | `15% of 80`, `=5 km in miles` |
| `@` | open windows | `@kitty` |
| `#` | clipboard history (Enter opens it) | `#password` |
| `>` | actions | `>lock`, `>theme` |

Ctrl+j / k or the arrows move, Enter opens, **Tab** (or a right click) shows
what else an app can do, such as a private window; Esc closes.

**Hidden apps:** helpers and tools you never start from here (Ark, the Qt tools,
...) don't show up. **Ctrl+H** shows only those, **Alt+H** hides the chosen app or
brings it back. They stay installed and still open your files. The first choice is
`config/quickshell/apps/Launcher/hidden-apps`; your own changes are kept in
`~/.config/arch-build/launcher.json`. The rofi fallback shows all apps.

## How it works

- **Which apps:** every desktop file, as in any menu, without those meant only
  for another desktop (`launcher hidden` lists them).
- **Starting:** `uwsm app -- <id>.desktop`, so terminal apps get their terminal.
- **Fallback in rofi:** rofi cannot change mode while you type, so there a
  prefix needs Enter: rofi starts everything through `launcher run`, which
  opens the matching menu.

## Notes

- **Calculator:** qalc (libqalculate) understands units, percentages and
  currencies; nothing you type is sent anywhere and exchange rates are not
  downloaded by itself (rofi-calc would, every day: `launcher` prevents it).
  What it can do and its limits: config/quickshell/README.md, "Calculator".
  qalc can also run programs and read files, so only known functions pass and it
  runs in a closed box (bubblewrap), in the rofi fallback too. That one is simpler:
  no quotes, times or dates, one decimal comma per number, and it keeps no history.
- **Window switcher:** built from `hyprctl clients` (rofi's own window mode
  is for X11). Focusing a window on another workspace switches to it.
- **Actions:** the list is fixed in the script (`actions`); add a line
  `"Label|icon|command"` to extend it. Typed text is never run as a command.

## Check / debug

```bash
qs ipc call launcher status    # what it has found
qs log                         # its errors
launcher run '=2+2'            # the rofi fallback's calculator
```

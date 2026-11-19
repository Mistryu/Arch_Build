# Module: launcher

The app launcher (rofi) plus small menus around it: calculator, window
switcher, system actions. One script: `launcher`.

| File | Linked to | What |
|---|---|---|
| `launcher` | `~/.local/bin/launcher` | The script (subcommands below) |

Links are made by `install-config.sh`; keys are in `config/hypr/bindings.lua`.
Look and the menu keys (Ctrl+j / Ctrl+k, arrows) are in `config/rofi/`.

## Packages

`rofi` (already there), `rofi-calc` + `libqalculate` (calculator); all official repos, in
`packages.txt` (`@stage base`). `jq` reads the window list.

## Keys and prefixes

| Keys | Command | What |
|---|---|---|
| SUPER+SPACE | `launcher` | App launcher |
| SUPER+CTRL+C | `launcher calc` | Calculator: Enter copies the result |
| SUPER+CTRL+W | `launcher windows` | Every window on every workspace, with icons; Enter goes there |
| | `launcher actions` | Lock, power menu, settings, themes, wallpaper, ... |

In the app launcher, type a **prefix** and then Enter:

| Prefix | Opens | Example |
|---|---|---|
| `=` | calculator | `=15% of 80`, `=5 km in miles` |
| `@` | windows | `@kitty` |
| `#` | clipboard history | `#password` |
| `>` | actions | `>lock`, `>theme` |

Plain typing is the normal app search, unchanged.

## How the prefixes work

Rofi cannot change mode while you type. So the launcher starts rofi with
`-run-command "launcher run {cmd}"`: every launch goes through `launcher run`.
A text like `=2+2` matches no app, so Enter "runs" it as a command; `run`
sees the prefix and opens the matching menu, with the rest as the search text
(a short pause, so the first window is gone). Any other command is passed on
as `uwsm app -- ...`, exactly what happened before. Limits: you press Enter
once to switch (no live results inside the first window), and an app whose
name starts with a prefix character would be shadowed (none do).

## Notes

- **Calculator:** qalc (libqalculate) understands units, percentages and
  currencies; nothing you type is sent anywhere (it may refresh exchange rates
  itself).
- **Window switcher:** built from `hyprctl clients` (rofi's own window mode
  is for X11). Focusing a window on another workspace switches to it.
- **Actions:** the list is fixed in the script (`actions`); add a line
  `"Label|command"` to extend it. Typed text is never run as a command.

## Check / debug

```bash
launcher windows          # run by hand to see errors
launcher run '=2+2'       # simulate a prefix (opens the calculator)
```

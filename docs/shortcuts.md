# Shortcuts

Every key and click to learn, in one place. Later this becomes the
Quickshell manual / SUPER+K cheat sheet (roadmap step 12).

**Rule:** whenever a module adds or changes a key, it's updated here too.
The source of truth stays in the config (named under each heading); this
page is the learning copy.

Key layers: **SUPER** = system (Hyprland), **CTRL / ALT** = apps, LazyVim
keeps its own. Exception: ALT+TAB.

---

## Desktop (config/hypr/bindings.lua)

### Apps
| Keys | Action |
|---|---|
| SUPER+RETURN | Terminal (kitty) |
| SUPER+SPACE | App launcher (rofi) |
| SUPER+SHIFT+B or SUPER+SHIFT+RETURN | Browser (Brave) |
| SUPER+SHIFT+ALT+B | Browser, private window |
| SUPER+SHIFT+F | File manager (Dolphin) |
| SUPER+SHIFT+N | Neovim |
| SUPER+SHIFT+T | btop (activity monitor) |

### Windows
| Keys | Action |
|---|---|
| SUPER+W | Close window |
| SUPER+T | Floating / tiled |
| SUPER+F | Fullscreen |
| SUPER+ALT+F | Maximize (bar stays) |
| SUPER+J | Toggle split direction |
| SUPER+P | Pseudo-tile (window keeps its own size) |
| SUPER+arrows | Focus left / right / up / down |
| SUPER+SHIFT+arrows | Swap window in that direction |
| ALT+TAB / ALT+SHIFT+TAB | Next / previous window (raises it) |
| SUPER+`-` / SUPER+`=` | Narrower / wider |
| SUPER+SHIFT+`-` / `=` | Shorter / taller |
| …+ALT / …+CTRL | Same, small / big steps |
| SUPER+left drag | Move window |
| SUPER+right drag | Resize window |

New windows open to the right / below (`force_split = 2`).

### Workspaces
| Keys | Action |
|---|---|
| SUPER+1..0 | Go to workspace 1–10 |
| SUPER+SHIFT+1..0 | Move window there (and follow) |
| SUPER+SHIFT+ALT+1..0 | Send window there (stay here) |
| SUPER+TAB / SUPER+SHIFT+TAB | Next / previous workspace |
| SUPER+CTRL+TAB | Back to the last workspace |
| SUPER+scroll | Next / previous workspace |
| SUPER+S | Show / hide the scratchpad |
| SUPER+ALT+S | Send window to the scratchpad |

### Groups (tabbed windows in one tile)
| Keys | Action |
|---|---|
| SUPER+G | Make / undo a group |
| SUPER+ALT+G | Take window out of the group |
| SUPER+ALT+arrows | Move window into the group in that direction |
| SUPER+ALT+TAB / +SHIFT | Next / previous tab |
| SUPER+CTRL+LEFT / RIGHT | Previous / next tab |
| SUPER+ALT+scroll | Next / previous tab |
| SUPER+ALT+1..5 | Tab 1–5 |

### System
| Keys | Action |
|---|---|
| SUPER+ESCAPE | Power menu (lock, sleep, log out, reboot, shut down) |
| SUPER+CTRL+L | Lock now |
| SUPER+I | Next keyboard layout (US ↔ PL) |
| SUPER+SHIFT+SPACE | Hide / show the bar |
| SUPER+CTRL+V | Clipboard history |
| SUPER+CTRL+SPACE | Wallpaper picker |
| SUPER+CTRL+ALT+N | Night light on / off |
| SUPER+PRINT | Colour picker (copies the colour) |

### Notifications
| Keys | Action |
|---|---|
| SUPER+comma | Dismiss newest |
| SUPER+SHIFT+comma | Dismiss all |
| SUPER+ALT+comma | Run newest notification's action |
| SUPER+CTRL+comma | Notification centre (history) |
| SUPER+CTRL+ALT+comma | Do not disturb on / off |

### Screenshots
| Keys | Action |
|---|---|
| PRINT | Area: drag, then move / resize the frame in satty |
| SHIFT+PRINT | Whole screen (copied) |
| CTRL+PRINT | Click a window (copied) |
| in satty: Enter / Ctrl+S / Esc | Copy / save / cancel |

### Hardware keys (Fn + F-row; also on the lock screen)
| Keys | Action |
|---|---|
| Volume up / down | ±5 %, up to 150 % (popup) |
| Mute / SHIFT+Mute | Mute / next audio output |
| Mic mute | Microphone mute |
| Brightness up / down | ±5 % (ALT: 1 %, SHIFT: max / min) |
| Keyboard light keys | Up / down / cycle |
| Play, Next, Previous | Media (ALT+Play = next) |

---

## Menus (rofi)
| Where | Keys |
|---|---|
| Any menu | type to filter, Enter = choose, Esc = cancel |
| Clipboard history | Enter = copy back (then Ctrl+V; **Ctrl+Shift+V** in kitty), Delete = remove entry, Alt+Delete = clear all |
| Power menu | Reboot / log out / shut down ask "No / Yes" (No is first) |

## Waybar clicks (config/waybar/config.jsonc)
| Item | Left click | Right click / scroll |
|---|---|---|
| Arch logo | App launcher | |
| Clock | | Right: time ↔ date; calendar tooltip, scroll = months |
| Bell | Notification centre | Do not disturb |
| Moon / sun | Night light on / off | |
| Eye (idle) | Stay awake on / off | |
| Language | Next layout | |
| Speaker / mic | pavucontrol | Mute |
| Bluetooth | blueman | |
| Network | Connection editor | |
| CPU / RAM | btop | |

---

## Shell: zsh (modules/shell)
| Keys / command | Action |
|---|---|
| → or End | Accept the grey suggestion |
| Tab, Tab | Complete; second Tab = menu (arrows, Enter) |
| Ctrl+R | Search history |
| Ctrl+T | Insert a file path (with preview) |
| Alt+C | cd into a folder (picker) |
| Ctrl+←/→, Ctrl+Backspace | Word left / right, delete word |
| `cd name` / `cdi` | Jump to a visited folder by part of its name / pick one |
| `ls`, `ll`, `la`, `lt` | List, long + git, + hidden, tree |
| `cat file` | Show with colours (`bat file` = with pager) |
| `y` | yazi (stays in its folder on `q`) |
| `tldr cmd` | Short examples |
| `locate name` | Find a file anywhere |
| ` command` (leading space) | Not saved in history |
| kitty: Ctrl+Shift+C / V | Copy / paste |

## yazi (file manager in the terminal)
Keys marked **(=LazyVim)** were added so yazi matches LazyVim's explorer
(`Space e`); the yazi defaults still work too (modules/shell/yazi/keymap.toml).

| Keys | Action |
|---|---|
| h or Backspace **(=LazyVim)** / l (← →) | Parent folder / open |
| j / k (↓ ↑), gg / G | Move, top / bottom |
| Enter / O | Open / open with… |
| Tab **(=LazyVim)** or Space, v | Select, select range |
| i | File details (yazi's own Tab moved here) |
| y / x / p | Copy / cut / paste |
| d / D | Trash / delete permanently |
| a / r | Create (`name/` = folder) / rename |
| H **(=LazyVim)** or . | Hidden files |
| / , n / N | Find in folder, next / previous match |
| z / Z | Jump with zoxide / fzf |
| s / S | Search names / contents |
| t, 1–9 | New tab, switch tab |
| ? **(=LazyVim)** or ~ | Help (all keys) |
| q / Q | Quit here / quit back |

## git diffs (delta)
| Keys | Action |
|---|---|
| n / N | Next / previous file in `git diff` |
| q | Quit |

---

## To come
- LazyVim (module 11, next)
- Dolphin (its setup step)
- Round 2 keys: SUPER+O pop out, SUPER+L scrolling layout, SUPER+grave
  drop-down terminal, SUPER+K this page as a cheat sheet

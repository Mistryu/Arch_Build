# Shortcuts

Every key and click to learn, in one place. The SUPER+/ cheat sheet
(config/quickshell/apps/Cheatsheet) shows this page: each "## " heading is a
page there, named by the part before ":" ("## Vim: Neovim ..." = Vim), each
"### " a box, each table row a key. Keep descriptions short. Page order and
pages left out of the cheat sheet: top of Cheatsheet.qml.

**Rule:** whenever a module adds or changes a key, it's updated here too
(`diagnose keys` finds what was forgotten, and keys used twice).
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
| SUPER+SPACE | App launcher; again: close. Finds apps, open windows and actions; a sum shows its result. First character: `=` calculator, `@` windows, `#` clipboard, `>` actions (lock, settings, themes...). Keys: see App launcher below |
| SUPER+CTRL+C | Calculator: the result while you type, units and currencies, a history; again: close. Keys: see Calculator below |
| SUPER+CTRL+W | Window switcher: every window on every workspace |
| SUPER+SHIFT+B or SUPER+SHIFT+RETURN | Browser (Brave) |
| SUPER+SHIFT+ALT+B | Browser, private window |
| SUPER+SHIFT+F | File manager (Dolphin) |
| SUPER+SHIFT+N | Neovim |
| SUPER+SHIFT+T | btop (activity monitor) |

### Windows
| Keys | Action |
|---|---|
| SUPER+W | Close window |
| SUPER+T | Floating / tiled (floats at 60 % of the screen, centred) |
| SUPER+F | Fullscreen |
| SUPER+ALT+F | Maximize (bar stays) |
| SUPER+V | Toggle split direction |
| SUPER+P | Pseudo-tile (window keeps its own size) |
| SUPER+O | Pop out: float, pinned on every workspace, centred; again = back |
| SUPER+Y | Layout of this workspace: tiles → scrolling columns → one window (monocle) |
| SUPER+A | Quick panel: Wi-Fi, Bluetooth, sound, toggles, media, tools (also the sliders icon, right end of the bar) |
| SUPER+CTRL+P | Normal ↔ Performance mode (animations, blur, shadows off; power profile) |
| SUPER+SHIFT+P or the display key | Projector menu: laptop screen only / extend / mirror / external only (h l or ← → choose, 1-5 pick, Enter apply, Esc / q close; then y / Enter keep, n / Esc go back within 15 s) |
| SUPER+h/j/k/l or arrows | Focus left / down / up / right (monocle: previous / next window) |
| SUPER+SHIFT+h/j/k/l or arrows | Swap window in that direction |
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
| SUPER+E | Overview: every workspace with its windows |
| SUPER+scroll | Next / previous workspace |
| SUPER+S | Show / hide the scratchpad |
| SUPER+SHIFT+S | Send window to the scratchpad (SUPER+S shows it again) |
| SUPER+` | Drop-down terminal (slides from the top, keeps running) |

### Groups (tabbed windows in one tile)
| Keys | Action |
|---|---|
| SUPER+G | Make / undo a group |
| SUPER+ALT+G | Take window out of the group |
| SUPER+ALT+h/j/k/l or arrows | Move window into the group in that direction |
| SUPER+ALT+TAB / SUPER+ALT+SHIFT+TAB | Next / previous tab |
| SUPER+CTRL+LEFT / RIGHT | Previous / next tab |
| SUPER+ALT+scroll | Next / previous tab |
| SUPER+ALT+1..5 | Tab 1–5 |

### System
| Keys | Action |
|---|---|
| SUPER+ESCAPE | Power menu (lock, sleep, hibernate, log out, reboot, shut down) |
| SUPER+CTRL+L | Lock now |
| SUPER+I | Next keyboard layout (US ↔ PL) |
| SUPER+SHIFT+SPACE | Hide / show the bar (Waybar or the Quickshell bar) |
| SUPER+CTRL+V | Clipboard history; again: close |
| SUPER+CTRL+D | Devices: open, read only, unlock or eject a USB stick, disk, SD card; files of a phone (see Devices); again: close |
| SUPER+SHIFT+V | VPN: Windscribe and Tailscale (also: click the shield in the bar) |
| SUPER+M | Media: what plays (Spotify, browser, mpv ...), Spotify's playlists, queue, devices (also: click the clock) |
| SUPER+CTRL+M | System panel: CPU, memory, network, Bluetooth, battery, storage (opens the page shown last) |
| SUPER+CTRL+T | Touch mode on / off (see Touch mode) |
| SUPER+CTRL+S | Settings: every setting in one window (also the gear in the quick panel) |
| SUPER+CTRL+SPACE | Wallpaper picker (← → / h l / j k choose, g G first / last, Enter apply, Esc / q close; first card: Select picture…) |
| SUPER+CTRL+SHIFT+SPACE | Theme menu (same keys as the wallpaper picker) |
| SUPER+/ | Cheat sheet: this page (h l page, j k scroll, / search all pages, Esc close); last tab: installed packages (Tab list, / search, Enter dependencies) |
| SUPER+CTRL+ALT+N | Night light on / off |
| SUPER+CTRL+F12 or SUPER+CTRL+PRINT | Colour picker (copies the colour) |

### Notifications
| Keys | Action |
|---|---|
| SUPER+comma | Dismiss newest |
| SUPER+SHIFT+comma | Dismiss all |
| SUPER+ALT+comma | Run newest notification's action |
| SUPER+CTRL+comma | Notification centre (history) |
| SUPER+CTRL+ALT+comma | Do not disturb on / off |

### Notification centre (SUPER+CTRL+comma or the bar's bell, with Quickshell notifications)
| Key | Action |
|---|---|
| j / k (↓ ↑), Page Down / Up, g / G | Move, first / last |
| Enter (click) | Its main action, else the app's window; on a title: fold the group |
| 1-9 | Its buttons |
| Space (right click) | The whole text |
| h / l (← →) | Fold / unfold the group, show the rest of it |
| x / Delete (×, pull to the side) | Dismiss |
| X / C | Dismiss all of this app / everything |
| D | Do not disturb on / off |
| Esc / q | Close |

### App launcher (SUPER+SPACE, inside the launcher)
| Key | Action |
|---|---|
| ↓ / ↑, Ctrl+j / Ctrl+k, Page Down / Up | Move |
| Enter (click) | Open; on a sum: copy the result |
| Tab (right click, long press) | What else the app can do (private window, ..., hide it), Tab / Esc back |
| Ctrl+H | Show the hidden apps; again or Esc: back |
| Alt+H | Hide the chosen app; among the hidden ones: bring it back |
| Esc | Close |

### Clipboard history (SUPER+CTRL+V, inside the window)
| Keys | Action |
|---|---|
| type | search text, or a kind: image, link, colour, code, file |
| ↓ ↑ or Ctrl+j / k; Ctrl+g / Ctrl+Shift+g | move; first / last |
| Enter or a click | copy it back, then Ctrl+V (**Ctrl+Shift+V** in kitty) |
| Delete | remove the entry (Ctrl+d deletes a typed letter) |
| Alt+P | pin / unpin: stays at the top until logout |
| Alt+S | show / hide an entry that looks like a password |
| Alt+Delete | clear all except pins; asks first (y / n) |
| Shift+↓ ↑ or Ctrl+Shift+j / k | scroll the preview |
| Esc | close |

### Calculator (SUPER+CTRL+C, inside the calculator)
| Key | Action |
|---|---|
| type | `15% of 80`, `1,5+1` (comma or dot), `5 km to miles`, `20 C to F`, `255 to hex`, `sqrt(2)`, `sin(30°)`; between two values `;`: `max(1; 5)` |
| Enter | Copy the result and keep the calculation in the history; Enter again: close |
| + - * / ^ straight after Enter | Go on with the result (or with the sum in brackets, when the result is rounded or converted); anything else starts a new calculation |
| ↓ / ↑, Ctrl+j / Ctrl+k | Choose an older calculation |
| Enter / Tab on it (click its left / right side) | Put the calculation back / insert its result |
| Tab | Insert the last result |
| Delete / Ctrl+Delete on it | Remove it / empty the history |
| Ctrl+c (click the result) | Copy the result (or the selected text) |
| Ctrl+l | Clear the line |
| Ctrl+b (the 123 button) | Number buttons on / off (always there in touch mode) |
| Esc | Close |

### Quick panel (SUPER+A, inside the panel)
| Key | Action |
|---|---|
| j / k (↓ ↑, Tab) | Move between tiles, sliders, rows, buttons |
| h / l (← →) | Change the focused slider by 5 % (elsewhere: move) |
| Enter / Space | Toggle the tile, open the list, mute (on a slider); on a notification: go to its app and dismiss it (no window found: open the centre) |
| x / Delete | Dismiss the focused notification (the next older one moves in) |
| Right-click a tile | Open the system panel at Wi-Fi networks / Bluetooth |
| Esc / q | Close |

### Media (SUPER+M or click the clock, inside the card)
| Key | Action |
|---|---|
| Space | Play / pause |
| n / p | Next / previous song |
| , / . (h / l, ← →) | 5 seconds back / forward |
| - / + , m | Volume of this app, mute |
| s / r | Shuffle, repeat (all, one, off) |
| f | Spotify: like / unlike the song |
| a | Another app, when several play |
| o | Show the app's window. Spotify: also hides it again, the music goes on |
| e | Spotify: open / close the lists beside the player (also the Playlists button) |
| 1 / 2 / 3 | Spotify: open playlists, queue, devices |
| j / k (↓ ↑), g / G | Spotify, with open lists: choose, first / last |
| Enter | Spotify: start the chosen playlist or song, play on that device (nothing is chosen at first) |
| P | Spotify: start the whole playlist you look into, the newest song first |
| i, Backspace | Spotify: the songs of the playlist; back, then close the lists |
| / | Spotify: search the playlists (Enter plays, ↓ ↑ choose, Esc back to the keys) |
| u, c | Spotify: read again (also the open playlist); connect, or allow the order by what you play |
| Tab | The other tab (Media / Calendar) |
| Esc / q / click outside | Close |

### VPN (SUPER+SHIFT+V, inside the panel)
| Key | Action |
|---|---|
| h / l (← →, Tab), 1 / 2 | Windscribe / Tailscale |
| j / k (↓ ↑), g / G | Choose a location or a device, first / last |
| Enter | Windscribe: connect to the location; Tailscale: copy the device's address |
| / | Windscribe: search the locations (Enter connects, ↓ ↑ choose, Esc back to the keys) |
| c / d | Connect (Windscribe: the location used last) / disconnect |
| f | Windscribe: firewall on / off |
| p | Windscribe: next protocol, for the next connection |
| s | Windscribe: connect when I log in, on / off |
| t | Windscribe: measure the latency again (asks first: the VPN goes off for some seconds). Happens by itself at login and while the VPN is off |
| a | The Windscribe app (all other settings) |
| Esc / q / click outside | Close |

### System panel (SUPER+CTRL+M, inside the panel)
| Key | Action |
|---|---|
| h / l (← →, Tab) | Previous / next page |
| 1 - 6 | CPU, memory, network, Bluetooth, battery, storage |
| j / k (↓ ↑), g / G | Choose a program or a storage group, first / last |
| x / X (Delete) | CPU, memory: close the program / force it (asks: y / n) |
| s | Network: start or stop the speed test |
| e | Network: Wi-Fi networks (opens by itself when nothing is connected) |
| in that list | j / k choose, Enter connect, d disconnect, x forget (asks), w Wi-Fi on / off, a connection editor (VPN, fixed address), Esc back; password: Tab shows it |
| Bluetooth page | j / k choose, Enter connect or pair, d disconnect, x forget (asks), s search for new devices, w Bluetooth on / off, a Blueman (the older app, for a code to type or special settings) |
| t | Battery: history of 24 hours / 7 days |
| p | Battery: power settings |
| r | Storage: scan again |
| f | Storage: file manager |
| b | btop |
| Esc / q | Close |

### Devices (SUPER+CTRL+D, inside the panel)
| Key | Action |
|---|---|
| j / k (↓ ↑), g / G | Choose a device, first / last |
| h / l (← →, Tab), Enter / Space | Choose one of its buttons, press it |
| o / r / e / u | Open (show files) / open read only / eject / unlock |
| passphrase | Enter unlock, Tab show it, Esc back |
| Esc / q / click outside | Close (an eject goes on; its result comes as a notification) |
| Without Quickshell (rofi) | j / k choose, Enter / l apply, Esc / h / q cancel |

### Settings (SUPER+CTRL+S, inside the window)
| Key | Action |
|---|---|
| j / k (↓ ↑, Tab) | Move: categories, then the rows of a page |
| l / Enter | Into the page |
| h (←) / Backspace | Back to the categories (on a slider or choice: change it) |
| h / l (← →) | Change the focused slider, switch or choice (mouse: click a slider first, then the wheel moves it until the pointer leaves the row) |
| Enter / Space | Switch on / off, open a list, press a button, edit a text |
| a / CTRL+S | Apply the changes of the page (rows with a yellow bar) |
| c / CTRL+Z | Cancel all changes that were not applied yet |
| u | Cancel the change of this row; on an unchanged row with a dot: back to the default |
| U | The whole page back to the defaults (still needs Apply) |
| / | Search all settings (↓ ↑ result, Enter go, Esc back) |
| g / G, r | First / last row, reload the page |
| In an open list | j / k move, Enter choose, / filter (long lists), Esc close |
| "Apply the changes?" (leaving a page) | a apply, d discard, c / Esc stay; h / l + Enter |
| "Keep these settings?" (screens, keyboard, pointer) | y keep, n / Esc go back now; no answer for 15 s = go back |
| On a keyboard layout (Input page) | Enter / p make primary, SHIFT+J / SHIFT+K move down / up, x remove |
| Esc / q | Close |

### Overview (SUPER+E, inside it)
| Key | Action |
|---|---|
| h j k l (arrows) | Choose a workspace |
| Tab / SHIFT+Tab | Choose a window on it |
| Enter / Space | Go to the chosen window or workspace |
| SHIFT+h j k l (SHIFT+arrows) | Move the window to the workspace in that direction |
| 1–9, 0 | Go to workspace 1–10 |
| g / G, r | First / last workspace, read the windows again |
| Mouse | Click = go there; drag a window onto another workspace = move it |
| Esc / q / click outside | Close |

### Calendar (click the clock, then Enter; inside the app)
| Key | Action |
|---|---|
| h / l (← →) | Previous / next day |
| j / k (↓ ↑) | Next / previous week |
| H / L (PageUp / PageDown, [ ]) | Previous / next month |
| t (Home) | Today |
| m / w / a, Tab | Month / week / agenda view, next view |
| Enter | Into the day's events: j / k choose, x x remove (own events only), Esc back |
| n | New event on that day (Tab next field, Enter save, Esc cancel) |
| r | Read the calendar files again |
| Esc / q | Close |

### Cheat sheet search (SUPER+/, then /)
| Key | Action |
|---|---|
| / | Search every page: type words from the keys or the explanation |
| ↓ ↑ | Move through the results while typing |
| Enter | Finish typing; then j / k (g / G) move, Enter opens the page with the shortcut marked |
| / or Backspace | Edit the search again |
| Esc | Clear the search |

### Power menu (SUPER+ESCAPE)
| Key | Action |
|---|---|
| h j k l (arrows, Tab), g / G | Move, first / last |
| Enter (Space) | Choose |
| c / s / b | Lock / sleep / hibernate at once |
| o / r / d | Log out / reboot / shut down: asks No / Yes first (No is chosen) |
| in the question | Arrows or h j k l and Enter, or y / n; Esc = back to the buttons |
| Esc / q / click outside | Close |

### Touch mode (SUPER+CTRL+T, or fold the screen over)
| Finger | Action |
|---|---|
| Swipe in from the left / right edge | Previous / next workspace |
| Swipe left / right on the dock | Next / previous workspace |
| Swipe up from the dock | Overview |
| Pull down from the bar, right half | Quick panel |
| Pull down from the bar, left half | Notifications |
| Dock: Hold: close | Close the window (hold until it is red) |
| Dock: Keys on / off | Built-in keyboard and touchpad |
| Dock: Laptop | Back to normal (folded: hold) |

**Stuck with the keyboard off?** Unfold the screen, or hold the dock's Laptop
button, or hold Esc, Backspace and Space together for 2 seconds with no other
key down (while folded this needs a system setting: modules/touch/README.md).

### Screenshots
| Keys | Action |
|---|---|
| F12 or PRINT | Area: drag a frame, pull its dots to resize, drag inside to move |
| in the frame: Enter / double click | Copy (without a frame: the whole screen) |
| in the frame: Ctrl+S / E / Esc | Save / annotate in satty / cancel |
| in the frame: arrows or h j k l | Move it (+Shift: one pixel at a time; +Alt: resize it) |
| SHIFT+F12 or SHIFT+PRINT | Whole screen (copied) |
| CTRL+F12 or CTRL+PRINT | Click a window (copied) |
| SUPER+F12 or SUPER+PRINT | Drag an area: read its text (OCR) and copy it |
| SUPER+CTRL+SHIFT+S | What HP's F12 key sends with CTRL held; nothing when typed by hand |
| in satty: Enter / Ctrl+S / Esc | Copy / save / cancel |
| in satty: o, then click | Add a picture (its window stays in front until you choose, or cancel with Esc) |

The HP laptop's F12 key types SUPER+SHIFT+S by itself, all at once: that speed is
how it is told from the same keys pressed by hand (scratchpad). So with CTRL it
is SUPER+CTRL+SHIFT+S. Fn makes it a real F12, which does the same.

### Hardware keys (Fn + F-row; also on the lock screen)
| Keys | Action |
|---|---|
| Volume up / down | ±5 %, up to 150 % (popup at the right edge) |
| Mute / SHIFT+Mute | Mute / next audio output |
| Mic mute | Microphone mute |
| Brightness up / down | ±5 % (ALT: 1 %, SHIFT: max / min) |
| Keyboard light keys | Up / down / cycle |
| Play, Next, Previous (also on earbuds) | What plays now, else what played last (ALT+Play = next) |

---

## Menus (rofi)
| Where | Keys |
|---|---|
| Any menu with a search box | type to filter, Enter = choose, Esc = cancel, Ctrl+j / Ctrl+k (or ↓ ↑) = move |
| App launcher without Quickshell | prefix `=` `@` `#` `>` + text + Enter opens calculator / windows / clipboard / actions with that text |
| Calculator without Quickshell | type a sum ("15% of 80", "5 km in miles", "1,5*2"), Enter = copy the result and close |
| Window switcher | Enter = go to that window (and its workspace) |
| Clipboard history without Quickshell | Enter = copy back (then Ctrl+V; **Ctrl+Shift+V** in kitty), Delete = remove entry, Alt+Delete = clear all |
| Power menu without Quickshell, "No / Yes" questions, screens list (no search box) | j / k (↓ ↑) = move, Enter / l = choose, Esc / h / q = cancel |
| Projector menu without Quickshell (SUPER+SHIFT+P) | choose a layout, then "Go back / Keep" (Go back is first; no answer = back after 15 s) |

## Waybar clicks (config/waybar/config.jsonc)
The Quickshell bar (`settingsctl bar quickshell`, config/quickshell/apps/Bar)
has the same items and clicks; its hover differences are the last rows.

| Item | Left click | Right click / scroll |
|---|---|---|
| Arch logo | App launcher | |
| Clock | Card with two tabs (Tab switches): Media (first when a player exists, keys: see Media) and Calendar (h / l months, t today, Enter or a click on a day: the calendar app); Esc / q or click elsewhere closes | Right: time ↔ date; Waybar: calendar tooltip, scroll = months |
| Weather | Forecast card (now, 12 hours, 7 days); click again, click elsewhere, Esc / q closes; r = refresh | Hover: tooltip forecast. Right: update now |
| Bell | Notification centre | Do not disturb |
| Moon / sun | Night light on / off | |
| Language | Next layout | |
| Speaker / mic | Settings > Sound (mic: at the microphone row); without Quickshell: pavucontrol | Mute |
| Bluetooth | System panel, Bluetooth page; without Quickshell: blueman | Right: blueman |
| Network | System panel, network page (speed test: s, Wi-Fi networks: e); without Quickshell: connection editor | Right: Wi-Fi networks |
| Shield (green = connected, orange = firewall on without VPN: no internet) | VPN panel | Right: Windscribe app |
| CPU / RAM | System panel, CPU or memory page (its keys: see above); without Quickshell: btop | Right: btop |
| Sliders (far right) | Quick panel (SUPER+A) | |
| Eye (stay awake) | Stay awake on / off (`stay-awake`) | |
| Gauge (orange = Performance, leaf = Battery saver) | Normal ↔ Performance mode | Right: Battery saver on / off |
| Red mic / screen (only while in use) | Settings > Sound > Apps using the microphone (hover: which app) | |
| Red camera (only while in use) | Quick panel (names the app) | |
| Battery (laptop) | System panel, battery page | Right: quick panel |
| 󰚰 + number (only when updates wait; red = security fix) | Run the update (`sysup`) in kitty | Right: check again now |
| Quickshell bar: rest the mouse on the clock / weather / Bluetooth / network / CPU / RAM / battery | Shows the media and calendar card / forecast / system panel (no keys; stays open while the mouse moves into the card; leaving both closes it) | A click pins it (then its keys work, Esc closes); scroll on the clock = months, on the media tab the volume |
| Quickshell bar: other items | Same clicks as above; hover = small tooltip | Tray: left = open, middle = second action, right = menu, wheel = scroll |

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

## kitty (terminal, its defaults)

### Clipboard and text
| Keys | Action |
|---|---|
| Ctrl+Shift+C / V | Copy / paste |
| Ctrl+Shift+H | Scrollback in a pager |
| Ctrl+Shift+/ | Search the scrollback |
| Ctrl+Shift+G | Last command's output |
| Ctrl+Shift+Z / X | Jump to previous / next prompt |
| Ctrl+click | Open a link (at the prompt and in Claude Code) |
| Ctrl+Shift+click | Open a link in any program, also one that uses the mouse itself |
| Ctrl+Shift+E | Open a URL with the keyboard (type the hint shown on it) |
| Ctrl+Shift+U | Type a Unicode character |

### Tabs and windows
| Keys | Action |
|---|---|
| Ctrl+Shift+T / Q | New tab / close tab |
| Ctrl+Shift+← / → | Previous / next tab |
| Ctrl+Shift+Alt+T | Rename tab |
| Ctrl+Shift+Enter | New split window |
| Ctrl+Shift+W | Close split window |
| Ctrl+Shift+[ / ] | Previous / next split |
| Ctrl+Shift+L | Next split layout |

### Look and config
| Keys | Action |
|---|---|
| Ctrl+Shift+= / - | Bigger / smaller text |
| Ctrl+Shift+Backspace | Reset text size |
| Ctrl+Shift+A, then L / M / 1 | More see-through / more solid / solid |
| Ctrl+Shift+F2 / F5 | Edit / reload config |
| Ctrl+Shift+F6 | Show active config |

## Dolphin (file manager, KDE defaults)

### Moving around
| Keys | Action |
|---|---|
| Alt+← / → | Back / forward |
| Alt+↑ or Backspace | Parent folder |
| Alt+Home | Home folder |
| Ctrl+L | Type a path |
| Ctrl+F | Find files |
| Ctrl+T / Ctrl+W | New tab / close tab |
| Ctrl+Tab | Next tab |
| F3 | Split view on / off |

### Files
| Keys | Action |
|---|---|
| F2 | Rename |
| Ctrl+Shift+N | New folder |
| Del / Shift+Del | Trash / delete for good |
| Ctrl+C / X / V | Copy / cut / paste |
| Ctrl+A | Select all |
| Alt+Enter | Properties |

### View and tools
| Keys | Action |
|---|---|
| Ctrl+1 / 2 / 3 | Icons / compact / details view |
| Ctrl+H | Show / hide hidden files |
| Shift+F4 | Open kitty here |
| F9 | Places sidebar on / off |
| F5 | Refresh |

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

## Vim: Neovim / LazyVim (config/nvim, all LazyVim defaults)
**Space** is the "leader" key: press it and wait, a popup shows what follows.
`Space s k` searches every key. `:Tutor` = 30-minute basics lesson.

### Vim basics
| Keys | Action |
|---|---|
| i / a / o | Insert before cursor / after / on a new line |
| Esc | Back to normal mode (also clears search highlight) |
| Ctrl+S or `:w` | Save |
| `:q` / Space q q | Close / quit everything |
| u / Ctrl+R | Undo / redo |
| h j k l | Left, down, up, right |
| w / b, 0 / $, gg / G | Word forward / back, line start / end, file top / bottom |
| v / V | Select characters / lines |
| dd / yy / p | Cut line / copy line / paste |
| / text, n / N | Search, next / previous |
| s | Jump anywhere: type 2 letters, then the label (flash) |
| gcc / gc (selection) | Comment line / selection |

### Files and buffers
| Keys | Action |
|---|---|
| Space Space | Find file (project) |
| Space e | File explorer (sidebar) |
| Space / | Search text in project |
| Space , | Open buffers (files) |
| Space f r | Recent files |
| Shift+H / Shift+L | Previous / next buffer |
| Space b d | Close buffer |

### Windows
| Keys | Action |
|---|---|
| Space - / Space \| | Split below / right |
| Ctrl+h/j/k/l | Move to window left / down / up / right |
| Space w d | Close window |
| Ctrl+/ | Terminal (toggle) |

### Code
| Keys | Action |
|---|---|
| K | Docs for what's under the cursor |
| gd / gr | Go to definition / list references |
| Space c a | Code actions (fixes) |
| Space c r | Rename everywhere |
| Space c f | Format file |
| ]d / [d | Next / previous problem |
| Space x x | List of problems |
| Ctrl+Space (insert) / Enter | Completion menu / accept |

### Git and tools
| Keys | Action |
|---|---|
| Space g g | lazygit |
| Space g b | Who changed this line (blame) |
| ]h / [h | Next / previous changed block |
| Space l | Lazy (plugins: U = update) |
| Space c m | Mason (language tools) |
| Space u … | Toggles (wrap, spelling, line numbers, …) |

## To come
- Monitor keys (with a real monitor), a spare laptop key (e.g. Copilot)

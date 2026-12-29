# Module: clipboard

Clipboard history (cliphist) and a picker for it: a Quickshell app
(`config/quickshell/apps/Clipboard/`), or rofi when Quickshell is not running.

## Files

| File | Linked to | What |
|---|---|---|
| `cliphist/config` | `~/.config/cliphist/` (folder link) | `max-items 15`; notes on passwords |
| `cliphist.service.d/wipe-on-login.conf` | `~/.config/systemd/user/cliphist.service.d/` | Drop-in: empty the history, the pins and the previews every time the service starts (= every login) |
| `clipboard-menu` | `~/.local/bin/clipboard-menu` | Opens the picker (`filter TEXT`: with a search, `clear`: asks to clear all); contains the rofi one |

`cliphist.service` (ships with the package) is enabled by `install-config.sh`.
Packages: `cliphist`, `wl-clipboard`, `rofi` (`@stage base`).
Key: **SUPER+CTRL+V** (`config/hypr/bindings.lua`).

## How it works

- `wl-paste --watch cliphist store` (the service) saves every copy, text and
  images, in `~/.cache/cliphist/db`. Last 15 entries; wiped at every login.
- **Passwords:** copies marked as secret by password managers
  (`CLIPBOARD_STATE=sensitive`) are never stored (tested). The "clear"
  signal after a password manager's timeout did *not* reach cliphist under
  Hyprland (tested), so don't count on it. Unmarked passwords stay until 15
  newer copies push them out, or the next login. Browser add-ons (Bitwarden)
  can't mark them. So the picker hides what looks like a password behind dots
  (`secret` in `kinds.js`; Alt+S shows it). A guess: plain words are missed,
  and the rofi list hides nothing.
- **Picker:** type to search, Enter = copy back (then Ctrl+V, Ctrl+Shift+V
  in kitty), Delete = remove entry (list stays open), Alt+P = pin / unpin,
  Alt+Delete = clear all (asks No/Yes; pins stay). All keys and how it works:
  `config/quickshell/README.md`, "Clipboard history".
- **Pins** survive the limit of 15 and "clear all", not the login: they are
  copies in `$XDG_RUNTIME_DIR/clipboard-pins` (RAM, only readable by you, at
  most 20), because a pinned entry can be as private as any other. An entry
  marked as secret never gets into the history, so it can't be pinned.
  If `cliphist.service` crashes, systemd restarts it (`Restart=on-failure`) and
  that start empties the history **and the pins** too, like a login.
- **Without Quickshell:** the rofi list, bottom right, same keys. No pins: they
  are not shown there, and are back once Quickshell runs. It uses rofi's
  *script mode*: rofi stays open and calls the script again after each action.
- **Image previews** are decoded into `$XDG_RUNTIME_DIR/cliphist-thumbs`
  (RAM, only readable by you, gone at logout).

## Check / debug

```bash
systemctl --user status cliphist
systemctl --user cat cliphist      # packaged unit + our drop-in
cliphist list / cliphist wipe
```

# Module: clipboard

Clipboard history (cliphist) and a picker for it (rofi).

## Files

| File | Linked to | What |
|---|---|---|
| `cliphist/config` | `~/.config/cliphist/` (folder link) | `max-items 15`; notes on passwords |
| `cliphist.service.d/wipe-on-login.conf` | `~/.config/systemd/user/cliphist.service.d/` | Drop-in: empty the history every time the service starts (= every login) |
| `clipboard-menu` | `~/.local/bin/clipboard-menu` | The picker |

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
  newer copies push them out, or the next login.
- **Picker:** docked bottom right. Enter = copy back (then Ctrl+V,
  Ctrl+Shift+V in kitty), Delete = remove entry (list stays open),
  Alt+Delete = clear all (asks No/Yes). Runs in rofi's *script mode*: rofi
  stays open and calls the script again after each action.
- **Image previews** are decoded into `$XDG_RUNTIME_DIR/cliphist-thumbs`
  (RAM, only readable by you, gone at logout).

## Check / debug

```bash
systemctl --user status cliphist
systemctl --user cat cliphist      # packaged unit + our drop-in
cliphist list / cliphist wipe
```

# Module: touchpad

No accidental touches while typing, for very large touchpads (the HP OmniBook
X Flip 16 has 133 x 84 mm, right under the hands).

`disable_while_typing` (`config/hypr/input.lua`) pauses the touchpad only for
half a second after a key, and this touchpad tells neither pressure nor size of
a touch, so libinput cannot see that something is a palm.

| File | Goes to | What |
|---|---|---|
| `20-palm-guard.lua` | `/etc/libinput/plugins/` (copied by hand, needs sudo) | A libinput plugin (libinput 1.30 or newer). Hyprland and KDE Plasma both load it |

    sudo install -Dm644 modules/touchpad/20-palm-guard.lua /etc/libinput/plugins/20-palm-guard.lua

Then log out and in. Off again: `sudo rm /etc/libinput/plugins/20-palm-guard.lua`,
log out and in. A mistake in the file only switches the plugin off, not the touchpad.

What it does while you type (3 letters within 2 seconds; shortcuts and single
keys don't count, nor does a USB keyboard):

- a touch that begins within **0.8 s** after a key is ignored, everywhere;
- a touch that begins within **2.5 s** in the top left or top right corner, or
  at the very top, is ignored;
- an ignored touch stays ignored until it is lifted. Clicks by pressing the
  touchpad down keep working.

The numbers are at the top of the file. Still touching by accident: raise
`corners` or `everywhere`. The pointer feels stuck after typing: lower them.

Test without logging out (Ctrl+C ends it; it shows what gets through):

    sudo libinput debug-events --enable-plugins

Is it loaded? `grep palm-guard "$(ls -t $XDG_RUNTIME_DIR/hypr/*/hyprland.log | head -1)"`

**Not enough?** Settings > Input: tap to click off. Then a stray touch can
only move the pointer, never click; you press the touchpad down to click.

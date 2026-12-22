# touch

Touch mode for laptops whose screen folds over: everything a quarter bigger,
edge swipes, a dock with big buttons and an on-screen keyboard.

**On:** fold the screen over, SUPER+CTRL+T, or the quick panel's tile.
**Off:** unfold it, the dock's *Laptop* button, or SUPER+CTRL+T. Started by
hand, it stays on until it is ended by hand.

| | started by hand | folded over |
|---|---|---|
| Bigger, swipes, dock | yes | yes |
| Built-in keyboard and touchpad | on | **off** (dock: *Keys off*) |
| On-screen keyboard | with its dock button | also by itself in text fields |

## The way back
1. **Unfold the screen.** Keyboard and touchpad come back.
2. **The dock's *Laptop* button** (folded: hold it). Afterwards the way into
   touch mode without a keyboard is the quick panel's *Touch mode* tile.
3. **Hold Esc + Backspace + Space for 2 seconds**, with no other key down.

The third one is built into Hyprland's config and works without scripts, bar
or on-screen keyboard, even while the config has an error. But while the
screen is really folded over, keys may never reach Hyprland: libinput
switches the built-in keyboard off itself. To leave that to touch.lua (HP
OmniBook X Flip 16, board 8DA1), once, then log out and in:

    sudo install -Dm644 modules/touch/libinput-overrides.quirks /etc/libinput/local-overrides.quirks

(If that file already exists, add the section to it instead.) HP's Ultra Flip
14 also cuts the keyboard in hardware past 180 degrees. If this one does too,
no key can work folded, and 1 and 2 are the ways back.

A new login starts in laptop mode. On the lock screen: unfold the laptop to
type the password (the on-screen keyboard is not shown above it).

## Swipes
See docs/shortcuts.md, "Touch mode". They all start at an edge, the dock or
the bar, so scrolling and zooming inside apps can't set one off. A short or
slanted swipe does nothing.

## Files
| File | What |
|---|---|
| `config/hypr/touch.lua` | the mode, the tablet switch, the keyboard block, the way back |
| `config/hypr/keyboard-off.xkb` | the layout with only the three keys of the way back |
| `libinput-overrides.quirks` | system setting for the way back, installed by hand (above) |
| `touchctl` | `toggle`, `on`, `laptop`, `keys`, `rotate`, `osk`, `status` |
| `touch-keyboard.service` | squeekboard; runs only in touch mode |
| `config/quickshell/apps/Touch`, `common/Swipe.qml`, `TouchMode.qml` | dock, swipes, state |

## Good to know
- **Display settings** can't be changed in touch mode: its bigger scale would
  be saved for good.
- **Second screen:** finger and pen always act on the laptop's own screen.
- **Another laptop:** the switch's name is at the top of `touch.lua`
  (`hyprctl devices`, "Switches").
- **No plugin on purpose:** hyprgrass (more gestures) calls itself alpha, is
  loaded into Hyprland and has to be rebuilt with it.
- **Turning the picture** is a button: automatic rotation needs a motion
  sensor that Linux can read.
- **Shortcuts on other keyboards** keep working while the built-in one is off.

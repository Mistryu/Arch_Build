# touch

Touch mode for laptops whose screen folds over: everything a quarter bigger,
edge swipes, a dock with big buttons and an on-screen keyboard.

**On:** fold the screen over, or SUPER+CTRL+T.
**Off:** unfold it, the dock's *Laptop* button, or SUPER+CTRL+T. Started by
hand, it stays on until it is ended by hand.

| | started by hand | folded over |
|---|---|---|
| Bigger, swipes, dock | yes | yes |
| Built-in keyboard and touchpad | on | **off** (dock: *Keys off*) |
| On-screen keyboard | with its dock button | also by itself in text fields |

## The way back
With the keyboard off, hold **Esc + Backspace + Space** for 2 seconds. Any
other key held at the same time makes it not count, so a leg on the keyboard
can't do it. It is built into Hyprland's config and needs no script, bar or
on-screen keyboard. A new login always starts in laptop mode.

On the lock screen: unfold the laptop to type the password (the on-screen
keyboard is not shown above the lock screen).

## Swipes
See docs/shortcuts.md, "Touch mode". They all start at an edge, the dock or
the bar, so scrolling and zooming inside apps can't set one off. A short or
slanted swipe does nothing.

## Files
| File | What |
|---|---|
| `config/hypr/touch.lua` | the mode, the tablet switch, the keyboard block, the way back |
| `config/hypr/keyboard-off.xkb` | the layout with only the three keys of the way back |
| `touchctl` | `toggle`, `on`, `laptop`, `keys`, `rotate`, `osk`, `status` |
| `touch-keyboard.service` | squeekboard; runs only in touch mode |
| `config/quickshell/apps/Touch`, `common/Swipe.qml`, `TouchMode.qml` | dock, swipes, state |

## Good to know
- **Another laptop:** the switch's name is at the top of `touch.lua`
  (`hyprctl devices`, "Switches").
- **No plugin on purpose:** hyprgrass (more gestures) calls itself alpha, is
  loaded into Hyprland and has to be rebuilt with it.
- **Turning the picture** is a button: automatic rotation needs a motion
  sensor that Linux can read.
- **Shortcuts on other keyboards** keep working while the built-in one is off.

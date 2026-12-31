# Module: media-keys

The laptop's special keys (volume, mute, brightness, media), with a small
on-screen popup.

| File | Linked to | What |
|---|---|---|
| `media` | `~/.local/bin/media` | the script (subcommands in its header) |

Keys: `config/hypr/bindings.lua` ("Hardware keys"). Packages: `wireplumber`
(`wpctl`), `brightnessctl`, `playerctl`, `swaync` (`@stage base`), `libpulse`
(`pactl`, `@stage config`).

**These are the keys the laptop sends with Fn + F1..F12.** Whether the
F-row sends F1..F12 or the special keys by default is the laptop's
firmware (Fn lock), not this config.

## Keys

| Keys | Action |
|---|---|
| Volume up / down | ±5 %, up to **150 %** |
| Mute | speaker mute on/off |
| SHIFT + Mute | next audio output (speakers → headphones → HDMI ...) |
| Mic mute | microphone mute on/off |
| Brightness up / down | ±5 % (ALT: ±1 %, SHIFT: max / min) |
| Keyboard backlight up / down / cycle | laptops that have these keys |
| Play/Pause, Next, Previous | what plays now, else what played last (`media play-pause`, asks Quickshell's `common/Players.qml`; without it `playerctl`); earbud buttons too; ALT + Play = next |

All of them also work on the lock screen (`locked = true`); volume and
brightness repeat while held.

## On-screen popup (OSD)

A small Quickshell popup in the middle of the right screen edge
(`config/quickshell/apps/Osd/`): icon, bar and number, or icon and text for
the microphone and the output. It updates in place while a key is held and is
gone 1.5 s after the last press. The line on the volume's bar is 100 %.
It also shows over fullscreen windows and with do-not-disturb on, never takes
the focus and lets clicks through. Not on the lock screen: nothing is drawn
above that (the keys work).

`media` is the only place that changes values; after each change it tells the
popup (`qs ipc call -- osd show ...`). **Without Quickshell** (or if it does
not answer within 1 s) it sends a swaync notification with a progress bar
instead (`notify-send -h int:value:N`, replaced in place by the
`x-canonical-private-synchronous` hint); that one is hidden in fullscreen and
with do-not-disturb, like all notifications.

## Ideas

- Switch the **microphone** input the same way (SHIFT + Mic mute), depending
  on the laptop's keys and microphones.
- Touchpad on/off key: needs the laptop's touchpad device name.

## Check / debug

```bash
media volume up            # run by hand
qs ipc call osd status     # what the popup shows
wpctl status               # outputs (Sinks) and inputs (Sources), * = default
brightnessctl -l           # brightness devices
```

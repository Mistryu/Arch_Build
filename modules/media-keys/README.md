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
| Play/Pause, Next, Previous | `playerctl` (any player, earbud buttons too); ALT + Play = next |

All of them also work on the lock screen (`locked = true`); volume and
brightness repeat while held.

## On-screen popup (OSD)

A swaync notification with a progress bar (`notify-send -h int:value:N`),
which replaces itself while you keep pressing
(`x-canonical-private-synchronous` hint). One owner per job: no separate OSD
program. Hidden in fullscreen and with do-not-disturb, like all
notifications (Waybar's icons still show the state).

## Ideas

- Switch the **microphone** input the same way (SHIFT + Mic mute), depending
  on the laptop's keys and microphones.
- Touchpad on/off key: needs the laptop's touchpad device name.
- A dedicated OSD (e.g. `swayosd`) if the notification popup isn't enough.

## Check / debug

```bash
media volume up            # run by hand
wpctl status               # outputs (Sinks) and inputs (Sources), * = default
brightnessctl -l           # brightness devices
```

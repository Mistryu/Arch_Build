# Module: privacy

Shows when an app is using your **microphone**, **sharing your screen** or
using the **camera**, in red, in two places:

| Where | What |
|---|---|
| Bar, centre | Waybar's own `privacy` module (mic, screen share; from Pipewire) and `custom/camera` (this script). Hover: which app. Hidden while nothing is in use. |
| Quick panel (SUPER+A) | a red bar under the clock: "Microphone: <app>", "Screen shared with: <app>", "Camera: <app>". Click: the settings app's Sound page, "Apps using the microphone" (which app, mic; mute it there). |

| File | Linked to | What |
|---|---|---|
| `privacy` | `~/.local/bin/privacy` | `camera` (Waybar JSON), `apps` (names) |

How each one is found:
- **Microphone:** a Pipewire stream that records audio (`Stream/Input/Audio`).
  Volume meters (pavucontrol's level bars) mark themselves `stream.monitor`
  and are ignored, in the bar and in the panel.
- **Screen share:** a Pipewire stream that receives video
  (`Stream/Input/Video`): screen sharing through the portal
  (xdg-desktop-portal-hyprland), and cameras used through Pipewire.
- **Camera:** most browsers and call apps open `/dev/video*` directly,
  which Pipewire does not see. `privacy` looks for that file among the open
  files of your own processes (`/proc/<pid>/fd`) every 3 seconds (the bar)
  or while the panel is open. No root; other users' processes are not
  visible. Pipewire / WirePlumber themselves are skipped.

Limits: it shows what apps *do through the normal ways*. It is an
indicator, not a security control: a program running as you could use the
devices in ways this does not see. Only works on real hardware for the camera
(the VM has none): see `docs/real-machine-tests.md`.

# spotify

Spotify plays without a visible window; the media window (SUPER+M) controls it.

| File | Linked to | What |
|---|---|---|
| `spotify-window` | `~/.local/bin/` | `start` (hidden), `open`, `hide`, `toggle` |
| `spotify-launcher.desktop` | `~/.local/share/applications/` | "Spotify" in the launcher: fetches the hidden window |

- **Show / hide:** `o` in the media window, or a click on "Spotify" there. The
  launcher shows it too.
- **Closing** the window (SUPER+W) ends Spotify and the music. Hide it instead.
- Hidden = the special workspace `spotify` (rule in `config/hypr/windows.lua`).
- **At login:** not on by itself. In `config/hypr/local.lua` (not in git):

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("uwsm app -- " .. os.getenv("HOME") .. "/.local/bin/spotify-window start")
end)
```

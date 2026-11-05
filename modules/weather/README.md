# Module: weather

Weather for Waybar, from wttr.in (the most common choice in Hyprland
setups). Bar: icon + temperature. Tooltip: now, then today, tomorrow and the
day after in 3-hour steps.

| File | Linked to | What |
|---|---|---|
| `weather` | `~/.local/bin/weather` | Prints one JSON line for Waybar's `custom/weather` |
| `location` | `~/.config/weather/location` (folder link) | Your city, first line. **Not in git** (`.gitignore`): the repo is public |

Without `location`, wttr.in guesses from your IP address (in the VM it said
Trondheim). Set it: `echo "Warsaw" > ~/.config/weather/location`, then
`systemctl --user restart waybar`.

Packages: `curl`, `jq` (`@stage base`). Waybar runs it every 30 minutes
(`config/waybar/config.jsonc`). Privacy: one web request to wttr.in every 30
minutes (they see your IP, as any website does).

Later: a click opening a detailed forecast window (own panel).

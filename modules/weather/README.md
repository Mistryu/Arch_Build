# Module: weather

Weather for Waybar and a forecast window, from [Open-Meteo](https://open-meteo.com)
(free, no account, no API key; hourly data, 7 days, and weather codes that
tell light rain from heavy rain). Bar: icon + temperature. Hover: a coloured
tooltip with now, the next 12 hours, 7 days. Click: the forecast card.

| File | Linked to | What |
|---|---|---|
| `weather` | `~/.local/bin/weather` | Prints one JSON line for Waybar's `custom/weather`; `data` = JSON for the Quickshell card; `window` = open / close the card; `where` = the place in use and how it was found |
| `location` | `~/.config/weather/location` (folder link) | Your city or `auto`, first line. **Not in git** (`.gitignore`): the repo is public |

## Location

    echo "Berlin" > ~/.config/weather/location
    echo auto > ~/.config/weather/location       # or: detect it
    weather where                   # which place is used, and how exact
    weather here "Berlin"           # with auto: the town of the network in use (no name = forget it)
    qs ipc call weather refresh     # update the bar now (Waybar: pkill -RTMIN+13 waybar)

- A city name, or coordinates as `latitude,longitude` (`52.52,13.41`) when
  the name finds the wrong place (there are many Springfields).
- **No location file = no weather**: the bar shows a "not available" icon
  and the tooltip says what to do. Nothing is detected unless you ask for it.
- **`auto`** (2026-12-22) asks [BeaconDB](https://beacondb.net), an open
  database of Wi-Fi networks, where the networks around you are. No extra
  package (`nmcli`, `curl`, `jq`). It asks on another network, or after 6
  hours. If it knows none of your networks, it answers with a rough guess from
  your IP address, which can be the wrong city: check with `weather where`,
  and tell it the town once with `weather here`: it is remembered for this
  network (`~/.local/state/weather/towns.json`), other networks are still
  detected. Offline: the last known place.
  Not GeoClue: another service, and other apps could ask it too.
- The city is turned into coordinates once (Open-Meteo's geocoding API) and
  remembered in `~/.cache/weather/place.json` (outside the repo, readable by
  you only). Change the location file and it is looked up again.

## Forecast card

**Left click** on the weather = `weather window`, which toggles the card
(`config/quickshell/apps/Weather`): a second click, a click anywhere else,
Esc or q closes it; r fetches again. **Right click** = update the bar now
(signal 13, RTMIN+13).

Top to bottom: now (big icon and temperature, description, feels like, today's
low and high, wind and gusts, humidity, rain, sunrise / sunset; the city on the
right, name only), the next 12
hours (time, icon, °C, chance of rain, amount), the next 7 days.

It opens at once: Quickshell runs `weather data` at start and every 30
minutes and keeps the answer; when the card opens with data older than 10
minutes it fetches again in the background.

**Without Quickshell** the click does nothing; hovering the weather still
shows the whole forecast in Waybar's tooltip (that is the fallback: weather
is not critical, so no second window version is kept).

## Icons and the daily weather

Icons are Nerd Font "weather" glyphs, coloured by name (sun = yellow, rain =
blue, ...): the card and the tooltip use the theme's colours. The table of all weather codes (text, day icon, night icon,
colour) is `codes` in the script: change an icon there.

A day shows its **worst** weather, so you know what to prepare for, but rain,
snow or storms only count when an hour has at least a 30 % chance
(`rain_threshold` in the script). 30 % is where forecasters start saying "a
chance of rain" (US National Weather Service: 20 % slight chance, 30-50 %
chance, 60-70 % likely). Below that the day shows its worst sky (clear ...
overcast, fog). The rain % of a day is its highest hourly chance.

## Notes

Packages: `curl`, `jq` (`@stage base`), a Nerd Font (`ttf-jetbrains-mono-nerd`).
Waybar runs it every 30 minutes (`config/waybar/config.jsonc`). Privacy: one
https request to api.open-meteo.com every 30 minutes and on every forecast
refresh; they see your IP (as any website does) and the coordinates of your
city. Only with `auto`: BeaconDB gets your IP and the hardware addresses,
signal strength and frequency of the Wi-Fi networks around you, not their
names; hidden networks and names ending in `_nomap` are left out. The
answer is rounded to about 1 km before it is saved or sent to Open-Meteo.
With `auto` or coordinates, OpenStreetMap (nominatim.openstreetmap.org) gets
the rounded place once per lookup, to tell the city's name.

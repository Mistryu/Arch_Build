# Module: vpn

Windscribe and Tailscale in one panel, a shield in the bar, and Windscribe
connected at login. Neither program is installed by this repo; without both
the shield is hidden.

| What | Where |
|---|---|
| Panel: the bar's shield, SUPER+SHIFT+V, "VPN" in the launcher | `config/quickshell/apps/Vpn/` |
| `vpnctl` (`~/.local/bin/vpnctl`) | `status` (JSON for both bars), `ws ...` (`windscribe-cli`, one call at a time), `app` (its window, here and in front), `latency`, `login` |
| `vpn-latency` | pings every location (only right without the VPN), result in `~/.local/state/vpn/latency.json` |
| `vpn-connect.service` | runs `vpnctl login`: starts Windscribe, waits up to ten minutes for the internet, connects to the location used last |
| `windscribe-wait-for-tray.conf` | at login Windscribe starts only once the bar's tray is there; without a tray it would leave its window open |
| Size of the Windscribe window | `config/hypr/windows.lua` |

**Windscribe:** the panel uses `windscribe-cli`, which talks to the Windscribe
app; so the app keeps running in the background. What the command cannot
change (firewall mode, LAN access, split tunnelling, R.O.B.E.R.T. ...) is in the
app: `a`, or "More settings". Log in there, never in the panel.

**Latency** can only be measured while the VPN is off: with it on, a ping goes
through the connected location first, and the firewall blocks the direct way.
The Windscribe app works the same way; it keeps its values in memory (saved, in
its own format, only when it quits), and `windscribe-cli` does not show them. So
the panel has its own: measured at login just before connecting, while the panel
is open and the VPN is off, or when you ask (`t`: VPN and firewall off for some
seconds, then the same location again). The addresses are read from the list
the app keeps in its settings file.

**Minimise:** Hyprland has no minimised windows and ignores that button. Turn on
"Close to Tray" in the app's preferences: it then hides its window by itself.
`vpnctl app` ("More settings", or a right click on the shield) brings it back.

**Tailscale:** shows your devices; Enter copies an address. To connect and
disconnect from the panel without a password, once:
`sudo tailscale set --operator=$USER`.

"Connect when I log in" enables or disables the service. Why it did not
connect: `journalctl --user -u vpn-connect`. It starts after you have logged
in; before that the VPN is off.

No internet and an orange shield: Windscribe's firewall is on without a VPN.
Connect, or `windscribe-cli firewall off`.

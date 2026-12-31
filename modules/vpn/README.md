# Module: vpn

Windscribe and Tailscale in one panel, a shield in the bar, and Windscribe
connected at login. Neither program is installed by this repo; without both
the shield is hidden.

| What | Where |
|---|---|
| Panel: the bar's shield, SUPER+SHIFT+V, "VPN" in the launcher | `config/quickshell/apps/Vpn/` |
| `vpnctl` (`~/.local/bin/vpnctl`) | `status` (JSON for both bars), `ws ...` (`windscribe-cli`, one call at a time), `login` |
| `vpn-connect.service` | runs `vpnctl login`: starts Windscribe, waits up to ten minutes for the internet, connects to the location used last |
| Size of the Windscribe window | `config/hypr/windows.lua` |

**Windscribe:** the panel uses `windscribe-cli`, which talks to the Windscribe
app; so the app keeps running in the background. What the command cannot
change (firewall mode, LAN access, split tunnelling, R.O.B.E.R.T. ...) is in the
app: `a`, or "More settings". Log in there, never in the panel.

**Tailscale:** shows your devices; Enter copies an address. To connect and
disconnect from the panel without a password, once:
`sudo tailscale set --operator=$USER`.

"Connect when I log in" enables or disables the service. Why it did not
connect: `journalctl --user -u vpn-connect`. It starts after you have logged
in; before that the VPN is off.

No internet and an orange shield: Windscribe's firewall is on without a VPN.
Connect, or `windscribe-cli firewall off`.

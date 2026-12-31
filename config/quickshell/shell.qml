// Quickshell entry point (config/quickshell, linked to ~/.config/quickshell).
// Runs as quickshell.service. Each app lives in apps/<Name>/ and is opened
// from Hyprland with `qs ipc call <target> toggle` (keys: config/hypr/bindings.lua).
import QtQuick
import Quickshell
import qs.apps.ThemeMenu
import qs.apps.Cheatsheet
import qs.apps.QuickPanel
import qs.apps.Weather
import qs.apps.Clock
import qs.apps.Settings
import qs.apps.Wallpaper
import qs.apps.Projector
import qs.apps.System
import qs.apps.Overview
import qs.apps.Bar
import qs.apps.Touch
import qs.apps.Launcher
import qs.apps.Osd
import qs.apps.PowerMenu
import qs.apps.Clipboard
import qs.apps.Calculator
import qs.apps.Devices
import qs.apps.Vpn
import qs.apps.Notifications
import qs.apps.Screenshot

ShellRoot {
    Launcher {}       // apps, windows, actions, calculator (SUPER+SPACE)
    PowerMenu {}      // lock, sleep, log out, reboot, shut down (SUPER+ESCAPE, modules/power-menu)
    Clipboard {}      // clipboard history (SUPER+CTRL+V)
    Calculator {}     // SUPER+CTRL+C, `launcher calc`
    Notifications {}  // popups and their centre, when chosen instead of swaync (SUPER+CTRL+comma)
    ThemeMenu {}
    Cheatsheet {}
    QuickPanel {}
    Weather { id: weatherApp }
    ClockCard { id: calendarApp }
    Settings {}
    Wallpaper {}      // the picker
    WallpaperFx {}    // the effect when the wallpaper changes
    Projector {}      // second screen: laptop only / extend / mirror / external (SUPER+SHIFT+P)
    System { id: systemApp }   // CPU, memory, network, battery, storage (their bar items, SUPER+CTRL+M)
    Touch {}          // touch mode's dock and swipes (SUPER+CTRL+T, modules/touch)
    Devices {}        // USB sticks, disks, SD cards, phones: open, eject, unlock (SUPER+CTRL+D)
    Vpn { id: vpnApp }         // Windscribe and Tailscale (the bar's shield, SUPER+SHIFT+V, modules/vpn)
    Overview {}       // every workspace with its windows (SUPER+E)
    Screenshot {}     // choose the area of a screenshot (F12 key, SUPER+SHIFT+A, modules/screenshot)
    Osd {}            // popup at the right edge: volume, mic, output, brightness (modules/media-keys)
    // The bar, when chosen instead of Waybar (`settingsctl bar quickshell`);
    // otherwise it does nothing. Hovering its weather, clock, network, CPU,
    // RAM or battery shows these apps' cards.
    Bar { weather: weatherApp; calendar: calendarApp; system: systemApp; vpn: vpnApp }
}

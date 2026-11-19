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
import qs.apps.Health
import qs.apps.Overview

ShellRoot {
    ThemeMenu {}
    Cheatsheet {}
    QuickPanel {}
    Weather {}
    ClockCard {}
    Settings {}
    Wallpaper {}      // the picker
    WallpaperFx {}    // the effect when the wallpaper changes
    Projector {}      // second screen: laptop only / extend / mirror / external (SUPER+SHIFT+P)
    Health {}         // CPU, memory, disks, processes (click CPU / RAM in the bar)
    Overview {}       // every workspace with its windows (SUPER+E)
}

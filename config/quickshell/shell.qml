// Quickshell entry point (config/quickshell, linked to ~/.config/quickshell).
// Runs as quickshell.service. Each app lives in apps/<Name>/ and is opened
// from Hyprland with `qs ipc call <target> toggle` (keys: config/hypr/bindings.lua).
import QtQuick
import Quickshell
import qs.apps.ThemeMenu
import qs.apps.Cheatsheet

ShellRoot {
    ThemeMenu {}
    Cheatsheet {}
}

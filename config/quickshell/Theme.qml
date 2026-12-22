pragma Singleton

// Colours of the active theme, for every Quickshell app: Theme.accent, ...
// themectl (modules/theme) writes ~/.local/state/theme/current/quickshell.json
// and then calls `qs ipc call theme reload` (it replaces the whole folder, so a
// file watch alone could miss the switch): a theme switch recolours live.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var c: ({})
    readonly property string mode:              c.mode ?? "dark"
    readonly property color background:         c.background ?? "#1a1b26"
    readonly property color darkerBackground:   c.darker_background ?? "#16161e"
    readonly property color lighterBackground:  c.lighter_background ?? "#292e42"
    readonly property color selection:          c.selection ?? "#33467c"
    readonly property color muted:              c.muted ?? "#565f89"
    readonly property color border:             c.border ?? "#414868"
    readonly property color foreground:         c.foreground ?? "#c0caf5"
    readonly property color darkForeground:     c.dark_foreground ?? "#a9b1d6"
    readonly property color accent:             c.accent ?? "#bb9af7"
    readonly property color accent2:            c.accent2 ?? "#7aa2f7"
    readonly property color red:                c.red ?? "#f7768e"
    readonly property color green:              c.green ?? "#9ece6a"
    readonly property color yellow:             c.yellow ?? "#e0af68"
    readonly property color blue:               c.blue ?? "#7aa2f7"
    readonly property color cyan:               c.cyan ?? "#7dcfff"
    readonly property color magenta:            c.magenta ?? "#bb9af7"
    readonly property color orange:             c.orange ?? "#ff9e64"     // "warning" in the bar

    readonly property string font: "JetBrainsMono Nerd Font"

    IpcHandler {
        target: "theme"
        function reload(): void { file.reload() }
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/theme/current/quickshell.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.c = JSON.parse(text()) } catch (e) { console.warn("Theme: bad JSON", e) }
        }
    }
}

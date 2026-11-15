// Shortcuts: every key binding Hyprland has right now (`hyprctl binds`),
// with a filter. Viewing only: the keys are written in
// config/hypr/bindings.lua (button below). Keys of the apps (kitty, Neovim,
// Dolphin...) are on the cheat sheet (SUPER+/).
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "shortcuts"

    property string filter: ""
    readonly property var shown: {
        const words = filter.toLowerCase().split(/\s+/).filter(w => w)
        // The same key bound twice (ALT+TAB: next window + raise) is shown once per action.
        return (d.binds || []).filter(b => words.every(w => (b.keys + " " + b.text).toLowerCase().includes(w)))
    }

    Section {
        title: "Find"
        TextRow {
            id: find
            sid: "binds"
            label: "Filter"
            hint: "Part of a key or of what it does: \"workspace\", \"super+shift\", \"volume\""
            placeholder: "Enter, then type"
            text: page.filter
            onCommitted: t => page.filter = t
        }
        ActionRow { label: "Cheat sheet"; hint: "All keys by topic, plus the keys of kitty, Neovim, Dolphin, yazi (SUPER+/)"; button: "Open"
                    onActivated: Ctl.leave(["qs", "ipc", "call", "cheatsheet", "open"]) }
        ActionRow { label: "Change the keys"; hint: "config/hypr/bindings.lua; Hyprland reloads when the file is saved. Keep docs/shortcuts.md in step"; button: "Edit file"
                    onActivated: Ctl.edit(page.d.file) }
    }

    Section {
        title: "Desktop keys  ·  " + page.shown.length + (page.filter ? " of " + (page.d.binds || []).length : "")
        Repeater {
            model: page.shown
            RowBase {
                required property var modelData
                label: modelData.text
                hint: modelData.locked ? "also on the lock screen" : ""
                height: 36
                Rectangle {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: k.implicitWidth + 16; height: 24
                    color: Theme.lighterBackground
                    Text {
                        id: k
                        anchors.centerIn: parent
                        text: modelData.keys
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                }
            }
        }
    }
}

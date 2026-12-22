// Workspace numbers, like Waybar's hyprland/workspaces with
// "persistent-workspaces": { "*": 5 }: 1-5 are always shown, higher ones while
// they exist on this screen. The active one (of this screen) is underlined in
// the accent colour, empty ones are dimmer. Click = go there.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

Row {
    id: ws

    required property var screen
    readonly property var monitor: Hyprland.monitorFor(screen)

    readonly property var list: {
        const out = []
        for (const w of Hyprland.workspaces.values) {
            if (w.id <= 0) continue                          // special workspaces (scratchpad)
            if (w.id <= 5 || (w.monitor && monitor && w.monitor.name === monitor.name))
                out.push({ id: w.id, name: w.name, windows: w.toplevels.values.length })
        }
        for (let i = 1; i <= 5; i++)
            if (!out.some(w => w.id === i)) out.push({ id: i, name: String(i), windows: 0 })
        return out.sort((a, b) => a.id - b.id)
    }

    // Hyprland's Lua config takes Lua in `dispatch` (the old `workspace N`
    // is rejected), so the bar sends the same call the overview uses.
    function go(id) {
        Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.focus({ workspace = " + id + " })" : "workspace " + id)
    }

    Repeater {
        model: ws.list
        Item {
            id: button
            required property var modelData
            readonly property bool active: !!(ws.monitor && ws.monitor.activeWorkspace
                                              && ws.monitor.activeWorkspace.id === modelData.id)
            width: label.implicitWidth + 12          // Waybar: padding 0 6px
            height: ws.height

            Rectangle { anchors.fill: parent; color: Theme.lighterBackground; visible: mouse.containsMouse }
            Text {
                id: label
                anchors.centerIn: parent
                text: button.modelData.name
                textFormat: Text.PlainText
                color: button.active ? Theme.foreground : button.modelData.windows > 0 ? Theme.muted : Theme.border
                font.family: Theme.font
                font.pixelSize: 13
            }
            Rectangle {                              // the underline (design B)
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 2
                color: Theme.accent
                visible: button.active
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: ws.go(button.modelData.id)
            }
        }
    }
}

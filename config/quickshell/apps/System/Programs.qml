// The biggest programs (all processes of one name together), by CPU or memory.
// The selected one can be ended (x, X = force); System.qml asks first.
import QtQuick
import qs

Column {
    id: list
    required property var sys
    property string by: "cpu"                   // "cpu" | "mem"
    readonly property var rows: sys.d && sys.d.programs ? sys.d.programs.rows : []
    readonly property real biggest: rows.length ? Math.max(by === "cpu" ? 1 : 0, rows[0][by]) : 1
    property string selected: ""                // followed by name, so it stays while the list reorders
    readonly property int index: Math.max(0, rows.findIndex(r => r.name + r.mine === selected))
    width: parent ? parent.width : 300

    function select(i) {
        const r = rows[Math.max(0, Math.min(rows.length - 1, i))]
        selected = r ? r.name + r.mine : ""
    }
    function handle(key) {
        switch (key) {
        case "j": select(index + 1); break
        case "k": select(index - 1); break
        case "g": select(0); break
        case "G": select(rows.length - 1); break
        case "x": sys.askEnd(rows[index], false); break
        case "X": sys.askEnd(rows[index], true); break
        default: return false
        }
        return true
    }

    Repeater {
        model: list.rows.length
        Rectangle {
            id: row
            required property int index
            readonly property var p: list.rows[index] ?? ({ name: "", pids: [], cpu: 0, mem: 0, mine: true })
            readonly property bool sel: index === list.index && !list.sys.peek.active
            width: list.width; height: 24
            color: sel ? Theme.selection : (rowHover.hovered ? Theme.lighterBackground : "transparent")
            Text {
                id: name
                x: 6
                width: Math.min(implicitWidth, 170)
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: row.p.name
                textFormat: Text.PlainText          // names are chosen by the program
                color: row.p.mine ? Theme.foreground : Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 12
            }
            Text {
                anchors { left: name.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
                visible: row.p.pids.length > 1
                text: "×" + row.p.pids.length
                color: row.sel ? Theme.darkForeground : Theme.muted
                font.family: Theme.font; font.pixelSize: 11
            }
            Rectangle {
                x: 230; width: parent.width - 230 - 86; height: 6
                anchors.verticalCenter: parent.verticalCenter
                color: row.sel ? Theme.background : Theme.lighterBackground
                Rectangle {
                    height: parent.height
                    width: parent.width * Math.min(1, row.p[list.by] / list.biggest)
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                }
            }
            Text {
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: list.by === "cpu" ? row.p.cpu.toFixed(1) + " %" : list.sys.size(row.p.mem)
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 12
            }
            HoverHandler { id: rowHover }
            TapHandler { onTapped: list.select(row.index) }
        }
    }
}

// One device: icon, name, what it is, how full it is, and its buttons. While
// something happens to it, that is told in place of the details. The height
// never changes, so nothing moves under the mouse.
import QtQuick
import qs
import "../System"

Item {
    id: row
    required property var app
    property var d: null
    readonly property bool sel: !!d && app.current === d
    readonly property var note: d ? app.notes[d.id] ?? null : null
    readonly property bool busy: !!note && note.kind === "busy"
    readonly property bool asked: !!d && app.asking === d.id

    Rectangle {
        anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
        color: row.sel ? Theme.selection : over.hovered ? Theme.lighterBackground : "transparent"
        Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: row.sel }
    }
    HoverHandler { id: over }
    TapHandler { longPressThreshold: 0; onTapped: if (row.d) row.app.select(row.app.rows.indexOf(row.d)) }

    Text {
        x: 22; width: 30; horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenter: parent.verticalCenter
        text: !row.d ? "" : row.note && row.note.kind === "ok" ? "󰄬" : row.app.glyph(row.d)
        color: row.note && row.note.kind === "ok" ? Theme.green : Theme.accent
        font.family: Theme.font; font.pixelSize: 22
    }
    Column {
        anchors { left: parent.left; leftMargin: 68; right: buttons.left; rightMargin: 12 }
        y: row.asked ? 9 : (parent.height - height) / 2
        spacing: 4
        Text {
            width: parent.width; elide: Text.ElideRight
            text: row.d ? row.d.name : ""
            textFormat: Text.PlainText            // the device's own words
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 14
        }
        Text {
            visible: !row.asked
            width: parent.width; elide: Text.ElideRight
            wrapMode: Text.Wrap; maximumLineCount: row.note && !row.busy ? 3 : 1
            text: !row.d ? "" : row.note ? row.note.text : row.app.about(row.d)
            textFormat: Text.PlainText
            // On the selected row green and orange are too weak in some themes.
            color: !row.note || row.busy ? Theme.darkForeground : row.sel ? Theme.foreground : row.note.kind === "ok" ? Theme.green : row.note.kind === "bad" ? Theme.orange : Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 11
        }
        Item {                                    // how full it is; while busy: a bar that moves
            visible: !row.asked && (row.busy || (!row.note && !!row.d && row.d.percent !== null))
            width: parent.width; height: 14
            Rectangle {
                id: bar
                anchors { left: parent.left; right: amount.left; rightMargin: row.busy ? 0 : 10; verticalCenter: parent.verticalCenter }
                height: 4
                clip: true
                color: Theme.border
                Rectangle {
                    visible: !row.busy
                    width: row.d ? parent.width * Math.min(100, row.d.percent ?? 0) / 100 : 0; height: parent.height
                    color: row.d && row.d.percent >= 90 ? Theme.orange : Theme.accent
                }
                Rectangle {
                    visible: row.busy
                    width: parent.width / 4; height: parent.height
                    color: Theme.accent
                    NumberAnimation on x { running: row.busy && bar.width > 0; from: -bar.width / 4; to: bar.width; duration: 1400; loops: Animation.Infinite }
                }
            }
            Text {
                id: amount
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: row.busy || !row.d || row.d.percent === null ? "" : row.d.used + " of " + row.d.space
                textFormat: Text.PlainText
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 11
            }
        }
    }
    Row {
        id: buttons
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 6
        Repeater {
            // Only the number: a new list must not replace a button that is being pressed.
            model: row.d && !row.asked && row.app.canAct(row.d) ? row.app.buttons(row.d).length : 0
            ListButton {
                required property int index
                readonly property var action: row.d ? row.app.buttons(row.d)[index] ?? null : null
                property string aimed: ""             // the device and action under the finger when it came down
                text: action ? action.label : ""
                border.color: row.sel && row.app.button === index ? Theme.accent : Theme.border
                onHeldChanged: if (held && action) aimed = Date.now() - row.app.movedAt < 400 ? "" : row.d.id + " " + action.do
                onUsed: {
                    // The list can move under a finger, or just before it: then it was another one.
                    if (!action || aimed !== row.d.id + " " + action.do) return
                    row.app.selected = row.d.id
                    row.app.choice = action.do
                    row.app.act(row.d, action.do)
                }
            }
        }
    }
}

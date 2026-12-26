// One entry in the clipboard list: a tap or click copies it. The chosen row
// (in touch mode every row) has buttons to pin and to delete.
import QtQuick
import qs
import "../Launcher/match.js" as Match
import "kinds.js" as Kinds

Item {
    id: row
    required property var app
    required property var entry
    property bool sel: false
    signal chosen()

    readonly property string kind: entry ? entry.kind : ""
    readonly property string file: entry ? app.files[entry.key] ?? "" : ""
    onEntryChanged: app.want(entry)
    Component.onCompleted: app.want(entry)

    // The typed words: the whole of it if it is there, else the first one.
    readonly property string typed: {
        const q = Match.plain(app.text).trim(), p = entry ? Match.plain(entry.name) : ""
        return p.includes(q) ? q : q.split(/\s+/).find(w => p.includes(w)) ?? ""
    }
    readonly property string name: {
        if (!entry) return ""
        const p = Match.plain(entry.name)
        return Kinds.around(entry.name, typed && p.length === entry.name.length ? p.indexOf(typed) : 0)
    }

    Rectangle {
        anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
        color: row.sel ? Theme.selection : "transparent"
        Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: row.sel }
    }
    Item {
        id: pic
        x: 20; width: 44; height: 34
        anchors.verticalCenter: parent.verticalCenter
        Image {
            id: thumb
            anchors.fill: parent
            source: row.file ? "file://" + row.file : ""
            sourceSize: Qt.size(88, 68)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false                                 // the file name can come again with another picture
        }
        Swatch {
            visible: row.kind === "colour"
            anchors.centerIn: parent
            width: 30; height: 30
            value: row.entry ? row.entry.colour : null
        }
        Text {
            anchors.centerIn: parent
            visible: row.kind !== "colour" && thumb.status !== Image.Ready
            text: row.entry ? row.entry.glyph : ""
            color: Theme.accent
            font.family: Theme.font; font.pixelSize: 20
        }
    }
    Column {
        anchors { left: pic.right; leftMargin: 12; right: side.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        Text {
            width: parent.width; elide: Text.ElideRight
            maximumLineCount: row.entry && row.entry.sub ? 1 : 2
            wrapMode: maximumLineCount === 1 ? Text.NoWrap : Text.Wrap
            text: Match.marked(row.name, row.typed, Theme.accent)
            textFormat: Text.StyledText                  // `marked` escapes the text
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 13
        }
        Text {
            width: parent.width; elide: Text.ElideMiddle
            visible: text !== ""
            text: row.entry ? row.entry.sub : ""
            textFormat: Text.PlainText
            color: row.sel ? Theme.foreground : Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 11
        }
    }
    // Hovering chooses too: see Clipboard.qml, one handler for the whole window.
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { row.chosen(); row.app.copy(row.entry) }
    }
    // Always the same width, so the text does not move when the row is chosen.
    // As high as the row: a click just beside a button must not copy and close.
    Row {
        id: side
        readonly property int size: TouchMode.on ? 44 : 28
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        width: 2 * size; height: row.height
        Repeater {
            model: ["pin", "delete"]
            Item {
                id: button
                required property string modelData
                readonly property bool pin: modelData === "pin"
                readonly property bool pinned: !!row.entry && row.entry.pinned
                readonly property bool usable: row.sel || TouchMode.on
                width: side.size; height: side.height
                Rectangle { anchors.centerIn: parent; width: side.size; height: side.size; color: Theme.lighterBackground; visible: over.hovered && button.usable }
                Text {
                    anchors.centerIn: parent
                    visible: button.usable || (button.pin && button.pinned)
                    text: button.pin ? (button.pinned ? "󰐃" : "󰤱") : "󰅖"
                    color: button.pin && button.pinned ? Theme.accent : over.hovered ? Theme.foreground : Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 15
                }
                HoverHandler { id: over }
                // Keeps every press here from the row below, which would copy. On a
                // row not chosen yet (the list moved under a mouse at rest after a
                // delete) the buttons are not to be seen: the click only chooses it.
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { const seen = button.usable; row.chosen(); if (!seen) return; if (button.pin) row.app.pin(row.entry); else row.app.remove(row.entry) }
                }
            }
        }
    }
}

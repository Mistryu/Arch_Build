// One setting: name, a short explanation, and a switch or a value to click.
import QtQuick
import qs

Rectangle {
    id: row
    property string label: ""
    property string hint: ""
    property string value: ""                    // set: a value instead of a switch
    property bool checked: false
    property bool usable: true
    signal used()
    width: parent ? parent.width : 300
    height: TouchMode.on ? 48 : 40
    color: over.hovered && usable ? Theme.lighterBackground : "transparent"
    opacity: usable ? 1 : 0.5

    Column {
        anchors { left: parent.left; leftMargin: 8; right: side.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 2
        Text { width: parent.width; elide: Text.ElideRight; text: row.label; color: Theme.foreground; font.family: Theme.font; font.pixelSize: 13 }
        Text { width: parent.width; elide: Text.ElideRight; text: row.hint; color: Theme.muted; font.family: Theme.font; font.pixelSize: 11 }
    }
    Item {
        id: side
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        width: row.value !== "" ? shown.implicitWidth : 40; height: 20
        Text {
            id: shown
            visible: row.value !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: row.value + "  󰅂"
            color: Theme.accent
            font.family: Theme.font; font.pixelSize: 12
        }
        Rectangle {                              // the same switch as in Settings
            visible: row.value === ""
            anchors.fill: parent
            color: row.checked ? Theme.accent : Theme.lighterBackground
            border.width: 1; border.color: row.checked ? Theme.accent : Theme.border
            Rectangle {
                width: 16; height: 14; y: 3
                x: row.checked ? parent.width - width - 3 : 3
                color: row.checked ? Theme.background : Theme.muted
                Behavior on x { NumberAnimation { duration: 90 } }
            }
        }
    }
    HoverHandler { id: over; cursorShape: row.usable ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler { longPressThreshold: 0; onTapped: if (row.usable) row.used() }
}

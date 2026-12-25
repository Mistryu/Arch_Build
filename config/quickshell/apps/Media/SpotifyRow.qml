// One line of the Spotify lists: cover or icon, name, a second line, a mark.
import QtQuick
import qs

Item {
    id: row

    property string title: ""
    property string sub: ""
    property string icon: "󰎆"                   // while there is no cover
    property string picture: ""                 // a local file
    property bool on: false                     // playing / the device in use
    property bool chosen: false                 // by the keys
    property string more: ""                    // icon of a second button at the right
    property color accent: Theme.accent
    signal used()
    signal moreUsed()

    height: TouchMode.on ? 56 : 44

    Rectangle {
        anchors.fill: parent
        color: over.hovered ? Theme.lighterBackground : "transparent"
        border.width: row.chosen ? 1 : 0; border.color: row.accent
    }
    Rectangle {
        id: art
        x: 4; anchors.verticalCenter: parent.verticalCenter
        width: parent.height - 8; height: width
        color: Theme.lighterBackground
        Text {
            anchors.centerIn: parent
            text: row.icon; color: row.on ? row.accent : Theme.muted
            font.family: Theme.font; font.pixelSize: 18
        }
        Image {
            anchors.fill: parent
            source: row.picture ? "file://" + row.picture : ""
            sourceSize: Qt.size(96, 0)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    Column {
        anchors { left: art.right; leftMargin: 12; right: side.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        Text {
            width: parent.width
            text: row.title; textFormat: Text.PlainText; elide: Text.ElideRight
            color: row.on ? row.accent : Theme.foreground
            font.family: Theme.font; font.pixelSize: 13; font.bold: row.on
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: row.sub; textFormat: Text.PlainText; elide: Text.ElideRight
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 11
        }
    }
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: p => { if (p.position.x < side.x) row.used() } }
    Item {
        id: side
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: row.more ? parent.height : row.on ? 28 : 0
        Text {
            anchors.centerIn: parent
            visible: row.on && (!row.more || !over.hovered && !row.chosen && !TouchMode.on)
            text: "󰕾"; color: row.accent
            font.family: Theme.font; font.pixelSize: 14
        }
        MediaButton {
            anchors.centerIn: parent
            visible: row.more !== "" && (over.hovered || row.chosen || TouchMode.on)
            size: parent.height - 8
            icon: row.more
            onUsed: row.moreUsed()
        }
    }
}

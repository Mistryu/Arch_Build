// The top of both pages: a shield in the colour of the state, where you are
// connected, one line of details, and the main button.
import QtQuick
import qs
import "../System"

Item {
    id: head
    property string icon: "󰦞"
    property color tint: Theme.muted
    property string title: ""
    property string detail: ""
    property string button: ""
    signal used()
    width: parent ? parent.width : 300
    height: 56

    Rectangle {
        id: badge
        width: 48; height: 48
        anchors.verticalCenter: parent.verticalCenter
        color: Qt.alpha(head.tint, 0.14)
        border.width: 1; border.color: Qt.alpha(head.tint, 0.6)
        Behavior on color { ColorAnimation { duration: 160 } }
        Text { anchors.centerIn: parent; text: head.icon; color: head.tint; font.family: Theme.font; font.pixelSize: 26 }
    }
    Column {
        anchors { left: badge.right; leftMargin: 14; right: go.visible ? go.left : parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 4
        Text {
            width: parent.width; elide: Text.ElideRight
            text: head.title; textFormat: Text.PlainText
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 17; font.bold: true
        }
        Text {
            width: parent.width; elide: Text.ElideRight
            text: head.detail; textFormat: Text.PlainText
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 11
        }
    }
    ListButton {
        id: go
        visible: head.button !== ""
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: head.button
        onUsed: head.used()
    }
}

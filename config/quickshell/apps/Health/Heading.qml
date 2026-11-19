// A section title of the health panel, with an optional note at the right.
import QtQuick
import qs

Item {
    property string text: ""
    property string note: ""
    width: parent ? parent.width : 300
    height: 22
    Text {
        anchors.bottom: parent.bottom
        text: parent.text
        color: Theme.accent
        font.family: Theme.font; font.pixelSize: 12; font.bold: true
    }
    Text {
        anchors { right: parent.right; bottom: parent.bottom }
        width: parent.width - 110
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: parent.note
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 11
    }
}

// A section title of the system panel, with an optional note at the right.
import QtQuick
import qs

Item {
    id: heading
    property string text: ""
    property string note: ""
    width: parent ? parent.width : 300
    height: 20
    Text {
        id: title
        anchors.bottom: parent.bottom
        text: heading.text
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 11; font.bold: true
    }
    Text {
        anchors { left: title.right; leftMargin: 12; right: parent.right; bottom: parent.bottom }
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: heading.note
        textFormat: Text.PlainText
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 11
    }
}

// A titled group of rows: heading, then a box with a thin border (the quick
// panel's Block look). Rows go inside as children.
// `live`: the rows here are switches of the moment (night light now, do not
// disturb, volume...) and work at once, without Apply; the heading says so.
import QtQuick
import qs

Column {
    id: sec
    property string title: ""
    property string note: ""
    property bool live: false
    default property alias items: rows.data

    width: parent ? parent.width : 0
    spacing: 6

    Row {
        visible: sec.title !== ""
        spacing: 12
        Text {
            text: sec.title
            color: Theme.accent
            font.family: Theme.font; font.pixelSize: 12; font.bold: true
            font.capitalization: Font.AllUppercase
        }
        Text {
            visible: sec.live
            anchors.baseline: parent.children[0].baseline
            text: "works at once, no Apply"
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 11
        }
    }
    Text {
        visible: sec.note !== ""
        width: parent.width
        text: sec.note
        wrapMode: Text.WordWrap
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 11
    }
    Rectangle {
        width: parent.width
        height: rows.height + 2
        color: Theme.darkerBackground
        border.width: 1; border.color: Theme.border
        Column { id: rows; x: 1; y: 1; width: parent.width - 2 }
    }
}

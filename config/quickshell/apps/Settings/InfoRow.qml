// Read-only: a name and its value. Enter copies the value to the clipboard.
import QtQuick
import qs

RowBase {
    id: row
    property string value: ""
    property color valueColor: Theme.darkForeground
    controlWidth: 0.62
    onActivated: if (value !== "") { Ctl.launch(["wl-copy", "--", value]); Ctl.say("Copied: " + value) }

    Text {
        anchors { right: parent.right; left: parent.left }
        y: 7
        horizontalAlignment: Text.AlignRight
        text: row.value
        wrapMode: Text.Wrap
        color: row.valueColor
        font.family: Theme.font; font.pixelSize: 12
    }
}

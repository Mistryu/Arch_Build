// A button: Enter / click runs `onActivated`. `value` is shown before the
// button (a state, a file name); `danger` paints the button red.
import QtQuick
import qs

RowBase {
    id: row
    property string button: "Open"
    property string value: ""
    property bool danger: false
    property bool busy: false

    Row {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 12
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, row.slotItem.width - btn.width - 12)
            text: row.value
            elide: Text.ElideMiddle
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 12
        }
        Btn {
            id: btn
            text: row.button
            danger: row.danger
            busy: row.busy
            onClicked: { Nav.current = row; row.activate() }
        }
    }
}

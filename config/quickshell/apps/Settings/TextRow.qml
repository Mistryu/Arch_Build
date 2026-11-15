// A line of text to type (a Wi-Fi password, a position in pixels). Enter /
// click starts typing; Enter takes the text (staged for `skey` if set, and
// `onCommitted`), Esc cancels.
import QtQuick
import qs

RowBase {
    id: row
    property string text: (skey !== "" && val !== undefined && val !== null) ? String(val) : ""
    property string placeholder: ""
    property bool password: false
    property var validator: null         // optional regular expression the text must match
    signal committed(string text)

    onActivated: { input.text = row.text; input.forceActiveFocus(); input.selectAll() }
    function startEditing() { activate() }

    Rectangle {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: Math.min(parent.width, 300); height: 30
        color: Theme.lighterBackground
        border.width: input.activeFocus ? 2 : 1
        border.color: input.activeFocus ? Theme.accent : Theme.border
        Text {
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: Text.AlignVCenter
            visible: !input.activeFocus
            text: row.text !== "" ? (row.password ? "••••••" : row.text) : row.placeholder
            elide: Text.ElideRight
            color: row.text !== "" ? Theme.foreground : Theme.muted
            font.family: Theme.font; font.pixelSize: 12
        }
        TextInput {
            id: input
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: TextInput.AlignVCenter
            visible: activeFocus
            echoMode: row.password ? TextInput.Password : TextInput.Normal
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 12
            clip: true
            function done() { focus = false; Nav.keysBack() }
            Keys.onReturnPressed: accept()
            Keys.onEnterPressed: accept()
            Keys.onEscapePressed: done()
            function accept() {
                if (row.validator && !row.validator.test(text)) { Ctl.say("Not a valid value: " + text, true); return }
                const t = text
                done()
                if (row.skey !== "") row.put(t)
                row.committed(t)
            }
        }
        MouseArea { anchors.fill: parent; enabled: !input.activeFocus; onClicked: { Nav.current = row; row.activate() } }
    }
}

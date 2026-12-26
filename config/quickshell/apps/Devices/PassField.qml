// The passphrase of an encrypted disk. What is typed stays in this field,
// leaves it once (send) and is cleared at the same moment.
import QtQuick
import qs
import "../System"

Rectangle {
    id: field
    property string error: ""
    signal send(string secret)
    signal cancel()

    function clear() { input.text = ""; input.shown = false; input.fresh = false }
    function begin() { clear(); input.forceActiveFocus() }
    function go() {
        const secret = input.text
        if (secret === "") return
        clear()
        send(secret)
    }

    height: TouchMode.on ? 44 : 34
    color: Theme.lighterBackground
    border.width: 1; border.color: error ? Theme.orange : Theme.accent
    Text {
        anchors { left: parent.left; leftMargin: 12; right: buttons.left; verticalCenter: parent.verticalCenter }
        visible: input.text === ""
        elide: Text.ElideRight
        text: field.error ? field.error + ". Try again" : "Passphrase"
        textFormat: Text.PlainText
        color: field.error ? Theme.orange : Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }
    TextInput {
        id: input
        property bool shown: false
        anchors { left: parent.left; leftMargin: 12; right: buttons.left; rightMargin: 8; top: parent.top; bottom: parent.bottom }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        echoMode: shown ? TextInput.Normal : TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        color: Theme.foreground
        selectionColor: Theme.selection; selectedTextColor: Theme.foreground
        font.family: Theme.font; font.pixelSize: 13
        // Shown, nothing can be marked, so nothing gets into the clipboard and its history.
        onShownChanged: deselect()
        onSelectedTextChanged: if (shown && selectedText !== "") deselect()
        property bool fresh: false                // a key was pressed here, not still held down from before
        Keys.onPressed: e => {
            if (e.isAutoRepeat && !fresh) { e.accepted = true; return }
            fresh = true
            e.accepted = true
            switch (e.key) {
            case Qt.Key_Return: case Qt.Key_Enter: if (!e.isAutoRepeat) field.go(); break
            case Qt.Key_Escape: field.cancel(); break
            case Qt.Key_Tab: shown = !shown; break
            default: e.accepted = shown && (e.matches(StandardKey.Copy) || e.matches(StandardKey.Cut))
            }
        }
    }
    Row {
        id: buttons
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        spacing: 4
        ListButton { height: field.height - 8; text: input.shown ? "󰈉" : "󰈈"; border.color: Theme.border; onUsed: input.shown = !input.shown }
        ListButton { height: field.height - 8; text: "Unlock"; onUsed: field.go() }
        ListButton { height: field.height - 8; text: "Cancel"; border.color: Theme.border; onUsed: field.cancel() }
    }
}

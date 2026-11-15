// A question over the settings window: title, text, a row of buttons.
// Used for "unapplied changes" and "keep these settings?".
//   buttons   [{ id, text, key (a letter that picks it), primary, danger }]
//   escapeId  the id that Esc picks
//   picked(id)
// Keys: h / l (← →, Tab) move, Enter / Space pick, Esc, or a button's letter.
import QtQuick
import qs

Rectangle {
    id: prompt
    property string title: ""
    property string text: ""
    property var buttons: []
    property string escapeId: ""
    property string startId: escapeId        // the button Enter picks at first
    property int sel: 0
    signal picked(string id)

    anchors.fill: parent
    color: "#aa000000"
    z: 100
    onVisibleChanged: if (visible) sel = Math.max(0, buttons.findIndex(b => b.id === startId))

    function key(k, text) {
        switch (k) {
        case Qt.Key_H: case Qt.Key_Left: case Qt.Key_Backtab: sel = Math.max(0, sel - 1); return true
        case Qt.Key_L: case Qt.Key_Right: case Qt.Key_Tab: sel = Math.min(buttons.length - 1, sel + 1); return true
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: picked(buttons[sel].id); return true
        case Qt.Key_Escape: picked(escapeId); return true
        }
        const b = buttons.find(b => b.key && b.key === (text || "").toLowerCase())
        if (b) picked(b.id)
        return true                      // a question is open: nothing else gets keys
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => w.accepted = true }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, Math.max(460, row.width + 56))
        height: col.height + 48
        color: Theme.background
        border.width: 1; border.color: Theme.border
        Rectangle { width: parent.width; height: 3; color: Theme.accent }

        Column {
            id: col
            x: 28; y: 26
            width: parent.width - 56
            spacing: 12
            Text {
                width: parent.width
                text: prompt.title
                wrapMode: Text.WordWrap
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 16; font.bold: true
            }
            Text {
                width: parent.width
                visible: prompt.text !== ""
                text: prompt.text
                wrapMode: Text.WordWrap
                lineHeight: 1.25
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 12
            }
            Item { width: 1; height: 4 }
            Row {
                id: row
                anchors.right: parent.right
                spacing: 10
                Repeater {
                    model: prompt.buttons
                    Btn {
                        required property var modelData
                        required property int index
                        text: modelData.text + (modelData.key ? "  (" + modelData.key + ")" : "")
                        primary: modelData.primary === true
                        danger: modelData.danger === true
                        selected: index === prompt.sel
                        onClicked: prompt.picked(modelData.id)
                    }
                }
            }
        }
    }
}

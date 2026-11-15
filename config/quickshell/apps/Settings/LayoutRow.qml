// One keyboard layout in the Input page's list. The first one is the
// primary layout. Reorder by dragging the handle (󰇝) up or down, or:
//   Enter / p   make this the primary layout      J / K   move down / up
//   x / Delete  remove
// The page does the work: it listens to makePrimary(), moveBy(d), remove().
import QtQuick
import qs

RowBase {
    id: row
    property int position: 0                 // 0 = primary
    property int count: 1
    property string name: ""                 // "Polish"
    property string code: ""                 // "pl" or "us:dvorak"
    signal makePrimary()
    signal moveBy(int d)
    signal remove()

    readonly property bool primary: position === 0
    label: (position + 1) + ".  " + name
    hint: code + (primary ? "  ·  primary: the layout at login; shortcuts follow it" : "")
    controlWidth: 0.55
    onActivated: if (!primary) makePrimary()
    keyHandler: (key, mods, text) => {
        const shift = mods & Qt.ShiftModifier
        if (key === Qt.Key_P) { if (!primary) makePrimary(); return true }
        if (key === Qt.Key_X || key === Qt.Key_Delete) { remove(); return true }
        if (shift && key === Qt.Key_J) { moveBy(1); return true }
        if (shift && key === Qt.Key_K) { moveBy(-1); return true }
        return false
    }

    // While dragged the row follows the pointer; on release it moves by as
    // many places as it was dragged over.
    property real dragY: 0
    z: grip.pressed ? 10 : 0
    transform: Translate { y: row.dragY }
    opacity: grip.pressed ? 0.85 : 1

    Row {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 8
        Text {
            visible: row.primary
            anchors.verticalCenter: parent.verticalCenter
            text: "󰄬 Primary"
            color: Theme.accent
            font.family: Theme.font; font.pixelSize: 12; font.bold: true
        }
        Btn { visible: !row.primary; text: "Set as primary"; onClicked: { Nav.current = row; row.makePrimary() } }
        Btn { text: "Remove"; enabled: row.count > 1; onClicked: { Nav.current = row; row.remove() } }
        Rectangle {
            width: 30; height: 30
            visible: row.count > 1
            color: grip.pressed || gripHover.hovered ? Theme.selection : "transparent"
            Text {
                anchors.centerIn: parent
                text: "󰇝"
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 16
            }
            HoverHandler { id: gripHover; cursorShape: Qt.SizeVerCursor }
            MouseArea {
                id: grip
                anchors.fill: parent
                property real startY: 0
                onPressed: m => { Nav.current = row; startY = mapToItem(null, m.x, m.y).y }
                onPositionChanged: m => { if (pressed) row.dragY = mapToItem(null, m.x, m.y).y - startY }
                onReleased: {
                    const d = Math.round(row.dragY / row.height)
                    row.dragY = 0
                    if (d !== 0) row.moveBy(d)
                }
                onCanceled: row.dragY = 0
            }
        }
    }
}

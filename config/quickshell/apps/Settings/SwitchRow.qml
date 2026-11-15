// On / off. With a `skey` it stages the key by itself; without, bind
// `checked` and handle `onToggled`. Enter / Space / click toggles; h = off,
// l = on. (A few Hyprland switches are numbers, 0 / 1: handled here.)
import QtQuick
import qs

RowBase {
    id: row
    property bool checked: typeof val === "number" ? val !== 0 : val === true
    signal toggled(bool on)
    adjustable: true

    function flip(on) {
        if (on === checked) return
        if (skey !== "") put(typeof val === "number" ? (on ? 1 : 0) : on)
        toggled(on)
    }
    onActivated: flip(!checked)
    onAdjusted: d => flip(d > 0)

    Rectangle {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 46; height: 22
        color: row.checked ? Theme.accent : Theme.lighterBackground
        border.width: 1; border.color: row.checked ? Theme.accent : Theme.border
        Rectangle {
            width: 18; height: 16; y: 3
            x: row.checked ? parent.width - width - 3 : 3
            color: row.checked ? Theme.background : Theme.muted
            Behavior on x { NumberAnimation { duration: 90 } }
        }
        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: { Nav.current = row; row.flip(!row.checked) } }
    }
    Text {
        anchors { right: parent.right; rightMargin: 58; verticalCenter: parent.verticalCenter }
        text: row.checked ? "on" : "off"
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 11
    }
}

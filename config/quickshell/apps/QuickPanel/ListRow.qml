// One line in a quick-panel list (a Wi-Fi network, a Bluetooth device, an
// audio output...): icon, text, a detail on the right. Click / Enter runs
// `onActivated`; `active` marks the current one (connected, in use).
import QtQuick
import qs

Rectangle {
    id: row

    property string icon: ""
    property string text: ""
    property string detail: ""
    property bool active: false
    property bool busy: false          // connecting...
    signal activated()

    readonly property bool kb: PanelFocus.current === row
    readonly property bool adjustable: false
    function activate() { activated() }

    height: 32
    color: hover.hovered ? Theme.selection : "transparent"
    border.width: kb ? 2 : 0
    border.color: Theme.foreground

    Component.onCompleted: PanelFocus.register(row)
    Component.onDestruction: PanelFocus.unregister(row)

    Text {
        id: ic
        x: 8; width: 26
        anchors.verticalCenter: parent.verticalCenter
        text: row.icon
        color: row.active ? Theme.accent : Theme.foreground
        font.family: Theme.font; font.pixelSize: 15
    }
    Text {
        anchors { left: ic.right; right: det.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: row.text
        elide: Text.ElideRight
        color: row.active ? Theme.accent : Theme.foreground
        font.family: Theme.font; font.pixelSize: 13; font.bold: row.active
    }
    Text {
        id: det
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: row.busy ? "…" : row.detail
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 11
    }

    HoverHandler { id: hover }
    MouseArea { anchors.fill: parent; onClicked: { PanelFocus.current = row; row.activated() } }
}

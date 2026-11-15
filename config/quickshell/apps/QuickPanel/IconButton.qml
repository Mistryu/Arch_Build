// A square icon button (header, tools row, media controls). Click / Enter
// runs `onActivated`; `tip` is shown under the panel's buttons row on hover
// and on keyboard focus.
import QtQuick
import qs

Rectangle {
    id: b

    property string icon: ""
    property string tip: ""
    property int size: 38
    property bool highlighted: false
    signal activated()

    readonly property bool kb: PanelFocus.current === b
    readonly property bool adjustable: false
    readonly property bool showTip: hover.hovered || kb
    function activate() { if (enabled) activated() }

    width: size; height: size
    color: highlighted ? Theme.accent : (hover.hovered ? Theme.selection : Theme.lighterBackground)
    border.width: kb ? 2 : 0
    border.color: Theme.foreground
    opacity: enabled ? 1 : 0.4

    Component.onCompleted: PanelFocus.register(b)
    Component.onDestruction: PanelFocus.unregister(b)

    Text {
        anchors.centerIn: parent
        text: b.icon
        color: b.highlighted ? Theme.background : Theme.foreground
        font.family: Theme.font; font.pixelSize: b.size * 0.45
    }
    HoverHandler { id: hover }
    MouseArea { anchors.fill: parent; onClicked: { PanelFocus.current = b; b.activate() } }
}

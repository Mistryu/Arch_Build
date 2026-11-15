// A push button in the desktop's look (square, thin border; the quick
// panel's tiles are the model). `primary` fills it with the accent colour,
// `danger` paints it red, `selected` shows the keyboard focus in a dialog.
import QtQuick
import qs

Rectangle {
    id: btn
    property string text: ""
    property bool primary: false
    property bool danger: false
    property bool selected: false
    property bool busy: false
    signal clicked()

    width: label.implicitWidth + 28
    height: 30
    opacity: enabled ? (busy ? 0.6 : 1) : 0.4
    color: primary ? (hover.hovered ? Qt.lighter(Theme.accent, 1.12) : Theme.accent)
                   : (hover.hovered ? Theme.selection : Theme.lighterBackground)
    border.width: selected ? 2 : 1
    border.color: selected ? Theme.foreground : primary ? Theme.accent : danger ? Theme.red : Theme.border

    Text {
        id: label
        anchors.centerIn: parent
        text: btn.busy ? "…" : btn.text
        color: btn.primary ? Theme.background : btn.danger ? Theme.red : Theme.foreground
        font.family: Theme.font; font.pixelSize: 12; font.bold: btn.primary
    }
    HoverHandler { id: hover; enabled: btn.enabled }
    MouseArea { anchors.fill: parent; enabled: btn.enabled; onClicked: btn.clicked() }
}

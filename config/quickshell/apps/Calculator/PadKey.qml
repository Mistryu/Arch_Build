// A button of the calculator's keypad: a quick tap with a finger or the mouse.
import QtQuick
import qs

Rectangle {
    id: key
    property string label: ""
    property bool sign: false                     // + - × ÷ and the like
    property bool main: false                     // "="
    signal used()
    color: tap.pressed ? Theme.selection : over.hovered ? Theme.lighterBackground : "transparent"
    border.width: 1; border.color: main ? Theme.accent : Theme.border
    Text {
        anchors.centerIn: parent
        text: key.label
        color: key.sign || key.main ? Theme.accent : Theme.foreground
        font.family: Theme.font; font.pixelSize: TouchMode.on ? 19 : 16; font.bold: key.main
    }
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: key.used() }
}

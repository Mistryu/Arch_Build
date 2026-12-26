// A small button in the system panel's lists (Wi-Fi, Bluetooth).
import QtQuick
import qs

Rectangle {
    id: button
    property string text: ""
    signal used()
    readonly property alias held: tap.pressed
    width: label.implicitWidth + 24; height: TouchMode.on ? 36 : 28
    color: over.hovered ? Theme.selection : Theme.lighterBackground
    border.width: 1; border.color: Theme.accent
    Text { id: label; anchors.centerIn: parent; text: button.text; color: Theme.foreground; font.family: Theme.font; font.pixelSize: 12 }
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: button.used() }
}

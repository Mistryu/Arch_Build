// A square icon button of the media card. Works on the press's release, with a
// finger as well as with the mouse (no long press); bigger in touch mode.
import QtQuick
import qs
import "colors.js" as Colors

Rectangle {
    id: b

    property string icon: ""
    property int size: TouchMode.on ? 48 : 36
    property bool on: false                     // shuffle, repeat, liked: active
    property bool primary: false                // play / pause: filled
    property color accent: Theme.accent
    property bool can: true                     // the player supports it
    signal used()

    width: size; height: size
    opacity: can ? 1 : 0.3
    color: primary ? (over.hovered && can ? Colors.mix(accent, Theme.foreground, 0.25) : accent)
         : over.hovered && can ? Qt.alpha(Theme.foreground, 0.15) : "transparent"
    scale: tap.pressed && can ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: 80 } }

    Text {
        anchors.centerIn: parent
        text: b.icon
        color: b.primary ? Colors.on(b.accent) : b.on ? b.accent : Theme.foreground
        font.family: Theme.font; font.pixelSize: b.size * 0.5
    }
    Rectangle {                                 // "active" must not hang on the colour alone
        visible: b.on && !b.primary
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
        width: 4; height: 4
        color: b.accent
    }
    HoverHandler { id: over; cursorShape: b.can ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler {
        id: tap
        enabled: b.can
        gesturePolicy: TapHandler.ReleaseWithinBounds
        longPressThreshold: 0
        onTapped: b.used()
    }
}

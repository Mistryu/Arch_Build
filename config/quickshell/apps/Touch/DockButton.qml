// One big button of the touch dock: icon with a small label under it.
// `hold`: has to be held (the fill shows how long), so a stray tap is harmless.
import QtQuick
import qs

Rectangle {
    id: b

    property string icon: ""
    property string label: ""
    property bool on: false
    property bool hold: false
    signal activated()

    width: 84; height: 52
    radius: 0
    color: on ? Theme.accent : tap.pressed ? Theme.selection : Theme.lighterBackground
    readonly property color ink: on ? Theme.background : Theme.foreground

    Rectangle {                                // how far the hold is
        id: fill
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        color: Theme.red
        opacity: 0.55
        width: 0
        NumberAnimation on width {
            id: grow
            running: false
            from: 0; to: b.width; duration: 700
            onFinished: { fill.width = 0; b.activated() }
        }
    }
    Column {
        anchors.centerIn: parent
        spacing: 1
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: b.icon; textFormat: Text.PlainText
            color: b.ink; font.family: Theme.font; font.pixelSize: 20
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: b.label; textFormat: Text.PlainText
            color: b.ink; font.family: Theme.font; font.pixelSize: 11
            // Upright the buttons are narrow: a long label gets smaller, not wider.
            width: b.width - 6; horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8
        }
    }
    TapHandler {
        id: tap
        gesturePolicy: TapHandler.DragThreshold    // moving on makes it a swipe, not a tap
        // A finger is never quite still: up to here it is a tap (Swipe.qml
        // starts at the same distance), however long it stays down.
        dragThreshold: 32
        longPressThreshold: 0
        onTapped: if (!b.hold) b.activated()
        onPressedChanged: {
            if (!b.hold) return
            if (pressed) grow.restart()
            else { grow.stop(); fill.width = 0 }
        }
    }
}

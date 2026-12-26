// "Yes" or "No" under the power menu's question.
import QtQuick
import qs

Rectangle {
    id: reply
    property string text: ""
    property bool sel: false                      // what Enter gives
    property bool asked: false                    // the question is there
    property bool early: false                    // it only just appeared
    signal used()

    color: sel ? Theme.selection : over.hovered ? Theme.lighterBackground : Theme.darkerBackground
    border.width: 1; border.color: sel ? Theme.accent : Theme.border
    Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: reply.sel }
    Text {
        anchors.centerIn: parent
        text: reply.text
        color: Theme.foreground
        font.family: Theme.font; font.pixelSize: 14
    }
    // Hovering doesn't choose: Enter stays on No until a key moves it.
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        property bool good: false                 // decided when the press begins, not when it ends
        enabled: reply.asked
        gesturePolicy: TapHandler.ReleaseWithinBounds
        longPressThreshold: 0
        onPressedChanged: if (pressed) good = !reply.early
        onTapped: if (good) reply.used()
    }
}

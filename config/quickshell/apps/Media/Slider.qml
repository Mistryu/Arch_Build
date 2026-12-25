// A bar to drag: the position in the song, the volume. `value` 0..1 comes from
// outside; `moved` is sent while dragging when `live`, else once at the end.
import QtQuick
import qs
import "colors.js" as Colors

Item {
    id: s

    property real value: 0
    property bool can: true
    property bool live: false
    property color accent: Theme.accent
    property bool dropped: false                // the song changed under the finger: this drag means nothing now
    readonly property bool dragging: area.pressed && !dropped
    function cancel() { dropped = true }
    property real at: 0                         // under the finger
    readonly property real shown: Math.max(0, Math.min(1, dragging ? at : value || 0))
    signal moved(real v)
    signal wheeled(int steps)

    height: TouchMode.on ? 40 : 22
    opacity: can ? 1 : 0.4

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: area.containsMouse || s.dragging || TouchMode.on ? 6 : 4
        color: Colors.mix(Theme.background, Theme.foreground, 0.25)
        Rectangle { height: parent.height; width: parent.width * s.shown; color: s.accent }
    }
    Rectangle {                                 // handle
        visible: s.can && (area.containsMouse || s.dragging || TouchMode.on)
        width: TouchMode.on ? 16 : 10; height: width + 4
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(parent.width - width, parent.width * s.shown - width / 2))
        color: Theme.foreground
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: s.can
        hoverEnabled: true
        preventStealing: true                   // the page around it may scroll
        cursorShape: Qt.PointingHandCursor
        function follow(x) { s.at = Math.max(0, Math.min(1, x / width)); if (s.live) s.moved(s.at) }
        onPressed: m => { s.dropped = false; follow(m.x) }
        onPositionChanged: m => { if (s.dragging) follow(m.x) }
        onReleased: if (!s.live && !s.dropped) s.moved(s.at)
        property int wheel: 0                   // touchpads send many small steps
        onWheel: w => {
            wheel += w.angleDelta.y
            while (Math.abs(wheel) >= 120) { s.wheeled(wheel > 0 ? 1 : -1); wheel -= wheel > 0 ? 120 : -120 }
        }
    }
}

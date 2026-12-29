// One processor core: its name, its load now, and the last minute as a filled line.
import QtQuick
import QtQuick.Shapes
import qs

Rectangle {
    id: tile
    required property var sys
    required property int core
    property real load: 0
    property string name: ""
    readonly property color tone: load >= 90 ? Theme.red : load >= 70 ? Theme.orange : Theme.accent
    height: 50
    color: Theme.darkerBackground
    border.width: 1; border.color: load >= 70 ? tone : Theme.border
    clip: true

    Shape {
        id: past
        anchors { fill: parent; margins: 1; topMargin: 23 }     // below the numbers
        preferredRendererType: Shape.CurveRenderer
        readonly property var line: (tile.sys.coresPast[tile.core] ?? []).map(p =>
            Qt.point(width * (1 - (tile.sys.now - p[0]) / 60), height - 1 - (height - 2) * Math.min(1, p[1] / 100)))
        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.alpha(tile.tone, 0.18)
            PathPolyline { path: past.line.length > 1 ? [Qt.point(past.line[0].x, past.height), ...past.line, Qt.point(past.line[past.line.length - 1].x, past.height)] : [] }
        }
        ShapePath {
            strokeColor: tile.tone
            strokeWidth: 1.5
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: past.line.length > 1 ? past.line : [] }
        }
    }
    Text {
        x: 8; y: 5
        text: tile.name
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 11
    }
    Text {
        anchors { right: parent.right; rightMargin: 8 }
        y: 4
        text: Math.round(tile.load) + " %"
        color: tile.load >= 70 ? tile.tone : Theme.foreground
        font.family: Theme.font; font.pixelSize: 12
    }
}

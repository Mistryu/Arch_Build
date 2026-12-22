// A ring chart. `slices`: [{ value, color }], drawn clockwise from the top.
// `selected` is thicker; pointing at a slice emits hoveredSlice(index).
import QtQuick
import QtQuick.Shapes
import qs

Item {
    id: donut
    property var slices: []
    property int selected: -1
    property real ring: 22
    property real grow: 0                       // 0..1, the opening animation
    signal hoveredSlice(int index)
    width: 180; height: width

    readonly property real total: slices.reduce((a, s) => a + s.value, 0)
    // Every slice stays visible: at least 3 degrees, taken from the others.
    readonly property var arcs: {
        if (total <= 0) return []
        const raw = slices.map(s => Math.max(3, 360 * s.value / total)), sum = raw.reduce((a, b) => a + b, 0)
        let at = -90
        return raw.map(r => { const a = { from: at, sweep: 360 * r / sum }; at += a.sweep; return a })
    }
    NumberAnimation on grow { from: 0; to: 1; duration: 450; easing.type: Easing.OutCubic }

    Repeater {
        model: donut.arcs.length
        Shape {
            id: slice
            required property int index
            readonly property var arc: donut.arcs[index] ?? ({ from: 0, sweep: 0 })
            readonly property bool sel: index === donut.selected
            readonly property real radius: donut.width / 2 - donut.ring / 2 - 4
            // A gap of 2 pixels between slices (none when there is only one).
            readonly property real gap: donut.arcs.length > 1 ? 2 / radius * 180 / Math.PI : 0
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: donut.selected < 0 || sel ? 1 : 0.8
            Behavior on opacity { NumberAnimation { duration: 120 } }
            ShapePath {
                strokeColor: donut.slices[slice.index]?.color ?? "transparent"
                strokeWidth: donut.ring + (slice.sel ? 6 : 0)
                Behavior on strokeWidth { NumberAnimation { duration: 120 } }
                fillColor: "transparent"
                capStyle: ShapePath.FlatCap
                PathAngleArc {
                    centerX: donut.width / 2; centerY: donut.height / 2
                    radiusX: slice.radius; radiusY: slice.radius
                    startAngle: -90 + (slice.arc.from + 90) * donut.grow + slice.gap / 2
                    sweepAngle: Math.max(0.5, slice.arc.sweep * donut.grow - slice.gap)
                }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onPositionChanged: m => {
            const dx = m.x - width / 2, dy = m.y - height / 2, r = Math.hypot(dx, dy)
            if (r > width / 2 || r < width / 2 - donut.ring - 12) return
            let a = Math.atan2(dy, dx) * 180 / Math.PI
            if (a < -90) a += 360
            const i = donut.arcs.findIndex(s => a >= s.from && a < s.from + s.sweep)
            if (i >= 0) donut.hoveredSlice(i)
        }
    }
}

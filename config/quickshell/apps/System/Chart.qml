// A line chart: one or two series over time, on one scale that starts at 0.
// Resting the mouse on it shows the values at that moment.
//   series   [{ name, color, points: [[x, y], ...] }], x ascending; null = a break in the line
//   gap      a longer pause than this between two points is left empty
import QtQuick
import QtQuick.Shapes
import qs

Item {
    id: chart
    property var series: []
    property real xMin: 0
    property real xMax: 1
    property real yMax: 100
    property real gap: Infinity
    property var formatY: v => String(Math.round(v))
    property var formatX: x => ""
    property var ticks: []                     // [{ x, text }] below the chart
    property bool legend: series.length > 1
    property string empty: ""                  // shown while there is nothing to draw
    readonly property real plotTop: legend ? 20 : 4
    readonly property real plotHeight: height - plotTop - (ticks.length ? 18 : 2)
    readonly property bool hasData: series.some(s => s.points.length > 1)
    width: parent ? parent.width : 300
    height: 90

    function px(x) { return width * (x - xMin) / Math.max(1e-9, xMax - xMin) }
    function py(y) { return plotTop + plotHeight * (1 - Math.min(1, Math.max(0, y / Math.max(1e-9, yMax)))) }
    // Points -> one list of pixels per uninterrupted piece.
    function pieces(points) {
        const out = []
        let piece = null, last = -Infinity
        for (const p of points) {
            if (p === null) { piece = null; continue }
            if (p[0] < xMin || p[0] > xMax) continue
            if (piece === null || p[0] - last > gap) { piece = []; out.push(piece) }
            piece.push(Qt.point(px(p[0]), py(p[1])))
            last = p[0]
        }
        return out.filter(q => q.length > 1)
    }
    function area(piece) {
        const base = plotTop + plotHeight
        return [Qt.point(piece[0].x, base), ...piece, Qt.point(piece[piece.length - 1].x, base)]
    }

    // Grid: the top, the middle and the base line; the scale is written at the top.
    Repeater {
        model: 3
        Rectangle {
            required property int index
            y: Math.round(chart.plotTop + chart.plotHeight * index / 2)
            width: chart.width; height: 1
            color: Theme.lighterBackground
        }
    }
    Repeater {
        model: chart.series
        Shape {
            id: shape
            required property var modelData
            readonly property var lines: chart.pieces(modelData.points)
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillColor: Qt.alpha(shape.modelData.color, 0.12)
                PathMultiline { paths: shape.lines.map(l => chart.area(l)) }
            }
            ShapePath {
                strokeColor: shape.modelData.color
                strokeWidth: 2
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathMultiline { paths: shape.lines }
            }
        }
    }
    Text {
        visible: chart.hasData && !hover.hovered
        anchors { right: parent.right }
        y: chart.plotTop + 3
        text: chart.formatY(chart.yMax)
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 10
    }
    Text {
        visible: !chart.hasData
        anchors.centerIn: parent
        text: chart.empty
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 12
    }
    Row {
        visible: chart.legend
        spacing: 16
        Repeater {
            model: chart.legend ? chart.series : []
            Row {
                required property var modelData
                spacing: 6
                Rectangle { width: 10; height: 3; color: parent.modelData.color; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: parent.modelData.name
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 11
                }
            }
        }
    }
    Repeater {
        model: chart.ticks
        Text {
            required property var modelData
            x: Math.max(0, Math.min(chart.width - width, chart.px(modelData.x) - width / 2))
            anchors.bottom: parent.bottom
            text: modelData.text
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 10
        }
    }

    // ---- The moment under the mouse ----
    HoverHandler { id: hover }
    readonly property real at: xMin + (xMax - xMin) * hover.point.position.x / Math.max(1, width)
    function nearest(points, x) {
        let best = null
        for (const p of points)
            if (p && p[0] >= xMin && p[0] <= xMax && (!best || Math.abs(p[0] - x) < Math.abs(best[0] - x))) best = p
        return best
    }
    // The point closest to the mouse decides the moment; every series that has a value there is listed.
    readonly property var moment: {
        if (!hover.hovered || !hasData) return null
        const near = series.map(s => nearest(s.points, at)).filter(p => p)
        if (!near.length) return null
        const x = near.reduce((a, b) => Math.abs(a[0] - at) <= Math.abs(b[0] - at) ? a : b)[0]
        const rows = series.map(s => ({ name: s.name, color: s.color, p: s.points.find(p => p && p[0] === x) })).filter(r => r.p)
        return { x: x, rows: rows }
    }
    Rectangle {
        visible: !!chart.moment
        x: chart.moment ? Math.round(chart.px(chart.moment.x)) : 0
        y: chart.plotTop
        width: 1; height: chart.plotHeight
        color: Theme.muted
    }
    Rectangle {
        visible: !!chart.moment
        x: chart.moment ? Math.max(0, Math.min(chart.width - width, chart.px(chart.moment.x) + (chart.px(chart.moment.x) > chart.width / 2 ? -width - 8 : 8))) : 0
        y: chart.plotTop + 2
        width: tip.width + 16; height: tip.height + 10
        color: Theme.darkerBackground
        border.width: 1; border.color: Theme.border
        Text {
            id: tip
            x: 8; y: 5
            text: !chart.moment ? "" : [chart.formatX(chart.moment.x)]
                .concat(chart.moment.rows.map(r => (chart.series.length > 1 ? r.name + " " : "") + chart.formatY(r.p[1])))
                .filter(t => t).join("\n")
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 11
        }
    }
}

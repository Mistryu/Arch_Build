// A number on a slider. Drag / click the bar, or h / l (← →) when focused.
// The wheel changes it only after a click on the row, until the pointer
// leaves it; otherwise it scrolls the page, so passing over a slider never
// changes a setting. With a `skey` it stages the key by itself (applied with the
// window's Apply); `onMoved` reports changes.
//   from, to, step   range and the size of one key / wheel step
//   unit             text after the number ("px", " s")
//   format           optional function(v) -> text (e.g. seconds as "5 min")
import QtQuick
import qs

RowBase {
    id: row
    property real from: 0
    property real to: 100
    property real step: 1
    property string unit: ""
    property var format: null
    property real value: (typeof val === "number") ? val : from
    signal moved(real v)
    adjustable: true

    function snap(v) {
        v = Math.round(v / step) * step
        return Math.max(from, Math.min(to, Number(v.toFixed(4))))
    }
    function change(v) {
        v = snap(v)
        if (v === value) return
        if (skey !== "") put(v); else value = v
        moved(v)
    }
    onAdjusted: d => change(value + d * step)

    // The wheel is this slider's: clicked, and the pointer never left since.
    property bool wheelOn: false
    onActivated: wheelOn = hovered
    onHoveredChanged: if (!hovered) wheelOn = false
    onKbChanged: if (!kb) wheelOn = false

    Item {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 30
        Rectangle {
            id: track
            anchors { left: parent.left; right: num.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
            height: 6
            color: Theme.lighterBackground
            Rectangle {
                id: fill
                height: parent.height
                width: parent.width * Math.max(0, Math.min(1, (row.value - row.from) / (row.to - row.from)))
                color: Theme.accent
            }
            Rectangle {                              // handle: accent while the wheel moves it
                width: 12; height: 16
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, fill.width - width / 2))
                color: row.wheelOn ? Theme.accent : Theme.foreground
            }
            MouseArea {
                anchors.fill: parent; anchors.margins: -10
                function at(x) { row.change(row.from + Math.max(0, Math.min(1, (x - 10) / track.width)) * (row.to - row.from)) }
                property int wheel: 0                 // touchpads send many small steps: 120 = one notch
                onPressed: m => { Nav.current = row; row.wheelOn = true; wheel = 0; at(m.x) }
                onPositionChanged: m => { if (pressed) at(m.x) }
                onWheel: w => {
                    if (!row.wheelOn) { w.accepted = false; return }      // the page scrolls
                    wheel += w.angleDelta.y
                    const n = Math.trunc(wheel / 120)
                    wheel -= n * 120
                    if (n) row.change(row.value + n * row.step)
                }
            }
        }
        Text {
            id: num
            width: 84
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            horizontalAlignment: Text.AlignRight
            text: row.format ? row.format(row.value) : (Number(row.value.toFixed(3)) + row.unit)
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 12
        }
    }
}

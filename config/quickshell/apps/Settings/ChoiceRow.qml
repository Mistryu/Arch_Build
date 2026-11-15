// One of a few options, shown side by side as one segmented bar (the chosen
// one filled with the accent colour). Click one, or h / l (← →) / Enter to
// move through them. options: [{ value, text }] or plain strings.
// More than a handful of options, or long names: use PickRow (a list).
import QtQuick
import qs

RowBase {
    id: row
    property var options: []
    property var current: val
    signal chosen(var value)
    adjustable: true

    readonly property var opts: options.map(o => (typeof o === "object" && o !== null) ? o : ({ value: o, text: String(o) }))
    readonly property int index: opts.findIndex(o => o.value === current)
    function choose(v) {
        if (v === current) return
        if (skey !== "") put(v)
        chosen(v)
    }
    onAdjusted: d => {
        if (!opts.length) return
        const i = Math.max(0, Math.min(opts.length - 1, (index < 0 ? 0 : index + d)))
        choose(opts[i].value)
    }
    onActivated: if (opts.length) choose(opts[(index + 1) % opts.length].value)

    Rectangle {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: bar.width + 2; height: 30
        color: Theme.lighterBackground
        border.width: 1; border.color: Theme.border
        Row {
            id: bar
            x: 1; y: 1
            Repeater {
                model: row.opts
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool on: index === row.index
                    width: Math.max(58, t.implicitWidth + 24); height: 28
                    color: on ? Theme.accent : (h.hovered ? Theme.selection : "transparent")
                    // A thin line between two unchosen neighbours.
                    Rectangle {
                        visible: parent.index > 0 && !parent.on && parent.index - 1 !== row.index
                        width: 1; height: 14; y: 7
                        color: Theme.border
                    }
                    Text {
                        id: t
                        anchors.centerIn: parent
                        text: modelData.text
                        color: parent.on ? Theme.background : Theme.foreground
                        font.family: Theme.font; font.pixelSize: 12; font.bold: parent.on
                    }
                    HoverHandler { id: h }
                    MouseArea { anchors.fill: parent; onClicked: { Nav.current = row; row.choose(modelData.value) } }
                }
            }
        }
    }
}

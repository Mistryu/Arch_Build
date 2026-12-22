// Memory: how much programs use, what the rest does, swap, top programs.
import QtQuick
import qs

Column {
    id: page
    required property var sys
    readonly property var m: sys.d ? sys.d.mem : null
    property var pressure: null
    onMChanged: if (m && m.pressure !== undefined) pressure = m.pressure
    readonly property real used: m && m.total ? m.used / m.total : 0
    readonly property string keys: "j k choose   x end (X force)   b btop"
    spacing: 14
    function handle(key) { return programs.handle(key) }

    Hero {
        value: page.m ? String(Math.round(100 * page.used)) : "–"
        unit: "%"
        line1: page.m ? page.sys.size(page.m.used) + " of " + page.sys.size(page.m.total) + " used" : ""
        line2: page.m ? page.sys.size(page.m.total - page.m.used) + " available" : ""
    }

    // One bar for all of the memory: programs, cache (given back as soon as a
    // program needs it, so it counts as available), free.
    Column {
        width: parent.width
        spacing: 8
        Rectangle {
            width: parent.width; height: 16
            color: Theme.lighterBackground
            Rectangle {
                id: usedBar
                height: parent.height
                width: parent.width * page.used
                color: page.used >= 0.92 ? Theme.red : page.used >= 0.8 ? Theme.orange : Theme.accent
                Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
            }
            Rectangle {
                x: usedBar.width + 2
                height: parent.height
                width: page.m ? Math.max(0, parent.width * page.m.cache / page.m.total - 2) : 0
                color: Theme.muted
                Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
            }
        }
        Row {
            spacing: 18
            Repeater {
                model: [["Programs", "used", usedBar.color], ["Cache", "cache", Theme.muted], ["Free", "free", Theme.lighterBackground]]
                Row {
                    required property var modelData
                    spacing: 6
                    Rectangle { width: 9; height: 9; color: parent.modelData[2]; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: parent.modelData[0] + (page.m ? "  " + page.sys.size(page.m[parent.modelData[1]]) : "")
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                }
            }
        }
    }

    Column {
        width: parent.width
        spacing: 6
        Heading { text: "Last minute" }
        Chart {
            height: 60
            series: [{ name: "Used", color: Theme.accent, points: page.sys.memPast }]
            xMin: page.sys.now - 60; xMax: page.sys.now
            formatY: v => Math.round(v) + " %"
            formatX: x => Math.round(page.sys.now - x) + " s ago"
        }
    }

    Stats {
        items: [
            { label: "Swap (on disk)", value: !page.m || !page.m.swap_total ? "none"
                : page.m.swap_used < 1048576 ? "not used" : page.sys.size(page.m.swap_used) + " of " + page.sys.size(page.m.swap_total) },
            { label: "Memory shortage", value: page.pressure === null ? "" : page.pressure < 1 ? "none"
                : "programs wait " + Math.round(page.pressure) + " %", color: page.pressure >= 10 ? Theme.red : page.pressure >= 1 ? Theme.orange : Theme.foreground }
        ]
    }

    Column {
        width: parent.width
        spacing: 4
        Heading { text: "Top programs"; note: page.sys.d && page.sys.d.programs ? page.sys.d.programs.count + " processes in total" : "" }
        Programs { id: programs; sys: page.sys; by: "mem" }
    }
}

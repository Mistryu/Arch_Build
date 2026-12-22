// CPU: total load, every core as a moving bar, the last minute, top programs.
import QtQuick
import qs

Column {
    id: page
    required property var sys
    readonly property var c: sys.d ? sys.d.cpu : null
    readonly property var cores: c ? c.cores : []
    // The page's own details come only while it is shown.
    property var info: ({})
    onCChanged: if (c && c.model !== undefined) info = c
    readonly property bool hybrid: (info.fast ?? []).length > 0
    readonly property string keys: "j k choose   x end (X force)   b btop"
    spacing: 14
    function handle(key) { return programs.handle(key) }

    Hero {
        value: page.c ? String(Math.round(page.c.total)) : "–"
        unit: "%"
        line1: page.info.model ?? ""
        line2: page.info.uptime !== undefined ? "running for " + page.sys.span(page.info.uptime) : ""
    }

    // One bar per core; fast (P) and efficient (E) cores are named below.
    Item {
        width: parent.width
        height: page.cores.length > 16 ? 70 : 88
        Row {
            id: bars
            readonly property real gap: page.cores.length > 16 ? 3 : 8
            width: parent.width; height: parent.height - 18
            spacing: gap
            Repeater {
                model: page.cores.length
                Rectangle {
                    id: core
                    required property int index
                    readonly property real load: page.cores[index] ?? 0
                    width: (bars.width - bars.gap * (page.cores.length - 1)) / Math.max(1, page.cores.length)
                    height: bars.height
                    color: Theme.lighterBackground
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(2, parent.height * Math.min(1, core.load / 100))
                        // Slightly longer than a second: the bars never stop moving between readings.
                        Behavior on height { SmoothedAnimation { duration: 1100; velocity: -1 } }
                        color: core.load >= 90 ? Theme.red : core.load >= 70 ? Theme.orange : Theme.accent
                        Behavior on color { ColorAnimation { duration: 400 } }
                    }
                    Text {
                        visible: core.width >= 28
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 4 }
                        text: Math.round(core.load)
                        color: core.load > 78 ? Theme.background : Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                    Text {
                        visible: core.width >= 18
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 4 }
                        text: !page.hybrid ? core.index + 1
                            : page.info.fast.includes(core.index) ? "P" + (page.info.fast.indexOf(core.index) + 1)
                            : "E" + (page.info.eco.indexOf(core.index) + 1)
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 10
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
            height: 70
            series: [{ name: "CPU", color: Theme.accent, points: page.sys.cpuPast }]
            xMin: page.sys.now - 60; xMax: page.sys.now
            formatY: v => Math.round(v) + " %"
            formatX: x => Math.round(page.sys.now - x) + " s ago"
        }
    }

    Stats {
        items: [
            { label: "Temperature", value: page.info.temp ? page.info.temp + " °C" : "",
              color: page.info.temp >= 95 ? Theme.red : page.info.temp >= 85 ? Theme.orange : Theme.foreground },
            { label: "Fastest core", value: page.info.ghz ? page.info.ghz.toFixed(1) + " GHz" : "" },
            { label: "Fan", value: page.info.fan === 0 ? "off" : page.info.fan ? page.info.fan + " rpm" : "" },
            { label: "Load (1 min)", value: page.info.load ? page.info.load[0].toFixed(1) + " of " + page.cores.length : "" },
            { label: "GPU", value: page.info.gpu ? page.info.gpu.busy + " %" : "" }
        ]
    }

    Column {
        width: parent.width
        spacing: 4
        Heading { text: "Top programs"; note: "share of the whole CPU" }
        Programs { id: programs; sys: page.sys; by: "cpu" }
    }
}

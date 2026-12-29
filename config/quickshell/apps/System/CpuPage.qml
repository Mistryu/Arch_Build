// CPU: total load, every core with its last minute, the last minute, top programs.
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
    readonly property bool hybrid: (info.fast ?? []).length > 0 && info.fast.length + info.eco.length === cores.length
    readonly property int count: cores.length      // only a change of this makes new tiles
    readonly property var groups: hybrid
        ? [{ name: "Performance cores", letter: "P", ids: info.fast }, { name: "Efficient cores", letter: "E", ids: info.eco }]
        : [{ name: "Cores", letter: "", ids: Array.from({ length: count }, (_, i) => i) }]
    readonly property string keys: "j k choose   x end (X force)   b btop"
    spacing: 14
    function handle(key) { return programs.handle(key) }

    Hero {
        value: page.c ? String(Math.round(page.c.total)) : "–"
        unit: "%"
        line1: page.info.model ?? ""
        line2: page.info.uptime !== undefined ? "running for " + page.sys.span(page.info.uptime) : ""
    }

    // Every core as a small tile with its last minute: the fast (P) ones on the
    // left, the efficient (E) ones on the right. One kind of cores: all together.
    Row {
        width: parent.width
        spacing: 24
        Repeater {
            model: page.groups
            Column {
                id: group
                required property var modelData
                readonly property var ids: modelData.ids
                // Two in a row each side; more when there are many.
                readonly property int columns: Math.max(1, Math.min(8 / page.groups.length, Math.ceil(ids.length / (ids.length > 8 ? 4 : 2))))
                width: (page.width - 24 * (page.groups.length - 1)) / page.groups.length
                spacing: 6
                Heading { text: group.modelData.name }
                Grid {
                    columns: group.columns
                    spacing: 8
                    Repeater {
                        model: group.ids
                        CoreTile {
                            required property int modelData
                            required property int index
                            sys: page.sys
                            core: modelData
                            load: page.cores[modelData] ?? 0
                            name: group.modelData.letter + (index + 1)
                            width: (group.width - 8 * (group.columns - 1)) / group.columns
                        }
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

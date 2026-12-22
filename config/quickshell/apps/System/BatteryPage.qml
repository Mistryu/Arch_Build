// Battery: charge, power in or out, time left, wear, and the past day or week
// (UPower's own records, kept even while this panel is closed).
import QtQuick
import Quickshell.Services.UPower
import qs

Column {
    id: page
    required property var sys
    property var b: ({})
    readonly property var live: sys.d ? sys.d.battery : null
    onLiveChanged: if (live) b = live
    readonly property bool charging: b.status === "Charging"
    readonly property bool draining: b.status === "Discharging"
    property string range: "day"
    readonly property real span: range === "day" ? 86400 : 7 * 86400
    readonly property var past: (sys.batteryPast ?? {})[range] ?? ({ charge: [], rate: [] })
    readonly property real end: Math.max(sys.now, 1)
    readonly property string keys: "t day / week   p power settings"
    spacing: 14
    function handle(key) {
        if (key === "t") { range = range === "day" ? "week" : "day"; return true }
        if (key === "p") { sys.launch(["qs", "ipc", "call", "settings", "page", "power"], true); return true }
        return false
    }

    // The same estimate as the bar's (UPower averages the last minutes).
    readonly property var dev: UPower.displayDevice
    readonly property string timeLeft: charging && dev.timeToFull > 0 ? "full in " + sys.span(dev.timeToFull)
        : draining && dev.timeToEmpty > 0 ? sys.span(dev.timeToEmpty) + " left" : ""

    // [t, value, charging?] -> the two lines. The point where the state changes
    // belongs to both, so there is no hole between them.
    function split(points, wanted) {
        const out = []
        for (let i = 0; i < points.length; i++) {
            const p = points[i], before = points[i - 1]
            if (p[2] === wanted || (before && before[2] === wanted)) out.push([p[0], p[1]])
            else if (out.length && out[out.length - 1] !== null) out.push(null)
        }
        return out
    }
    function lines(points) {
        return [{ name: "On battery", color: Theme.accent, points: split(points, false) },
                { name: "Charging", color: Theme.green, points: split(points, true) }]
    }
    readonly property var ticks: {
        const out = [], step = range === "day" ? 6 * 3600 : 86400
        const d = new Date(end * 1000)
        d.setMinutes(0, 0, 0)
        d.setHours(range === "day" ? d.getHours() - d.getHours() % 6 : 0)
        for (let t = d.getTime() / 1000; t > end - span; t -= step)
            out.push({ x: t, text: Qt.formatDateTime(new Date(t * 1000), range === "day" ? "HH:mm" : "ddd") })
        return out
    }
    function moment(x) { return Qt.formatDateTime(new Date(x * 1000), range === "day" ? "HH:mm" : "ddd HH:mm") }

    Hero {
        value: page.b.percent !== undefined ? String(page.b.percent) : "–"
        unit: "%"
        line1: page.charging ? "Charging" : page.draining ? "On battery" : page.b.status === "Full" ? "Full"
             : page.b.plugged ? "Plugged in, not charging" : (page.b.status ?? "")
        line1Color: page.charging ? Theme.green : Theme.foreground
        line2: page.timeLeft
    }
    Rectangle {
        width: parent.width; height: 12
        color: Theme.lighterBackground
        Rectangle {
            height: parent.height
            width: parent.width * (page.b.percent ?? 0) / 100
            color: page.charging ? Theme.green : page.b.percent <= 10 ? Theme.red : page.b.percent <= 20 ? Theme.orange : Theme.accent
            Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        }
    }

    Stats {
        items: [
            { label: page.charging ? "Charging with" : "Using now", value: page.b.watts !== undefined ? page.b.watts.toFixed(1) + " W" : "",
              color: page.charging ? Theme.green : Theme.foreground },
            { label: page.charging ? "Gains per hour" : "Loses per hour", value: (page.charging || page.draining) && page.b.full ? (100 * page.b.watts / page.b.full).toFixed(0) + " %" : "" },
            { label: "Energy left", value: page.b.now !== undefined ? page.b.now + " / " + page.b.full + " Wh" : "" }
        ]
    }

    Column {
        width: parent.width
        spacing: 6
        Item {
            width: parent.width; height: 20
            Heading { text: "Charge history"; width: 200 }
            Row {
                anchors { right: parent.right; bottom: parent.bottom }
                spacing: 4
                Repeater {
                    model: [["day", "24 hours"], ["week", "7 days"]]
                    Rectangle {
                        required property var modelData
                        readonly property bool on: page.range === modelData[0]
                        width: rangeText.width + 14; height: 20
                        color: on ? Theme.selection : "transparent"
                        Text {
                            id: rangeText
                            anchors.centerIn: parent
                            text: parent.modelData[1]
                            color: parent.on ? Theme.foreground : Theme.muted
                            font.family: Theme.font; font.pixelSize: 11
                        }
                        TapHandler { onTapped: page.range = parent.modelData[0] }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
        }
        Chart {
            height: 130
            series: page.lines(page.past.charge)
            xMin: page.end - page.span; xMax: page.end
            ticks: page.ticks
            formatY: v => Math.round(v) + " %"
            formatX: page.moment
            empty: "Nothing recorded yet"
        }
        Heading { text: "Power"; note: "watts in or out" }
        Chart {
            height: 74
            legend: false
            series: page.lines(page.past.rate)
            xMin: page.end - page.span; xMax: page.end
            // Off or asleep: no line instead of a made-up one.
            gap: page.range === "day" ? 1200 : 7200
            yMax: Math.max(10, 5 * Math.ceil(Math.max(0, ...page.past.rate.filter(p => p[0] > page.end - page.span).map(p => p[1])) / 5))
            formatY: v => v.toFixed(v < 10 ? 1 : 0) + " W"
            formatX: page.moment
            empty: "Nothing recorded yet"
        }
    }

    Stats {
        items: [
            { label: "Battery health", value: page.b.health !== undefined ? page.b.health + " % of new" : "",
              color: page.b.health < 70 ? Theme.orange : Theme.foreground },
            { label: "Charge cycles", value: page.b.cycles ? String(page.b.cycles) : "" },
            { label: "Stops charging at", value: page.b.limit && page.b.limit < 100 ? page.b.limit + " %" : "" },
            { label: "Voltage", value: page.b.volt ? page.b.volt.toFixed(1) + " V" : "" }
        ]
    }
}

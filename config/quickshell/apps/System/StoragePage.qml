// Storage: how full the disk is and what fills it, as a ring. The scan
// (`system-data storage`) runs when the page opens and the last one is old, or with r.
import QtQuick
import qs

Column {
    id: page
    required property var sys
    property var s: ({ disks: [] })
    readonly property var live: sys.d ? sys.d.storage : null
    onLiveChanged: if (live) s = live
    readonly property var disk: s.disks[0] ?? null
    readonly property var groups: sys.scan ? sys.scan.groups : []
    // Fixed colours, not the theme's: checked to stay apart for colour-blind
    // eyes on dark and light backgrounds, which theme colours often do not.
    // Every group keeps its colour; the ring keeps this order.
    readonly property var colours: Theme.mode === "light"
        ? ({ swap: "#257de0", system: "#f47230", packages: "#00b894", files: "#f2a600", data: "#ee7fac", cache: "#008a17" })
        : ({ swap: "#338ced", system: "#e76624", packages: "#00a888", files: "#d28e05", data: "#e24d8b", cache: "#0aac23" })
    function colour(id) { return colours[id] ?? Theme.muted }
    readonly property real total: groups.reduce((a, g) => a + g.size, 0)
    readonly property var bySize: groups.map((g, i) => i).sort((a, b) => groups[b].size - groups[a].size)
    property int row: 0                         // in the list, biggest first
    readonly property int ringIndex: bySize[row] ?? -1
    readonly property var chosen: groups[ringIndex] ?? null
    readonly property string keys: "j k choose   r scan again   f files"
    spacing: 14
    function handle(key) {
        switch (key) {
        case "j": row = Math.min(groups.length - 1, row + 1); break
        case "k": row = Math.max(0, row - 1); break
        case "g": row = 0; break
        case "G": row = Math.max(0, groups.length - 1); break
        case "r": sys.startScan(); break
        case "f": sys.launch(["dolphin"]); break
        default: return false
        }
        return true
    }

    Hero {
        value: page.disk ? String(Math.round(100 * page.disk.used / page.disk.total)) : "–"
        unit: "%"
        line1: page.disk ? page.sys.size(page.disk.used) + " of " + page.sys.size(page.disk.total) + " used" : ""
        line2: page.disk ? page.sys.size(page.disk.free) + " free" : ""
    }
    Rectangle {
        width: parent.width; height: 12
        color: Theme.lighterBackground
        Rectangle {
            readonly property real share: page.disk ? page.disk.used / page.disk.total : 0
            height: parent.height
            width: parent.width * share
            color: share >= 0.92 ? Theme.red : share >= 0.8 ? Theme.orange : Theme.accent
        }
    }

    Heading {
        text: "What uses the space"
        note: page.sys.scanning ? "scanning…" : page.sys.scan ? "scanned " + page.sys.when(page.sys.scan.at) : ""
    }
    Row {
        width: parent.width
        spacing: 20
        Item {
            width: 176; height: 176
            Donut {
                anchors.fill: parent
                slices: page.groups.map(g => ({ value: g.size, color: page.colour(g.id) }))
                selected: page.ringIndex
                onHoveredSlice: i => page.row = page.bySize.indexOf(i)
            }
            Column {
                anchors.centerIn: parent
                spacing: 2
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: page.chosen ? Math.round(100 * page.chosen.size / page.total) + " %" : page.sys.scanning ? "…" : ""
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 22; font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: page.chosen ? page.sys.size(page.chosen.size) : ""
                    color: Qt.alpha(Theme.darkForeground, 0.75)
                    font.family: Theme.font; font.pixelSize: 12
                }
            }
        }
        Column {
            width: parent.width - 196
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: page.bySize.length
                Rectangle {
                    id: entry
                    required property int index
                    readonly property var g: page.groups[page.bySize[index]] ?? ({ name: "", size: 0, id: "" })
                    width: parent.width; height: 25
                    color: index === page.row ? Theme.selection : "transparent"
                    Rectangle {
                        x: 8; width: 10; height: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: page.colour(entry.g.id)
                    }
                    Text {
                        x: 28
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.g.name
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    Text {
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        text: page.sys.size(entry.g.size)
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    HoverHandler { onHoveredChanged: if (hovered) page.row = entry.index }
                }
            }
        }
    }

    // ---- The chosen group: a sentence, and the biggest things in it ----
    Column {
        width: parent.width
        height: 104                             // always the same, so the card does not jump
        spacing: 4
        Heading { text: page.chosen ? page.chosen.name : "" }
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: page.chosen ? page.chosen.note : ""
            color: Qt.alpha(Theme.darkForeground, 0.75)
            font.family: Theme.font; font.pixelSize: 11
        }
        Grid {
            columns: 2
            columnSpacing: 20
            rowSpacing: 4
            topPadding: 4
            Repeater {
                model: page.chosen ? page.chosen.top : []
                Item {
                    required property var modelData
                    width: (page.width - 20) / 2; height: 18
                    Text {
                        width: parent.width - 80
                        elide: Text.ElideRight
                        text: parent.modelData.name
                        textFormat: Text.PlainText
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    Text {
                        anchors.right: parent.right
                        text: page.sys.size(parent.modelData.size)
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                }
            }
        }
    }

    // Other disks (USB sticks, a second drive).
    Repeater {
        model: page.s.disks.slice(1)
        Meter {
            required property var modelData
            label: modelData.mount
            labelWidth: 150; valueWidth: 160
            warn: 80; bad: 92
            share: 100 * modelData.used / modelData.total
            value: page.sys.size(modelData.free) + " free of " + page.sys.size(modelData.total)
        }
    }
    Text {
        width: parent.width
        elide: Text.ElideRight
        text: "Sizes before compression" + (page.s.temp ? "   ·   SSD " + page.s.temp + " °C" : "")
        color: Qt.alpha(Theme.darkForeground, 0.75)
        font.family: Theme.font; font.pixelSize: 11
    }
}

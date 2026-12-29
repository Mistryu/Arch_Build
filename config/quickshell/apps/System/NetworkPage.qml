// Network: what goes through now, how good the connection is, a speed test.
// Response time: a ping every 2 s to the router and to 1.1.1.1 (Cloudflare),
// only while this page is shown. e: the Wi-Fi networks (WifiList.qml). The speed test (speed.cloudflare.com) runs
// only when asked for: s, or the button.
import QtQuick
import Quickshell.Networking
import qs

Column {
    id: page
    required property var sys
    property var n: ({})
    readonly property var live: sys.d ? sys.d.net : null
    onLiveChanged: if (live && live.iface !== undefined) n = live
    readonly property var info: n.info ?? ({})
    readonly property bool online: !!n.iface
    readonly property var speed: sys.speed
    readonly property bool testing: sys.testing
    // Not connected to anything: the list of networks is what is needed.
    readonly property bool offline: Networking.devices.values.every(d => !d.connected)
                                    && Networking.devices.values.some(d => d.type === DeviceType.Wifi)
    property bool details: false                 // offline, but "Back" was chosen
    readonly property bool choosing: sys.wifiList || (offline && !details)
    onOfflineChanged: details = false
    spacing: 14
    readonly property string keys: choosing && wifi.item ? wifi.item.keys
        : (testing ? "s stop test" : "s speed test") + "   e Wi-Fi networks"
    function back() { sys.wifiList = false; details = true; sys.takeKeys() }
    function handle(key) {
        if (choosing && wifi.item) {
            if (wifi.item.handle(key)) return true
            // Esc: back to the details; when offline there is nothing to go back to.
            if (key === "esc" && !offline) { back(); return true }
            return false
        }
        if (key === "s") { sys.toggleSpeedTest(); return true }
        if (key === "e") { details = false; sys.wifiList = true; return true }
        return false
    }
    function ms(p) { return !p || p.loss === null ? "…" : p.avg === null ? "no answer" : Math.round(p.avg) + " ms" }

    Loader {
        id: wifi
        width: parent.width
        active: page.choosing
        visible: active
        sourceComponent: WifiList { sys: page.sys; onBack: page.back() }
    }
    Column {
        visible: !page.choosing
        width: parent.width
        spacing: page.spacing
        Item {
            width: parent.width; height: 46
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * 0.5
                spacing: 4
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: page.online ? (page.info.name ?? page.n.iface) : page.sys.d ? "Not connected" : "…"
                    textFormat: Text.PlainText                // a network's name is chosen by others
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 17; font.bold: true
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: !page.online ? "" : page.info.wifi === false ? "Cable" + (page.info.link ? "  ·  " + page.info.link + " Mbit/s" : "")
                        : [page.info.band, page.info.signal ? "signal " + page.info.signal + " %" : "", page.info.security].filter(t => t).join("  ·  ")
                    color: Qt.alpha(Theme.darkForeground, 0.75)
                    font.family: Theme.font; font.pixelSize: 12
                }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 18
                Repeater {
                    model: [["↓", "down", "Receiving"], ["↑", "up", "Sending"]]
                    Column {
                        required property var modelData
                        spacing: 4
                        Text {
                            width: 88
                            horizontalAlignment: Text.AlignRight
                            text: page.live ? page.sys.rate(page.live[parent.modelData[1]]) : "–"
                            color: Theme.foreground
                            font.family: Theme.font; font.pixelSize: 14; font.bold: true
                        }
                        Text {
                            width: 88
                            horizontalAlignment: Text.AlignRight
                            text: parent.modelData[0] + " " + parent.modelData[2]
                            color: Qt.alpha(Theme.darkForeground, 0.75)
                            font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                }
            }
        }

        Chart {
            height: 108
            series: [{ name: "Receiving", color: Theme.accent, points: page.sys.downPast },
                     { name: "Sending", color: Theme.orange, points: page.sys.upPast }]
            xMin: page.sys.now - 60; xMax: page.sys.now
            // The scale follows the busiest moment shown, in round steps (at least 64 KiB/s).
            yMax: {
                const top = Math.max(65536, ...page.sys.downPast.map(p => p[1]), ...page.sys.upPast.map(p => p[1]))
                return Math.pow(2, Math.ceil(Math.log2(top)))
            }
            formatY: v => page.sys.rate(v)
            formatX: x => Math.round(page.sys.now - x) + " s ago"
        }

        Stats {
            items: [
                { label: "Internet", value: page.online ? page.ms(page.n.internet) : "" },
                { label: "Router", value: page.online && page.info.gateway ? page.ms(page.n.router) : "" },
                { label: "Lost packets", value: page.online && page.n.internet && page.n.internet.loss !== null ? page.n.internet.loss + " %" : page.online ? "…" : "",
                  color: page.n.internet && page.n.internet.loss >= 5 ? Theme.orange : Theme.foreground },
                { label: "Since start", value: page.online ? "↓ " + page.sys.size(page.n.total_down) : "" }
            ]
        }
        Stats {
            visible: page.online
            items: [
                { label: "Address", value: page.info.ip ?? "…" },
                { label: "Router address", value: page.info.gateway ?? "" },
                { label: "DNS", value: (page.info.dns ?? []).join(", ") }
            ]
        }

        // ---- Speed test ----
        Column {
            width: parent.width
            spacing: 8
            Heading {
                text: "Speed test"
                note: page.testing ? ({ ping: "measuring response time", down: "downloading", up: "uploading" })[page.speed.phase] ?? ""
                    : page.speed.at ? "last test " + page.sys.when(page.speed.at) + "  ·  used " + page.sys.size(page.speed.bytes) : "Cloudflare  ·  can use several 100 MB"
            }
            Item {
                width: parent.width; height: 48
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0
                    Repeater {
                        model: [["↓ Download", "down", "Mbit/s"], ["↑ Upload", "up", "Mbit/s"], ["Response", "ping", "ms"]]
                        Column {
                            id: result
                            required property var modelData
                            readonly property var value: page.speed[modelData[1]]
                            readonly property bool now: page.testing && page.speed.phase === modelData[1]
                            width: 112
                            spacing: 3
                            Text {
                                text: result.modelData[0]
                                color: result.now ? Theme.accent : Qt.alpha(Theme.darkForeground, 0.75)
                                font.family: Theme.font; font.pixelSize: 11
                            }
                            Row {
                                spacing: 5
                                Text {
                                    id: num
                                    text: result.value === undefined ? "–" : result.value >= 10 ? Math.round(result.value) : result.value
                                    color: Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 20; font.bold: true
                                }
                                Text {
                                    anchors.baseline: num.baseline
                                    visible: result.value !== undefined
                                    text: result.modelData[2]
                                    color: Qt.alpha(Theme.darkForeground, 0.75)
                                    font.family: Theme.font; font.pixelSize: 11
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: 88; height: 32
                    color: buttonHover.hovered ? Theme.selection : Theme.lighterBackground
                    border.width: 1; border.color: Theme.accent
                    Text {
                        anchors.centerIn: parent
                        text: page.testing ? "Stop" : "Start"
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 13
                    }
                    HoverHandler { id: buttonHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: page.sys.toggleSpeedTest() }
                }
            }
            Rectangle {
                width: parent.width; height: 4
                color: Theme.lighterBackground
                Rectangle {
                    height: parent.height
                    // Two halves: download, then upload.
                    width: !page.testing ? 0 : parent.width * ((page.speed.phase === "up" ? 0.5 : 0) + 0.5 * (page.speed.progress ?? 0))
                    color: Theme.accent
                    Behavior on width { enabled: page.testing; NumberAnimation { duration: 200 } }
                }
            }
            Text {
                visible: page.speed.phase === "error"
                width: parent.width
                wrapMode: Text.Wrap
                text: page.speed.refused
                    ? "Cloudflare, the test server, allows only so much data in a while. "
                      + (page.speed.again ? "Next test possible at " + Qt.formatTime(new Date(page.speed.again * 1000 + 59000), "HH:mm") + "." : "Try again later.")
                    : "The test did not work: " + (page.speed.error ?? "")
                textFormat: Text.PlainText
                color: Theme.orange
                font.family: Theme.font; font.pixelSize: 12
            }
        }

        Rectangle {
            width: parent.width; height: 34
            color: chooseHover.hovered ? Theme.selection : Theme.lighterBackground
            Text {
                anchors.centerIn: parent
                text: "󰤨  Wi-Fi networks"
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 13
            }
            HoverHandler { id: chooseHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { longPressThreshold: 0; onTapped: { page.details = false; page.sys.show("network"); page.sys.wifiList = true } }
        }
    }
}

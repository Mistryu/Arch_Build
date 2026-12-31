// Tailscale: connected or not, and the devices of your network (Enter copies
// the address). Connecting without a password needs, once:
//   sudo tailscale set --operator=$USER
import QtQuick
import Quickshell
import qs
import qs.common
import "../System"

Column {
    id: page
    required property var vpn
    readonly property var ts: vpn.ts
    readonly property string state: vpn.tsState
    readonly property bool ready: vpn.tsProblem === "" && (state === "connected" || state === "busy")
    readonly property var devices: !ts ? [] : Object.values(ts.Peer ?? {}).map(p => ({
            name: (p.DNSName || p.HostName || "?").split(".")[0], ip: (p.TailscaleIPs ?? [])[0] ?? "", online: !!p.Online,
            os: p.OS ?? "", exit: !!p.ExitNode }))
        .sort((a, b) => (b.online - a.online) || a.name.localeCompare(b.name))
    property int index: 0
    property string note: ""

    readonly property string keys: ready ? "h l page   Enter copy address   d disconnect"
        : vpn.tsProblem === "" && state === "off" ? "h l page   c connect" : "h l page"

    function up() { vpn.act(["timeout", "15", "tailscale", "up"]) }
    function down() { vpn.act(["timeout", "15", "tailscale", "down"]) }
    function copy(d) {
        if (!d || !d.ip) return
        Quickshell.execDetached(["wl-copy", "--", d.ip])
        note = "Copied the address of " + d.name
    }
    function select(i) { index = Math.max(0, Math.min(devices.length - 1, i)); list.positionViewAtIndex(index, ListView.Contain) }
    function handle(key) {
        if (key === "c" && vpn.tsProblem === "" && state === "off") { up(); return true }
        if (!ready) return false
        switch (key) {
        case "j": select(index + 1); break
        case "k": select(index - 1); break
        case "g": select(0); break
        case "G": select(devices.length - 1); break
        case "enter": copy(devices[index]); break
        case "d": down(); break
        default: return false
        }
        return true
    }

    spacing: 10
    VpnHead {
        icon: "󰛳"
        tint: page.state === "connected" ? Theme.green : page.state === "busy" ? Theme.yellow : Theme.muted
        title: page.vpn.tsProblem === "wait" ? "Asking Tailscale…"
             : page.vpn.tsProblem === "missing" ? "Not installed yet"
             : page.vpn.tsProblem === "stopped" ? "Tailscale is not running"
             : page.state === "login" ? "Not logged in"
             : page.state === "off" ? "Not connected"
             : ((page.ts.Self ?? {}).DNSName || (page.ts.Self ?? {}).HostName || "This laptop").split(".")[0]
        detail: page.vpn.tsProblem === "missing" ? "Connects your own devices to each other"
              : page.vpn.tsProblem === "stopped" ? "In a terminal: sudo systemctl start tailscaled"
              : page.state === "login" ? "In a terminal: sudo tailscale up"
              : page.ready ? [((page.ts.Self ?? {}).TailscaleIPs ?? [])[0], page.devices.filter(d => d.online).length + " of " + page.devices.length + " devices online"].filter(t => t).join("  ·  ")
              : page.state === "off" && page.vpn.tsProblem === "" ? "Your devices cannot reach this laptop" : ""
        button: page.vpn.tsProblem !== "" || page.state === "login" ? "" : page.state === "off" ? "Connect" : "Disconnect"
        onUsed: page.state === "off" ? page.up() : page.down()
    }
    Text {
        visible: page.vpn.tsProblem === "missing"
        width: parent.width; wrapMode: Text.Wrap; lineHeight: 1.25
        text: "Windscribe hides your traffic from others. Tailscale is something else: a private network between your own laptop, phone and servers. It is set up later, as its own project; this page then shows your devices."
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }
    Heading { visible: page.ready; text: "Devices"; note: page.note }
    Text {
        visible: page.ready && page.devices.length === 0
        text: "No other devices yet"
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }
    Item {
        visible: page.ready && page.devices.length > 0
        width: parent.width; height: list.height
        ListView {
            id: list
            readonly property int rowHeight: TouchMode.on ? 46 : 34
            width: parent.width
            height: Math.min(10, page.devices.length) * rowHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: page.devices.length
            delegate: Rectangle {
                id: row
                required property int index
                readonly property var d: page.devices[index] ?? null
                readonly property bool sel: index === page.index && !page.vpn.peek.active
                width: list.width; height: list.rowHeight
                color: sel ? Theme.selection : (rowHover.hovered ? Theme.lighterBackground : "transparent")
                Rectangle { id: dot; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: row.d && row.d.online ? Theme.green : Theme.border }
                Text {
                    anchors { left: dot.right; leftMargin: 12; right: side.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: row.d ? row.d.name : ""; textFormat: Text.PlainText
                    color: row.d && row.d.online ? Theme.foreground : Theme.muted
                    font.family: Theme.font; font.pixelSize: 13
                }
                Text {
                    id: side
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: row.d ? (row.d.exit ? "exit node  ·  " : "") + row.d.os + "  ·  " + row.d.ip : ""; textFormat: Text.PlainText
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 11
                }
                HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { longPressThreshold: 0; onTapped: { page.index = row.index; page.copy(row.d) } }
            }
        }
        ScrollFade { target: list; color: Theme.background }
    }
}

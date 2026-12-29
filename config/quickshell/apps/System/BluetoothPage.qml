// Bluetooth: connect, disconnect and pair devices (BlueZ, through Quickshell's
// Bluetooth service). A finger or the mouse: tap a device, then its button.
// A device that wants a code (most keyboards) asks through blueman's applet,
// which runs in the background; `a` opens its window for the rare rest.
import QtQuick
import Quickshell.Bluetooth
import qs

Column {
    id: page
    required property var sys
    property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter !== null && adapter.enabled
    readonly property bool blocked: adapter !== null && adapter.state === BluetoothAdapterState.Blocked
    readonly property bool searching: on && adapter.discovering

    // Known devices, and while searching the new ones that say their name.
    readonly property var devices: !on ? [] : adapter.devices.values
        .filter(d => d.paired || d.connected || d.pairing || (searching && d.deviceName !== ""))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name) || a.address.localeCompare(b.address))
    property string selected: ""                  // by address: stays while the list reorders
    readonly property int index: Math.max(0, devices.findIndex(d => d.address === selected))
    property var ask: null                        // the device to forget
    property var trying: null
    property string doing: ""                     // "pair" | "connect"
    property string note: ""
    property bool bad: false

    readonly property string keys: ask ? "y yes   n no"
        : !on ? "w Bluetooth on   a Blueman"
        : "Enter connect  d disconnect  x forget  s " + (searching ? "stop" : "search") + "  w off  a Blueman"

    function say(text, isBad) { note = text; bad = !!isBad }
    function busy(d) { return d.pairing || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting }
    function glyph(d) {
        const i = d.icon || ""
        const known = [["headset", "󰋎"], ["headphone", "󰋋"], ["audio", "󰓃"], ["mouse", "󰍽"], ["keyboard", "󰌌"], ["gaming", "󰊴"],
                       ["tablet", "󰓶"], ["phone", "󰄜"], ["computer", "󰌢"], ["camera", "󰄀"], ["printer", "󰐪"], ["watch", "󰖉"]]
        return (known.find(k => i.includes(k[0])) ?? ["", "󰂯"])[1]
    }
    function percent(v) { return Math.round(v > 1 ? v : v * 100) }

    function choose(d) {
        if (!d || busy(d)) return
        selected = d.address
        if (d.connected) { say("Already connected"); return }
        trying = d
        if (d.paired) { doing = "connect"; say("Connecting to " + d.name + "…"); patience.restart(); d.connect() }
        else { doing = "pair"; say("Pairing with " + d.name + "…"); patience.restart(); d.pair() }
    }
    function drop(d) { if (d && d.connected) { trying = null; say("Disconnected from " + d.name); d.disconnect() } }
    function forget(d) { if (d && d.paired) { say(""); ask = d } }
    function yes() { const d = ask; ask = null; if (d) { trying = null; say("Forgot " + d.name); d.forget() } }
    function power() { if (adapter) { say(""); ask = null; trying = null; adapter.enabled = !adapter.enabled } }
    function search() { if (on) { say(""); adapter.discovering = !adapter.discovering; started = adapter.discovering || !started } }
    property bool started: false                  // a search begun here also ends here
    Component.onDestruction: if (started && adapter && adapter.discovering) adapter.discovering = false

    function failed() {
        const d = trying
        if (!d) return
        trying = null
        patience.stop()
        say(doing === "pair" ? "Could not pair with " + d.name + ". Is it still in pairing mode?"
                             : "Could not connect to " + d.name + ". Is it switched on and close by?", true)
    }
    function progress() {
        const d = trying
        if (!d) return
        if (d.connected) { trying = null; patience.stop(); say("Connected to " + d.name) }
        else if (doing === "pair" && d.paired) {
            // Trusted: it may connect by itself next time it is switched on.
            d.trusted = true
            doing = "connect"
            say("Connecting to " + d.name + "…")
            patience.restart()
            d.connect()
        }
    }
    Connections {
        target: page.trying
        function onPairedChanged() { page.progress() }
        function onConnectedChanged() { page.progress() }
        // Tried, and back where it was: it did not work. (A moment later, as
        // "paired" may arrive just after "pairing" ends.)
        function onPairingChanged() { if (page.trying && !page.trying.pairing) settle.restart() }
        function onStateChanged() { if (page.trying && page.trying.state === BluetoothDeviceState.Disconnected) settle.restart() }
    }
    Timer { id: settle; interval: 1200; onTriggered: if (page.trying && !page.trying.connected && !page.busy(page.trying)) page.failed() }
    Timer { id: patience; interval: 40000; onTriggered: page.failed() }

    function select(i) {
        const d = devices[Math.max(0, Math.min(devices.length - 1, i))]
        if (!d) return
        selected = d.address
        const y = devices.indexOf(d) * rows.rowHeight
        rows.contentY = Math.max(0, Math.min(Math.max(y + rows.rowHeight - rows.height, rows.contentY), y))
    }
    // True when the key was used here.
    function handle(key) {
        if (ask) {
            if (key === "y" || key === "enter") yes()
            else if (key === "n" || key === "esc") ask = null
            return true
        }
        const d = devices[index]
        switch (key) {
        case "j": select(index + 1); break
        case "k": select(index - 1); break
        case "g": select(0); break
        case "G": select(devices.length - 1); break
        case "enter": choose(d); break
        case "d": drop(d && d.connected ? d : devices.find(e => e.connected)); break
        case "x": forget(d); break
        case "s": search(); break
        case "w": power(); break
        case "a": sys.launch(["blueman-manager"]); break
        default: return false
        }
        return true
    }

    spacing: 10
    Item {
        width: parent.width; height: 36
        Heading { anchors.verticalCenter: parent.verticalCenter; width: parent.width - side.width - 12; text: "Bluetooth devices"; note: page.searching ? "searching…" : "" }
        Row {
            id: side
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 8
            ListButton { text: page.searching ? "Stop" : "Search"; visible: page.on; onUsed: page.search() }
            ListButton { text: page.on ? "Turn off" : "Turn on"; visible: page.adapter !== null; onUsed: page.power() }
        }
    }
    Text {
        visible: text !== ""
        width: parent.width; wrapMode: Text.Wrap
        text: !page.adapter ? "No Bluetooth adapter found"
            : page.blocked ? "Bluetooth is blocked. In a terminal: rfkill unblock bluetooth"
            : !page.on ? "Bluetooth is off"
            : page.searching && !page.devices.some(d => !d.paired) ? "Put the new device into pairing mode; it appears here."
            : !page.devices.length ? "No devices yet: s searches for new ones" : ""
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 13
    }
    Flickable {
        id: rows
        readonly property int rowHeight: TouchMode.on ? 50 : 40
        width: parent.width
        height: Math.min(contentHeight, 8 * rowHeight)
        contentHeight: page.devices.length * rowHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Repeater {
            model: page.devices.length
            Rectangle {
                id: row
                required property int index
                readonly property var d: page.devices[index] ?? null
                readonly property bool sel: index === page.index && !page.sys.peek.active
                y: index * rows.rowHeight
                width: rows.width; height: rows.rowHeight
                color: sel ? Theme.selection : (rowHover.hovered ? Theme.lighterBackground : "transparent")
                Text {
                    id: icon
                    x: 8; width: 22
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: row.d ? page.glyph(row.d) : ""
                    color: row.d && row.d.connected ? Theme.accent : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 17
                }
                Text {
                    anchors { left: icon.right; leftMargin: 12; right: state.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: row.d ? row.d.name : ""
                    textFormat: Text.PlainText            // a device's name is chosen by others
                    color: row.d && row.d.connected ? Theme.accent : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13; font.bold: !!row.d && row.d.connected
                }
                Text {
                    id: state
                    anchors { right: act.visible ? act.left : parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: !row.d ? "" : page.busy(row.d) ? "…"
                        : row.d.connected ? (row.d.batteryAvailable ? "battery " + page.percent(row.d.battery) + " %  ·  " : "") + "connected"
                        : row.d.paired ? "paired" : "new"
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 11
                }
                HoverHandler { id: rowHover }
                TapHandler { longPressThreshold: 0; onTapped: page.selected = row.d ? row.d.address : "" }
                ListButton {
                    id: act
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    visible: !!row.d && !page.busy(row.d) && (row.sel || (page.sys.peek.active && rowHover.hovered)) && !page.ask
                    text: !row.d ? "" : row.d.connected ? "Disconnect" : row.d.paired ? "Connect" : "Pair"
                    onUsed: row.d.connected ? page.drop(row.d) : page.choose(row.d)
                }
            }
        }
    }
    Row {
        visible: !!page.ask
        spacing: 8
        Text {
            width: Math.min(implicitWidth, page.width - 150)
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.Wrap
            text: page.ask ? "Forget " + page.ask.name + "? It has to be paired again to use it." : ""
            textFormat: Text.PlainText
            color: Theme.yellow
            font.family: Theme.font; font.pixelSize: 12
        }
        ListButton { text: "Yes"; onUsed: page.yes() }
        ListButton { text: "No"; onUsed: page.ask = null }
    }
    Text {
        visible: text !== ""
        width: parent.width; wrapMode: Text.Wrap
        text: page.note
        textFormat: Text.PlainText
        color: page.bad ? Theme.orange : Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }
}

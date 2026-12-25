// Choose a Wi-Fi network: the network page's second view (e, or its button;
// shown by itself while there is no connection). NetworkManager connects and
// keeps the passwords, through Quickshell's Networking service.
// A finger or the mouse: tap a network, then its button.
import QtQuick
import Quickshell.Networking
import qs

Column {
    id: list
    required property var sys
    property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    property bool radio: Networking.wifiEnabled
    signal back()
    signal radioWanted(bool on)
    onRadioWanted: on => Networking.wifiEnabled = on

    function strength(n) { const v = n.signalStrength; return Math.min(4, Math.floor((v > 1 ? v / 100 : v) * 5)) }
    // In steps of signal, not its exact value, so the rows don't jump about.
    readonly property var nets: !device || !radio ? [] : device.networks.values.filter(n => n.name !== "").sort((a, b) =>
        (b.connected - a.connected) || (b.known - a.known) || (strength(b) - strength(a)) || a.name.localeCompare(b.name))
    property string selected: ""                  // by name: stays while the list reorders
    readonly property int index: Math.max(0, nets.findIndex(n => n.name === selected))
    property var ask: null                        // { what: "password" | "open" | "forget", net }
    property var trying: null
    property string note: ""
    property bool bad: false

    readonly property string keys: ask ? (ask.what === "password" ? "Enter connect   Tab show password   Esc cancel" : "y yes   n no")
        : !radio ? "w Wi-Fi on   a advanced   Esc back"
        : "Enter connect  d disconnect  x forget  w off  a more"

    function open(n) { return n.security === WifiSecurityType.Open }
    function company(n) {                         // needs a user name too: not from here
        return [WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap,
                WifiSecurityType.DynamicWep, WifiSecurityType.Leap].includes(n.security)
    }
    function say(text, isBad) { note = text; bad = !!isBad }
    function start(n, password) {
        trying = n; ask = null
        say("Connecting to " + n.name + "…")
        if (password) n.connectWithPsk(password); else n.connect()
        sys.takeKeys()
    }
    function wantPassword(n) {
        ask = { what: "password", net: n }
        pw.text = ""; pw.shown = false
        if (sys.peek.active) sys.show("network")          // opened by hovering: keep it open to type
        pw.forceActiveFocus()
    }
    function choose(n) {
        if (!n || n.stateChanging) return
        selected = n.name
        if (n.connected) say("Already connected")
        else if (n.known || n.security === WifiSecurityType.Owe) start(n)
        else if (open(n)) { say(""); ask = { what: "open", net: n } }
        else if (company(n)) say(n.name + " needs a user name: a opens the connection editor")
        else { say(""); wantPassword(n) }
    }
    function drop(n) { if (n && n.connected) { trying = null; say("Disconnected from " + n.name); n.disconnect() } }
    function forget(n) { if (n && n.known) { say(""); ask = { what: "forget", net: n } } }
    function yes() {
        const a = ask
        if (!a) return
        ask = null
        if (a.what === "open") start(a.net)
        else if (a.what === "forget") { trying = null; say("Forgot " + a.net.name); a.net.forget() }
    }
    function no() { ask = null; pw.text = ""; sys.takeKeys() }
    function select(i) {
        const n = nets[Math.max(0, Math.min(nets.length - 1, i))]
        if (!n) return
        selected = n.name
        const y = nets.indexOf(n) * rows.rowHeight
        rows.contentY = Math.max(0, Math.min(Math.max(y + rows.rowHeight - rows.height, rows.contentY), y))
    }
    // True when the key was used here.
    function handle(key) {
        if (ask) {
            if (key === "y" || key === "enter") { if (ask.what !== "password") yes() }
            else if (key === "n" || key === "esc") no()
            return true
        }
        const n = nets[index]
        switch (key) {
        case "j": select(index + 1); break
        case "k": select(index - 1); break
        case "g": select(0); break
        case "G": select(nets.length - 1); break
        case "enter": choose(n); break
        case "d": drop(nets.find(m => m.connected)); break
        case "x": forget(n); break
        case "w": say(""); radioWanted(!radio); break
        case "a": sys.launch(["nm-connection-editor"]); break
        case "e": back(); break
        default: return false
        }
        return true
    }

    // Look for networks only while this list is shown.
    Binding { when: list.device !== null; target: list.device; property: "scannerEnabled"; value: list.radio }
    Connections {
        target: list.trying
        function onConnectedChanged() {
            if (list.trying && list.trying.connected) { list.say("Connected to " + list.trying.name); list.trying = null }
        }
        function onConnectionFailed(reason) {
            const n = list.trying
            list.trying = null
            if (reason === ConnectionFailReason.WifiNetworkLost) { list.say(n.name + " is out of reach", true); return }
            if (list.open(n)) { list.say("Could not connect to " + n.name, true); return }
            list.say("Could not connect to " + n.name + ". Wrong password?", true)
            list.wantPassword(n)
        }
    }

    spacing: 10
    component Button: Rectangle {
        id: button
        property string text: ""
        signal used()
        width: label.implicitWidth + 24; height: TouchMode.on ? 36 : 28
        color: over.hovered ? Theme.selection : Theme.lighterBackground
        border.width: 1; border.color: Theme.accent
        Text { id: label; anchors.centerIn: parent; text: button.text; color: Theme.foreground; font.family: Theme.font; font.pixelSize: 12 }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: button.used() }
    }

    Item {
        width: parent.width; height: 36
        Heading { anchors.verticalCenter: parent.verticalCenter; width: parent.width - side.width - 12; text: "Wi-Fi networks" }
        Row {
            id: side
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 8
            Button { text: list.radio ? "Turn off" : "Turn on"; visible: list.device !== null; onUsed: { list.say(""); list.radioWanted(!list.radio) } }
            Button { text: "Back"; onUsed: list.back() }
        }
    }
    Text {
        visible: text !== ""
        width: parent.width; wrapMode: Text.Wrap
        text: !list.device ? "No Wi-Fi adapter found" : !list.radio ? "Wi-Fi is off" : !list.nets.length ? "Looking for networks…" : ""
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 13
    }
    Flickable {
        id: rows
        readonly property int rowHeight: TouchMode.on ? 46 : 34
        width: parent.width
        height: Math.min(contentHeight, 9 * rowHeight)
        contentHeight: list.nets.length * rowHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Repeater {
            model: list.nets.length
            Rectangle {
                id: row
                required property int index
                readonly property var n: list.nets[index] ?? null
                readonly property bool sel: index === list.index && !list.sys.peek.active
                y: index * rows.rowHeight
                width: rows.width; height: rows.rowHeight
                color: sel ? Theme.selection : (rowHover.hovered ? Theme.lighterBackground : "transparent")
                Text {
                    id: icon
                    x: 8; anchors.verticalCenter: parent.verticalCenter
                    text: row.n ? ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][list.strength(row.n)] : ""
                    color: row.n && row.n.connected ? Theme.accent : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 15
                }
                Text {
                    anchors { left: icon.right; leftMargin: 12; right: state.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: row.n ? row.n.name : ""
                    textFormat: Text.PlainText            // a network's name is chosen by others
                    color: row.n && row.n.connected ? Theme.accent : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13; font.bold: !!row.n && row.n.connected
                }
                Text {
                    id: state
                    anchors { right: act.visible ? act.left : parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: !row.n ? "" : row.n.stateChanging ? "…" : row.n.connected ? "connected"
                        : row.n.known ? "saved" : list.open(row.n) ? "open" : "󰌾"
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 11
                }
                HoverHandler { id: rowHover }
                TapHandler { longPressThreshold: 0; onTapped: list.selected = row.n ? row.n.name : "" }
                Button {
                    id: act
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    visible: !!row.n && (row.sel || (list.sys.peek.active && rowHover.hovered)) && !list.ask
                    text: row.n && row.n.connected ? "Disconnect" : "Connect"
                    onUsed: row.n.connected ? list.drop(row.n) : list.choose(row.n)
                }
            }
        }
    }

    // ---- The password of a new network ----
    Rectangle {
        visible: !!list.ask && list.ask.what === "password"
        width: parent.width; height: TouchMode.on ? 46 : 38
        color: Theme.lighterBackground
        border.width: 1; border.color: Theme.accent
        Text {
            anchors { left: parent.left; leftMargin: 12; right: buttons.left; verticalCenter: parent.verticalCenter }
            visible: pw.text === ""
            elide: Text.ElideRight
            text: "Password for " + (list.ask ? list.ask.net.name : "")
            textFormat: Text.PlainText
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 12
        }
        TextInput {
            id: pw
            property bool shown: false
            anchors { left: parent.left; leftMargin: 12; right: buttons.left; rightMargin: 8; top: parent.top; bottom: parent.bottom }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            echoMode: shown ? TextInput.Normal : TextInput.Password
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 13
            function send() {
                if (!list.ask || text === "") return
                const p = text
                text = ""
                list.start(list.ask.net, p)
            }
            Keys.onReturnPressed: send()
            Keys.onEnterPressed: send()
            Keys.onEscapePressed: list.no()
            Keys.onTabPressed: shown = !shown
        }
        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
            spacing: 4
            Button { text: pw.shown ? "󰈉" : "󰈈"; onUsed: pw.shown = !pw.shown }
            Button { text: "Connect"; onUsed: pw.send() }
        }
    }
    // ---- A question, or how it went ----
    Row {
        visible: !!list.ask && list.ask.what !== "password"
        spacing: 8
        Text {
            width: Math.min(implicitWidth, list.width - 150)
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.Wrap
            text: !list.ask ? "" : list.ask.what === "forget" ? "Forget " + list.ask.net.name + " and its password?"
                : list.ask.net.name + " has no password: others nearby can listen in. Connect?"
            textFormat: Text.PlainText
            color: Theme.yellow
            font.family: Theme.font; font.pixelSize: 12
        }
        Button { text: "Yes"; onUsed: list.yes() }
        Button { text: "No"; onUsed: list.no() }
    }
    Text {
        visible: text !== ""
        width: parent.width; wrapMode: Text.Wrap
        text: list.note
        textFormat: Text.PlainText
        color: list.bad ? Theme.orange : Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }
}

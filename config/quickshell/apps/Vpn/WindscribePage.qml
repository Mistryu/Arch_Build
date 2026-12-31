// Windscribe: where it is connected, firewall, protocol, connect at login, and
// every location. What windscribe-cli cannot change (split tunnelling,
// R.O.B.E.R.T., LAN access ...) is in the Windscribe app: `a`.
import QtQuick
import qs
import qs.common
import "../System"

Column {
    id: page
    required property var vpn
    readonly property var info: vpn.ws
    readonly property string state: vpn.wsState
    readonly property bool ready: vpn.wsProblem === "" && info.Login === "Logged in"
    readonly property string firewall: info.Firewall ?? ""
    readonly property bool blocked: state === "off" && (firewall === "On" || firewall === "Always On")
    readonly property var protocols: ["", "wireguard", "udp", "tcp", "stealth", "wstunnel"]

    property string query: ""
    property int index: 0
    onQueryChanged: { index = 0; list.positionViewAtBeginning() }
    function here(p) { return !!p && !p.best && !!vpn.place && p.nick === vpn.place.nick && p.city === vpn.place.city }
    function ms(p) { return p ? (vpn.latency.ms ?? {})[(p.best ? bestCity : p.city) + " - " + p.nick] ?? 0 : 0 }
    readonly property string bestCity: { const b = vpn.places.find(p => p.best); const s = b ? vpn.places.find(p => !p.best && p.nick === b.nick) : null; return s ? s.city : "" }
    readonly property string measured: vpn.latency.at ? Qt.formatDateTime(new Date(vpn.latency.at * 1000), "d MMM HH:mm") : ""
    property bool asking: false                   // before measuring: it interrupts the VPN
    function measure() {
        if (vpn.acting) return
        if (state === "off" && firewall === "Off") vpn.act([vpn.ctl, "latency"])
        else { if (vpn.peek.active) vpn.show("windscribe"); asking = true }
    }
    function yes() { asking = false; vpn.act([vpn.ctl, "latency"]) }

    // The connected one first, then the best, the starred ones, the rest; the
    // nearest first, once measured.
    readonly property var shown: {
        const words = query.toLowerCase().split(/\s+/).filter(w => w)
        const rank = p => here(p) ? 0 : p.best ? 1 : p.fav ? 2 : 3
        return vpn.places.filter(p => { const t = (p.city + " " + p.nick + " " + p.region).toLowerCase(); return words.every(w => t.includes(w)) })
            .map((p, i) => [rank(p), ms(p) || 9999, i, p]).sort((a, b) => a[0] - b[0] || a[1] - b[1] || a[2] - b[2]).map(e => e[3])
    }

    readonly property string keys: asking ? "y yes   n no" : search.activeFocus ? "Enter connect   ↓ ↑ choose   Esc back to the keys"
        : !ready ? "h l page   a Windscribe app"
        : "/ search  Enter connect  " + (state === "off" ? "c on" : "d off") + "  f firewall  p protocol  t ping"

    function choose(p) {
        if (!p || p.off) return
        if (here(p) && state === "connected") return
        vpn.connectTo(p)
        query = ""; search.text = ""; index = 0
        vpn.takeKeys()
    }
    function flipFirewall() {
        if (firewall === "Always On") vpn.message = "Always On is set in the Windscribe app: a opens it"
        else if (firewall !== "") vpn.windscribe(["firewall", firewall === "Off" ? "on" : "off"])
    }
    function nextProtocol() { vpn.protocol = protocols[(protocols.indexOf(vpn.protocol) + 1) % protocols.length] }
    function mainButton() {
        if (vpn.wsProblem === "stopped") vpn.windscribe(["connect", "-n"])
        else if (!ready) vpn.app()
        else if (state === "off") vpn.connectTo(null)
        else vpn.windscribe(["disconnect", "-n"])
    }
    function select(i) {
        index = Math.max(0, Math.min(shown.length - 1, i))
        list.positionViewAtIndex(index, ListView.Contain)
    }
    // True when the key was used here.
    function handle(key) {
        if (asking) {
            if (key === "y" || key === "enter") yes()
            else if (key === "n" || key === "esc") asking = false
            return true
        }
        if (key === "a") { vpn.app(); return true }
        if (!ready) { if (key === "enter" && head.button !== "") { mainButton(); return true } return false }
        switch (key) {
        case "j": select(index + 1); break
        case "k": select(index - 1); break
        case "g": select(0); break
        case "G": select(shown.length - 1); break
        case "enter": choose(shown[index]); break
        case "/": search.forceActiveFocus(); break
        case "c": if (state === "off") vpn.connectTo(null); break
        case "d": if (state !== "off") vpn.windscribe(["disconnect", "-n"]); break
        case "f": flipFirewall(); break
        case "p": nextProtocol(); break
        case "s": vpn.flipLogin(); break
        case "t": measure(); break
        default: return false
        }
        return true
    }

    spacing: 10
    VpnHead {
        id: head
        icon: page.state === "connected" ? "󰦝" : page.blocked ? "󰻌" : "󰦞"
        tint: page.state === "connected" ? Theme.green : page.state === "busy" ? Theme.yellow : page.blocked ? Theme.orange : Theme.muted
        title: page.vpn.wsProblem === "missing" ? "Not installed"
             : page.vpn.wsProblem === "stopped" ? "Windscribe is not running"
             : !page.info.Login ? "Asking Windscribe…"
             : !page.ready ? page.info.Login
             : page.vpn.place ? page.vpn.place.city + (page.vpn.place.nick ? " · " + page.vpn.place.nick : "")
             : page.state === "busy" ? page.info.Connection + "…" : "Not connected"
        detail: page.vpn.wsProblem === "missing" ? "windscribe.com/download, or windscribe-v2-bin from the AUR"
              : page.vpn.wsProblem === "stopped" ? "Connect starts it in the background"
              : !page.info.Login ? "" : !page.ready ? "Log in with the Windscribe app"
              : page.state === "busy" ? "Connecting…"
              : page.state === "connected" ? [page.info.Protocol, (page.info.IP ?? "").replace(" (VPN)", "")].filter(t => t).join("  ·  ")
              : page.blocked ? "No internet until you connect" : "Your traffic is not protected"
        button: page.vpn.wsProblem === "missing" || !page.info.Login && page.vpn.wsProblem !== "stopped" ? ""
              : page.vpn.wsProblem === "stopped" ? "Connect" : !page.ready ? "Open the app" : page.state === "off" ? "Connect" : "Disconnect"
        onUsed: page.mainButton()
    }

    Column {
        visible: page.ready
        width: parent.width
        OptionRow {
            label: "Firewall"
            hint: page.firewall === "Always On" ? "Always on: set in the Windscribe app" : "No internet outside the VPN if it drops"
            checked: page.firewall !== "" && page.firewall !== "Off"
            onUsed: page.flipFirewall()
        }
        OptionRow {
            label: "Connect when I log in"
            hint: "To the location used last"
            checked: page.vpn.atLogin
            onUsed: page.vpn.flipLogin()
        }
        OptionRow {
            label: "Protocol"
            hint: page.vpn.protocol === "" ? "Windscribe chooses" : "Used the next time you connect"
            value: page.vpn.protocol || "automatic"
            onUsed: page.nextProtocol()
        }
    }

    Rectangle {
        visible: page.ready
        width: parent.width; height: TouchMode.on ? 42 : 34
        color: Theme.lighterBackground
        border.width: 1; border.color: search.activeFocus ? Theme.accent : Theme.border
        Text { id: glass; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "󰍉"; color: search.activeFocus ? Theme.accent : Theme.muted; font.family: Theme.font; font.pixelSize: 14 }
        Text {
            anchors { left: glass.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
            visible: search.text === ""
            text: "Search " + Math.max(0, page.vpn.places.length - 1) + " locations"
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 12
        }
        TextInput {
            id: search
            anchors { left: glass.right; leftMargin: 8; right: parent.right; rightMargin: 10; top: parent.top; bottom: parent.bottom }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 13
            onTextChanged: page.query = text
            Keys.onPressed: e => {
                switch (e.key) {
                case Qt.Key_Down: page.select(page.index + 1); break
                case Qt.Key_Up: page.select(page.index - 1); break
                case Qt.Key_Return: case Qt.Key_Enter: page.choose(page.shown[page.index]); break
                case Qt.Key_Tab: page.vpn.takeKeys(); break
                case Qt.Key_Escape: text = ""; page.vpn.takeKeys(); break
                default: return
                }
                e.accepted = true
            }
        }
        // Opened by hovering: keep it open to type.
        TapHandler { onTapped: { if (page.vpn.peek.active) page.vpn.show("windscribe"); search.forceActiveFocus() } }
    }
    Item {
        visible: page.ready
        width: parent.width; height: list.height
        ListView {
            id: list
            readonly property int rowHeight: TouchMode.on ? 46 : 34
            width: parent.width
            height: 7 * rowHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: page.shown.length
            delegate: Rectangle {
                id: row
                required property int index
                readonly property var p: page.shown[index] ?? null
                readonly property bool here: page.here(p)
                readonly property bool sel: index === page.index && !page.vpn.peek.active
                width: list.width; height: list.rowHeight
                color: sel ? Theme.selection : (rowHover.hovered ? Theme.lighterBackground : "transparent")
                opacity: p && p.off ? 0.4 : 1
                Text {
                    id: icon
                    x: 8; width: 18
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: !row.p ? "" : row.here ? "󰦝" : row.p.best ? "󰓅" : row.p.fav ? "󰓎" : "󰍎"
                    color: row.here ? Theme.green : row.p && (row.p.best || row.p.fav) ? Theme.accent : Theme.muted
                    font.family: Theme.font; font.pixelSize: 14
                }
                Text {
                    id: city
                    anchors { left: icon.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    text: row.p ? row.p.city : ""
                    textFormat: Text.PlainText
                    color: row.here ? Theme.green : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13; font.bold: row.here
                }
                Text {
                    anchors { left: city.right; leftMargin: 8; right: region.left; rightMargin: 8; baseline: city.baseline }
                    elide: Text.ElideRight
                    text: row.p ? row.p.nick : ""
                    textFormat: Text.PlainText
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 11
                }
                Text {
                    id: region
                    anchors { right: act.visible ? act.left : far.left; rightMargin: act.visible ? 10 : 6; verticalCenter: parent.verticalCenter }
                    text: !row.p ? "" : row.p.off ? "closed" : row.here ? page.state === "busy" ? "connecting…" : "connected" : row.p.region
                    textFormat: Text.PlainText
                    color: row.here ? Theme.green : Theme.muted
                    font.family: Theme.font; font.pixelSize: 11
                }
                Text {
                    id: far
                    readonly property int ms: page.ms(row.p)
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    visible: !act.visible
                    width: page.measured !== "" ? 52 : 0
                    horizontalAlignment: Text.AlignRight
                    text: ms ? ms + " ms" : ""
                    color: ms < 50 ? Theme.green : ms < 120 ? Theme.yellow : Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 11
                }
                HoverHandler { id: rowHover }
                TapHandler { longPressThreshold: 0; onTapped: page.index = row.index; onDoubleTapped: page.choose(row.p) }
                ListButton {
                    id: act
                    height: parent.height - 6
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    visible: !!row.p && !row.p.off && !row.here && (row.sel || (page.vpn.peek.active && rowHover.hovered))
                    text: "Connect"
                    onUsed: page.choose(row.p)
                }
            }
            Text {
                anchors.centerIn: parent
                visible: page.shown.length === 0
                text: page.vpn.places.length ? "No location matches" : "Reading the locations…"
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 12
            }
        }
        ScrollFade { target: list; color: Theme.background }
    }
    Row {
        visible: page.asking
        spacing: 8
        Text {
            width: page.width - 130
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.Wrap
            text: "VPN off for about 15 seconds to measure? Websites see your real address meanwhile."
            color: Theme.yellow
            font.family: Theme.font; font.pixelSize: 12
        }
        ListButton { text: "Yes"; onUsed: page.yes() }
        ListButton { text: "No"; onUsed: page.asking = false }
    }
    Item {
        visible: page.ready && !page.asking
        width: parent.width; height: 28
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: page.vpn.measuring ? "Measuring all locations…"
                : page.info.Update ? "Update " + page.info.Update
                : page.measured !== "" ? "Latency of " + page.measured
                : "Data used: " + (page.info["Data usage"] ?? "").replace(" / Unlimited", "")
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 11
        }
        Row {
            anchors.right: parent.right
            spacing: 8
            ListButton { text: "Latency"; visible: !page.vpn.measuring; onUsed: page.measure() }
            ListButton { text: "More settings"; onUsed: page.vpn.app() }
        }
    }
}

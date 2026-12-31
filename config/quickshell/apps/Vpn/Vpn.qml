// VPN: one card with two pages, Windscribe and Tailscale, for the bar's shield.
// Open / close: click the shield, or SUPER+SHIFT+V. Hovering the shield shows
// the card as a "peek" (no keys, closes when the mouse leaves; common/Peek.qml).
// Keys: h / l (← →, Tab) or 1 / 2 change the page, j / k choose a row, Enter
// connects, Esc / q close; each page's own keys are at the bottom.
//
// This app only shows and asks: Windscribe goes through `vpnctl ws`
// (modules/vpn, windscribe-cli), Tailscale through `tailscale`. Passwords are
// never typed here. Fallback without Quickshell: both commands in a terminal,
// and the Windscribe app.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common

Scope {
    id: vpn

    property bool open: false
    property string page: "windscribe"
    readonly property var pages: [
        { id: "windscribe", icon: "󰦝", name: "Windscribe", source: "WindscribePage.qml" },
        { id: "tailscale", icon: "󰛳", name: "Tailscale", source: "TailscalePage.qml" }
    ]
    readonly property int pageIndex: Math.max(0, pages.findIndex(p => p.id === page))
    readonly property string ctl: Quickshell.env("HOME") + "/.local/bin/vpnctl"
    signal takeKeys()                            // after typing in a field: keys to the card again
    signal changed()                             // the bar reads its shield again

    function show(p) { go(p); peek.pin(); open = true }
    function hide() { open = false; peek.reset() }
    function go(p) { if (pages.some(q => q.id === p)) page = p }
    function launch(cmd) { hide(); Quickshell.execDetached(["uwsm", "app", "--"].concat(cmd)) }

    // Hover preview from the bar (common/Peek.qml).
    Peek { id: peekState; cardHovered: cardHover.hovered }
    property alias peek: peekState
    function peekOpen(screen, owner) {
        if (open && !peek.active) return
        peek.take(screen, owner)
        open = true
    }
    function peekClose(owner) { if (peek.active && peek.owner === owner) hide() }

    // ---- What Windscribe says: read only while the card is open ----
    property var ws: ({})                         // "Label: value" lines of `status`
    property string wsProblem: "wait"             // "" | "wait" | "stopped" | "missing"
    property var places: []                       // { city, nick, region, arg, pro, off, fav, best }
    property string favs: ""
    property string protocol: ""                  // "": Windscribe's own choice
    readonly property var place: {                // { city, nick } while connected or connecting
        const m = (ws.Connection ?? "").match(/^Connect(?:ed|ing) to (.+?)(?: \([^)]*\))?$/)
        if (!m) return null
        const parts = m[1].split(" - ")
        return { city: parts[0], nick: parts.slice(1).join(" - ") }
    }
    readonly property string wsState: {
        const c = ws.Connection ?? ""
        return c.startsWith("Connected") ? "connected" : /^(Connecting|Disconnecting)/.test(c) ? "busy" : "off"
    }
    onWsStateChanged: changed()
    onPlaceChanged: changed()

    function parseStatus(text) {
        const next = {}
        for (const line of text.split("\n")) {
            const m = line.match(/^([^:]+):\s+(.*)$/)
            if (m) next[m[1]] = m[2]
        }
        if (next.Login && JSON.stringify(next) !== JSON.stringify(ws)) ws = next
    }
    function parsePlaces(text) {
        const out = [], liked = favs.split("\n").map(l => l.replace(/ \[.*\]$/, ""))
        for (const line of text.split("\n")) {
            const parts = line.replace(/ \((Pro|Disabled|10 Gbps)\)/g, "").split(" - ")
            if (parts.length < 2) continue
            const nick = parts[parts.length - 1], best = parts[0] === "Best Location"
            const city = best ? "Best location" : parts[parts.length - 2]
            out.push({ city: city, nick: nick, region: parts.length > 2 ? parts[0] : "", arg: best ? "best" : nick, best: best,
                       pro: line.includes("(Pro)"), off: line.includes("(Disabled)"), fav: liked.includes(city + " - " + nick) })
        }
        if (out.length) places = out
    }
    Process {
        id: wsStatus
        command: [vpn.ctl, "ws", "status"]
        stdout: StdioCollector { id: wsOut }
        onExited: code => {
            vpn.wsProblem = code === 3 ? "stopped" : code === 4 ? "missing" : ""
            if (code === 0) vpn.parseStatus(wsOut.text)
            else if (code === 3 || code === 4) { vpn.ws = {}; return }
            if (!vpn.places.length && !favList.running && !placeList.running) favList.running = true
        }
    }
    Process {                                     // starred in the Windscribe app
        id: favList
        command: [vpn.ctl, "ws", "locations", "fav"]
        stdout: StdioCollector { onStreamFinished: { vpn.favs = text; placeList.running = true } }
    }
    Process {
        id: placeList
        command: [vpn.ctl, "ws", "locations"]
        stdout: StdioCollector { onStreamFinished: vpn.parsePlaces(text) }
    }

    // ---- Latency: can only be measured without the VPN (vpn-latency; the
    // Windscribe app does the same). So: at login, by itself while this card is
    // open and the VPN is off, or with `t` ----
    property var latency: ({})                    // { at, ms: { "City - Nickname": 21 } }
    FileView {
        id: latencyFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/vpn/latency.json"
        printErrors: false                        // not measured yet
        onLoaded: { try { vpn.latency = JSON.parse(text()) } catch (e) {} }
    }
    readonly property bool measuring: measurer.running || (action.running && action.command[1] === "latency")
    // Not older than six hours is good enough. A process of its own: connecting
    // meanwhile works, the values are then thrown away.
    readonly property bool measurable: open && wsProblem === "" && wsState === "off" && ws.Firewall === "Off" && ws.Internet === "Available"
    onMeasurableChanged: if (measurable && !action.running && Date.now() / 1000 - (latency.at ?? 0) > 6 * 3600) measurer.running = true
    Process { id: measurer; command: [vpn.ctl, "measure"]; onExited: latencyFile.reload() }
    function app() { hide(); Quickshell.execDetached([ctl, "app"]) }

    // ---- What Tailscale says ----
    property var ts: null                         // `tailscale status --json`
    property string tsProblem: "wait"             // "" | "wait" | "stopped" | "missing"
    readonly property string tsState: !ts ? "off" : ts.BackendState === "Running" ? "connected"
        : ts.BackendState === "Starting" ? "busy" : ts.BackendState === "NeedsLogin" ? "login" : "off"
    onTsStateChanged: changed()
    Process {
        id: tsStatus
        command: ["sh", "-c", "command -v tailscale >/dev/null || exit 4; timeout 5 tailscale status --json 2>/dev/null"]
        stdout: StdioCollector { id: tsOut }
        onExited: code => {
            let r = null
            if (code !== 4) try { r = JSON.parse(tsOut.text) } catch (e) {}
            if (JSON.stringify(r) !== JSON.stringify(vpn.ts)) vpn.ts = r
            vpn.tsProblem = code === 4 ? "missing" : r ? "" : "stopped"
        }
    }

    // ---- Connected when I log in: the service of modules/vpn ----
    property bool atLogin: false
    Process {
        id: loginRead
        command: ["systemctl", "--user", "is-enabled", "vpn-connect.service"]
        stdout: StdioCollector { onStreamFinished: vpn.atLogin = text.trim() === "enabled" }
    }
    Process { id: loginSet; onExited: loginRead.running = true }
    function flipLogin() {
        if (loginSet.running) return
        loginSet.command = ["systemctl", "--user", atLogin ? "disable" : "enable", "vpn-connect.service"]
        loginSet.running = true
    }

    function read() { wsStatus.running = true; tsStatus.running = true }
    Timer { interval: 1500; repeat: true; running: vpn.open; triggeredOnStart: true; onTriggered: vpn.read() }
    onOpenChanged: {
        if (open) { message = ""; loginRead.running = true; latencyFile.reload() }
        else places = []                          // read again next time: stars, servers that closed
    }

    // ---- Doing something: one thing at a time ----
    property string message: ""
    readonly property alias acting: action.running
    function act(command) {
        if (action.running) return
        message = ""
        action.command = command
        action.running = true
    }
    function windscribe(args) { act([ctl, "ws"].concat(args)) }
    function connectTo(p) {
        const args = ["connect", "-n"]
        if (p) args.push(p.arg)
        if (protocol) { if (!p) args.push("best"); args.push(protocol) }
        windscribe(args)
    }
    Process {
        id: action
        stdout: StdioCollector { id: said }
        stderr: StdioCollector { id: complained }
        onExited: code => {
            if (code !== 0) vpn.message = (complained.text.trim() || said.text.trim() || "That did not work").split("\n").pop()
            latencyFile.reload()
            vpn.read(); vpn.changed()
        }
    }

    // ---- Keys: real key presses and the `press` IPC call ----
    function handle(key) {
        if (view.item && view.item.handle(key)) return true
        switch (key) {
        case "h": case "l": go(pages[1 - pageIndex].id); break
        case "1": case "2": go(pages[Number(key) - 1].id); break
        case "esc": hide(); break
        default: return false
        }
        return true
    }
    function keyName(event) {
        switch (event.key) {
        case Qt.Key_Down: return "j"
        case Qt.Key_Up: return "k"
        case Qt.Key_Left: case Qt.Key_Backtab: return "h"
        case Qt.Key_Right: case Qt.Key_Tab: return "l"
        case Qt.Key_Home: return "g"
        case Qt.Key_End: return "G"
        case Qt.Key_Return: case Qt.Key_Enter: return "enter"
        case Qt.Key_Escape: case Qt.Key_Q: return "esc"
        }
        return event.text
    }

    IpcHandler {
        target: "vpn"
        // A peek counts as "not open", so a click on the shield pins it.
        function toggle(): void { if (vpn.open && !vpn.peek.active) vpn.hide(); else vpn.show(vpn.page) }
        function open(): void { vpn.show(vpn.page) }
        function page(name: string): void { vpn.show(name) }
        function close(): void { vpn.hide() }
        function press(key: string): void { vpn.handle(key) }
        function status(): string {               // for checking without looking (no addresses)
            return JSON.stringify({ open: vpn.open, peek: vpn.peek.active, page: vpn.page, loaded: view.status === Loader.Ready,
                windscribe: vpn.wsProblem || vpn.wsState, places: vpn.places.length, tailscale: vpn.tsProblem || vpn.tsState,
                atLogin: vpn.atLogin, height: Math.round(card.height), message: vpn.message })
        }
    }

    PanelWindow {
        visible: vpn.open
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal          // below the bar
        WlrLayershell.layer: TouchMode.panelLayer
        WlrLayershell.namespace: "quickshell-vpn"
        WlrLayershell.keyboardFocus: vpn.open && !vpn.peek.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: vpn.peek.active ? cardRegion : null
        Region { id: cardRegion; item: card }
        screen: vpn.peek.screen

        MouseArea { anchors.fill: parent; onClicked: vpn.hide() }     // a click elsewhere closes
        Connections { target: vpn; function onTakeKeys() { card.forceActiveFocus() } }
        Connections {                                // pinned: the keys go to the card
            target: vpn.peek
            function onActiveChanged() { if (!vpn.peek.active && vpn.open) card.forceActiveFocus() }
        }

        Rectangle {
            id: card
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: 8
            width: Math.min(460, parent.width - 16)
            height: Math.min(parent.height - 16, body.y + (view.item ? view.item.implicitHeight : 300) + 48)
            Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            color: Theme.background
            border.width: 1; border.color: Theme.border
            focus: true
            clip: true
            Keys.onPressed: e => e.accepted = vpn.handle(vpn.keyName(e))

            MouseArea { anchors.fill: parent }       // clicks inside don't close
            HoverHandler { id: cardHover }

            // ---- The two pages; a dot shows which one is connected ----
            Row {
                id: tabs
                width: parent.width; height: 42
                Repeater {
                    model: vpn.pages
                    Item {
                        id: tab
                        required property var modelData
                        readonly property bool on: vpn.page === modelData.id
                        readonly property bool linked: (modelData.id === "windscribe" ? vpn.wsState : vpn.tsState) === "connected"
                        width: tabs.width / vpn.pages.length; height: tabs.height
                        Rectangle {
                            anchors.fill: parent; anchors.margins: 1
                            color: Theme.lighterBackground
                            visible: tabHover.hovered && !tab.on
                        }
                        Text {
                            id: tabName
                            anchors.centerIn: parent
                            text: tab.modelData.icon + "  " + tab.modelData.name
                            color: tab.on ? Theme.foreground : Theme.muted
                            font.family: Theme.font; font.pixelSize: 13; font.bold: tab.on
                        }
                        Rectangle {
                            visible: tab.linked
                            anchors { left: tabName.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
                            width: 6; height: 6; radius: 3
                            color: Theme.green
                        }
                        HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: vpn.go(tab.modelData.id) }
                    }
                }
            }
            Rectangle { y: tabs.height; width: parent.width; height: 1; color: Theme.border }
            Rectangle {                              // slides below the chosen page's name
                y: tabs.height - 2
                width: tabs.width / vpn.pages.length; height: 3
                x: vpn.pageIndex * width
                color: Theme.accent
                Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }

            Flickable {                              // scrolls only on a screen too small for the page
                id: body
                x: 20; y: tabs.height + 16
                width: parent.width - 40
                height: card.height - y - 40
                contentHeight: view.height
                interactive: contentHeight > height + 1
                clip: true
                Loader {
                    id: view
                    width: parent.width
                    active: vpn.open
                    Component.onCompleted: load()
                    onActiveChanged: load()
                    function load() { if (active) setSource(vpn.pages[vpn.pageIndex].source, { vpn: vpn }) }
                    Connections { target: vpn; function onPageChanged() { view.load() } }
                }
            }

            Text {                                   // a message, or the keys
                anchors { left: parent.left; leftMargin: 20; right: parent.right; rightMargin: 20; bottom: parent.bottom; bottomMargin: 12 }
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: vpn.message !== "" ? vpn.message
                    : vpn.peek.active ? "Click the shield to keep this open"
                    : view.item ? view.item.keys : ""
                color: vpn.message !== "" ? Theme.orange : Theme.muted
                font.family: Theme.font; font.pixelSize: 11
            }
        }
    }
}

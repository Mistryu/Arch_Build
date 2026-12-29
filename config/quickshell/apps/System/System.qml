// System panel: one card with six pages, for the bar's CPU, memory, network,
// Bluetooth and battery items; storage has no bar item: reached from the others.
// Open / close: click an item in the bar, or SUPER+CTRL+M (the last page).
// Keys: h / l (← →, Tab) or 1-6 change the page, j / k choose a row,
// b btop, Esc / q close; each page's own keys are written at the bottom.
//
// Light: ./system-data runs only while the panel is open and measures only
// what the shown page needs (its name is written to the script).
//
// Hover: with the Quickshell bar, resting the mouse on an item shows its page
// as a "peek" (no keys, closes when the mouse leaves; common/Peek.qml); a
// click pins it.
//
// Fallback without Quickshell, and for everything per process: btop
// (SUPER+SHIFT+T, or a right click on CPU / RAM in the bar).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common

Scope {
    id: sys

    property bool open: false
    property string page: "cpu"
    property bool wifiList: false                // network page: choosing a network
    signal takeKeys()                            // after typing in a field: keys to the card again
    property bool hasBattery: true
    readonly property var pages: [
        { id: "cpu", icon: "\uf4bc", name: "CPU", source: "CpuPage.qml" },
        { id: "memory", icon: "\uefc5", name: "Memory", source: "MemoryPage.qml" },
        { id: "network", icon: "󰤨", name: "Network", source: "NetworkPage.qml" },
        { id: "bluetooth", icon: "󰂯", name: "Bluetooth", source: "BluetoothPage.qml" },
        { id: "battery", icon: "󰁹", name: "Battery", source: "BatteryPage.qml" },
        { id: "storage", icon: "󰋊", name: "Storage", source: "StoragePage.qml" }
    ].filter(p => p.id !== "battery" || hasBattery)
    readonly property int pageIndex: Math.max(0, pages.findIndex(p => p.id === page))

    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/apps/System/system-data"
    readonly property string state: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/system-panel"

    function show(p) {
        if (!open) { message = ""; ask = null }
        go(p)
        peek.pin()
        open = true
    }
    function hide() { open = false; ask = null; wifiList = false; if (testing) speedTest.running = false; peek.reset() }
    function go(p) {
        if (!pages.some(q => q.id === p) || p === page) return
        page = p; ask = null; message = ""
    }
    function step(by) { go(pages[(pageIndex + by + pages.length) % pages.length].id) }

    // Hover preview from the bar (see common/Peek.qml), with the page to show.
    Peek { id: peekState; cardHovered: cardHover.hovered }
    property alias peek: peekState             // read by the bar (PeekLink)
    function peekOpen(screen, owner, p) {
        if (open && !peek.active) return              // open normally: leave it
        if (!open) { message = ""; ask = null }
        if (p) go(p)
        peek.take(screen, owner)
        open = true
    }
    function peekClose(owner) { if (peek.active && peek.owner === owner) hide() }

    // ---- Formatting ----
    function size(bytes) {
        const units = ["B", "KiB", "MiB", "GiB", "TiB"]
        let v = bytes ?? 0, i = 0
        while (v >= 1000 && i < units.length - 1) { v /= 1024; i++ }
        return (i < 2 || v >= 100 ? Math.round(v) : v.toFixed(1)) + " " + units[i]
    }
    function rate(bytesPerSecond) { return size(bytesPerSecond) + "/s" }
    function span(s) {
        const m = Math.round(s / 60), d = Math.floor(m / 1440), h = Math.floor(m % 1440 / 60)
        return d ? d + " d " + h + " h" : h ? h + " h " + m % 60 + " min" : m + " min"
    }
    function when(t) {
        const s = Math.max(0, Math.max(now, Date.now() / 1000) - t)
        return s < 60 ? "just now" : s < 86400 ? span(s) + " ago" : Qt.formatDate(new Date(t * 1000), "d MMM yyyy")
    }

    // ---- Readings: only while open ----
    property var d: null                          // the last reading
    property real now: 0                          // its time
    property var cpuPast: []                      // the last minute as [time, value]
    property var coresPast: []                    // the same for every core
    property var memPast: []
    property var downPast: []
    property var upPast: []
    property var batteryPast: null
    function remember(list, value) { return list.filter(p => p[0] > now - 62).concat([[now, value]]) }
    Process {
        id: feed
        running: sys.open
        stdinEnabled: true
        command: [sys.script, "live"]
        onStarted: write(sys.page + "\n")
        stdout: SplitParser {
            onRead: line => {
                let r
                try { r = JSON.parse(line) } catch (e) { return }
                sys.now = r.t
                sys.hasBattery = r.has_battery
                sys.cpuPast = sys.remember(sys.cpuPast, r.cpu.total)
                sys.coresPast = r.cpu.cores.map((v, i) => sys.remember(sys.coresPast[i] ?? [], v))
                sys.memPast = sys.remember(sys.memPast, 100 * r.mem.used / Math.max(1, r.mem.total))
                sys.downPast = sys.remember(sys.downPast, r.net.down)
                sys.upPast = sys.remember(sys.upPast, r.net.up)
                if (r.history) sys.batteryPast = r.history
                sys.d = r
            }
        }
    }
    onPageChanged: {
        if (feed.running) feed.write(page + "\n")
        if (open && page === "storage") scanIfOld()
    }
    onOpenChanged: if (open && page === "storage") scanIfOld()

    // ---- Storage scan: kept until the shell restarts, made again after 10 minutes ----
    property var scan: null
    readonly property alias scanning: scanner.running
    function scanIfOld() { if (!scan || Date.now() / 1000 - scan.at > 600) startScan() }
    function startScan() { scanner.running = true }
    Process {
        id: scanner
        command: [sys.script, "storage"]
        stdout: StdioCollector {
            onStreamFinished: { try { sys.scan = JSON.parse(text) } catch (e) { sys.message = "The scan did not work" } }
        }
    }

    // ---- Speed test: only when asked; stops when the panel closes ----
    property var speed: ({})                      // { phase, down, up, ping, progress, ... }
    property var lastSpeed: ({})                  // the last complete one; stays visible beside an error
    readonly property alias testing: speedTest.running
    function toggleSpeedTest() {
        if (testing) { speedTest.running = false; return }
        speed = { phase: "ping" }
        speedTest.running = true
    }
    Process {
        id: speedTest
        command: [sys.script, "speedtest"]
        // Stopped halfway: show the last complete result again.
        onExited: if (sys.speed.phase !== "done" && sys.speed.phase !== "error") lastTest.reload()
        stdout: SplitParser {
            onRead: line => {
                let r
                try { r = JSON.parse(line) } catch (e) { return }
                if (r.phase === "done") sys.speed = sys.lastSpeed = r
                else if (r.phase === "error") sys.speed = Object.assign({}, sys.lastSpeed, r)
                else {
                    const s = Object.assign({}, sys.speed, { phase: r.phase, progress: r.progress })
                    if (r.phase !== "ping") s[r.phase] = r.mbps
                    sys.speed = s
                }
            }
        }
    }
    FileView {                                    // the last result
        id: lastTest
        path: sys.state + "/speedtest.json"
        printErrors: false                        // none yet
        onLoaded: {
            let r = {}
            try { r = JSON.parse(text()) } catch (e) {}
            if (r.v !== 2) r = {}                 // older ones measured the upload wrong
            sys.lastSpeed = r
            if (!sys.testing) sys.speed = r
        }
        onLoadFailed: if (!sys.testing) sys.speed = {}
    }

    // ---- Ending a program: always asked first ----
    property var ask: null                        // { name, pids, force }
    property string message: ""
    Process {
        id: ender
        property string what: ""
        stderr: StdioCollector { id: endError }
        onExited: code => sys.message = code === 0 ? what : "Could not end it: " + (endError.text.trim() || "not allowed")
    }
    function askEnd(p, force) {
        if (!p) return
        if (!p.mine) { message = p.name + " belongs to the system: end it from a terminal with sudo"; return }
        message = ""
        ask = { name: p.name, pids: p.pids, force: force }
    }
    function end() {
        if (!ask || ender.running) return
        // The script checks again that these processes still have this name.
        ender.what = (ask.force ? "Killed " : "Asked to close: ") + ask.name
        ender.command = [script, "end", ask.force ? "kill" : "term", ask.name].concat(ask.pids.map(String))
        ask = null
        ender.running = true
    }

    // Start a program and close the panel. `plain`: a command, not an app.
    function launch(cmd, plain) {
        hide()
        Quickshell.execDetached(plain ? cmd : ["uwsm", "app", "--"].concat(cmd))
    }

    // ---- Keys: real key presses and the `press` IPC call ----
    function handle(key) {
        if (ask) {
            if (key === "y" || key === "enter") end()
            else if (key === "n" || key === "esc") ask = null
            else return false
            return true
        }
        if (view.item && view.item.handle(key)) return true
        switch (key) {
        case "l": step(1); break
        case "h": step(-1); break
        case "b": launch(["kitty", "-e", "btop"]); break
        case "esc": hide(); break
        default: {
            const i = "123456".indexOf(key)
            if (key.length !== 1 || i < 0 || i >= pages.length) return false
            go(pages[i].id)
        }
        }
        return true
    }
    function keyName(event) {
        const shift = event.modifiers & Qt.ShiftModifier
        switch (event.key) {
        case Qt.Key_Down: return "j"
        case Qt.Key_Up: return "k"
        case Qt.Key_Left: case Qt.Key_Backtab: return "h"
        case Qt.Key_Right: case Qt.Key_Tab: return "l"
        case Qt.Key_Home: return "g"
        case Qt.Key_End: return "G"
        case Qt.Key_Return: case Qt.Key_Enter: return "enter"
        case Qt.Key_Delete: return shift ? "X" : "x"
        case Qt.Key_Escape: case Qt.Key_Q: return "esc"
        case Qt.Key_G: return shift ? "G" : "g"
        case Qt.Key_X: return shift ? "X" : "x"
        }
        return event.text
    }

    IpcHandler {
        target: "system"
        // toggle <page>: a click in the bar. The same page again closes it, another
        // one switches; a peek counts as "not open", so the click pins it.
        // An empty page ("") means the one shown last.
        function toggle(page: string): void {
            if (sys.open && !sys.peek.active && (page === "" || page === sys.page)) sys.hide()
            else sys.show(page || sys.page)
        }
        function open(page: string): void { sys.show(page || sys.page) }
        function close(): void { sys.hide() }
        function networks(): void { sys.show("network"); sys.wifiList = true }
        // For checking without looking.
        function status(): string {
            return JSON.stringify({ open: sys.open, peek: sys.peek.active, page: sys.page, feed: feed.running,
                loaded: view.status === Loader.Ready, height: Math.round(card.height), width: Math.round(card.width),
                points: sys.cpuPast.length, scan: sys.scan ? sys.scan.groups.length : 0, speed: sys.speed,
                ask: sys.ask, message: sys.message })
        }
        // A key, as if typed: h l j k g G 1-6 x X y n b s t r esc ...
        function press(key: string): void { sys.handle(key) }
    }

    PanelWindow {
        visible: sys.open
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal          // below the bar
        WlrLayershell.layer: TouchMode.panelLayer
        WlrLayershell.namespace: "quickshell-system"
        // A peek takes no keys, and only the card takes clicks (mask).
        WlrLayershell.keyboardFocus: sys.open && !sys.peek.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: sys.peek.active ? cardRegion : null
        Region { id: cardRegion; item: card }
        screen: sys.peek.screen                       // a peek opens on the bar's screen

        MouseArea { anchors.fill: parent; onClicked: sys.hide() }     // a click elsewhere closes
        Connections { target: sys; function onTakeKeys() { card.forceActiveFocus() } }
        Connections {                                // pinned: the keys go to the card
            target: sys.peek
            function onActiveChanged() { if (!sys.peek.active && sys.open) card.forceActiveFocus() }
        }

        Rectangle {
            id: card
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: 8
            width: Math.min(580, parent.width - 16)
            height: Math.min(parent.height - 16, body.y + (view.item ? view.item.implicitHeight : 300) + 48)
            Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            color: Theme.background
            border.width: 1; border.color: Theme.border
            focus: true
            clip: true
            Keys.onPressed: e => e.accepted = sys.handle(sys.keyName(e))

            MouseArea { anchors.fill: parent }       // clicks inside don't close
            HoverHandler { id: cardHover }

            // ---- The pages ----
            Row {
                id: tabs
                width: parent.width; height: 42
                Repeater {
                    model: sys.pages
                    Item {
                        id: tab
                        required property var modelData
                        readonly property bool on: sys.page === modelData.id
                        width: tabs.width / sys.pages.length; height: tabs.height
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 1
                            color: Theme.lighterBackground
                            visible: tabHover.hovered && !tab.on
                        }
                        Text {
                            anchors.centerIn: parent
                            text: tab.modelData.icon + " " + tab.modelData.name
                            color: tab.on ? Theme.foreground : Theme.muted
                            font.family: Theme.font; font.pixelSize: 13; font.bold: tab.on
                        }
                        HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: sys.go(tab.modelData.id) }
                    }
                }
            }
            Rectangle { y: tabs.height; width: parent.width; height: 1; color: Theme.border }
            Rectangle {                              // slides below the chosen page's name
                y: tabs.height - 2
                width: tabs.width / sys.pages.length; height: 3
                x: sys.pageIndex * width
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
                    active: sys.open
                    // A page is made anew when it is opened, with `sys` set from the start.
                    Component.onCompleted: load()
                    onActiveChanged: load()
                    function load() {
                        if (active) setSource(sys.pages[sys.pageIndex].source, { sys: sys })
                    }
                    Connections { target: sys; function onPageChanged() { view.load() } }
                }
            }

            // ---- Bottom line: the question, a message, or the keys ----
            Text {
                anchors { left: parent.left; leftMargin: 20; right: parent.right; rightMargin: 20; bottom: parent.bottom; bottomMargin: 12 }
                elide: Text.ElideRight
                textFormat: Text.PlainText           // contains a program's name
                text: sys.ask ? (sys.ask.force ? "Kill " : "Close ") + sys.ask.name
                                + (sys.ask.pids.length > 1 ? " (" + sys.ask.pids.length + " processes)" : "") + "? Unsaved work may be lost.  y / n"
                    : sys.message !== "" ? sys.message
                    : sys.peek.active ? "Click the bar item to keep this open"
                    : "h l page   " + (view.item ? view.item.keys : "")
                color: sys.ask ? Theme.yellow : (sys.message !== "" ? Theme.foreground : Theme.muted)
                font.family: Theme.font; font.pixelSize: 11
            }
        }
    }
}

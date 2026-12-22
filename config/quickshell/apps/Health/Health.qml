// Health panel: what the machine is doing right now. CPU (every core,
// frequency, temperature), memory and swap, disks, GPU, network, battery
// health, uptime, and the busiest processes, which can be ended from here.
// Open / close: click CPU or RAM in the bar (`qs ipc call health toggle`).
// Keys: j / k (↓ ↑) choose a process, g / G first / last, c / m sort by CPU /
// memory (Tab switches), x end it (asks first; X = force), b btop,
// Esc / q close.
//
// Light: the numbers come from ./health-data, which only runs while the
// panel is open (a new reading every 2 s) and is stopped when it closes.
//
// Hover: with the Quickshell bar, resting the mouse on CPU or RAM shows this
// card as a "peek" (no keys, closes when the mouse leaves; common/Peek.qml);
// a click pins it. The readings run only while it is shown, peek or not.
//
// Fallback without Quickshell, and for everything this does not show: btop
// (SUPER+SHIFT+T, or a right click on CPU / RAM in the bar).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common

Scope {
    id: hp

    property bool open: false
    property var d: null                  // the last reading
    property string sort: "cpu"           // "cpu" | "mem"
    property int index: 0                 // selected process row
    property int selectedPid: -1          // ... followed by pid, so it stays put while the list reorders
    property var ask: null                // { pid, name, force }: "end this process?"
    property string message: ""
    readonly property var rows: !d ? [] : (sort === "cpu" ? d.procs.by_cpu : d.procs.by_mem)

    function show() { if (!open) { message = ""; ask = null } peek.pin(); open = true }
    function hide() { open = false; ask = null; peek.reset() }

    // Hover preview from the bar (see common/Peek.qml).
    Peek { id: peekState; cardHovered: cardHover.hovered }
    property alias peek: peekState             // read by the bar (PeekLink)
    function peekOpen(screen, owner) {
        if (open && !peek.active) return              // open normally: leave it
        if (!open) { message = ""; ask = null }
        peek.take(screen, owner)
        open = true
    }
    function peekClose(owner) { if (peek.active && peek.owner === owner) hide() }

    // ---- Formatting ----
    function size(bytes) {
        const units = ["B", "KiB", "MiB", "GiB", "TiB"]
        let v = bytes, i = 0
        while (v >= 1024 && i < units.length - 1) { v /= 1024; i++ }
        return (i < 2 ? Math.round(v) : v.toFixed(1)) + " " + units[i]
    }
    function rate(bytesPerSecond) { return size(bytesPerSecond) + "/s" }
    function span(s) {
        const dd = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
        return (dd ? dd + " d " : "") + (dd || h ? h + " h " : "") + m + " min"
    }
    function share(part, whole) { return whole > 0 ? 100 * part / whole : 0 }

    // ---- Data: only while open ----
    Process {
        id: feed
        running: hp.open
        command: [Quickshell.env("HOME") + "/.config/quickshell/apps/Health/health-data", "2"]
        stdout: SplitParser {
            onRead: line => {
                try { hp.d = JSON.parse(line) } catch (e) { return }
                // Keep the selection on the same process.
                const i = hp.rows.findIndex(r => r.pid === hp.selectedPid)
                if (i >= 0) hp.index = i
                else hp.select(Math.min(hp.index, hp.rows.length - 1))
            }
        }
    }
    function select(i) {
        if (!rows.length) { index = 0; selectedPid = -1; return }
        index = Math.max(0, Math.min(rows.length - 1, i))
        selectedPid = rows[index].pid
    }

    // ---- Ending a process: always asked first ----
    Process {
        id: killer
        property string what: ""
        stderr: StdioCollector { id: killErr }
        onExited: code => hp.message = code === 0 ? what : ("Could not end it: " + (killErr.text.trim() || "not allowed"))
    }
    function askKill(force) {
        const r = rows[index]
        if (!r) return
        if (!r.mine) { message = r.name + " belongs to another user (root?): end it from a terminal with sudo"; return }
        ask = { pid: r.pid, name: r.name, force: force }
    }
    function kill() {
        if (!ask || killer.running) return
        // The pid is a number from /proc, passed as its own argument: no shell.
        killer.what = (ask.force ? "Killed " : "Asked to end ") + ask.name + " (" + ask.pid + ")"
        killer.command = ["kill", ask.force ? "-KILL" : "-TERM", "--", String(parseInt(ask.pid))]
        ask = null
        killer.running = true
    }

    // ---- Keys: real key presses and the `press` IPC call ----
    function handle(key) {
        if (ask) {
            if (key === "y" || key === "enter") kill()
            else if (key === "n" || key === "esc") ask = null
            else return false
            return true
        }
        switch (key) {
        case "j": select(index + 1); break
        case "k": select(index - 1); break
        case "g": select(0); break
        case "G": select(rows.length - 1); break
        case "c": sort = "cpu"; select(0); break
        case "m": sort = "mem"; select(0); break
        case "tab": sort = sort === "cpu" ? "mem" : "cpu"; select(0); break
        case "x": askKill(false); break
        case "X": askKill(true); break
        case "b": hide(); Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", "btop"]); break
        case "esc": hide(); break
        default: return false
        }
        return true
    }
    function keyName(event) {
        const shift = event.modifiers & Qt.ShiftModifier
        switch (event.key) {
        case Qt.Key_Down: return "j"
        case Qt.Key_Up: return "k"
        case Qt.Key_Home: return "g"
        case Qt.Key_End: return "G"
        case Qt.Key_Tab: case Qt.Key_Left: case Qt.Key_Right: case Qt.Key_H: case Qt.Key_L: return "tab"
        case Qt.Key_Return: case Qt.Key_Enter: return "enter"
        case Qt.Key_Delete: return shift ? "X" : "x"
        case Qt.Key_Escape: case Qt.Key_Q: return "esc"
        case Qt.Key_G: return shift ? "G" : "g"
        case Qt.Key_X: return shift ? "X" : "x"
        }
        return event.text
    }

    IpcHandler {
        target: "health"
        // A peek counts as "not open": the click pins it instead of closing it.
        function toggle(): void { if (hp.open && !hp.peek.active) hp.hide(); else hp.show() }
        function open(): void { hp.show() }
        function close(): void { hp.hide() }
        // For checking without looking.
        function status(): string {
            const r = hp.rows[hp.index]
            return (hp.open ? "open" : "closed") + " | data: " + (hp.d ? "yes" : "no") + " | feed: " + (feed.running ? "running" : "stopped")
                 + " | sort: " + hp.sort + " | selected: " + (r ? r.name + " (" + r.pid + ")" : "-")
                 + (hp.ask ? " | asking: end " + hp.ask.name + " (" + hp.ask.pid + ")" : "")
                 + (hp.message ? " | " + hp.message : "")
        }
        // A key, as if typed: j k g G c m tab x X y n b esc.
        function press(key: string): void { hp.handle(key) }
    }

    PanelWindow {
        visible: hp.open
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal          // below the bar
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-health"
        // A peek takes no keys, and only the card takes clicks (mask).
        WlrLayershell.keyboardFocus: hp.open && !hp.peek.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: hp.peek.active ? cardRegion : null
        Region { id: cardRegion; item: card }
        screen: hp.peek.screen                       // a peek opens on the bar's screen

        MouseArea { anchors.fill: parent; onClicked: hp.hide() }     // a click elsewhere closes
        Connections {                                // pinned: the keys go to the card
            target: hp.peek
            function onActiveChanged() { if (!hp.peek.active && hp.open) card.forceActiveFocus() }
        }

        Rectangle {
            id: card
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: 8
            width: Math.min(940, parent.width - 16)
            height: Math.min(parent.height - 16, Math.max(left.height, right.height) + header.height + 62)
            color: Theme.background
            border.width: 1; border.color: Theme.border
            focus: true
            clip: true
            Keys.onPressed: e => e.accepted = hp.handle(hp.keyName(e))

            MouseArea { anchors.fill: parent }       // clicks inside don't close
            HoverHandler { id: cardHover }
            Rectangle {                              // accent line on top, like the other cards
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 3; color: Theme.accent
            }

            // ---- Header: title, uptime, load ----
            Item {
                id: header
                x: 20; y: 16
                width: parent.width - 40; height: 30
                Text {
                    text: "System health"
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 18; font.bold: true
                }
                Text {
                    anchors { right: parent.right; baseline: parent.children[0].baseline }
                    text: !hp.d ? "Measuring…"
                        : "up " + hp.span(hp.d.uptime) + "   ·   load " + hp.d.cpu.load.map(l => l.toFixed(2)).join("  ")
                          + "   ·   " + hp.d.procs.count + " processes"
                    color: Theme.muted
                    font.family: Theme.font; font.pixelSize: 12
                }
            }

            // ---- Left: the meters ----
            Column {
                id: left
                x: 20
                anchors.top: header.bottom
                anchors.topMargin: 6
                width: 400
                spacing: 5
                visible: !!hp.d

                Heading {
                    text: "CPU"
                    note: hp.d ? hp.d.cpu.model : ""
                }
                Meter {
                    label: "All cores"
                    valueWidth: 200
                    share: hp.d ? hp.d.cpu.total : 0
                    value: hp.d ? hp.d.cpu.total.toFixed(0) + " %"
                           + (hp.d.cpu.freq ? "  ·  " + (hp.d.cpu.freq / 1000).toFixed(1) + " GHz" : "")
                           + (hp.d.cpu.temp ? "  ·  " + hp.d.cpu.temp + " °C" : "") : ""
                }
                // One small bar per core.
                Flow {
                    width: parent.width
                    spacing: 4
                    Repeater {
                        model: hp.d ? hp.d.cpu.cores : []
                        Rectangle {
                            required property real modelData
                            required property int index
                            width: Math.max(18, Math.floor((left.width - 4 * 15) / 16)); height: 34
                            color: Theme.lighterBackground
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: parent.height * Math.min(1, parent.modelData / 100)
                                color: parent.modelData >= 90 ? Theme.red : (parent.modelData >= 75 ? Theme.yellow : Theme.accent)
                                Behavior on height { NumberAnimation { duration: 250 } }
                            }
                            Text {
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 2 }
                                text: parent.index
                                color: Theme.muted
                                font.family: Theme.font; font.pixelSize: 9
                            }
                        }
                    }
                }

                Heading { text: "Memory" }
                Meter {
                    label: "RAM"
                    share: hp.d ? hp.share(hp.d.mem.used, hp.d.mem.total) : 0
                    value: hp.d ? hp.size(hp.d.mem.used) + " / " + hp.size(hp.d.mem.total) : ""
                }
                Meter {
                    visible: !!hp.d && hp.d.mem.swap_total > 0
                    label: "Swap"
                    warn: 50; bad: 80
                    share: hp.d ? hp.share(hp.d.mem.swap_used, hp.d.mem.swap_total) : 0
                    value: hp.d ? hp.size(hp.d.mem.swap_used) + " / " + hp.size(hp.d.mem.swap_total) : ""
                }

                Heading { text: "Disks"; note: "used / size  ·  free" }
                Repeater {
                    model: hp.d ? hp.d.disks : []
                    Meter {
                        required property var modelData
                        label: modelData.mount
                        warn: 80; bad: 92
                        share: hp.share(modelData.used, modelData.total)
                        value: hp.size(modelData.used) + " / " + hp.size(modelData.total) + "  ·  " + hp.size(modelData.free)
                        // The long value text needs room: shorter label column.
                        labelWidth: 70
                        valueWidth: 236
                    }
                }

                Heading { visible: gpuRows.count > 0; text: "GPU" }
                Repeater {
                    id: gpuRows
                    model: hp.d ? hp.d.gpus : []
                    Meter {
                        required property var modelData
                        label: modelData.name
                        labelWidth: modelData.busy === null ? 190 : 86
                        share: modelData.busy === null ? -1 : modelData.busy
                        value: (modelData.busy === null ? "load not readable" : modelData.busy + " %")
                               + (modelData.vram_total ? "  ·  " + hp.size(modelData.vram_used) + " / " + hp.size(modelData.vram_total) : "")
                               + (modelData.temp ? "  ·  " + modelData.temp + " °C" : "")
                    }
                }

                Heading { visible: netRows.count > 0; text: "Network"; note: "↓ received  ·  ↑ sent" }
                Repeater {
                    id: netRows
                    model: hp.d ? hp.d.net : []
                    Meter {
                        required property var modelData
                        label: modelData.name
                        share: -1
                        value: "↓ " + hp.rate(modelData.down) + "     ↑ " + hp.rate(modelData.up)
                    }
                }

                Heading { visible: !!hp.d && !!hp.d.battery; text: "Battery" }
                Meter {
                    visible: !!hp.d && !!hp.d.battery
                    readonly property var b: (hp.d && hp.d.battery) || ({})
                    label: "Charge"
                    valueWidth: 236
                    warn: 101; bad: 101                  // a full battery is not a warning
                    share: b.percent ?? 0
                    value: (b.percent ?? "?") + " %  ·  " + (b.status ?? "") + (b.watts ? "  ·  " + b.watts + " W" : "")
                }
                Meter {
                    visible: !!hp.d && !!hp.d.battery && hp.d.battery.health !== null
                    readonly property var b: (hp.d && hp.d.battery) || ({})
                    label: "Health"
                    valueWidth: 200
                    warn: 101; bad: 101
                    share: b.health ?? 0
                    value: (b.health ?? "?") + " % of new" + (b.cycles ? "  ·  " + b.cycles + " cycles" : "")
                }
            }

            // ---- Right: processes ----
            Column {
                id: right
                anchors { left: left.right; leftMargin: 28; right: parent.right; rightMargin: 20; top: header.bottom; topMargin: 6 }
                spacing: 2
                visible: !!hp.d

                Heading {
                    text: "Processes"
                    note: "sorted by " + (hp.sort === "cpu" ? "CPU (100 % = one core)" : "memory") + "   ·   c / m"
                }
                Repeater {
                    model: hp.rows
                    Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool sel: index === hp.index
                        width: right.width; height: 22
                        color: sel ? Theme.selection : (rh.hovered ? Theme.lighterBackground : "transparent")
                        Text {
                            x: 6; width: parent.width - 210
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            text: row.modelData.name
                            textFormat: Text.PlainText   // process names are chosen by the program
                            color: row.modelData.mine ? Theme.foreground : Theme.muted
                            font.family: Theme.font; font.pixelSize: 12
                        }
                        Text {
                            x: parent.width - 200; width: 60
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            text: row.modelData.pid
                            color: Theme.muted
                            font.family: Theme.font; font.pixelSize: 11
                        }
                        Text {
                            x: parent.width - 132; width: 54
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            text: row.modelData.cpu.toFixed(1) + " %"
                            color: row.modelData.cpu >= 90 ? Theme.red : (hp.sort === "cpu" ? Theme.foreground : Theme.darkForeground)
                            font.family: Theme.font; font.pixelSize: 12
                        }
                        Text {
                            x: parent.width - 76; width: 70
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            text: hp.size(row.modelData.mem)
                            color: hp.sort === "mem" ? Theme.foreground : Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 12
                        }
                        HoverHandler { id: rh }
                        MouseArea { anchors.fill: parent; onClicked: hp.select(row.index) }
                    }
                }
            }

            // ---- Bottom line: the question, a message, or the keys ----
            Text {
                anchors { left: parent.left; leftMargin: 20; right: parent.right; rightMargin: 20; bottom: parent.bottom; bottomMargin: 12 }
                elide: Text.ElideRight
                textFormat: Text.PlainText   // contains a process name
                text: hp.ask ? (hp.ask.force ? "Kill " : "End ") + hp.ask.name + " (" + hp.ask.pid + ")?"
                               + (hp.ask.force ? " It gets no chance to save." : " It is asked to close; unsaved work may be lost.")
                               + "     y / Enter yes     n / Esc no"
                    : hp.message !== "" ? hp.message
                    : "j k choose     c / m sort     x end process (X force)     b btop     Esc close"
                color: hp.ask ? Theme.yellow : (hp.message !== "" ? Theme.foreground : Theme.darkForeground)
                font.family: Theme.font; font.pixelSize: 12
            }
        }
    }
}

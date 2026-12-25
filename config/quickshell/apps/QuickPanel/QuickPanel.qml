// Quick panel: quick access to Wi-Fi, Bluetooth, sound, toggles, media, tools.
// Slides in from the right. The gear opens the settings app (apps/Settings).
// A floating card at the top right, as tall as its content (scrolls when it
// does not fit). Open / close: SUPER+A or the sliders icon at the right end of
// the bar (`qs ipc call quickpanel toggle`).
//
// Keys: j / k (↓ ↑, Tab) move, h / l (← →) change a slider (elsewhere: move),
// Enter / Space toggle or open (a notification: its app), x / Delete dismiss a
// notification, Esc / q close. Mouse: click, right-click a tile = the full app,
// scroll on a slider.
//
// Sections with their own file: MediaSection, NotesSection. Checking without a
// screen: `qs ipc call quickpanel status` and `... press <key>`.
//
// Fallback without Quickshell: the bar's own items (speaker / mic / privacy ->
// the settings app's Sound page, or pavucontrol when Quickshell is not
// running; network, Bluetooth -> the system panel, eye, moon,
// gauge, bell) and the keys for the tools.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs
import qs.common

Scope {
    id: panel

    property bool open: false
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

    // Expanded lists
    property bool wifiOpen: false
    property bool btOpen: false
    property bool outOpen: false
    property bool appsOpen: false
    property bool calOpen: false
    property var pwFor: null               // Wi-Fi network waiting for a password

    function show() {
        open = true
        Players.hold("panel")                  // no other player under the finger
        PanelFocus.current = null
        refreshAll()
    }
    function hide() {
        open = false
        Players.release("panel")
        wifiOpen = btOpen = outOpen = appsOpen = calOpen = false
        pwFor = null
        // Stop a Bluetooth search started here: it keeps the radio busy and
        // costs battery (the Wi-Fi scan already stops with the panel).
        if (bt && bt.discovering) bt.discovering = false
    }
    function run(cmd) { Quickshell.execDetached(cmd) }
    // Close first, then run: screenshots / pickers must not see the panel.
    function closeAndRun(cmd) {
        hide()
        Quickshell.execDetached(["sh", "-c", "sleep 0.35; exec \"$@\"", "sh"].concat(cmd))
    }
    function refreshAll() {
        for (const t of [dndTile, nightTile, modeTile, saverTile, awakeTile]) t.refresh()
        brightRead.running = true
    }

    IpcHandler {
        target: "quickpanel"
        function toggle(): void { if (panel.open) panel.hide(); else panel.show() }
        function open(): void { panel.show() }
        function calendar(): void { panel.show(); panel.calOpen = true }     // the bar's clock
        function close(): void { panel.hide() }
        // For checking without a screen: what is shown and focused.
        function status(): string {
            const c = PanelFocus.current
            return JSON.stringify({
                open: panel.open, height: card.height,
                focus: c ? panel.stopName(c) : "",
                stops: PanelFocus.ordered(content).map(s => panel.stopName(s)),
                lists: { calendar: panel.calOpen, outputs: panel.outOpen, apps: panel.appsOpen,
                         wifi: panel.wifiOpen, bluetooth: panel.btOpen },
                tiles: { dnd: dndTile.on, night: nightTile.on, performance: modeTile.on, awake: awakeTile.on },
                brightness: Math.round(panel.brightness * 100),
                privacy: { mic: panel.micUsers, screen: panel.screenUsers, camera: panel.cameraUsers },
                player: panel.player ? panel.player.identity : "",
                notes: { count: notes.count, shown: notesSec.shown.map(n => n.id + " " + n.summary),
                         more: notesSec.more, height: notesSec.height } })
        }
        // Press a key as if typed (testing): j k h l x q enter space esc tab up down left right delete.
        function press(key: string): void {
            const named = { enter: Qt.Key_Return, space: Qt.Key_Space, esc: Qt.Key_Escape, tab: Qt.Key_Tab,
                            up: Qt.Key_Up, down: Qt.Key_Down, left: Qt.Key_Left, right: Qt.Key_Right,
                            "delete": Qt.Key_Delete }
            const k = named[key] ?? (key.length === 1 ? Qt.Key_A + key.toLowerCase().charCodeAt(0) - 97 : undefined)
            if (panel.open && k !== undefined) card.key(k)
        }
    }
    // A short name for a focus stop (status): its label, tip, text or summary.
    function stopName(s) {
        return s.label || s.tip || s.text || (s.note && s.note.summary) || s.icon || "?"
    }

    // ---- Data -----------------------------------------------------------------
    function pct(v) { return v > 1 ? v / 100 : v }          // 0..1 or 0..100 -> 0..1

    readonly property var wifiDev: {
        for (const d of Networking.devices.values) if (d.type === DeviceType.Wifi) return d
        return null
    }
    readonly property var wiredDev: {
        for (const d of Networking.devices.values) if (d.type === DeviceType.Wired) return d
        return null
    }
    property string wifiFailed: ""          // the network that could not connect
    readonly property var wifiConnected: {
        if (!wifiDev) return null
        for (const n of wifiDev.networks.values) if (n.connected) return n
        return null
    }
    readonly property var networks: wifiDev
        ? wifiDev.networks.values.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known)
                                                         || (b.signalStrength - a.signalStrength))
        : []

    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btDevices: bt
        ? bt.devices.values.filter(d => d.paired || (bt.discovering && d.name))
                           .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired))
        : []
    readonly property var btConnected: btDevices.filter(d => d.connected)

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    PwNodeLinkTracker { id: sinkLinks; node: panel.sink }
    readonly property var appStreams: {
        const out = []
        const groups = sinkLinks.linkGroups
        for (let i = 0; i < groups.length; i++) {
            const n = groups[i].source
            if (n && n.audio && !out.includes(n)) out.push(n)
        }
        return out
    }
    PwObjectTracker { objects: [panel.sink, panel.source].concat(panel.outputs).concat(panel.appStreams).concat(panel.inStreams) }

    // ---- Privacy: who is using the mic, the screen, the camera ----
    // Pipewire streams that *read* audio (mic) or video (screen share, Pipewire
    // cameras); volume meters (stream.monitor) are ignored, like Waybar does.
    // Cameras opened directly (/dev/video*) come from `privacy apps`.
    readonly property var inStreams: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink
        && n.type !== PwNodeType.AudioOutStream)
    function streamsOf(cls) {
        return inStreams.filter(n => n.properties && n.properties["media.class"] === cls
                                     && n.properties["stream.monitor"] !== "true")
    }
    function names(list) { return [...new Set(list.map(n => nodeName(n)))].join(", ") }
    readonly property string micUsers: names(streamsOf("Stream/Input/Audio"))
    readonly property string screenUsers: names(streamsOf("Stream/Input/Video"))
    property string cameraUsers: ""
    Process {
        id: camRead
        command: [panel.bin + "privacy", "apps"]
        stdout: StdioCollector { onStreamFinished: panel.cameraUsers = text.trim().split("\n").filter(x => x).join(", ") }
    }
    Timer { interval: 3000; repeat: true; running: panel.open; triggeredOnStart: true; onTriggered: camRead.running = true }
    function nodeName(n) {
        if (!n) return ""
        const p = n.properties || {}
        return p["application.name"] || n.description || n.nickname || n.name
    }

    readonly property var player: Players.current       // the same as in the media card
    readonly property var battery: UPower.displayDevice

    // Brightness, two ways:
    //  - a backlight (laptop screen): brightnessctl changes the real backlight;
    //  - no backlight (external monitors, the VM): software dimming through
    //    hyprsunset's gamma (a colour filter: dims, but saves no power). Kept at
    //    20 % or more so the screen never goes black. hyprsunset's 07:00
    //    profile and switching the night light reset it to 100 %.
    property real brightness: 1
    property bool hasBacklight: false
    Process {
        id: brightRead
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",")      // name,class,current,percent%,max
                panel.hasBacklight = f.length >= 4
                if (panel.hasBacklight) panel.brightness = parseInt(f[3]) / 100
                else gammaRead.running = true
            }
        }
    }
    Process {
        id: gammaRead
        command: ["hyprctl", "hyprsunset", "gamma"]           // prints e.g. "90"
        stdout: StdioCollector {
            onStreamFinished: { const g = parseFloat(text); if (!isNaN(g)) panel.brightness = g / 100 }
        }
    }
    function setBrightness(v) {
        if (hasBacklight) {
            brightness = Math.max(0.01, v)             // never fully off
            run(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(brightness * 100) + "%"])
        } else {
            brightness = Math.max(0.2, v)              // software dimming: never below 20 %
            run(["hyprctl", "hyprsunset", "gamma", String(Math.round(brightness * 100))])
        }
    }

    NotifyWatch { id: notes }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Binding {
        when: panel.wifiDev !== null
        target: panel.wifiDev
        property: "scannerEnabled"
        value: panel.open && panel.wifiOpen
    }

    // ---- Window -------------------------------------------------------------------
    PanelWindow {
        id: win
        visible: panel.open || card.slide > 0
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal        // stays below the bar
        WlrLayershell.layer: TouchMode.panelLayer
        WlrLayershell.namespace: "quickshell-quickpanel"
        WlrLayershell.keyboardFocus: panel.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: panel.hide() }   // click outside closes

        Rectangle {
            id: card
            readonly property int margin: 10
            property real slide: panel.open ? 1 : 0
            Behavior on slide { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            width: 404
            height: Math.min(parent.height - 2 * margin, content.height + 2 * 14 + 3)
            y: margin
            x: parent.width - slide * (width + margin)
            color: Theme.background
            border.width: 1
            border.color: Theme.border
            focus: true

            Rectangle {                              // accent line on top
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 3
                color: Theme.accent
            }

            MouseArea { anchors.fill: parent }       // clicks inside don't close

            Keys.onPressed: e => { if (card.key(e.key)) e.accepted = true }
            function key(k) {
                switch (k) {
                case Qt.Key_Escape: case Qt.Key_Q: panel.hide(); break
                case Qt.Key_J: case Qt.Key_Down: case Qt.Key_Tab: card.go(1); break
                case Qt.Key_K: case Qt.Key_Up: case Qt.Key_Backtab: card.go(-1); break
                case Qt.Key_H: case Qt.Key_Left: card.side(-1); break
                case Qt.Key_L: case Qt.Key_Right: card.side(1); break
                case Qt.Key_X: case Qt.Key_Delete:      // dismiss a notification
                    if (PanelFocus.current && PanelFocus.current.dismissable) PanelFocus.current.dismissed(); break
                case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                    if (PanelFocus.current) PanelFocus.current.activate(); break
                default: return false
                }
                return true
            }
            function go(d) {
                const c = PanelFocus.move(content, d)
                if (!c) return
                const p = c.mapToItem(content, 0, 0)
                if (p.y < flick.contentY) flick.contentY = Math.max(0, p.y - 12)
                else if (p.y + c.height > flick.contentY + flick.height)
                    flick.contentY = p.y + c.height - flick.height + 12
            }
            function side(d) {
                const c = PanelFocus.current
                if (c && c.adjustable) c.adjust(d); else go(d)
            }

            Flickable {
                id: flick
                anchors.fill: parent
                anchors.margins: 14
                anchors.topMargin: 17
                clip: true
                contentWidth: width
                contentHeight: content.height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: content
                    width: flick.width
                    spacing: 10

                    // ---- 1. Header: time, battery, lock / power / settings ----
                    Item {
                        width: parent.width; height: 58
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text {
                                text: Qt.formatDateTime(clock.date, "HH:mm")
                                color: timeHover.hovered ? Theme.accent : Theme.foreground
                                font.family: Theme.font; font.pixelSize: 30; font.bold: true
                                HoverHandler { id: timeHover }
                                MouseArea { anchors.fill: parent; onClicked: panel.calOpen = !panel.calOpen }
                            }
                            Text {
                                text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                                    + (panel.battery && panel.battery.isLaptopBattery
                                       ? "   󰁹 " + Math.round(panel.pct(panel.battery.percentage) * 100) + "%"
                                         + (panel.battery.timeToEmpty > 0
                                            ? " · " + Math.floor(panel.battery.timeToEmpty / 3600) + " h "
                                              + Math.round(panel.battery.timeToEmpty % 3600 / 60) + " min left" : "")
                                       : "")
                                color: dateHover.hovered ? Theme.accent : Theme.muted
                                font.family: Theme.font; font.pixelSize: 12
                                HoverHandler { id: dateHover }
                                MouseArea { anchors.fill: parent; onClicked: panel.calOpen = !panel.calOpen }
                            }
                        }
                        Row {
                            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            spacing: 6
                            IconButton { size: 34; icon: "󰃭"; tip: "Calendar"; highlighted: panel.calOpen; onActivated: panel.calOpen = !panel.calOpen }
                            IconButton { size: 34; icon: "󰌾"; tip: "Lock (SUPER+CTRL+L)"; onActivated: panel.closeAndRun(["loginctl", "lock-session"]) }
                            IconButton { size: 34; icon: "󰐥"; tip: "Power menu (SUPER+ESC)"; onActivated: panel.closeAndRun([panel.bin + "power-menu"]) }
                            IconButton { size: 34; icon: "󰒓"; tip: "Settings (SUPER+CTRL+S)"; onActivated: panel.closeAndRun(["qs", "ipc", "call", "settings", "open"]) }
                        }
                    }

                    // ---- Calendar (date / calendar button) ----
                    Block {
                        visible: panel.calOpen
                        Calendar { width: parent.width; today: clock.date }
                    }

                    // ---- Privacy: red while an app uses the mic, screen or camera ----
                    Rectangle {
                        width: parent.width
                        visible: panel.micUsers !== "" || panel.screenUsers !== "" || panel.cameraUsers !== ""
                        height: privCol.height + 16
                        color: Theme.red
                        Column {
                            id: privCol
                            x: 12; y: 8; width: parent.width - 24
                            spacing: 2
                            Repeater {
                                model: [["󰍬", "Microphone", panel.micUsers],
                                        ["󰹑", "Screen shared with", panel.screenUsers],
                                        ["󰄀", "Camera", panel.cameraUsers]].filter(r => r[2] !== "")
                                Text {
                                    required property var modelData
                                    width: parent.width
                                    text: modelData[0] + "  " + modelData[1] + ": " + modelData[2]
                                    elide: Text.ElideRight
                                    color: Theme.background
                                    font.family: Theme.font; font.pixelSize: 12; font.bold: true
                                }
                            }
                        }
                        // Settings > Sound > "Apps using the microphone": which app, mute
                        // it there (pavucontrol's Recording tab only if that fails).
                        MouseArea {
                            anchors.fill: parent
                            onClicked: panel.closeAndRun(["sh", "-c",
                                "qs ipc call settings find recording || uwsm app -- pavucontrol --tab=2"])
                        }
                    }

                    // ---- 2. Toggles ----
                    Grid {
                        id: grid
                        width: parent.width
                        columns: 3
                        spacing: 8
                        readonly property real cell: (width - 2 * spacing) / 3

                        Tile {
                            width: grid.cell
                            icon: Networking.wifiEnabled ? "󰤨" : "󰤭"
                            label: "Wi-Fi"
                            available: panel.wifiDev !== null
                            on: Networking.wifiEnabled && panel.wifiDev !== null
                            sub: !panel.wifiDev ? (panel.wiredDev && panel.wiredDev.connected ? "wired in use" : "no adapter")
                               : !Networking.wifiEnabled ? "off"
                               : panel.wifiConnected ? panel.wifiConnected.name : "not connected"
                            onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                            onRightClicked: panel.closeAndRun(["qs", "ipc", "call", "system", "networks"])
                        }
                        Tile {
                            width: grid.cell
                            icon: panel.bt && panel.bt.enabled ? "󰂯" : "󰂲"
                            label: "Bluetooth"
                            available: panel.bt !== null
                            on: panel.bt !== null && panel.bt.enabled
                            sub: !panel.bt ? "no adapter" : !panel.bt.enabled ? "off"
                               : panel.btConnected.length ? panel.btConnected.map(d => d.name).join(", ") : "on"
                            onToggled: panel.bt.enabled = !panel.bt.enabled
                            onRightClicked: panel.closeAndRun(["qs", "ipc", "call", "system", "open", "bluetooth"])
                        }
                        Tile {
                            id: dndTile
                            width: grid.cell
                            icon: "󰂛"; label: "Do not disturb"
                            sub: on ? "popups hidden" : "off"
                            on: notes.dnd                     // live from swaync
                            toggleCommand: ["swaync-client", "-d", "-sw"]
                        }
                        Tile {
                            id: nightTile
                            width: grid.cell
                            icon: "󰖔"; label: "Night light"
                            sub: on ? "warm screen" : "off"
                            stateCommand: [panel.bin + "night-light", "status"]
                            toggleCommand: [panel.bin + "night-light", "toggle"]
                            parse: t => { try { return JSON.parse(t).class === "on" } catch (e) { return false } }
                        }
                        Tile {
                            id: modeTile
                            width: grid.cell
                            icon: "󰓅"; label: "Performance"
                            sub: on ? "effects off" : "normal"
                            stateCommand: [panel.bin + "modectl", "get"]
                            toggleCommand: [panel.bin + "modectl", "toggle"]
                            parse: t => t.trim() === "performance"
                        }
                        Tile {
                            // Only on laptops: power-saver profile + effects off
                            // (modules/power, modectl's third mode).
                            id: saverTile
                            width: grid.cell
                            visible: !!(panel.battery && panel.battery.isLaptopBattery)
                            icon: "󰌪"; label: "Battery saver"
                            sub: on ? "saving power" : "off"
                            stateCommand: [panel.bin + "modectl", "get"]
                            toggleCommand: [panel.bin + "modectl", "toggle-saver"]
                            parse: t => t.trim() === "saver"
                        }
                        Tile {
                            id: awakeTile
                            width: grid.cell
                            icon: "󰅶"; label: "Stay awake"
                            sub: on ? "no lock / sleep" : "off"
                            stateCommand: [panel.bin + "stay-awake", "status"]
                            toggleCommand: [panel.bin + "stay-awake", "toggle"]
                            parse: t => { try { return JSON.parse(t).class === "on" } catch (e) { return false } }
                        }
                        Tile {
                            width: grid.cell
                            icon: "󰆽"; label: "Touch mode"
                            sub: on ? "dock and swipes" : "off"
                            on: TouchMode.on                  // touch.lua decides (modules/touch)
                            onToggled: { panel.hide(); TouchMode.ctl(["toggle"]) }
                        }
                    }

                    // ---- 3. Brightness (its own box: it is about the screen, not sound) ----
                    Block {
                        Heading { text: panel.hasBacklight ? "Brightness" : "Brightness (software dimming)" }
                        PSlider {
                            width: parent.width
                            value: panel.brightness
                            icon: "󰖙"            // a plain sun (nf-md-weather_sunny)
                            onMoved: v => panel.setBrightness(v)
                        }
                    }

                    // ---- 4. Sound ----
                    Block {
                        Heading { text: "Sound" }
                        PSlider {
                            width: parent.width
                            readonly property var a: panel.sink ? panel.sink.audio : null
                            muted: a ? a.muted : false
                            value: a ? a.volume : 0
                            icon: muted ? "󰝟" : "󰕾"
                            onMoved: v => { if (a) { a.volume = v; a.muted = false } }
                            onIconClicked: if (a) a.muted = !a.muted
                        }
                        ListRow {
                            width: parent.width
                            icon: "󰓃"
                            text: panel.sink ? panel.sink.description : "no output"
                            detail: panel.outputs.length > 1 ? (panel.outOpen ? "▴" : "▾ " + panel.outputs.length + " outputs") : ""
                            onActivated: panel.outOpen = !panel.outOpen && panel.outputs.length > 1
                        }
                        Repeater {
                            model: panel.outOpen && panel.outputs.length > 1 ? panel.outputs : []
                            ListRow {
                                required property var modelData
                                width: parent.width
                                icon: modelData === panel.sink ? "󰄬" : ""
                                text: modelData.description
                                active: modelData === panel.sink
                                onActivated: Pipewire.preferredDefaultAudioSink = modelData
                            }
                        }
                        PSlider {
                            width: parent.width
                            visible: panel.source !== null
                            readonly property var a: panel.source ? panel.source.audio : null
                            muted: a ? a.muted : false
                            value: a ? a.volume : 0
                            icon: muted ? "󰍭" : "󰍬"
                            onMoved: v => { if (a) { a.volume = v; a.muted = false } }
                            onIconClicked: if (a) a.muted = !a.muted
                        }
                        ListRow {
                            width: parent.width
                            visible: panel.appStreams.length > 0
                            icon: "󰀻"
                            text: "Apps playing sound"
                            detail: panel.appsOpen ? "▴" : "▾ " + panel.appStreams.length
                            onActivated: panel.appsOpen = !panel.appsOpen
                        }
                        Repeater {
                            model: panel.appsOpen ? panel.appStreams : []
                            PSlider {
                                required property var modelData
                                width: parent.width
                                label: panel.nodeName(modelData)
                                muted: modelData.audio.muted
                                value: modelData.audio.volume
                                icon: muted ? "󰝟" : "󰕾"
                                onMoved: v => { modelData.audio.volume = v; modelData.audio.muted = false }
                                onIconClicked: modelData.audio.muted = !modelData.audio.muted
                            }
                        }
                    }

                    // ---- 5. Wi-Fi networks ----
                    Block {
                        spacing: 4
                        visible: panel.wifiDev !== null && Networking.wifiEnabled
                        Heading { text: "Wi-Fi" }
                        ListRow {
                            width: parent.width
                            icon: "󰤨"
                            text: panel.wifiConnected ? panel.wifiConnected.name : "Choose a network"
                            active: panel.wifiConnected !== null
                            detail: panel.wifiOpen ? "▴" : "▾ " + panel.networks.length + " networks"
                            onActivated: panel.wifiOpen = !panel.wifiOpen
                        }
                        Repeater {
                            model: panel.wifiOpen ? panel.networks : []
                            ListRow {
                                required property var modelData
                                readonly property real sig: panel.pct(modelData.signalStrength)
                                readonly property bool secure: modelData.security !== WifiSecurityType.Open
                                width: parent.width
                                icon: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][Math.min(4, Math.floor(sig * 5))]
                                text: modelData.name + (secure ? "  󰌾" : "")
                                active: modelData.connected
                                busy: modelData.stateChanging
                                detail: modelData.connected ? "connected · click to disconnect"
                                      : panel.wifiFailed === modelData.name ? "failed" : modelData.known ? "saved" : ""
                                Connections { target: modelData; function onConnectionFailed() { panel.wifiFailed = modelData.name } }
                                onActivated: {
                                    panel.wifiFailed = ""
                                    if (modelData.connected) modelData.disconnect()
                                    else if (modelData.known || !secure) modelData.connect()
                                    else { panel.pwFor = modelData; pw.text = ""; pw.forceActiveFocus() }
                                }
                            }
                        }
                        // Password for a new network (Enter connects, Esc cancels).
                        Rectangle {
                            width: parent.width; height: 36
                            visible: panel.pwFor !== null
                            color: Theme.lighterBackground
                            border.width: pw.activeFocus ? 2 : 1
                            border.color: pw.activeFocus ? Theme.accent : Theme.border
                            Text {
                                anchors.fill: parent; anchors.leftMargin: 10
                                verticalAlignment: Text.AlignVCenter
                                visible: pw.text === ""
                                text: "Password for " + (panel.pwFor ? panel.pwFor.name : "") + " (Enter)"
                                color: Theme.muted
                                font.family: Theme.font; font.pixelSize: 12
                            }
                            TextInput {
                                id: pw
                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                color: Theme.foreground
                                font.family: Theme.font; font.pixelSize: 13
                                Keys.onReturnPressed: { panel.pwFor.connectWithPsk(text); text = ""; panel.pwFor = null; card.forceActiveFocus() }
                                Keys.onEnterPressed:  { panel.pwFor.connectWithPsk(text); text = ""; panel.pwFor = null; card.forceActiveFocus() }
                                Keys.onEscapePressed: { text = ""; panel.pwFor = null; card.forceActiveFocus() }
                            }
                        }
                    }

                    // ---- 6. Bluetooth devices ----
                    Block {
                        spacing: 4
                        visible: panel.bt !== null && panel.bt.enabled
                        Heading { text: "Bluetooth" }
                        ListRow {
                            width: parent.width
                            icon: "󰂯"
                            text: panel.btConnected.length ? panel.btConnected.map(d => d.name).join(", ") : "Devices"
                            active: panel.btConnected.length > 0
                            detail: panel.btOpen ? "▴" : "▾ " + panel.btDevices.length
                            onActivated: panel.btOpen = !panel.btOpen
                        }
                        Repeater {
                            model: panel.btOpen ? panel.btDevices : []
                            ListRow {
                                required property var modelData
                                width: parent.width
                                icon: modelData.connected ? "󰂱" : "󰂯"
                                text: modelData.name
                                active: modelData.connected
                                busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                                      || modelData.state === BluetoothDeviceState.Disconnecting
                                detail: (modelData.batteryAvailable ? "󰥉 " + Math.round(panel.pct(modelData.battery) * 100) + "%  " : "")
                                      + (modelData.connected ? "connected" : modelData.paired ? "paired" : "new: click to pair")
                                onActivated: {
                                    if (modelData.connected) modelData.disconnect()
                                    else if (modelData.paired) modelData.connect()
                                    else modelData.pair()
                                }
                            }
                        }
                        ListRow {
                            width: parent.width
                            visible: panel.btOpen
                            icon: "󰑐"
                            text: panel.bt && panel.bt.discovering ? "Searching for new devices… (click to stop)" : "Search for new devices"
                            onActivated: panel.bt.discovering = !panel.bt.discovering
                        }
                    }

                    // ---- 7. Media ----
                    MediaSection { player: panel.player; active: panel.open }

                    // ---- 8. Notifications (the newest four; the rest in swaync) ----
                    NotesSection {
                        id: notesSec
                        watch: notes
                        now: clock.date
                        open: panel.open
                        onActed: panel.hide()
                        onCentre: panel.closeAndRun(["swaync-client", "-op", "-sw"])
                    }

                    // ---- 9. Tools ----
                    Column {
                        width: parent.width
                        spacing: 4
                        Row {
                            id: tools
                            width: parent.width
                            spacing: (width - 7 * 38) / 6
                            IconButton { id: t1; icon: "󰹑"; tip: "Screenshot of an area (F12 key or PRINT)"; onActivated: panel.closeAndRun([panel.bin + "screenshot", "region"]) }
                            IconButton { id: t2; icon: "󰈊"; tip: "Colour picker (Fn+SUPER+F12)"; onActivated: panel.closeAndRun(["hyprpicker", "-a"]) }
                            IconButton { id: t3; icon: "󰅌"; tip: "Clipboard history (SUPER+CTRL+V)"; onActivated: panel.closeAndRun([panel.bin + "clipboard-menu"]) }
                            IconButton { id: t4; icon: "󰏘"; tip: "Theme menu (SUPER+CTRL+SHIFT+SPACE)"; onActivated: panel.closeAndRun(["qs", "ipc", "call", "themes", "open"]) }
                            IconButton { id: t5; icon: "󰌌"; tip: "Cheat sheet (SUPER+/)"; onActivated: panel.closeAndRun(["qs", "ipc", "call", "cheatsheet", "open"]) }
                            IconButton { id: t6; icon: "󰍛"; tip: "System: CPU, memory, network, battery, storage (SUPER+CTRL+M)"; onActivated: panel.closeAndRun(["qs", "ipc", "call", "system", "open", ""]) }
                            IconButton { id: t7; icon: "󰍹"; tip: "Screens / projector (SUPER+SHIFT+P)"; onActivated: panel.closeAndRun([panel.bin + "settingsctl", "projector"]) }
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: [t1, t2, t3, t4, t5, t6, t7].find(b => b.showTip)?.tip ?? "Tools"
                            color: Theme.muted
                            font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                }
            }
        }

        onVisibleChanged: if (visible) card.forceActiveFocus()
    }
}

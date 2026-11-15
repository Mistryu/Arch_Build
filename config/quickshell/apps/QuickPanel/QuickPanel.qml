// Quick panel: quick access to Wi-Fi, Bluetooth, sound, toggles, media, tools.
// Slides in from the right. The gear opens the settings app (apps/Settings).
// A floating card at the top right, as tall as its content (scrolls when it
// does not fit). Open / close: SUPER+A or the sliders icon at the right end of
// the bar (`qs ipc call quickpanel toggle`).
//
// Keys: j / k (↓ ↑, Tab) move, h / l (← →) change a slider (elsewhere: move),
// Enter / Space toggle or open, x / Delete dismiss a notification, Esc / q close. Mouse: click, right-click a
// tile = the full app, scroll on a slider.
//
// Fallback without Quickshell: the bar's own items (speaker -> pavucontrol,
// network -> nm-connection-editor, Bluetooth -> blueman, eye, moon, gauge,
// bell) and the keys for the tools.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs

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
        PanelFocus.current = null
        refreshAll()
    }
    function hide() {
        open = false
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
        for (const t of [dndTile, nightTile, modeTile, awakeTile]) t.refresh()
        brightRead.running = true
    }

    IpcHandler {
        target: "quickpanel"
        function toggle(): void { if (panel.open) panel.hide(); else panel.show() }
        function open(): void { panel.show() }
        function calendar(): void { panel.show(); panel.calOpen = true }     // the bar's clock
        function close(): void { panel.hide() }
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

    readonly property var player: {
        const ps = Mpris.players.values
        return ps.find(p => p.isPlaying) ?? ps[0] ?? null
    }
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
    // How many notifications fit: the card grows up to the screen height,
    // so show more on a tall screen (3 .. 6), the rest live in swaync.
    readonly property int notesShown: Math.max(3, Math.min(6, Math.floor((win.height - 760) / 70) + 3))
    // "5 min ago" for the notification list (updated by the clock below).
    function ago(t) {
        const m = Math.floor((clock.date - t) / 60000)
        return m < 1 ? "now" : m < 60 ? m + " min ago"
             : m < 1440 ? Math.floor(m / 60) + " h ago" : Qt.formatDateTime(t, "d MMM")
    }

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
        WlrLayershell.layer: WlrLayer.Overlay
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

            Keys.onPressed: e => {
                switch (e.key) {
                case Qt.Key_Escape: case Qt.Key_Q: panel.hide(); break
                case Qt.Key_J: case Qt.Key_Down: case Qt.Key_Tab: card.go(1); break
                case Qt.Key_K: case Qt.Key_Up: case Qt.Key_Backtab: card.go(-1); break
                case Qt.Key_H: case Qt.Key_Left: card.side(-1); break
                case Qt.Key_L: case Qt.Key_Right: card.side(1); break
                case Qt.Key_X: case Qt.Key_Delete:      // dismiss a notification
                    if (PanelFocus.current && PanelFocus.current.dismissable) PanelFocus.current.dismissed(); break
                case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                    if (PanelFocus.current) PanelFocus.current.activate(); break
                default: return
                }
                e.accepted = true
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
                        // Recording tab of pavucontrol: which app, which mic, mute it there.
                        MouseArea { anchors.fill: parent; onClicked: panel.closeAndRun(["uwsm", "app", "--", "pavucontrol", "--tab=2"]) }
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
                            onRightClicked: panel.closeAndRun(["uwsm", "app", "--", "nm-connection-editor"])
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
                            onRightClicked: panel.closeAndRun(["uwsm", "app", "--", "blueman-manager"])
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
                            id: awakeTile
                            width: grid.cell
                            icon: "󰅶"; label: "Stay awake"
                            sub: on ? "no lock / sleep" : "off"
                            stateCommand: [panel.bin + "stay-awake", "status"]
                            toggleCommand: [panel.bin + "stay-awake", "toggle"]
                            parse: t => { try { return JSON.parse(t).class === "on" } catch (e) { return false } }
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
                            onActivated: panel.outOpen = !panel.outOpen
                        }
                        Repeater {
                            model: panel.outOpen ? panel.outputs : []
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
                                      : modelData.connectionFailed ? "failed" : modelData.known ? "saved" : ""
                                onActivated: {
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
                    Block {
                        visible: panel.player !== null
                        Heading { text: "Playing" + (panel.player ? " · " + panel.player.identity : "") }
                        Item {
                            width: parent.width; height: 64
                            Rectangle {
                                id: art
                                width: 64; height: 64
                                color: Theme.lighterBackground
                                Image {
                                    anchors.fill: parent
                                    source: panel.player ? panel.player.trackArtUrl : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: !panel.player || !panel.player.trackArtUrl
                                    text: "󰎆"; color: Theme.muted
                                    font.family: Theme.font; font.pixelSize: 26
                                }
                            }
                            Column {
                                anchors { left: art.right; leftMargin: 12; right: parent.right; top: parent.top }
                                spacing: 2
                                Text {
                                    width: parent.width
                                    text: panel.player ? (panel.player.trackTitle || "Unknown") : ""
                                    elide: Text.ElideRight
                                    color: Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 13; font.bold: true
                                }
                                Text {
                                    width: parent.width
                                    text: panel.player ? panel.player.trackArtist : ""
                                    elide: Text.ElideRight
                                    color: Theme.muted
                                    font.family: Theme.font; font.pixelSize: 12
                                }
                            }
                            Row {
                                anchors { left: art.right; leftMargin: 12; bottom: parent.bottom }
                                spacing: 6
                                IconButton { size: 30; icon: "󰒮"; tip: "Previous"; enabled: !!(panel.player && panel.player.canGoPrevious); onActivated: panel.player.previous() }
                                IconButton {
                                    size: 30; tip: "Play / pause"
                                    icon: panel.player && panel.player.isPlaying ? "󰏤" : "󰐊"
                                    highlighted: true
                                    enabled: !!(panel.player && panel.player.canTogglePlaying)
                                    onActivated: panel.player.togglePlaying()
                                }
                                IconButton { size: 30; icon: "󰒭"; tip: "Next"; enabled: !!(panel.player && panel.player.canGoNext); onActivated: panel.player.next() }
                            }
                        }
                    }

                    // ---- 8. Notifications (newest first; the rest in swaync) ----
                    Block {
                        Item {
                            width: parent.width; height: 18
                            Heading {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Notifications" + (notes.count ? " · " + notes.count : "")
                            }
                            Text {
                                id: clearAll
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                visible: notes.count > 0
                                text: "Clear all"
                                color: clearHover.hovered ? Theme.accent : Theme.muted
                                font.family: Theme.font; font.pixelSize: 11; font.underline: clearHover.hovered
                                HoverHandler { id: clearHover }
                                MouseArea { anchors.fill: parent; onClicked: notes.clearAll() }
                            }
                        }
                        Text {
                            width: parent.width
                            visible: notes.count === 0
                            topPadding: 6; bottomPadding: 6
                            horizontalAlignment: Text.AlignHCenter
                            text: "󰂚  No notifications"
                            color: Theme.muted
                            font.family: Theme.font; font.pixelSize: 12
                        }
                        Repeater {
                            model: (notes.items || []).slice(0, panel.notesShown)
                            NoteCard {
                                required property var modelData
                                width: parent.width
                                note: modelData
                                when: modelData ? panel.ago(modelData.time) : ""
                                onActivated: panel.closeAndRun(["swaync-client", "-op", "-sw"])
                                onDismissed: notes.dismiss(modelData)
                            }
                        }
                        ListRow {
                            width: parent.width
                            visible: notes.count > 0
                            icon: "󰂚"
                            readonly property int more: notes.count - Math.min((notes.items || []).length, panel.notesShown)
                            text: more > 0 ? more + " more in the notification centre" : "Open the notification centre"
                            onActivated: panel.closeAndRun(["swaync-client", "-op", "-sw"])
                        }
                    }

                    // ---- 9. Tools ----
                    Column {
                        width: parent.width
                        spacing: 4
                        Row {
                            id: tools
                            width: parent.width
                            spacing: (width - 5 * 38) / 4
                            IconButton { id: t1; icon: "󰹑"; tip: "Screenshot of an area (PRINT)"; onActivated: panel.closeAndRun([panel.bin + "screenshot", "region"]) }
                            IconButton { id: t2; icon: "󰈊"; tip: "Colour picker (SUPER+PRINT)"; onActivated: panel.closeAndRun(["hyprpicker", "-a"]) }
                            IconButton { id: t3; icon: "󰅌"; tip: "Clipboard history (SUPER+CTRL+V)"; onActivated: panel.closeAndRun([panel.bin + "clipboard-menu"]) }
                            IconButton { id: t4; icon: "󰏘"; tip: "Theme menu (SUPER+CTRL+SHIFT+SPACE)"; onActivated: panel.closeAndRun(["qs", "ipc", "call", "themes", "open"]) }
                            IconButton { id: t5; icon: "󰌌"; tip: "Cheat sheet (SUPER+/)"; onActivated: panel.closeAndRun(["qs", "ipc", "call", "cheatsheet", "open"]) }
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: [t1, t2, t3, t4, t5].find(b => b.showTip)?.tip ?? "Tools"
                            color: Theme.muted
                            font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                }
            }
        }

        onVisibleChanged: if (visible) card.forceActiveFocus()
    }

    // Small section title.
    component Heading: Text {
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 11; font.bold: true
        font.capitalization: Font.AllUppercase
    }
}

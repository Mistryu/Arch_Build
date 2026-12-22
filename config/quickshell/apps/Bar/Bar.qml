// The Quickshell bar: the same items, order and clicks as Waybar
// (config/waybar/config.jsonc), plus real hover cards (weather, calendar,
// health). One bar per screen (BarWindow.qml).
//
// This bar is the default; Waybar is the fallback (it starts by itself when
// this bar doesn't answer: Quickshell missing, crashed or broken). Only one
// of the two runs:
//   settingsctl bar quickshell | waybar | status       (modules/settings)
// saves the choice in ~/.config/arch-build/overrides/bar.json, which this file
// watches. While the choice is "waybar" nothing here runs at all (no windows,
// no scripts, no timers). While it is "quickshell":
//   - this bar stops waybar.service as soon as a bar window exists, so there
//     is never a second bar;
//   - waybar.service asks this bar at every start (`qs ipc call bar owns`,
//     modules/settings/waybar.service.d/bar-choice.conf) and only stays away
//     when the answer is "true". No answer (Quickshell missing, crashed, a QML
//     error after an update) = Waybar starts, so there is always a bar.
//
// Data: Quickshell's own services (Hyprland, Pipewire, UPower, Bluetooth,
// NetworkManager, the system tray) and the same scripts Waybar runs. Those
// scripts tell Waybar to refresh with a signal (pkill -RTMIN+N waybar); they
// tell this bar with `qs ipc call bar refresh <item>` on the same line.
//
// IPC `bar`: toggle (hide / show, SUPER+SHIFT+SPACE), reload (settingsctl
// changed bar.json), owns, refresh <item>,
// status (what every item shows, as JSON, for checking without a screen),
// peek <weather|calendar|health|none> (a hover card without a mouse).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import qs
import "../Clock/Dates.js" as Dates

Scope {
    id: root

    // The apps whose cards open on hover (set in shell.qml).
    property var weather: null
    property var calendar: null
    property var health: null

    readonly property string home: Quickshell.env("HOME")
    readonly property string bin: home + "/.local/bin/"

    // ---- Which bar, where, how high (written by settingsctl) ----------------
    // null until bar.json was read (nothing shows before, so a "waybar"
    // choice never flashes this bar). No file = nothing chosen = this bar,
    // the default; only an explicit "waybar" leaves the bar to Waybar.
    property var cfg: null
    readonly property bool chosen: cfg !== null && (cfg.app ?? "quickshell") === "quickshell"
    readonly property string position: cfg && cfg.position === "bottom" ? "bottom" : "top"
    readonly property int size: cfg && cfg.height > 0 ? cfg.height : 30
    property bool hidden: false                     // SUPER+SHIFT+SPACE
    readonly property bool shown: chosen && !hidden
    property int windows: 0                         // bar windows that exist (one per screen)
    // "This bar is the bar": chosen, and drawn (or hidden on purpose).
    readonly property bool owns: chosen && (hidden || windows > 0)
    // reset-failed: a Waybar stopped while starting would otherwise be listed
    // as "failed" (systemctl --user --failed, diagnose).
    onOwnsChanged: if (owns) Quickshell.execDetached(["sh", "-c",
        "systemctl --user stop waybar.service; systemctl --user reset-failed waybar.service 2>/dev/null; true"])
    onChosenChanged: if (!chosen) hidden = false

    // settingsctl replaces the file in one step (a new file), which a file
    // watch can miss: it also calls `qs ipc call bar reload` after each change.
    FileView {
        id: cfgFile
        path: root.home + "/.config/arch-build/overrides/bar.json"
        watchChanges: true
        printErrors: false                          // missing file = the default (this bar), nothing to report
        onFileChanged: reload()
        onLoaded: {
            try { root.cfg = JSON.parse(text()) } catch (e) { console.warn("Bar: bad bar.json", e); root.cfg = {} }
        }
        onLoadFailed: root.cfg = {}
    }

    // A bar that is already on screen does not move or change its height
    // (tested with Quickshell 0.3 on Hyprland 0.57): after a change of position
    // or height the windows are made again, for one moment none.
    property bool rebuilding: false
    function rebuild() { rebuilding = true; Qt.callLater(() => rebuilding = false) }
    onPositionChanged: rebuild()
    onSizeChanged: rebuild()

    Variants {
        model: root.shown && !root.rebuilding ? Quickshell.screens : []
        BarWindow { bar: root }
    }

    // Run one of Waybar's click commands as it is written there (a shell
    // line: `||` fallbacks and ~ work the same).
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    // A card of another app is open normally (with keys): no hover cards then,
    // they would cover it.
    readonly property bool anyPinned: [weather, calendar, health].some(a => a && a.open && !a.peek.active)

    IpcHandler {
        target: "bar"
        function toggle(): void { if (root.chosen) root.hidden = !root.hidden }
        function reload(): void { cfgFile.reload() }        // settingsctl: bar.json changed
        function owns(): bool { return root.owns }
        // stay-awake | night-light | mode | updates | camera | weather | all
        function refresh(item: string): void { root.refresh(item) }
        // For checking without a mouse: open weather | calendar | health as a
        // peek, as hovering would (on the first screen); "none" closes it.
        function peek(app: string): void {
            for (const a of [root.weather, root.calendar, root.health]) if (a) a.peekClose(root)
            const a = { weather: root.weather, calendar: root.calendar, health: root.health }[app]
            if (a && !root.anyPinned) a.peekOpen(Quickshell.screens[0], root)
        }
        function status(): string {
            return JSON.stringify({
                chosen: root.chosen, shown: root.shown, hidden: root.hidden, windows: root.windows,
                position: root.position, height: root.size, items: root.items() })
        }
    }
    function refresh(item) {
        const all = item === "all"
        if (all || item === "stay-awake") stayAwake.refresh()
        if (all || item === "night-light") nightLight.refresh()
        if (all || item === "mode") mode.refresh()
        if (all || item === "updates") updates.refresh()
        if (all || item === "camera") camera.refresh()
        if ((all || item === "weather") && weather) weather.refresh()
    }

    // ---- Clock ------------------------------------------------------------
    SystemClock { id: clock; precision: SystemClock.Minutes }
    property bool clockAlt: false                   // right click: time <-> date
    readonly property string clockText: clockAlt
        ? Qt.formatDate(clock.date, "dd MMMM") + ", week " + String(Dates.isoWeek(clock.date)).padStart(2, "0") + " " + Qt.formatDate(clock.date, "yyyy")
        : Qt.formatDateTime(clock.date, "dddd HH:mm")

    // ---- Weather: the forecast app's data (one download for card and bar) ---
    readonly property var wx: weather ? weather.d : null
    readonly property string weatherText: !wx ? "" : wx.error ? "\ue374" : (wx.now.icon + "  " + wx.now.temp + "C")

    // ---- Scripts with Waybar's JSON (ScriptStatus.qml) ----------------------
    readonly property ScriptStatus stayAwake: ScriptStatus { command: [root.bin + "stay-awake", "status"]; interval: 60; running: root.shown }
    readonly property ScriptStatus nightLight: ScriptStatus { command: [root.bin + "night-light", "status"]; interval: 60; running: root.shown }
    readonly property ScriptStatus updates: ScriptStatus { command: [root.bin + "sysup", "status"]; interval: 600; running: root.shown }
    readonly property ScriptStatus camera: ScriptStatus { command: [root.bin + "privacy", "camera"]; interval: 5; running: root.shown }
    readonly property ScriptStatus mode: ScriptStatus { command: [root.bin + "modectl", "status"]; interval: 60; running: root.shown }

    // ---- Notifications: swaync's own Waybar feed (one line per change) ------
    property var notes: ({})
    Process {
        id: notesFeed
        running: root.shown
        command: ["swaync-client", "-swb"]
        stdout: SplitParser { onRead: line => { try { root.notes = JSON.parse(line) } catch (e) {} } }
        // swaync restarted (or not up yet at login): connect again.
        onExited: if (root.shown) notesRetry.start()
    }
    // Qt.binding: a plain `running = true` would cut the link to `shown`, and
    // the feed would then keep running after the bar hides.
    Timer { id: notesRetry; interval: 3000; onTriggered: if (root.shown) notesFeed.running = Qt.binding(() => root.shown) }
    readonly property string notesIcon: {
        const a = notes.alt ?? ""
        return a.startsWith("dnd") ? "󰂛" : a.endsWith("-notification") || a === "notification" ? "󰂚" : "󰂜"
    }

    // ---- Keyboard layout ----------------------------------------------------
    property string layout: ""
    Process {
        id: layoutRead
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kb = JSON.parse(text).keyboards.find(k => k.main)
                    if (!kb) return
                    const codes = (kb.layout || "").split(",")
                    root.layout = (codes[kb.active_layout_index] || codes[0] || "").toUpperCase()
                } catch (e) {}
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "activelayout" && root.shown) layoutRead.running = true }
    }
    onShownChanged: if (shown) { layoutRead.running = true; refresh("all") }

    // ---- Sound --------------------------------------------------------------
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    function volumeOf(n) { return n && n.audio ? Math.round(n.audio.volume * 100) : 0 }
    function mutedOf(n) { return !!(n && n.audio && n.audio.muted) }
    function nodeName(n) {
        if (!n) return ""
        const p = n.properties || {}
        return p["application.name"] || n.description || n.nickname || n.name
    }
    readonly property string speakerIcon: {
        if (mutedOf(sink)) return "󰝟"
        const v = volumeOf(sink)
        return v < 34 ? "󰕿" : v < 67 ? "󰖀" : "󰕾"
    }

    // ---- Privacy: mic and screen share (Pipewire), as the quick panel does ----
    readonly property var inStreams: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink
        && n.type !== PwNodeType.AudioOutStream)
    function usersOf(cls) {
        return [...new Set(inStreams.filter(n => n.properties && n.properties["media.class"] === cls
                                                 && n.properties["stream.monitor"] !== "true")
                                    .map(n => nodeName(n)))].join(", ")
    }
    readonly property string micUsers: usersOf("Stream/Input/Audio")
    readonly property string screenUsers: usersOf("Stream/Input/Video")
    PwObjectTracker { objects: [root.sink, root.source].concat(root.inStreams) }

    // ---- Bluetooth, network -------------------------------------------------
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btConnected: bt ? bt.devices.values.filter(d => d.connected) : []
    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDev: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifiNet: wifiDev ? (wifiDev.networks.values.find(n => n.connected) ?? null) : null
    function pct(v) { return v > 1 ? v / 100 : v }          // 0..1 or 0..100 -> 0..1
    readonly property string netIcon: {
        if (wiredDev) return "󰀂"
        if (!wifiNet) return "󰤮"
        return ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][Math.min(4, Math.floor(pct(wifiNet.signalStrength) * 5))]
    }
    // Address and Wi-Fi band are not in Quickshell's network service: asked
    // from NetworkManager when the mouse rests on the item.
    property string netDetails: ""
    Process {
        id: netRead
        stdout: StdioCollector { onStreamFinished: root.netDetails = text.trim() }
    }
    function readNet() {
        const dev = wiredDev ?? (wifiNet ? wifiDev : null)
        if (!dev || netRead.running) return
        netRead.command = ["sh", "-c",
            'nmcli -g IP4.ADDRESS device show "$1" 2>/dev/null | head -n1 | cut -d/ -f1; '
            + 'nmcli -t -f IN-USE,FREQ device wifi list ifname "$1" --rescan no 2>/dev/null | sed -n "s/^\\*://p"',
            "sh", dev.name]
        netRead.running = true
    }
    readonly property string netTip: {
        const lines = netDetails.split("\n")
        const ip = lines[0] || "no address"
        if (wiredDev) return wiredDev.name + ": " + ip
        if (!wifiNet) return "Disconnected"
        const mhz = parseInt(lines[1])
        return wifiNet.name + " (" + Math.round(pct(wifiNet.signalStrength) * 100) + "%"
               + (mhz ? ", " + (mhz / 1000).toFixed(1) + " GHz" : "") + ")\n" + ip
    }

    // ---- CPU and memory (/proc, every 5 s like Waybar) -----------------------
    property int cpuUsage: 0
    property var cpuLast: null
    property int memPercent: 0
    property string memTip: ""
    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
            const idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0)
            if (root.cpuLast && total > root.cpuLast.total)
                root.cpuUsage = Math.round(100 * (1 - (idle - root.cpuLast.idle) / (total - root.cpuLast.total)))
            root.cpuLast = { idle: idle, total: total }
        }
    }
    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            const kb = name => { const m = text().match(new RegExp("^" + name + ":\\s+(\\d+)", "m")); return m ? +m[1] : 0 }
            const total = kb("MemTotal"), avail = kb("MemAvailable")
            if (total <= 0) return
            root.memPercent = Math.round(100 * (total - avail) / total)
            const gib = v => (v / 1048576).toFixed(1)
            root.memTip = "RAM " + gib(total - avail) + " / " + gib(total) + " GiB"
        }
    }
    Timer {
        interval: 5000; repeat: true; triggeredOnStart: true; running: root.shown
        onTriggered: { statFile.reload(); memFile.reload() }
    }

    // ---- Battery (hidden without one) --------------------------------------
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!(battery && battery.isLaptopBattery && battery.isPresent)
    readonly property int batteryPercent: hasBattery ? Math.round(pct(battery.percentage) * 100) : 0
    readonly property bool charging: hasBattery && battery.state === UPowerDeviceState.Charging
    readonly property string batteryText: !hasBattery ? ""
        : (charging ? "󰂄" : ["󰁺", "󰁼", "󰁾", "󰂀", "󰂂", "󰁹"][Math.min(5, Math.floor(batteryPercent / 100 * 6))])
          + " " + batteryPercent + "%"
    function span(s) { return Math.floor(s / 3600) + " h " + Math.round(s % 3600 / 60) + " min" }
    readonly property string batteryTip: !hasBattery ? ""
        : charging && battery.timeToFull > 0 ? span(battery.timeToFull) + " until full"
        : !charging && battery.timeToEmpty > 0 ? span(battery.timeToEmpty) + " left"
        : battery.state === UPowerDeviceState.FullyCharged ? "Full" : "Plugged in"

    // ---- Tray ---------------------------------------------------------------
    // Touched only while this bar is shown: the first use of SystemTray makes
    // Quickshell a tray host (and maybe the tray "watcher"), which must not
    // happen while Waybar owns the tray.
    readonly property var trayItems: shown ? SystemTray.items.values : []

    // ---- What every item shows (IPC status) ---------------------------------
    function items() {
        return {
            workspaces: { lua: Hyprland.usingLua, focused: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0,
                          existing: Hyprland.workspaces.values.map(w => w.id + ":" + w.toplevels.values.length) },
            clock: clockText, weather: weatherText,
            notifications: notesIcon + " " + (notes.alt ?? ""),
            stayAwake: stayAwake.text + " " + stayAwake.cls, nightLight: nightLight.text + " " + nightLight.cls,
            privacy: { mic: micUsers, screen: screenUsers }, camera: camera.text,
            updates: updates.text + " " + updates.cls,
            tray: trayItems.map(i => i.id),
            language: layout,
            speaker: sink ? speakerIcon + " " + volumeOf(sink) + "% " + nodeName(sink) : "none",
            mic: source ? (mutedOf(source) ? "muted " : "") + volumeOf(source) + "% " + nodeName(source) : "none",
            bluetooth: bt ? (bt.enabled ? "on" : "off") + " " + btConnected.map(d => d.name).join(", ") : "no adapter",
            network: netIcon + " " + (wiredDev ? wiredDev.name : wifiNet ? wifiNet.name : "disconnected"),
            cpu: cpuUsage + "%", memory: memPercent + "% " + memTip,
            mode: mode.text + " " + mode.cls,
            battery: hasBattery ? batteryText + " " + batteryTip : "none",
            hoverCardOpen: [weather, calendar, health].filter(a => a && a.open).map(a => a.peek.active ? "peek" : "pinned")
        }
    }
}

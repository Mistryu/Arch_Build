// Workspace overview: every workspace as a small copy of the screen, with
// its windows where they really are (app icon + title in a box of the right
// size and place). Idea from pocket-dots / end-4 (own code).
// Open / close: `qs ipc call overview toggle` (SUPER+E).
// Keys: h j k l (arrows) workspace, Tab / Shift+Tab window on it, Enter go
// there, H J K L (Shift) move the window to the next workspace that way,
// 1-9 0 go to that workspace, g / G first / last, r reload, Esc / q close.
// Mouse: click a window or a workspace to go there, drag a window onto
// another workspace to move it, click outside to close.
//
// Data: `hyprctl -j` (clients, workspaces, monitors), read when it opens and
// every 1.5 s while it is open; nothing runs while it is closed.
// Live pictures of the windows (WindowPreview.qml, screen capture) are OFF
// by default: see `previews` below.
// Fallback without Quickshell: SUPER+TAB / SUPER+1..0, the bar's workspaces.
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.common

Scope {
    id: ov

    // Live window pictures instead of icons. Off: capturing the screen hangs
    // the virtual GPU of the VM this was built in, so it could not be tested
    // there. Try it on real hardware with `qs ipc call overview previews on`
    // (until Quickshell restarts; docs/real-machine-tests.md), then set true.
    property bool previews: false

    property bool open: false
    readonly property int columns: 5
    property var monitors: []
    property var cells: []          // [{ key, id, name, special, label, windows: [client] }]
    property int cur: 0             // selected workspace (index into cells)
    property int win: -1            // selected window on it (-1: the workspace itself)
    property string activeKey: ""   // key of the workspace shown on screen
    property string focused: ""     // address of the focused window

    readonly property var cell: cells[cur] ?? null
    readonly property var selected: cell && win >= 0 ? (cell.windows[win] ?? null) : null
    // The monitor the miniatures copy (the focused one).
    readonly property var monitor: monitors.find(m => m.focused) ?? monitors[0] ?? { x: 0, y: 0, width: 1920, height: 1080 }

    function show() { wantOpen = true; reader.running = true }
    function hide() { open = false; wantOpen = false; drag = null }
    property bool wantOpen: false   // open as soon as the first data is here

    // ---- Data ---------------------------------------------------------------
    Process {
        id: reader
        // A fixed command (nothing from outside goes into it): three JSON lists in one object.
        command: ["sh", "-c", "printf '{\"clients\":'; hyprctl -j clients; printf ',\"workspaces\":'; hyprctl -j workspaces; "
                            + "printf ',\"monitors\":'; hyprctl -j monitors; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { ov.take(JSON.parse(text)) } catch (e) { console.warn("Overview: bad data from hyprctl:", e) }
                if (ov.wantOpen && !ov.open) {
                    ov.cur = Math.max(0, ov.cells.findIndex(c => c.key === ov.activeKey))
                    ov.win = -1
                    ov.open = true
                }
            }
        }
    }
    Timer { interval: 1500; repeat: true; running: ov.open && ov.drag === null; onTriggered: reader.running = true }
    Timer { id: soon; interval: 150; onTriggered: reader.running = true }      // after our own changes

    function take(d) {
        const keepCell = cell ? cell.key : "", keepWin = selected ? selected.address : ""
        // Hyprland gives the panel's own size: a screen turned upright is as
        // wide as it was high.
        for (const m of d.monitors) if (m.transform % 2) [m.width, m.height] = [m.height, m.width]
        monitors = d.monitors
        const mon = d.monitors.find(m => m.focused) ?? d.monitors[0]
        const special = mon && mon.specialWorkspace && mon.specialWorkspace.name ? mon.specialWorkspace.name : ""
        activeKey = special !== "" ? special : (mon ? String(mon.activeWorkspace.id) : "1")
        const focus = d.clients.find(c => c.focusHistoryID === 0)
        focused = focus ? focus.address : ""

        // Workspaces 1-10 always; others (named, special) only when they hold windows.
        const out = [], byKey = {}
        const add = (key, id, name, isSpecial) => {
            const c = { key: key, id: id, name: name, special: isSpecial, windows: [],
                        label: isSpecial ? name.replace(/^special:/, "") : name }
            out.push(c); byKey[key] = c
            return c
        }
        for (let i = 1; i <= 10; i++) add(String(i), i, String(i), false)
        const clients = d.clients.filter(c => c.mapped !== false)
                                 .sort((a, b) => (a.floating - b.floating) || a.at[0] - b.at[0] || a.at[1] - b.at[1])
        for (const c of clients) {
            const ws = c.workspace, isSpecial = ws.name.startsWith("special:")
            const key = isSpecial ? ws.name : String(ws.id)
            const target = byKey[key] ?? add(key, ws.id, ws.name, isSpecial)
            target.windows.push(c)
        }
        cells = out
        // Keep the selection on the same workspace / window if they are still there.
        const ci = out.findIndex(c => c.key === keepCell)
        if (ci >= 0) cur = ci
        cur = Math.max(0, Math.min(cur, out.length - 1))
        win = keepWin !== "" ? out[cur].windows.findIndex(w => w.address === keepWin) : -1
    }

    // ---- Actions (Hyprland takes Lua; only checked values go into it) ---------------
    function lua(code) { Quickshell.execDetached(["hyprctl", "dispatch", code]) }
    function okAddress(a) { return /^0x[0-9a-f]+$/.test(a) }
    // A workspace as Lua: 3, or "special:name" (letters, digits, - and _ only).
    function wsLua(c) {
        if (!c.special && c.id > 0) return String(c.id)
        return /^[A-Za-z0-9:_-]+$/.test(c.name) ? '"' + c.name + '"' : ""
    }
    function goWorkspace(c) {
        if (!c) return
        hide()
        if (c.special) {
            const name = c.name.replace(/^special:/, "")
            if (c.key !== activeKey && /^[A-Za-z0-9_-]+$/.test(name)) lua('hl.dsp.workspace.toggle_special("' + name + '")')
        } else if (wsLua(c) !== "") {
            lua("hl.dsp.focus({ workspace = " + wsLua(c) + " })")
        }
    }
    function goWindow(w) {
        if (!w || !okAddress(w.address)) return
        hide()
        lua('hl.dsp.focus({ window = "address:' + w.address + '" })')
    }
    function moveWindow(w, c) {
        if (!w || !c || !okAddress(w.address) || wsLua(c) === "") return false
        const from = w.workspace.name.startsWith("special:") ? w.workspace.name : String(w.workspace.id)
        if (from === c.key) return false
        lua("hl.dsp.window.move({ workspace = " + wsLua(c) + ', follow = false, window = "address:' + w.address + '" })')
        soon.restart()
        return true
    }
    function activate() { if (selected) goWindow(selected); else goWorkspace(cell) }

    // ---- Keys -----------------------------------------------------------------
    // The cell `dx` columns / `dy` rows away, or -1 at the edge.
    function neighbour(dx, dy) {
        const col = cur % columns + dx, row = Math.floor(cur / columns) + dy
        if (col < 0 || col >= columns || row < 0) return -1
        const i = row * columns + col
        return i < cells.length ? i : -1
    }
    function step(dx, dy) { const i = neighbour(dx, dy); if (i >= 0) { cur = i; win = -1 } }
    // Shift + direction: take the selected window (or the workspace's first) along.
    function carry(dx, dy) {
        const i = neighbour(dx, dy)
        const w = selected ?? (cell ? cell.windows[0] : null)
        if (i < 0 || !w) return
        if (moveWindow(w, cells[i])) {
            // Show it there at once (the next reading confirms it).
            const next = cells.map(c => Object.assign({}, c, { windows: c.windows.filter(x => x.address !== w.address) }))
            next[i].windows = next[i].windows.concat([w])
            cells = next
            cur = i
            win = next[i].windows.length - 1
        }
    }
    function cycle(d) {
        const n = cell ? cell.windows.length : 0
        if (n === 0) return
        win = win < 0 ? (d > 0 ? 0 : n - 1) : (win + d + n) % n
    }
    function handle(key) {
        switch (key) {
        case "h": step(-1, 0); break
        case "l": step(1, 0); break
        case "j": step(0, 1); break
        case "k": step(0, -1); break
        case "H": carry(-1, 0); break
        case "L": carry(1, 0); break
        case "J": carry(0, 1); break
        case "K": carry(0, -1); break
        case "tab": cycle(1); break
        case "backtab": cycle(-1); break
        case "g": cur = 0; win = -1; break
        case "G": cur = cells.length - 1; win = -1; break
        case "enter": activate(); break
        case "r": reader.running = true; break
        case "esc": case "q": hide(); break
        default:
            if (/^[0-9]$/.test(key)) { goWorkspace(cells[(Number(key) + 9) % 10]); break }
            return false
        }
        return true
    }
    function keyName(event) {
        const shift = event.modifiers & Qt.ShiftModifier
        const dir = { [Qt.Key_Left]: "h", [Qt.Key_Right]: "l", [Qt.Key_Down]: "j", [Qt.Key_Up]: "k",
                      [Qt.Key_H]: "h", [Qt.Key_L]: "l", [Qt.Key_J]: "j", [Qt.Key_K]: "k" }[event.key]
        if (dir) return shift ? dir.toUpperCase() : dir
        switch (event.key) {
        case Qt.Key_Tab: return "tab"
        case Qt.Key_Backtab: return "backtab"
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: return "enter"
        case Qt.Key_Escape: return "esc"
        case Qt.Key_Home: return "g"
        case Qt.Key_End: return "G"
        case Qt.Key_G: return shift ? "G" : "g"
        }
        return event.text
    }

    // ---- Dragging a window to another workspace ----------------------------------------
    property var drag: null         // { win, x, y } in window coordinates while dragging
    property int dropCell: -1       // the workspace under the pointer
    function cellAt(x, y) {
        for (let i = 0; i < grid.children.length; i++) {
            const item = grid.children[i]
            if (item.cellIndex === undefined) continue
            const p = item.mapFromItem(null, x, y)
            if (p.x >= 0 && p.y >= 0 && p.x < item.width && p.y < item.height) return item.cellIndex
        }
        return -1
    }
    function dragTo(w, x, y) { drag = { win: w, x: x, y: y }; dropCell = cellAt(x, y) }
    function drop() {
        if (drag && dropCell >= 0 && moveWindow(drag.win, cells[dropCell])) { cur = dropCell; win = -1 }
        drag = null
        dropCell = -1
    }

    IpcHandler {
        target: "overview"
        function toggle(): void { if (ov.open) ov.hide(); else ov.show() }
        function open(): void { ov.show() }
        function close(): void { ov.hide() }
        // Live window pictures on / off (see `previews` at the top).
        function previews(state: string): void { ov.previews = state === "on" }
        // For checking without looking: what is shown / selected.
        function status(): string {
            return (ov.open ? "open" : "closed") + " | previews " + (ov.previews ? "on" : "off")
                 + " | on screen: " + ov.activeKey + " | selected: " + (ov.cell ? ov.cell.label : "-")
                 + (ov.selected ? " > " + ov.selected.class : "")
                 + " | " + ov.cells.filter(c => c.windows.length).map(c => c.label + ": " + c.windows.map(w => w.class).join(", ")).join(" | ")
        }
        // A key, as if typed: h j k l H J K L tab backtab enter g G r esc, 0-9.
        function press(key: string): void { ov.handle(key) }
        // Which workspace is at a point of the screen (checks the drag target).
        function at(x: int, y: int): string { const i = ov.cellAt(x, y); return i < 0 ? "-" : ov.cells[i].label }
        // Where workspace `label`'s miniature is, and its windows' boxes (x y w h, on screen).
        function layout(label: string): string {
            for (let i = 0; i < grid.children.length; i++) {
                const item = grid.children[i]
                if (item.cellIndex === undefined || ov.cells[item.cellIndex].label !== label) continue
                const p = item.mapToItem(null, 0, 0)
                return Math.round(p.x) + " " + Math.round(p.y) + " " + Math.round(item.width) + " " + Math.round(item.height)
                     + item.boxes().map(b => " | " + b).join("")
            }
            return "-"
        }
    }

    CoverStage {
        id: stage
        shown: ov.open
        layerName: "quickshell-overview"
        onDismissed: ov.hide()
        onKey: event => event.accepted = ov.handle(ov.keyName(event))

        readonly property real sideW: 300
        readonly property real gap: 14
        readonly property real gridW: Math.min(width * 0.92, 1800) - sideW - 24
        readonly property real cellW: Math.floor((gridW - (ov.columns - 1) * gap) / ov.columns)
        readonly property real cellH: Math.round(cellW * ov.monitor.height / ov.monitor.width)

        Item {
            id: board
            anchors.centerIn: parent
            width: stage.gridW + 24 + stage.sideW
            height: Math.max(grid.height, 300) + 44

            Text {
                text: "Workspaces"
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 20; font.bold: true
            }
            Text {
                anchors.right: parent.right; y: 6
                visible: implicitWidth < parent.width - 180      // no room upright: keys only
                text: "h j k l  workspace    Tab  window    Enter  go    Shift+h j k l  move window    Esc  close"
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 13
            }

            Grid {
                id: grid
                y: 44
                columns: ov.columns
                spacing: stage.gap
                Repeater {
                    model: ov.cells
                    WorkspaceCell {
                        required property var modelData
                        required property int index
                        overview: ov
                        cellIndex: index
                        ws: modelData
                        width: stage.cellW; height: stage.cellH
                    }
                }
            }

            // The windows of the selected workspace, as a list (Tab moves through it).
            WindowList {
                x: stage.gridW + 24; y: 44
                width: stage.sideW
                height: parent.height - 44
                overview: ov
            }
        }

        // What is being dragged, under the pointer.
        Rectangle {
            visible: ov.drag !== null
            x: (ov.drag ? ov.drag.x : 0) - width / 2
            y: (ov.drag ? ov.drag.y : 0) - height / 2
            z: 50
            width: Math.min(260, ghost.implicitWidth + 24); height: 30
            color: Theme.background
            border.width: 2; border.color: Theme.accent
            Text {
                id: ghost
                anchors.centerIn: parent
                width: Math.min(implicitWidth, 236)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: ov.drag ? ov.drag.win.title || ov.drag.win.class : ""
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 12
            }
        }
    }
}

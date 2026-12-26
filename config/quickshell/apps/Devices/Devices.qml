// Devices (SUPER+CTRL+D): USB sticks, disks, SD cards, encrypted disks and
// phones, each with what can be done with it now. Nothing opens by itself.
// Keys: j k choose a device, h l its button, Enter; o r e u directly; Esc / q.
//
// This app only shows and asks. modules/devices/devicectl finds the devices
// and does everything: `follow` gives the list, again after every change (it
// runs only while this is open), `do <action> <id>` does one thing and tells
// how it goes. It refuses anything that is not in its own list.
// Fallback without Quickshell: `devicectl menu` opens the same choices in rofi.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common
import "../System"

Scope {
    id: root

    property bool open: false
    property bool ready: false                    // the first list is there (or takes too long)
    property bool listed: false                   // a list has come since it was opened
    property bool broken: false                   // no list: devicectl does not work
    property var rows: []                         // devices, and just ejected ones that are gone already (gone: true)
    property string selected: ""                  // by id: stays while the list changes
    property string choice: ""                    // the chosen button by what it does: its place changes with the device
    property int place: 0                         // where the selection was, when its device is gone
    property real movedAt: 0                      // when rows last changed places
    property var notes: ({})                      // id: { kind: "busy" | "ok" | "bad", text, off }
    property string asking: ""                    // the id of the disk whose passphrase is typed
    property string askError: ""
    property string wanted: ""                    // a disk to unlock as soon as the list has it (from its notification)
    readonly property string devicectl: Quickshell.env("HOME") + "/.local/bin/devicectl"

    readonly property int index: rows.findIndex(d => d.id === selected)      // -1: nothing chosen
    readonly property var current: rows[index] ?? null
    readonly property int button: current ? Math.max(0, buttons(current).findIndex(a => a.do === choice)) : 0
    // The buttons of a row. After an eject that did not end well the message needs
    // the room of "Read only" (its key still works).
    function buttons(d) {
        const n = notes[d.id]
        return n && n.kind === "bad" && n.what === "eject" ? d.actions.filter(a => a.do !== "view") : d.actions
    }
    onIndexChanged: if (index >= 0) place = index
    signal takeKeys()                             // the keys go back from the field to the list

    function show() {
        rows = []; selected = ""; choice = ""; place = 0
        // What still runs is shown again; how the rest ended was seen.
        const left = {}
        for (const id in notes) if (notes[id].kind === "busy") left[id] = notes[id]
        notes = left
        ready = false; listed = false; broken = false
        open = true
        follow.running = true
    }
    function hide() { open = false; follow.stopped = true; follow.running = false; asking = ""; askError = ""; wanted = "" }

    // ---- What is connected ----
    Process {
        id: follow
        property bool stopped: false              // by hide()
        command: [root.devicectl, "follow"]
        stdout: SplitParser { onRead: line => { try { root.take(JSON.parse(line)) } catch (e) { console.warn("Devices: bad list") } } }
        // Not onExited: a program that can't even start has no exit.
        onRunningChanged: {
            if (running) return
            const asked = stopped
            stopped = false
            if (!root.open) return
            if (asked) { Qt.callLater(() => { if (root.open) follow.running = true }); return }     // opened again while it ended
            root.broken = true; root.ready = true
            again.restart()
        }
    }
    Timer { id: again; interval: 3000; onTriggered: if (root.open) follow.running = true }
    Timer { interval: 700; running: root.open && !root.ready; onTriggered: root.ready = true }

    // The list, and what was pulled out while open: devicectl knows that from an
    // eject by another program, which looks the same in the list alone.
    function take(m) {
        if (!open) return
        const list = m.devices
        const now = Object.assign({}, notes)
        const next = list.slice()
        // An ejected stick is gone from the list. Its row stays, so that nothing
        // jumps and the answer is where you look; so does one pulled out too early.
        rows.forEach((d, i) => {
            if (list.some(e => e.id === d.id)) return
            if ((!now[d.id] || now[d.id].kind === "bad") && d.id in m.pulled)
                now[d.id] = m.pulled[d.id] ? { kind: "info", text: "Pulled out while it was open. It was open read only: no changes are missing." }
                                           : { kind: "bad", text: "Pulled out while it was open. Check the files on it: the last changes may be missing. Next time eject it first." }
            if (now[d.id] && !list.some(e => e.disk !== "" && e.disk === d.disk))
                next.splice(Math.min(i, next.length), 0, Object.assign({}, d, { gone: true, actions: [], percent: null }))
        })
        for (const d of list) {                   // opened since: the old answer is wrong now
            const n = now[d.id], before = rows.find(e => e.id === d.id)
            // A failure stays when the device is closed: ejecting closes it before the step that failed.
            if (n && d.state === "open" && (n.kind === "ok" ? !n.off : n.kind === "bad" && before && before.state !== "open")) delete now[d.id]
        }
        const first = !listed || rows.length === 0
        if (rows.some((d, i) => !next[i] || next[i].id !== d.id)) movedAt = Date.now()
        notes = now
        rows = next
        broken = false
        // When the chosen one is gone, no other takes its place: the next key
        // would do to that one what was meant for this one.
        if (first && next.length) selected = next[0].id
        else if (!next.some(d => d.id === selected)) selected = ""
        if (asking && !next.some(d => d.id === asking && d.state === "locked")) stopAsking()
        ready = true
        listed = true
        askWanted()
    }
    function askWanted() {
        const d = wanted === "" ? null : rows.find(e => e.id === wanted && e.state === "locked" && !e.gone)
        if (!d) return
        wanted = ""
        selected = d.id
        act(d, "unlock")
    }

    // ---- Doing something ----
    function busy(d) { return !!d && !!notes[d.id] && notes[d.id].kind === "busy" }
    function canAct(d) { return !!d && !d.gone && !busy(d) && !(notes[d.id] && notes[d.id].off) }
    function note(ids, what) {
        const n = Object.assign({}, notes)
        for (const id of ids) if (what) n[id] = what; else delete n[id]
        notes = n
    }
    function act(d, what) {
        if (!canAct(d) || !d.actions.some(a => a.do === what)) return
        wanted = ""
        if (what === "unlock") { askError = ""; asking = d.id; return }
        if (asking === d.id) stopAsking()
        start(d, what, "")
    }
    function start(d, what, secret) {
        // Ejecting takes the whole stick, with every partition on it.
        const ids = what === "eject" ? rows.filter(e => e.disk === d.disk && !e.gone).map(e => e.id) : [d.id]
        if (ids.some(id => notes[id] && notes[id].kind === "busy")) return
        note(ids, { kind: "busy", text: "…" })
        const p = runner.createObject(root, { ids: ids, what: what, secret: secret, command: [devicectl, "do", what, d.id] })
        p.running = true
    }
    Component {
        id: runner
        Process {
            id: p
            property var ids
            property string what
            property string secret
            property bool answered: false
            stdinEnabled: true
            // The passphrase goes through the pipe only, then it is dropped here.
            onStarted: { if (secret) write(secret); secret = ""; stdinEnabled = false }
            stdout: SplitParser { onRead: line => { try { root.heard(p, JSON.parse(line)) } catch (e) { console.warn("Devices: bad answer") } } }
            onRunningChanged: if (!running) ended.start()      // its last line may come after this
            property Timer ended: Timer {
                interval: 300
                onTriggered: {
                    if (!p.answered) root.heard(p, { ok: false, title: "Not confirmed", state: "Not confirmed", text: "Try again: devicectl gave no answer, so it is not known how it ended." })
                    p.destroy()
                }
            }
        }
    }
    function heard(p, m) {
        if (m.step !== undefined) {
            note(p.ids, { kind: "busy", text: m.step })
            if (m.away) hide()                    // the password window must not lie under this one
            return
        }
        p.answered = true
        if (m.opened) { note(p.ids, null); hide(); return }
        // Closed meanwhile: the answer comes as a notification instead.
        if (!open) {
            note(p.ids, null)
            Quickshell.execDetached(["notify-send", "-a", "Devices", "-i", m.ok ? "media-eject" : "dialog-warning", "--", m.title,
                                     m.text.replace(/&/g, "&amp;").replace(/</g, "&lt;")])
            return
        }
        if (m.again) {
            note(p.ids, null)
            const d = rows.find(e => e.id === p.ids[0])
            if (d && !d.gone && !asking) { askError = m.text; asking = d.id; return }
        }
        note(p.ids, { kind: m.ok ? "ok" : "bad", off: !!m.off, what: p.what, text: m.state + ". " + m.text })
    }
    function unlock(secret) {
        const d = rows.find(e => e.id === asking)
        stopAsking()
        if (d && secret !== "") start(d, "unlock", secret)
    }
    function stopAsking() { asking = ""; askError = ""; takeKeys() }

    // ---- Keys: real key presses and the `press` IPC call ----
    function select(i) {
        const d = rows[Math.max(0, Math.min(rows.length - 1, i))]
        if (d && d.id !== selected) { selected = d.id; choice = "" }
    }
    function handle(key) {
        const d = current
        switch (key) {
        case "j": select(d ? index + 1 : place); break
        case "k": select(d ? index - 1 : place); break
        case "g": select(0); break
        case "G": select(rows.length - 1); break
        case "l": if (d && buttons(d)[button + 1]) choice = buttons(d)[button + 1].do; break
        case "h": if (d && buttons(d)[button - 1]) choice = buttons(d)[button - 1].do; break
        case "tab": if (d && d.actions.length) choice = buttons(d)[(button + 1) % buttons(d).length].do; break
        case "enter": if (d && buttons(d)[button]) act(d, buttons(d)[button].do); break
        case "o": case "f": if (d) act(d, d.state === "phone" ? "phone" : "open"); break
        case "r": act(d, "view"); break
        case "e": act(d, "eject"); break
        case "u": act(d, "unlock"); break
        case "esc": hide(); break
        default: return false
        }
        return true
    }

    IpcHandler {
        target: "devices"
        // devicectl counts only this answer: `qs ipc call` itself never fails.
        function toggle(): string { if (root.open) root.hide(); else root.show(); return "ok" }
        function open(): void { if (!root.open) root.show() }
        function close(): void { root.hide() }
        // Ask for the passphrase of this disk (its notification's button; the id is the list's).
        function unlock(id: string): string {
            if (!root.open) root.show()
            root.wanted = id
            root.askWanted()                      // open already: the list may not change for a long time
            return "ok"
        }
        // For checking without looking.
        function press(key: string): void { root.handle(key) }
        function status(): string {
            return JSON.stringify({ open: root.open, ready: root.ready, broken: root.broken, following: follow.running, selected: root.selected,
                button: root.button, asking: root.asking, notes: root.notes, rows: root.rows.map(d => [d.id, d.name, d.state, !!d.gone]) })
        }
    }

    // ---- How it looks ----
    function glyph(d) {
        return d.state === "locked" ? "󰌾" : ({ card: "󰑹", disk: "󰋊", phone: "󰄜", camera: "󰄀" })[d.kind] ?? "󰕓"
    }
    function about(d) {
        const what = [d.size, d.type === "crypto_LUKS" ? "" : d.type, d.encrypted ? "encrypted" : "", d.parts > 1 ? "part " + d.part + " of " + d.parts : "",
                      d.disks > 1 ? "spread over " + d.disks + " disks" : ""]
        const how = { locked: "locked", blank: "nothing on it that can be opened here", closed: "not opened",
                      open: d.readonly ? "open, read only" : "open", phone: "allow file access on it first" }[d.state]
        return what.concat(how).filter(t => t).join("  ·  ")
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            onVisibleChanged: if (!visible) root.hide()    // its screen was unplugged
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: TouchMode.panelExclusion
            WlrLayershell.layer: TouchMode.panelLayer
            WlrLayershell.namespace: "quickshell-devices"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            MouseArea { anchors.fill: parent; onClicked: root.hide() }

            Rectangle {
                id: card
                readonly property int rowHeight: TouchMode.on ? 84 : 76
                readonly property int room: Math.floor((win.height - y - 24 - head.height - foot.height - 12) / rowHeight)
                width: Math.min(640, parent.width - 24)
                x: (parent.width - width) / 2
                y: Math.round(parent.height * (TouchMode.on ? 0.03 : 0.16))
                height: head.height + body.height + foot.height + 2
                color: Theme.background
                border.width: 1; border.color: Theme.accent
                clip: true
                focus: true
                opacity: root.ready ? 1 : 0            // not before there is something to show
                Behavior on opacity { NumberAnimation { duration: 120 } }

                Component.onCompleted: forceActiveFocus()
                Connections { target: root; function onTakeKeys() { card.forceActiveFocus() } }
                Keys.onPressed: e => {
                    let key = e.text.toLowerCase()
                    switch (e.key) {
                    case Qt.Key_G: key = e.text === "G" || (e.modifiers & Qt.ShiftModifier) ? "G" : "g"; break
                    case Qt.Key_Escape: case Qt.Key_Q: key = "esc"; break
                    case Qt.Key_Down: key = "j"; break
                    case Qt.Key_Up: key = "k"; break
                    case Qt.Key_Left: key = "h"; break
                    case Qt.Key_Right: key = "l"; break
                    case Qt.Key_Home: key = "g"; break
                    case Qt.Key_End: key = "G"; break
                    case Qt.Key_Tab: key = "tab"; break
                    case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: key = "enter"; break
                    }
                    // A key held down goes on moving, but never ejects twice.
                    e.accepted = e.isAutoRepeat && !["j", "k"].includes(key) ? true : root.handle(key)
                }

                MouseArea { anchors.fill: parent }       // clicks inside don't close

                Item {
                    id: head
                    x: 1; y: 1
                    width: parent.width - 2; height: 50
                    Text {
                        id: headIcon
                        x: 20; anchors.verticalCenter: parent.verticalCenter
                        text: "󰕓"
                        color: Theme.accent
                        font.family: Theme.font; font.pixelSize: 20
                    }
                    Text {
                        anchors { left: headIcon.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
                        text: "Devices"
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 17
                    }
                    Text {
                        visible: root.broken && root.rows.length > 0
                        anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        text: "not up to date"
                        color: Theme.orange
                        font.family: Theme.font; font.pixelSize: 11
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
                }

                Item {
                    id: body
                    x: 1; y: head.y + head.height
                    width: parent.width - 2
                    height: Math.max(1, Math.min(root.rows.length, card.room, 7)) * card.rowHeight + 12
                    Behavior on height { enabled: root.ready; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Flickable {
                        id: view
                        anchors { fill: parent; margins: 6; leftMargin: 1; rightMargin: 1 }
                        contentHeight: root.rows.length * card.rowHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        function reveal() {
                            if (root.index < 0) return
                            const y = root.index * card.rowHeight
                            contentY = Math.max(0, Math.min(Math.max(y + card.rowHeight - height, contentY), y))
                        }
                        Connections { target: root; function onIndexChanged() { view.reveal() } }

                        Repeater {
                            model: root.rows.length
                            DeviceRow {
                                required property int index
                                app: root
                                d: root.rows[index] ?? null
                                y: index * card.rowHeight
                                width: view.width; height: card.rowHeight
                            }
                        }
                        // One field, laid over the row it belongs to: a change in the
                        // list moves it, and what was typed stays.
                        PassField {
                            id: field
                            readonly property int at: root.rows.findIndex(d => d.id === root.asking)
                            visible: at >= 0
                            x: 68; y: Math.max(0, at) * card.rowHeight + (card.rowHeight - height) - 7
                            width: view.width - x - 16
                            error: root.askError
                            onSend: secret => root.unlock(secret)
                            onCancel: root.stopAsking()
                            onVisibleChanged: if (visible) begin(); else clear()
                            // Typed for one disk, never sent to another.
                            Connections { target: root; function onAskingChanged() { if (field.visible) field.begin(); else field.clear() } }
                            Component.onCompleted: if (visible) begin()
                        }
                    }
                    ScrollFade { target: view; color: Theme.background }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 40
                        visible: root.rows.length === 0
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.broken ? "The list of devices can't be read" : root.listed ? "No device connected" : "Looking for devices…"
                            color: root.broken ? Theme.orange : Theme.foreground
                            font.family: Theme.font; font.pixelSize: 14
                        }
                        Text {
                            width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                            text: root.broken ? "In a terminal: devicectl list" : "USB sticks, disks, SD cards and phones show up here."
                            color: Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                }

                Item {
                    id: foot
                    x: 1; y: body.y + body.height
                    width: parent.width - 2; height: 32
                    Rectangle { width: parent.width; height: 1; color: Theme.border }
                    Text {
                        anchors { left: parent.left; leftMargin: 20; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: root.asking !== "" ? "Enter unlock    Tab show / hide    Esc back"
                            : root.rows.length === 0 ? "Esc close"
                            : "j k device    h l button    Enter choose    o open    r read only    e eject    Esc close"
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                }
            }
        }
    }
}

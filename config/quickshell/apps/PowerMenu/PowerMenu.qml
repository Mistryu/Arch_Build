// Power menu (SUPER+ESCAPE, the quick panel's button, the launcher's action):
// lock, sleep, hibernate, log out, reboot, shut down.
// Keys: h j k l or arrows, Tab, g / G, Enter; a letter picks its button; Esc / q close.
// Log out, reboot and shut down ask No / Yes first, with No chosen.
//
// This app only shows and asks. Which entries exist and what they do is in
// modules/power-menu/power-menu (`list`, `do <id>`), which is also what the
// keys start and what opens the same menu in rofi without Quickshell.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common

Scope {
    id: root

    property bool open: false
    property bool wanted: false                   // asked to open, the list is being read
    property var entries: []                      // { id, icon, name, ask }
    property int index: 0
    property var question: null                   // the entry being asked about
    property bool yes: false                      // the answer Enter gives
    readonly property string script: Quickshell.env("HOME") + "/.local/bin/power-menu"
    // Free letters only: h j k l move, q closes. They stay the same when entries are hidden.
    readonly property var letters: ({ lock: "c", sleep: "s", hibernate: "b", logout: "o", reboot: "r", shutdown: "d" })

    function show() {
        if (open || wanted) return
        wanted = true
        uptime.reload()
        readList.running = true
    }
    function hide() { open = false; wanted = false }

    // ---- What there is to choose (hidden entries, can it hibernate) ----
    function fill(text) {
        if (!wanted) return                       // closed again meanwhile
        const list = text.split("\n").filter(l => l).map(l => {
            const f = l.split("|")
            return { id: f[0], icon: f[1], name: f[2], ask: f[3] !== "" }
        })
        entries = list.length ? list : [{ id: "lock", icon: "󰌾", name: "Lock", ask: false }]
        index = 0; question = null; lastMouse = null
        wanted = false; open = true
    }
    Process {
        id: readList
        command: [root.script, "list"]
        stdout: StdioCollector { onStreamFinished: root.fill(text) }
    }
    Timer { interval: 3000; running: root.wanted; onTriggered: { root.fill(""); readList.running = false } }   // no answer: at least Lock

    FileView { id: uptime; path: "/proc/uptime"; preload: false }
    function upFor() {
        const min = Math.floor(parseFloat(uptime.text()) / 60)
        if (!(min >= 0)) return ""
        const d = Math.floor(min / 1440), h = Math.floor(min / 60) % 24, m = min % 60
        return "On for " + (d ? d + " d" + (h ? " " + h + " h" : "") : h ? h + " h " + m + " min" : m + " min")
    }

    // ---- Choosing ----
    // `open` ends before anything starts: a second tap or key finds a closed menu.
    function run(e) {
        if (!open) return
        hide()
        Quickshell.execDetached([script, "do", e.id])
    }
    function choose(i) {
        const e = entries[i]
        if (!open || question || !e) return
        index = i
        if (!e.ask) { run(e); return }
        yes = false
        question = e
        justAsked.restart()
    }
    function answer(ok) {
        if (!open || !question) return
        if (ok) run(question); else hide()
    }
    // The second half of a double tap: a press that begins this early never counts.
    Timer { id: justAsked; interval: 500 }

    // ---- Keys: real key presses and the `press` IPC call ----
    // One row where it fits, else two (upright, big scale).
    readonly property int tile: TouchMode.on ? 144 : 128
    readonly property int gap: 10
    readonly property int cols: {
        const n = entries.length, fit = Math.max(1, Math.floor((win.width - 72 + gap) / (tile + gap)))
        return Math.max(1, n <= fit ? n : Math.min(fit, Math.ceil(n / 2)))
    }
    readonly property int rows: Math.ceil(entries.length / cols)
    readonly property int quiet: entries.filter(e => !e.ask).length     // they come first
    function step(by) { const n = entries.length; index = (index + by + n) % n }
    function row(by) {
        if (rows === 1) { step(by); return }
        const r = Math.floor(index / cols) + by
        if (r >= 0 && r < rows) index = Math.min(entries.length - 1, index + by * cols)
    }
    function handle(key) {
        if (!open) return false
        if (question) {
            switch (key) {
            // "Yes" is on the left / above, except when it had to go below.
            case "h": case "k": case "g": yes = quiet > 0; break
            case "l": case "j": case "G": yes = quiet === 0; break
            case "tab": case "backtab": yes = !yes; break
            case "enter": answer(yes); break
            case "y": answer(true); break
            case "n": answer(false); break
            case "esc": case "backspace": question = null; break
            case "q": hide(); break
            default: return false
            }
            return true
        }
        switch (key) {
        case "h": case "backtab": step(-1); break
        case "l": case "tab": step(1); break
        case "k": row(-1); break
        case "j": row(1); break
        case "g": index = 0; break
        case "G": index = entries.length - 1; break
        case "enter": choose(index); break
        case "esc": case "q": hide(); break
        default: {
            const i = entries.findIndex(e => letters[e.id] === key)
            if (i < 0) return false
            choose(i)
        }
        }
        return true
    }
    function keyName(e) {
        switch (e.key) {
        case Qt.Key_Left: return "h"
        case Qt.Key_Right: return "l"
        case Qt.Key_Up: return "k"
        case Qt.Key_Down: return "j"
        case Qt.Key_Tab: return e.modifiers & Qt.ShiftModifier ? "backtab" : "tab"
        case Qt.Key_Backtab: return "backtab"
        case Qt.Key_Home: return "g"
        case Qt.Key_End: return "G"
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: return "enter"
        case Qt.Key_Escape: return "esc"
        case Qt.Key_Backspace: return "backspace"
        case Qt.Key_G: return e.text === "G" ? "G" : "g"
        }
        return e.text.toLowerCase()               // letters also with Caps Lock on
    }
    function pressed(e) {
        e.accepted = true
        if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
        const k = keyName(e)
        // A held key only moves: a long Enter must not answer the question too.
        if (e.isAutoRepeat && !["h", "j", "k", "l"].includes(k)) return
        handle(k)
    }

    // Only a mouse that moves chooses; one that happens to lie there doesn't.
    property var lastMouse: null
    function mouseAt(i, p) {
        if (lastMouse && (p.x !== lastMouse.x || p.y !== lastMouse.y)) index = i
        lastMouse = Qt.point(p.x, p.y)
    }

    IpcHandler {
        target: "powermenu"
        function toggle(): string { if (root.open || root.wanted) root.hide(); else root.show(); return "ok" }
        // From the script, which opens rofi when no answer came by then (ms).
        function summon(until: string): string { return Date.now() < Number(until) ? toggle() : "late" }
        function open(): void { root.show() }
        function close(): void { root.hide() }
        // For checking without looking. `press`: h j k l g G tab enter esc q y n or a letter.
        // Careful: it is a real key press, "c" locks, "s" sleeps.
        function press(key: string): void { root.handle(key) }
        function status(): string {
            return JSON.stringify({ open: root.open, entries: root.entries.map(e => e.id), selected: root.entries[root.index]?.id ?? "",
                question: root.open && root.question ? root.question.id : "", answer: root.yes ? "yes" : "no", columns: root.cols, uptime: root.upFor() })
        }
    }

    CoverStage {
        id: win
        shown: root.open
        onVisibleChanged: if (!visible && root.open) root.hide()    // its screen was unplugged
        layerName: "quickshell-powermenu"
        // Above everything, also in touch mode: a fullscreen window must not
        // hide it, and nothing in it needs the on-screen keyboard.
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        onDismissed: root.hide()
        onKey: e => root.pressed(e)

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width - 24, Math.max(400, tiles.width + 48))
            height: head.height + body.height + foot.height + 2
            color: Theme.background
            border.width: 1; border.color: Theme.accent

            MouseArea { anchors.fill: parent }           // clicks inside don't close

            Item {
                id: head
                x: 1; y: 1
                width: parent.width - 2; height: 50
                Text {
                    id: glyph
                    x: 24; anchors.verticalCenter: parent.verticalCenter
                    text: "󰐥"
                    color: Theme.accent
                    font.family: Theme.font; font.pixelSize: 20
                }
                Text {
                    anchors { left: glyph.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    text: "Power"
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 17
                }
                Text {
                    anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                    text: root.open || win.visible ? root.upFor() : ""
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 12
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
            }

            // The buttons, or the question in the same room: the card keeps its size.
            Item {
                id: body
                x: 1; y: head.y + head.height
                width: parent.width - 2; height: tiles.height + 48 + (root.quiet > 0 ? 0 : ask.buttonHeight + root.gap)

                Grid {
                    id: tiles
                    x: (parent.width - width) / 2; y: 24
                    columns: root.cols
                    spacing: root.gap
                    opacity: root.question ? 0 : 1
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    Repeater {
                        model: root.entries
                        Rectangle {
                            id: button
                            required property var modelData
                            required property int index
                            readonly property bool sel: index === root.index
                            width: root.tile; height: root.tile
                            color: sel ? Theme.selection : Theme.darkerBackground
                            border.width: 1; border.color: sel ? Theme.accent : Theme.border
                            scale: tap.pressed ? 0.96 : 1
                            Behavior on scale { NumberAnimation { duration: 80 } }
                            Rectangle { width: parent.width; height: 3; color: Theme.accent; visible: button.sel }
                            Column {
                                anchors.centerIn: parent
                                spacing: 8
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: button.modelData.icon
                                    color: button.sel ? Theme.accent : Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 40
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: button.modelData.name
                                    color: Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 14
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: !TouchMode.keysOff
                                    text: root.letters[button.modelData.id] ?? ""
                                    color: Theme.darkForeground
                                    font.family: Theme.font; font.pixelSize: 11
                                }
                            }
                            HoverHandler {
                                enabled: !root.question
                                cursorShape: Qt.PointingHandCursor
                                onPointChanged: if (hovered) root.mouseAt(button.index, point.scenePosition)
                            }
                            TapHandler {
                                id: tap
                                enabled: !root.question
                                gesturePolicy: TapHandler.ReleaseWithinBounds
                                longPressThreshold: 0
                                onTapped: root.choose(button.index)
                            }
                        }
                    }
                }

                // Placed over the buttons just seen: a second click on the same
                // spot must not find "Yes". It lies over buttons that don't ask
                // (they come first), or below all of them when every one asks.
                Item {
                    id: ask
                    // Kept while the question goes away, so the text doesn't vanish first.
                    property var about: ({ name: "", icon: "" })
                    Connections { target: root; function onQuestionChanged() { if (root.question) ask.about = root.question } }
                    readonly property int buttonHeight: TouchMode.on ? 56 : 44
                    readonly property bool oneRow: root.rows === 1 && root.quiet > 0
                    readonly property int quietWidth: span(Math.min(root.quiet, root.cols))
                    function span(n) { return n * (root.tile + root.gap) - root.gap }
                    x: (parent.width - width) / 2; y: 24
                    width: root.quiet > 0 ? tiles.width : Math.max(tiles.width, 340)
                    height: parent.height - 48
                    opacity: root.question ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: (root.tile - ask.buttonHeight - height) / 2
                        spacing: 6
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: ask.about.icon + "  " + ask.about.name + "?"
                            color: Theme.foreground
                            font.family: Theme.font; font.pixelSize: 20
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Closes all open apps. Save your work first."
                            color: Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 12
                        }
                    }
                    Reply {
                        text: "Yes"
                        x: 0
                        y: root.quiet > 0 ? root.tile - height : tiles.height + root.gap
                        width: root.quiet > 0 ? ask.quietWidth : parent.width
                        height: ask.buttonHeight
                        sel: root.yes
                        asked: root.question !== null; early: justAsked.running
                        onUsed: root.answer(true)
                    }
                    Reply {
                        text: "No"
                        x: ask.oneRow ? ask.quietWidth + root.gap : 0
                        y: ask.oneRow || root.quiet === 0 ? root.tile - height : root.tile + root.gap
                        width: parent.width - x
                        height: ask.buttonHeight
                        sel: !root.yes
                        asked: root.question !== null; early: justAsked.running
                        onUsed: root.answer(false)
                    }
                }
            }

            Item {
                id: foot
                x: 1; y: body.y + body.height
                width: parent.width - 2; height: 32
                Rectangle { width: parent.width; height: 1; color: Theme.border }
                Text {
                    anchors { left: parent.left; leftMargin: 24; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: TouchMode.keysOff ? (root.question ? "Tap outside to cancel" : "Tap outside to close")
                        : root.question ? "h j k l move    Enter choose    y / n    Esc back"
                        : "h j k l move    Enter or letter choose    Esc close"
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 11
                }
            }
        }
    }
}

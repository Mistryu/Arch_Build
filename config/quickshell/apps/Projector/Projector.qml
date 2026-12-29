// Projector menu: how to use a second screen. Laptop screen only / Extend /
// Mirror / External screen only, and a way into the display settings. Like
// Win+P on Windows or the screen-layout OSD of KDE.
// Open / close: SUPER+SHIFT+P or the laptop's display key
// (`settingsctl projector`, which calls `qs ipc call projector toggle`).
// Keys: h / l (← →, j / k, Tab) choose, 1-5 pick directly, Enter applies,
// Esc / q close. After a change: y / Enter keep, n / Esc go back.
//
// This app decides nothing: `settingsctl projector <layout>`
// (modules/settings/sctl/projector.py) works out the screens' settings and
// only TRIES them. The countdown here mirrors settingsctl's own 15 s timer,
// which puts the old layout back unless `settingsctl keep` comes in time,
// also when Quickshell has died or the picture is gone.
//
// Fallback without Quickshell: the same key opens a rofi list; or type
// `settingsctl projector extend` (then `settingsctl keep`).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: pm

    property bool open: false
    property var info: ({})               // `settingsctl projector status`
    property int index: 0                 // the highlighted entry
    property int confirmLeft: 0           // > 0: a layout is on trial, seconds left
    property string message: ""
    property bool failed: false
    readonly property string settingsctl: Quickshell.env("HOME") + "/.local/bin/settingsctl"

    // The entries, left to right. `can`: possible with the screens connected now.
    readonly property var entries: [
        { id: "internal", icon: ["󰌢"], text: "Laptop only" },
        { id: "extend",   icon: ["󰌢", "󰍹"], text: "Extend" },
        { id: "mirror",   icon: ["󰌢", "=", "󰍹"], text: "Mirror" },
        { id: "external", icon: ["󰍹"], text: "External only" },
        { id: "settings", icon: ["󰒓"], text: "Display settings" },
    ]
    readonly property int tile: TouchMode.on ? 152 : 142
    readonly property string screenNames: (info.screens || []).map(s => (s.internal ? "Laptop" : s.name) + (s.on ? "" : " (off)")).join("  +  ")
        + ((info.screens || []).length < 2 ? "  ·  no second screen" : "")
    function can(id) { return id === "settings" || (info.choices || []).indexOf(id) >= 0 }

    function show() { message = ""; failed = false; load(true) }
    function hide() { open = false }
    function say(text, isError) { message = text; failed = !!isError }

    // ---- settingsctl calls: run(args, callback(stdout, exitCode, stderr)) ----
    Component {
        id: runner
        Process {
            id: p
            property var cb: null
            property int parts: 0            // the exit code and both streams must be in
            property int code: 0
            function part() { if (++parts === 3) { if (cb) cb(so.text, code, se.text); p.destroy() } }
            stdout: StdioCollector { id: so; onStreamFinished: p.part() }
            stderr: StdioCollector { id: se; onStreamFinished: p.part() }
            onExited: c => { code = c; part() }
        }
    }
    function run(args, cb) { runner.createObject(pm, { command: [settingsctl].concat(args), cb: cb }).running = true }
    function lastLine(text) { return text.trim().split("\n").pop() }

    function load(thenOpen) {
        run(["projector", "status"], (out, code, err) => {
            try { info = JSON.parse(out) } catch (e) { info = ({}); say(lastLine(err) || "settingsctl gave no answer", true) }
            const i = entries.findIndex(e => e.id === info.current)
            index = i < 0 ? 0 : i
            if (thenOpen) { open = true; checkPending() }
        })
    }
    // Opened while a trial runs (started here before, or in the settings app).
    function checkPending() {
        run(["pending"], out => {
            try { const p = JSON.parse(out); if (p.left > 0) confirmLeft = p.left } catch (e) {}
        })
    }
    function choose(i) {
        const e = entries[i]
        if (!e || confirmLeft > 0) return
        if (!can(e.id)) { say("No second screen is connected", true); return }
        index = i
        if (e.id === "settings") {
            hide()
            Quickshell.execDetached(["qs", "ipc", "call", "settings", "page", "display"])
            return
        }
        run(["projector", e.id], (out, code, err) => {
            if (code !== 0) { say(lastLine(err) || "Could not change the screens", true); return }
            let r = {}
            try { r = JSON.parse(out) } catch (e2) {}
            if (r.confirm > 0) { say(""); confirmLeft = r.confirm }
            else hide()                      // the screens are like that already
        })
    }
    function keep() {
        if (confirmLeft <= 0) return
        confirmLeft = 0
        run(["keep"], (out, code, err) => {
            if (code === 0) hide(); else { say(lastLine(err) || "Could not save", true); load(false) }
        })
    }
    function revert() {
        if (confirmLeft <= 0) return
        confirmLeft = 0
        run(["revert"], () => { say("Back to the previous layout"); load(false) })
    }
    Timer {
        interval: 1000; repeat: true
        running: pm.confirmLeft > 0
        onTriggered: {
            if (--pm.confirmLeft > 0) return
            // settingsctl's own timer goes back now; show what is in effect after it.
            pm.say("Not confirmed: back to the previous layout")
            settle.restart()
        }
    }
    Timer { id: settle; interval: 1500; onTriggered: pm.load(false) }

    // ---- Keys: real key presses and the `press` IPC call ----
    function step(d) {
        // To the next entry that can be chosen.
        for (let n = 1; n <= entries.length; n++) {
            const i = (index + d * n + entries.length * n) % entries.length
            if (can(entries[i].id)) { index = i; return }
        }
    }
    function handle(key) {
        if (confirmLeft > 0) {
            if (key === "y" || key === "enter") keep()
            else if (key === "n" || key === "esc") revert()
            else return false
            return true
        }
        switch (key) {
        case "h": case "k": step(-1); break
        case "l": case "j": step(1); break
        case "g": index = 0; break
        case "G": index = entries.length - 1; break
        case "enter": choose(index); break
        case "esc": hide(); break
        default:
            if (/^[1-5]$/.test(key)) choose(parseInt(key) - 1)
            else return false
        }
        return true
    }
    function keyName(event) {
        switch (event.key) {
        case Qt.Key_Left: case Qt.Key_Up: case Qt.Key_Backtab: return "h"
        case Qt.Key_Right: case Qt.Key_Down: case Qt.Key_Tab: return "l"
        case Qt.Key_Home: return "g"
        case Qt.Key_End: return "G"
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: return "enter"
        case Qt.Key_Escape: case Qt.Key_Q: return "esc"
        case Qt.Key_G: return (event.modifiers & Qt.ShiftModifier) ? "G" : "g"
        }
        return event.text
    }

    IpcHandler {
        target: "projector"
        function toggle(): void { if (pm.open) { if (pm.confirmLeft > 0) pm.revert(); pm.hide() } else pm.show() }
        function open(): void { pm.show() }
        function close(): void { pm.hide() }
        // For checking without looking.
        function status(): string {
            return (pm.open ? "open" : "closed") + " | now: " + (pm.info.current ?? "?")
                 + " | selected: " + pm.entries[pm.index].id
                 + " | choices: " + (pm.info.choices || []).join(",")
                 + " | confirm: " + pm.confirmLeft + (pm.message ? " | " + pm.message : "")
        }
        // A key, as if typed: h l j k g G 1-5 enter esc y n.
        function press(key: string): void { pm.handle(key) }
    }

    // One window per screen: whichever screens the new layout leaves on, the
    // "keep?" question is visible on all of them.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: pm.open
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: TouchMode.panelExclusion
            WlrLayershell.layer: TouchMode.panelLayer
            WlrLayershell.namespace: "quickshell-projector"
            WlrLayershell.keyboardFocus: pm.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // A click elsewhere closes (but never leaves a trial unanswered: it goes back).
            MouseArea { anchors.fill: parent; onClicked: { if (pm.confirmLeft > 0) pm.revert(); else pm.hide() } }

            // The same look as the power menu: header, tiles, hints.
            Rectangle {
                id: card
                anchors.centerIn: parent
                width: tiles.width + 50
                height: head.height + body.height + foot.height + 2
                color: Theme.background
                border.width: 1; border.color: Theme.accent
                focus: true
                Keys.onPressed: e => e.accepted = pm.handle(pm.keyName(e))

                MouseArea { anchors.fill: parent }       // clicks inside don't close

                Item {
                    id: head
                    x: 1; y: 1
                    width: parent.width - 2; height: 50
                    Text {
                        id: glyph
                        x: 24; anchors.verticalCenter: parent.verticalCenter
                        text: "󰍹"
                        color: Theme.accent
                        font.family: Theme.font; font.pixelSize: 20
                    }
                    Text {
                        id: title
                        anchors { left: glyph.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
                        text: pm.confirmLeft > 0 ? "Keep this layout?" : "Screens"
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 17
                    }
                    Text {
                        anchors { left: title.right; leftMargin: 24; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        text: pm.screenNames
                        textFormat: Text.PlainText
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
                }

                Column {
                    id: body
                    x: 25; y: head.y + head.height
                    topPadding: 24; bottomPadding: 24
                    spacing: 16

                    Grid {
                        id: tiles
                        // One row where it fits.
                        columns: Math.max(1, Math.min(pm.entries.length, Math.floor((card.parent.width - 74 + spacing) / (pm.tile + spacing))))
                        spacing: 10
                        opacity: pm.confirmLeft > 0 ? 0.4 : 1
                        Repeater {
                            model: pm.entries
                            Rectangle {
                                id: button
                                required property var modelData
                                required property int index
                                readonly property bool sel: index === pm.index
                                readonly property bool usable: pm.can(modelData.id)
                                readonly property bool now: modelData.id === pm.info.current
                                width: pm.tile; height: 128
                                opacity: usable ? 1 : 0.4
                                color: sel ? Theme.selection : hover.hovered && usable ? Theme.lighterBackground : Theme.darkerBackground
                                border.width: 1; border.color: sel ? Theme.accent : Theme.border
                                Rectangle { width: parent.width; height: 3; color: Theme.accent; visible: button.sel }
                                // The signs side by side by what is really drawn: they are
                                // wider than the font says, so typed as one text they overlap.
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 24; height: 40
                                    spacing: 7
                                    Repeater {
                                        model: button.modelData.icon
                                        Item {
                                            id: part
                                            required property string modelData
                                            readonly property bool link: modelData === "="
                                            width: ink.tightBoundingRect.width; height: 40
                                            TextMetrics { id: ink; font: sign.font; text: part.modelData }
                                            Text {
                                                id: sign
                                                x: -ink.tightBoundingRect.x
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: part.modelData
                                                color: button.sel ? Theme.accent : Theme.foreground
                                                font.family: Theme.font; font.pixelSize: part.link ? 20 : 36
                                            }
                                        }
                                    }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 76
                                    text: button.modelData.text
                                    color: Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 13
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 100
                                    visible: button.now || !TouchMode.keysOff
                                    text: button.now ? "now" : String(button.index + 1)
                                    color: button.now ? Theme.accent : Theme.darkForeground
                                    font.family: Theme.font; font.pixelSize: 11
                                }
                                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                                MouseArea { anchors.fill: parent; onClicked: pm.choose(button.index) }
                            }
                        }
                    }

                    // The question while a layout is tried, or what went wrong.
                    Text {
                        visible: text !== ""
                        width: tiles.width
                        wrapMode: Text.Wrap
                        text: pm.confirmLeft > 0 ? "Going back to the previous layout in " + pm.confirmLeft + " s." : pm.message
                        textFormat: Text.PlainText
                        color: pm.confirmLeft > 0 ? Theme.yellow : pm.failed ? Theme.red : Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 13
                    }
                    Row {
                        visible: pm.confirmLeft > 0
                        spacing: 10
                        Repeater {
                            model: [{ text: "Keep", key: "y" }, { text: "Go back", key: "n" }]
                            Rectangle {
                                required property var modelData
                                width: (tiles.width - 10) / 2; height: TouchMode.on ? 56 : 44
                                color: bh.hovered ? Theme.selection : Theme.darkerBackground
                                border.width: 1; border.color: modelData.key === "y" ? Theme.accent : Theme.border
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData.text
                                    color: Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 14
                                }
                                HoverHandler { id: bh; cursorShape: Qt.PointingHandCursor }
                                MouseArea { anchors.fill: parent; onClicked: pm.handle(parent.modelData.key) }
                            }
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
                        text: pm.confirmLeft > 0 ? (TouchMode.keysOff ? "Tap outside to go back" : "y Enter keep    n Esc go back")
                            : TouchMode.keysOff ? "Tap outside to close"
                            : "h l move    1-5 choose    Enter apply    Esc close"
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                }
            }
        }
    }
}

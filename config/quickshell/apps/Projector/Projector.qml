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
        { id: "internal", icon: "󰌢", text: "Laptop only" },
        { id: "extend",   icon: "󰌢 󰍹", text: "Extend" },
        { id: "mirror",   icon: "󰌢=󰍹", text: "Mirror" },
        { id: "external", icon: "󰍹", text: "External only" },
        { id: "settings", icon: "󰒓", text: "Display settings" },
    ]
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

            Rectangle {
                anchors.centerIn: parent
                width: body.width + 48
                height: body.height + 44
                color: Theme.background
                border.width: 1; border.color: Theme.border
                focus: true
                Keys.onPressed: e => e.accepted = pm.handle(pm.keyName(e))

                MouseArea { anchors.fill: parent }       // clicks inside don't close
                Rectangle {                              // accent line on top, like the other cards
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: 3; color: Theme.accent
                }

                Column {
                    id: body
                    x: 24; y: 24
                    spacing: 16

                    Text {
                        text: pm.confirmLeft > 0 ? "Keep this layout?" : "Screens"
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 18; font.bold: true
                    }

                    Row {
                        spacing: 10
                        opacity: pm.confirmLeft > 0 ? 0.4 : 1
                        Repeater {
                            model: pm.entries
                            Rectangle {
                                id: card
                                required property var modelData
                                required property int index
                                readonly property bool sel: index === pm.index
                                readonly property bool usable: pm.can(modelData.id)
                                width: 138; height: 112
                                opacity: usable ? 1 : 0.4
                                color: sel ? Theme.selection : (hover.hovered && usable ? Theme.lighterBackground : Theme.darkerBackground)
                                border.width: sel ? 2 : 1
                                border.color: sel ? Theme.accent : Theme.border
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: card.modelData.icon
                                        color: card.modelData.id === pm.info.current ? Theme.accent : Theme.foreground
                                        font.family: Theme.font; font.pixelSize: 34
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: card.modelData.text
                                        color: Theme.foreground
                                        font.family: Theme.font; font.pixelSize: 12
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: card.modelData.id === pm.info.current ? "now" : String(card.index + 1)
                                        color: card.modelData.id === pm.info.current ? Theme.accent : Theme.muted
                                        font.family: Theme.font; font.pixelSize: 10
                                    }
                                }
                                HoverHandler { id: hover }
                                MouseArea { anchors.fill: parent; onClicked: pm.choose(card.index) }
                            }
                        }
                    }

                    // The connected screens, or the question while a layout is tried.
                    Text {
                        width: 5 * 138 + 4 * 10
                        wrapMode: Text.Wrap
                        text: pm.confirmLeft > 0
                              ? "Going back to the previous layout in " + pm.confirmLeft + " s.     y / Enter keep     n / Esc go back"
                              : pm.message !== "" ? pm.message
                              : (pm.info.screens || []).map(s => s.name + (s.internal ? " (this screen)" : "") + (s.on ? "" : ", off")).join("   ·   ")
                                + ((pm.info.screens || []).length < 2 ? "   ·   no second screen connected" : "")
                        color: pm.confirmLeft > 0 ? Theme.yellow : (pm.failed && pm.message !== "" ? Theme.red : Theme.muted)
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    Row {
                        visible: pm.confirmLeft > 0
                        spacing: 10
                        Repeater {
                            model: [{ text: "Keep", key: "y" }, { text: "Go back", key: "n" }]
                            Rectangle {
                                required property var modelData
                                width: 110; height: 30
                                color: bh.hovered ? Theme.selection : Theme.lighterBackground
                                border.width: 1; border.color: modelData.key === "y" ? Theme.accent : Theme.border
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData.text
                                    color: Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 12
                                }
                                HoverHandler { id: bh }
                                MouseArea { anchors.fill: parent; onClicked: pm.handle(parent.modelData.key) }
                            }
                        }
                    }
                    Text {
                        visible: pm.confirmLeft === 0
                        text: "← → choose     1-5 pick     Enter apply     Esc close"
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                }
            }
        }
    }
}

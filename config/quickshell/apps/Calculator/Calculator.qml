// Calculator (SUPER+CTRL+C, `launcher calc`). Type a calculation, the result
// is there while you type: 15% of 80, 5 km to miles, 20 C to F, sqrt(2).
// Enter copies the result (also when it comes a moment later) and puts the calculation in the history (only in
// memory: gone when Quickshell ends); Enter once more closes. Straight after
// it, + - * / ^ goes on with the result, anything else starts a new one.
// Keys: ↓ ↑ or Ctrl+j / k = history (Enter takes the calculation back, Tab its
// result, Delete removes it), Ctrl+c copy, Ctrl+l clear, Ctrl+b number buttons,
// Esc close. Letters are typed: units and functions need them.
//
// qalc works it out: common/Qalc.qml, how a sum is read: common/qalc.js.
// Fallback without Quickshell: rofi-calc (modules/launcher/launcher).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common
import "../../common/qalc.js" as Sum

Scope {
    id: root

    property bool open: false
    property string text: ""
    property var history: []                      // { sum, result, again }, the newest first; again: what to go on with
    readonly property int most: 50
    property int index: -1                        // the chosen line of the history; -1 = none
    property bool taken: false                    // Enter was pressed, nothing typed since
    property bool copied: false                   // say so for a moment
    property bool wantPad: false                  // the number buttons, asked for
    property bool hidePad: false                  // ... or not wanted in touch mode
    readonly property bool pad: TouchMode.on ? !hidePad : wantPad
    signal insert(string what)                    // at the cursor
    signal insertValue(string what)               // the same, kept apart from what stands there
    signal erase()
    signal selectAll()

    function show(t) { text = t || ""; index = -1; taken = false; copied = false; note = ""; open = true }
    function hide() { open = false; text = ""; index = -1; taken = false; copied = false; note = ""; impatient.stop(); qalc.stop() }
    onTextChanged: {
        taken = false; copied = false; index = -1
        note = ""
        patient = true
        if (text.trim()) { qalc.ask(text); impatient.restart() } else { qalc.stop(); impatient.stop() }
    }

    // What is wrong is said when you stop typing, not after every letter.
    property bool patient: true
    Timer { id: impatient; interval: 700; onTriggered: root.patient = false }
    Timer { id: copiedFor; interval: 1500; onTriggered: root.copied = false }
    Qalc {
        id: qalc
        digits: 15
        // Enter came first and there is no result after all: nothing was taken.
        onWaitingChanged: if (!waiting && result === "") root.taken = false
    }
    readonly property bool valid: qalc.result !== "" && !qalc.waiting && text.trim() !== ""

    function copy(t) {
        if (!t) return
        Quickshell.execDetached(["wl-copy", "--", t])
        copied = true; copiedFor.restart()
    }
    function keep(sum, result, again) {
        if (!history.length || history[0].sum !== sum || history[0].result !== result)
            history = [{ sum: sum, result: result, again: again }].concat(history).slice(0, most)
    }
    // Enter (or Ctrl+c) before the answer is there: this one works it out for exactly
    // what was typed then, whatever is typed next, also when the window closes.
    property var asked: []                        // { sum, keep }
    Qalc {
        id: late
        digits: 15
        onWaitingChanged: if (!waiting) Qt.callLater(root.answered)
    }
    function later(sum, keep) { asked = asked.concat([{ sum: sum, keep: keep }]); if (asked.length === 1) late.ask(sum) }
    function answered() {
        const a = asked[0]
        if (!a || late.waiting || late.answered !== a.sum) return
        if (late.result !== "") {
            if (a.keep) keep(a.sum, late.result, late.again)
            copy(late.result)
            if (!open) copied = false
        }
        asked = asked.slice(1)
        late.stop()
        if (asked.length) late.ask(asked[0].sum)
    }

    function enter() {
        if (index >= 0) { const h = history[index]; if (h) { text = h.sum; index = -1 } return }
        if (taken) { hide(); return }
        const sum = text.trim()
        if (!sum) return
        patient = false
        if (qalc.waiting) later(sum, true)
        else if (valid) { keep(sum, qalc.result, qalc.again); copy(qalc.result) }
        else return
        taken = true
        selectAll()
    }
    // Typing goes on: straight after Enter a sign continues with the result.
    function type(what) {
        if (taken && /^[-+*\/^×÷−]$/.test(what)) {
            const a = qalc.waiting ? Sum.again(Sum.read(text), "", true) : qalc.again
            if (a) text = a + what
            else { text = text.trim(); note = "This result cannot be used further" }
        } else if (taken) text = what
        else insert(what)
    }
    function takeResult() {
        const h = history[Math.max(0, index)]
        if (!h) return
        index = -1
        if (!h.again) { note = "This result cannot be used further"; return }
        if (taken) text = h.again
        else insertValue(h.again)
    }
    property string note: ""                      // said until something is typed
    function remove(i) {
        history = history.filter((h, k) => k !== i)
        index = Math.min(index, history.length - 1)
    }
    function togglePad() { if (TouchMode.on) hidePad = !hidePad; else wantPad = !wantPad }
    function press(b) {
        switch (b) {
        case "C": text = ""; break
        case "⌫": if (taken) text = ""; else erase(); break
        case "=": enter(); break
        case "ans": takeResult(); break
        case "√": type("sqrt("); break
        default: type(b)
        }
    }

    // True when the key was used here; everything else is typed.
    function handle(key) {
        switch (key) {
        case "down": index = Math.min(history.length - 1, index + 1); break
        case "up": index = Math.max(-1, index - 1); break
        case "pagedown": index = Math.min(history.length - 1, index + 5); break
        case "pageup": index = Math.max(-1, index - 5); break
        case "enter": enter(); break
        case "tab": takeResult(); break
        case "copy": if (index >= 0) copy(history[index].result)
                     else if (qalc.waiting && text.trim()) later(text.trim(), false)
                     else if (valid) copy(qalc.result)
                     break
        case "clear": text = ""; index = -1; break
        case "delete": if (index < 0) return false; remove(index); break
        case "forget": if (index < 0) return false; history = []; index = -1; break
        case "pad": togglePad(); break
        case "esc": hide(); break
        default: return false
        }
        return true
    }

    IpcHandler {
        target: "calculator"
        // "ok" tells the launcher script that the calculator is there: `qs ipc
        // call` ends with 0 even when it knows no such target.
        function toggle(): string { if (root.open) root.hide(); else root.show(""); return "ok" }
        // With a calculation already typed.
        function open(text: string): string { root.show(text); return "ok" }
        // For the launcher script: only until this time (ms). A shell that was busy
        // must not open this after the script gave up and rofi came instead.
        function summon(until: string, text: string): string {
            if (Date.now() >= Number(until)) return "late"
            return text ? open(text) : toggle()
        }
        function close(): void { root.hide() }
        // For checking without looking: typing, a key as in `handle`, a keypad button.
        function type(text: string): void { if (root.open) root.text = text }
        function press(key: string): void { if (root.open) root.handle(key) }
        function button(label: string): void { if (root.open) root.press(label) }
        function status(): string {
            return JSON.stringify({ open: root.open, text: root.text, result: qalc.result, about: qalc.about, reading: qalc.reading, note: qalc.note,
                problem: qalc.problem, incomplete: qalc.incomplete, waiting: qalc.waiting, index: root.index, history: root.history.length,
                taken: root.taken, note2: root.note, again: qalc.again, pad: root.pad })
        }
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
            WlrLayershell.namespace: "quickshell-calculator"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            MouseArea { anchors.fill: parent; onClicked: root.hide() }

            Rectangle {
                id: card
                readonly property int rowHeight: TouchMode.on ? 46 : 34
                // What fits: on a low screen, or above the on-screen keyboard, first the
                // history gets shorter, then the buttons go.
                readonly property int free: win.height - y - 16 - head.height - answer.height - foot.height
                readonly property bool padFits: free >= keys.wanted
                readonly property int room: Math.floor((free - keys.height - 12) / rowHeight)
                readonly property int shown: Math.max(0, Math.min(root.history.length, keys.visible ? 3 : 6, room))
                width: Math.min(480, parent.width - 24)
                x: (parent.width - width) / 2
                // Like the launcher: high up, growing down; the field stays where it is.
                y: Math.round(parent.height * (TouchMode.on ? 0.03 : 0.16))
                height: foot.y + foot.height + 1
                color: Theme.background
                border.width: 1; border.color: Theme.accent
                clip: true
                NumberAnimation on opacity { from: 0; to: 1; duration: 90 }

                MouseArea { anchors.fill: parent }       // clicks inside don't close

                // The buttons type too. While they are used in touch mode the keys
                // come here and not to the field, or the on-screen keyboard would
                // cover them; a tap on the field brings it up (for units).
                Item {
                    id: noKeyboard
                    Keys.onPressed: e => {
                        if (card.key(e)) { e.accepted = true; return }
                        if (e.key === Qt.Key_Backspace) root.press("⌫")
                        else if (e.key === Qt.Key_Left) input.cursorPosition--
                        else if (e.key === Qt.Key_Right) input.cursorPosition++
                        else if (e.text >= " " && !(e.modifiers & Qt.ControlModifier) && e.key !== Qt.Key_Delete) root.type(e.text)
                        else return
                        e.accepted = true
                    }
                }
                function takeFocus() { if (TouchMode.on && root.pad && padFits) noKeyboard.forceActiveFocus(); else input.forceActiveFocus() }
                Connections {
                    target: root
                    function onPadChanged() { card.takeFocus() }
                }

                // True when the key was used.
                function key(e) {
                    const ctrl = e.modifiers & Qt.ControlModifier
                    let k = ""
                    switch (e.key) {
                    case Qt.Key_Down: k = "down"; break
                    case Qt.Key_Up: k = "up"; break
                    case Qt.Key_J: case Qt.Key_N: if (ctrl) k = "down"; break
                    case Qt.Key_K: case Qt.Key_P: if (ctrl) k = "up"; break
                    case Qt.Key_L: if (ctrl) k = "clear"; break
                    case Qt.Key_B: if (ctrl) k = "pad"; break
                    case Qt.Key_C: if (ctrl && (root.index >= 0 || root.taken || input.selectedText === "")) k = "copy"; break
                    case Qt.Key_PageDown: k = "pagedown"; break
                    case Qt.Key_PageUp: k = "pageup"; break
                    case Qt.Key_Return: case Qt.Key_Enter: k = "enter"; break
                    case Qt.Key_Tab: case Qt.Key_Backtab: k = "tab"; break
                    case Qt.Key_Delete: k = ctrl ? "forget" : "delete"; break
                    case Qt.Key_Escape: k = "esc"; break
                    default:
                        if (root.taken && !ctrl && /^[-+*\/^]$/.test(e.text)) { root.type(e.text); return true }
                    }
                    return k !== "" && root.handle(k)
                }

                // ---- What you type ----
                Item {
                    id: head
                    x: 1; y: 1
                    width: parent.width - 2; height: 58
                    Text {
                        id: glyph
                        x: 20; anchors.verticalCenter: parent.verticalCenter
                        text: "󰃬"
                        color: Theme.accent
                        font.family: Theme.font; font.pixelSize: 20
                    }
                    Text {
                        visible: input.text === ""
                        anchors { left: input.left; right: input.right; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: "15% of 80, 5 km to miles"
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 17
                    }
                    TextInput {
                        id: input
                        anchors { left: glyph.right; leftMargin: 16; right: padButton.left; rightMargin: 8; top: parent.top; bottom: parent.bottom }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        maximumLength: 301                // one more than is worked out: that is said
                        color: Theme.foreground
                        cursorVisible: true
                        selectionColor: Theme.selection; selectedTextColor: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 17
                        inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                        Component.onCompleted: { text = root.text; card.takeFocus() }
                        onTextEdited: root.text = text
                        onActiveFocusChanged: cursorVisible = true
                        Connections {
                            target: root
                            function onTextChanged() { if (input.text !== root.text) input.text = root.text }
                            function onInsert(what) {
                                if (input.selectedText !== "") input.remove(input.selectionStart, input.selectionEnd)
                                input.insert(input.cursorPosition, what); root.text = input.text
                            }
                            // 11+0 and then 12 must not become 11+012: brackets.
                            function onInsertValue(what) {
                                const from = input.selectedText !== "" ? input.selectionStart : input.cursorPosition
                                const to = input.selectedText !== "" ? input.selectionEnd : input.cursorPosition
                                const glued = /[\w.,)%!°]\s*$/.test(input.text.slice(0, from)) || /^\s*[\w.,(]/.test(input.text.slice(to))
                                onInsert(glued && what[0] !== "(" ? "(" + what + ")" : what)
                            }
                            function onErase() {
                                if (input.selectedText !== "") input.remove(input.selectionStart, input.selectionEnd)
                                else input.remove(input.cursorPosition - 1, input.cursorPosition)
                                root.text = input.text
                            }
                            function onSelectAll() { input.selectAll() }
                        }
                        Keys.onPressed: e => e.accepted = card.key(e)
                    }
                    Rectangle {
                        id: padButton
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        width: TouchMode.on ? 46 : 36; height: width
                        color: padHover.hovered ? Theme.lighterBackground : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "󰎠"
                            color: keys.visible ? Theme.accent : Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 18
                        }
                        HoverHandler { id: padHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: root.togglePad() }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
                }

                // ---- The result; a tap copies it ----
                Item {
                    id: answer
                    x: 1; y: head.y + head.height
                    width: parent.width - 2; height: 92
                    readonly property bool wrong: root.text.trim() !== "" && !root.patient && !qalc.waiting && (qalc.problem !== "" || qalc.incomplete)
                    // While the next answer is on its way or something is missing, the last one stays, greyed.
                    property string kept: ""
                    readonly property string now: root.valid ? (qalc.about ? "≈ " : "") + qalc.result : ""
                    onNowChanged: if (now !== "") kept = now
                    Text {
                        id: big
                        x: 20; y: 14
                        width: parent.width - 40; height: 40
                        horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13
                        elide: Text.ElideRight
                        text: root.text.trim() === "" ? "0" : answer.now !== "" ? answer.now : answer.wrong ? "" : answer.kept
                        textFormat: Text.PlainText
                        color: answer.now !== "" ? Theme.foreground : Theme.muted
                        font.family: Theme.font; font.pixelSize: 30; font.bold: true
                    }
                    Text {
                        x: 20; anchors { top: big.bottom; topMargin: 6 }
                        width: parent.width - 40
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        text: root.note !== "" ? root.note : root.copied ? "Copied" : answer.wrong ? (qalc.problem || "Not finished yet")
                            : root.pad && !card.padFits ? "No room for the number buttons here"
                            : !root.valid ? "" : qalc.note !== "" ? qalc.note : qalc.reading !== "" ? "read as  " + qalc.reading : ""
                        textFormat: Text.PlainText
                        color: root.note !== "" ? Theme.orange : root.copied ? Theme.green : answer.wrong ? Theme.orange : qalc.note !== "" ? Theme.yellow : Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    HoverHandler { enabled: root.valid; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: if (root.valid) root.copy(qalc.result) }
                }

                // ---- Before ----
                Item {
                    id: body
                    x: 1; y: keys.y + keys.height
                    width: parent.width - 2
                    height: card.shown ? card.shown * card.rowHeight + 12 : 0
                    visible: height > 0
                    Rectangle { width: parent.width; height: 1; color: Theme.border }
                    ListView {
                        id: view
                        anchors { fill: parent; topMargin: 6; bottomMargin: 6 }
                        clip: true
                        model: root.history.length
                        currentIndex: root.index
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 0
                        // With its neighbours: the chosen line is never under the faded edge.
                        onCurrentIndexChanged: {
                            if (currentIndex < 0) { positionViewAtBeginning(); return }
                            positionViewAtIndex(Math.min(count - 1, currentIndex + 1), ListView.Contain)
                            positionViewAtIndex(Math.max(0, currentIndex - 1), ListView.Contain)
                        }
                        delegate: Item {
                            id: row
                            required property int index
                            readonly property var h: root.history[index] ?? ({ sum: "", result: "" })
                            readonly property bool sel: index === root.index
                            width: view.width; height: card.rowHeight
                            Rectangle {
                                anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                                color: row.sel ? Theme.selection : rowHover.hovered ? Theme.lighterBackground : "transparent"
                                Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: row.sel }
                            }
                            // Left half: the calculation back; right half: its result.
                            Text {
                                anchors { left: parent.left; leftMargin: 20; right: res.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                elide: Text.ElideRight
                                text: row.h.sum
                                textFormat: Text.PlainText
                                color: Theme.darkForeground
                                font.family: Theme.font; font.pixelSize: 13
                            }
                            Text {
                                id: res
                                anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                                width: Math.min(implicitWidth, row.width * 0.55)
                                elide: Text.ElideRight
                                text: "= " + row.h.result
                                textFormat: Text.PlainText
                                color: Theme.foreground
                                font.family: Theme.font; font.pixelSize: 13; font.bold: true
                            }
                            HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0
                                onTapped: p => { root.index = row.index; root.handle(p.position.x >= res.x - 6 ? "tab" : "enter") }
                            }
                        }
                    }
                    ScrollFade { target: view; color: Theme.background }
                }

                // ---- Number buttons: above the history, so they stay where they are when it grows ----
                Item {
                    id: keys
                    readonly property int keyHeight: TouchMode.on ? 50 : 38
                    readonly property int gap: 6
                    readonly property var labels: ["C", "(", ")", "%", "⌫", "7", "8", "9", "÷", "√", "4", "5", "6", "×", "^",
                                                   "1", "2", "3", "-", "ans", "0", ".", ",", "+", "="]
                    x: 1; y: answer.y + answer.height
                    width: parent.width - 2
                    readonly property int wanted: 5 * (keyHeight + gap) + 18
                    height: visible ? wanted : 0
                    visible: root.pad && card.padFits
                    Rectangle { width: parent.width; height: 1; color: Theme.border }
                    Grid {
                        x: 12; y: 12
                        columns: 5; spacing: keys.gap
                        Repeater {
                            model: keys.labels
                            PadKey {
                                required property string modelData
                                width: (keys.width - 24 - 4 * keys.gap) / 5; height: keys.keyHeight
                                label: modelData
                                sign: !/^[\d.,]$/.test(modelData)
                                main: modelData === "="
                                onUsed: root.press(modelData)
                            }
                        }
                    }
                }

                // ---- Help ----
                Item {
                    id: foot
                    x: 1; y: body.y + body.height
                    width: parent.width - 2; height: 32
                    Rectangle { width: parent.width; height: 1; color: Theme.border }
                    Text {
                        anchors { left: parent.left; leftMargin: 20; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: TouchMode.keysOff ? "Tap the result to copy, a line to take it back"
                            : root.index >= 0 ? "Enter take back    Tab its result    Del remove    Ctrl+Del all"
                            : root.taken ? "Enter close    + - * / go on with the result"
                            : "Enter copy    ↓ ↑ history    Ctrl+b buttons    Esc close"
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                }
            }
        }
    }
}

// Clipboard history (SUPER+CTRL+V, "#" in the launcher, the quick panel).
// Type to search; the chosen entry is shown in full beside the list (below it
// on a narrow screen). Enter copies it back, then paste with Ctrl+V.
// Keys: ↓ ↑ or Ctrl+j / k, Delete = remove, Alt+P = pin, Alt+Delete = clear
// all (asks first, pinned entries stay), Shift+↓ ↑ scrolls the preview, Esc.
// What looks like a password is hidden (kinds.js); Alt+S shows the chosen one.
//
// cliphist keeps the history (modules/clipboard); clipboard-data reads and
// changes it. Contents are only in memory here while the window is open, and
// are never logged: they may be private. They are also not to be trusted: only
// plain text is shown, and only ids go to a program.
// Fallback without Quickshell: rofi (modules/clipboard/clipboard-menu).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common
import "kinds.js" as Kinds
import "../Launcher/match.js" as Match

Scope {
    id: root

    property bool open: false
    property bool loaded: false                   // the list has arrived
    property string text: ""
    property int index: 0
    property bool asking: false                   // "Clear the history?"
    property bool yes: false                      // ... the answer under the cursor
    property string note: ""                      // what went wrong
    property var entries: []                      // pinned first, then the newest
    property int opening: 0                       // counts: an answer for an earlier window must not close this one
    property var early: []                        // keys pressed before the list was there
    property int most: 0                          // entries there were since it opened
    readonly property string tool: Quickshell.env("HOME") + "/.config/quickshell/apps/Clipboard/clipboard-data"

    function show(t, ask) {
        text = t || ""; index = 0; note = ""
        asking = !!ask; yes = false
        if (!open) { loaded = false; early = []; opening++; open = true; run(["list"]) }
        else home()
    }
    // Nothing of the contents stays in memory.
    function hide() { open = false; shown = false; loaded = false; asking = false; text = ""; note = ""; entries = []; most = 0; details = ({}); files = ({}); wanted = []; early = [] }

    // ---- What is shown ----
    readonly property var rows: {
        const words = Match.plain(text).split(/\s+/).filter(w => w)
        return words.length ? entries.filter(e => words.every(w => e.plain.includes(w))) : entries
    }
    readonly property var current: rows[index] ?? null
    readonly property int unpinned: entries.filter(e => !e.pinned).length
    // The selection follows once `rows` has: at the latest before the next key acts.
    property bool unsettled: false
    onTextChanged: { unsettled = true; early = []; Qt.callLater(settle) }
    function settle() { if (unsettled) home() }
    onRowsChanged: if (index >= rows.length) index = Math.max(0, rows.length - 1)
    // Start on the newest copy, not on the pins above it.
    function home() { unsettled = false; byMouse = false; index = text.trim() ? 0 : Math.max(0, rows.findIndex(e => !e.pinned)) }
    // The same entry stays chosen, wherever new copies have moved it; the entry
    // now at its place is chosen only if it is gone.
    function take(answer) {
        settle()
        const first = !loaded, was = currentKey, at = index
        entries = answer.rows.map(r => { const e = Kinds.describe(r); e.plain = Match.plain(e.find); return e })
        most = Math.max(most, entries.length)
        loaded = true
        if (!unpinned) asking = false                          // nothing to clear
        const find = key => key ? rows.findIndex(e => e.key === key) : -1
        const now = Math.max(find(was), find(renamed[was]))
        renamed = {}
        if (now >= 0) index = now
        else if (first) home()
        else index = Math.max(0, Math.min(rows.length - 1, at))
        const keys = early
        early = []
        for (const k of keys) handle(k)
    }

    // ---- clipboard-data: one after the other, so quick presses cannot overlap ----
    property var queue: []                        // { args, opening }
    function run(args) { queue = queue.concat([{ args: meant(args), opening: opening }]); next() }
    function next() {
        if (worker.running || !queue.length) return
        worker.args = queue[0].args
        worker.opening = queue[0].opening
        queue = queue.slice(1)
        worker.command = [tool].concat(worker.args)
        worker.running = true
    }
    // Pinning gives an entry a new key: what is pressed with the old one, until
    // the new list is there, means the same entry. Alt+P twice: pin and unpin.
    property var renamed: ({})                    // old key -> new key
    function meant(args) {
        const key = renamed[args[1]]
        return key ? [({ pin: "unpin", unpin: "pin" })[args[0]] ?? args[0], key] : args
    }
    function rename(old, key) {
        const all = Object.assign({}, renamed)
        for (const k in all) if (all[k] === old) all[k] = key
        all[old] = key
        delete all[key]
        renamed = all
        queue = queue.map(j => j.args[1] === old ? { args: meant(j.args), opening: j.opening } : j)
    }
    Process {
        id: worker
        property var args: []
        property int opening: 0
        // One line of JSON; not a StdioCollector, which would keep it after closing.
        property string said: ""
        stdout: SplitParser { onRead: line => worker.said = line }
        onExited: code => {
            const line = said
            said = ""
            const last = !root.queue.some(j => j.args[0] !== "copy")
            const what = args[0]
            let answer = ({ problem: "The clipboard history did not answer" })
            if (what === "copy" && code === 0) answer = ({})
            else try { answer = JSON.parse(line) } catch (e) {}
            if (answer.chosen && answer.chosen !== args[1]) root.rename(args[1], answer.chosen)
            if (root.open) {
                if (answer.problem) {
                    if (opening === root.opening) root.note = answer.problem
                    if (what !== "list") root.run(["list"]); else { root.loaded = true; root.early = [] }
                } else if (what === "copy") {                     // only now: Ctrl+V already works
                    if (opening === root.opening) root.hide()
                } else if (last) root.take(answer)       // an older list would bring deleted rows back
            }
            Qt.callLater(root.next)
        }
    }

    // ---- The chosen entry in full, read when the selection rests on it ----
    property var details: ({})
    readonly property var detail: current ? details[current.key] ?? null : null
    readonly property string currentKey: current ? current.key : ""
    onCurrentKeyChanged: { shown = false; if (currentKey) soon.restart() }
    property bool shown: false                    // a hidden entry, until another one is chosen
    Timer { id: soon; interval: 30; onTriggered: root.look() }
    function look() {
        if (!open || !current || current.image || details[current.key] || reader.running) return
        reader.asked = current.key
        reader.command = [tool, "show", current.key]
        reader.running = true
    }
    Process {
        id: reader
        property string asked: ""
        property string said: ""
        stdout: SplitParser { onRead: line => reader.said = line }
        onExited: {
            let d = null
            try { d = JSON.parse(said) } catch (e) {}
            said = ""
            if (!root.open) return
            if (d && d.key) root.details = Object.assign({}, root.details, { [d.key]: d })
            if (asked !== root.currentKey) soon.restart()     // moved on meanwhile
        }
    }

    // ---- Pictures: a file for those on screen only ----
    property var files: ({})                      // key -> path, "" = no picture after all
    property var wanted: []
    function want(e) {
        if (!e || !e.image || e.image.big || files[e.key] !== undefined || wanted.includes(e.key)) return
        wanted = wanted.concat(e.key)
        Qt.callLater(fetch)
    }
    function fetch() {
        if (painter.running || !wanted.length || !open) return
        painter.command = [tool, "thumbs"].concat(wanted.slice(0, 20))
        wanted = wanted.slice(20)
        painter.running = true
    }
    Process {
        id: painter
        stdout: SplitParser {
            onRead: line => {
                const at = line.indexOf("\t")
                if (root.open && at > 0) root.files = Object.assign({}, root.files, { [line.slice(0, at)]: line.slice(at + 1) })
            }
        }
        onExited: Qt.callLater(root.fetch)
    }

    // ---- Doing something ----
    function copy(e) { if (e) { note = ""; run(["copy", e.key]) } }
    function remove(e) {
        if (!e) return
        note = ""
        const at = index
        entries = entries.filter(o => o.key !== e.key)           // at once; the list follows
        index = Math.max(0, Math.min(rows.length - 1, at))
        run(["delete", e.key])
    }
    function pin(e) { if (e) { note = ""; run([e.pinned ? "unpin" : "pin", e.key]) } }
    function ask() { if (unpinned) { note = ""; yes = false; asking = true } }
    function answer(ok) {
        asking = false
        if (!ok) return
        text = ""
        entries = entries.filter(e => e.pinned)
        run(["wipe"])
    }

    property bool byMouse: false                  // chosen by the pointer: then the list must not scroll away under it
    function move(by) { byMouse = false; index = Math.max(0, Math.min(rows.length - 1, index + by)) }
    signal scrolled(int by)                       // the preview
    // True when the key was used here; everything else is typed.
    function handle(key) {
        if (asking) {
            switch (key) {
            case "left": case "right": case "up": case "down": case "tab": yes = !yes; break
            case "enter": answer(yes); break
            case "y": answer(true); break
            case "n": case "esc": answer(false); break
            }
            return true
        }
        settle()
        // No list yet: the keys wait for it, so they mean the entries it brings.
        if (!loaded && key !== "esc") { early = early.concat(key); return true }
        switch (key) {
        case "down":  move(index === rows.length - 1 ? -index : 1); break
        case "up":    move(index === 0 ? rows.length : -1); break
        case "pagedown": move(8); break
        case "pageup":   move(-8); break
        case "first": move(-rows.length); break
        case "last":  move(rows.length); break
        case "scrolldown": scrolled(1); break
        case "scrollup":   scrolled(-1); break
        case "enter": copy(current); break
        case "delete": remove(current); break
        case "pin":   pin(current); break
        case "clear": ask(); break
        case "show":  if (current && current.kind === "secret") shown = !shown; break
        case "esc":   hide(); break
        default: return false
        }
        return true
    }

    // clipboard-menu asks for "ok": without this app qs only prints a message.
    IpcHandler {
        target: "clipboard"
        // From clipboard-menu, with the time it was sent (ms). It waits 2 s and then
        // opens rofi: a call that was stuck longer must not open a second window.
        function menu(sent: string, what: string, text: string): string {
            if (Date.now() - Number(sent) > 1800) return "late"
            if (what === "toggle") return toggle()
            return what === "clear" ? clear() : open(text)
        }
        function toggle(): string { if (root.open) root.hide(); else root.show(""); return "ok" }
        function open(text: string): string { root.show(text); return "ok" }
        function clear(): string { root.show("", true); return "ok" }
        function close(): void { root.hide() }
        // For checking without looking. No contents: kinds and numbers only.
        function type(text: string): void { root.text = text }
        function press(key: string): void { root.handle(key) }
        function status(): string {
            return JSON.stringify({ open: root.open, loaded: root.loaded, entries: root.entries.length, pinned: root.entries.length - root.unpinned,
                rows: root.rows.length, index: root.index, key: root.currentKey, kinds: root.rows.map(r => r.kind), asking: root.asking, yes: root.yes,
                note: root.note, shown: root.shown, detail: root.detail !== null, pictures: Object.keys(root.files).length, busy: worker.running || root.queue.length > 0 })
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
            WlrLayershell.namespace: "quickshell-clipboard"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            MouseArea { anchors.fill: parent; onClicked: root.hide() }

            Rectangle {
                id: card
                readonly property int rowHeight: TouchMode.on ? 58 : 48
                readonly property bool beside: win.width >= 820          // the preview: beside or below
                readonly property int belowHeight: beside || !root.most || win.height < 600 ? 0 : 190   // on a low screen the list needs the room
                readonly property int room: Math.floor((win.height - y - 24 - head.height - foot.height - belowHeight - 12) / rowHeight)
                // By the whole history, not by what the search found or what was
                // deleted meanwhile: nothing jumps.
                readonly property int shown: Math.max(1, Math.min(8, root.most ? Math.max(beside ? 5 : 3, root.most) : 2, room))
                width: Math.min(beside ? 900 : 640, parent.width - 24)
                x: (parent.width - width) / 2
                y: Math.round(parent.height * (TouchMode.on ? 0.03 : 0.16))
                height: head.height + body.height + foot.height + 2
                color: Theme.background
                border.width: 1; border.color: Theme.accent
                clip: true
                // Not before the list is there: it would open empty and then grow.
                // Keys pressed before that are kept until it is (`early`).
                opacity: root.loaded ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 90 } }

                MouseArea { anchors.fill: parent }       // clicks inside don't close

                // The row under a mouse that moves is chosen. Not under one at rest,
                // when the list scrolls below it or comes back after the question:
                // the next key would mean another entry. So the place is followed
                // over the whole card, not by each row.
                HoverHandler {
                    property var was: null
                    onPointChanged: {
                        const p = point.position
                        if (!hovered || (was && p.x === was.x && p.y === was.y)) return
                        const moved = was !== null
                        was = { x: p.x, y: p.y }
                        const q = card.mapToItem(view, p.x, p.y)
                        if (!moved || root.asking || !view.contains(q)) return
                        const at = Math.floor((q.y + view.contentY) / card.rowHeight)
                        if (at >= 0 && at < root.rows.length) view.choose(at)
                    }
                }

                // ---- What you type ----
                Item {
                    id: head
                    x: 1; y: 1
                    width: parent.width - 2; height: 58
                    Text {
                        id: glyph
                        x: 20; anchors.verticalCenter: parent.verticalCenter
                        text: "󰅌"; color: Theme.accent
                        font.family: Theme.font; font.pixelSize: 20
                    }
                    Text {
                        visible: input.text === ""
                        anchors { left: input.left; verticalCenter: parent.verticalCenter }
                        text: "Search the clipboard history"
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 17
                    }
                    TextInput {
                        id: input
                        anchors { left: glyph.right; leftMargin: 16; right: found.left; rightMargin: 16; top: parent.top; bottom: parent.bottom }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        maximumLength: 200
                        color: Theme.foreground
                        selectionColor: Theme.selection; selectedTextColor: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 17
                        inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                        Component.onCompleted: { text = root.text; forceActiveFocus() }
                        onTextEdited: root.text = text
                        Connections { target: root; function onTextChanged() { if (input.text !== root.text) input.text = root.text } }
                        Keys.onPressed: e => {
                            const ctrl = e.modifiers & Qt.ControlModifier, alt = e.modifiers & Qt.AltModifier, shift = e.modifiers & Qt.ShiftModifier
                            let k = ""
                            switch (e.key) {
                            case Qt.Key_Down: k = shift ? "scrolldown" : "down"; break
                            case Qt.Key_Up: k = shift ? "scrollup" : "up"; break
                            case Qt.Key_J: if (ctrl) k = shift ? "scrolldown" : "down"; break
                            case Qt.Key_K: if (ctrl) k = shift ? "scrollup" : "up"; break
                            case Qt.Key_N: if (ctrl) k = "down"; break
                            case Qt.Key_P: if (ctrl) k = "up"; else if (alt) k = "pin"; break
                            case Qt.Key_S: if (alt) k = "show"; break
                            case Qt.Key_G: if (ctrl) k = shift ? "last" : "first"; break
                            case Qt.Key_Home: if (ctrl) k = "first"; break
                            case Qt.Key_End: if (ctrl) k = "last"; break
                            case Qt.Key_PageDown: k = "pagedown"; break
                            case Qt.Key_PageUp: k = "pageup"; break
                            case Qt.Key_Return: case Qt.Key_Enter: k = "enter"; break
                            case Qt.Key_Escape: k = "esc"; break
                            case Qt.Key_Tab: case Qt.Key_Backtab: k = "tab"; break
                            // Ctrl+d deletes a typed letter instead, as in rofi.
                            case Qt.Key_Delete: k = alt ? "clear" : "delete"; break
                            }
                            // The question has no text field: letters answer it.
                            if (root.asking) {
                                const letters = { [Qt.Key_Y]: "y", [Qt.Key_N]: "n", [Qt.Key_Q]: "esc", [Qt.Key_H]: "left", [Qt.Key_L]: "right",
                                                  [Qt.Key_J]: "down", [Qt.Key_K]: "up", [Qt.Key_Left]: "left", [Qt.Key_Right]: "right" }
                                k = letters[e.key] ?? k
                                // A key still held down from before must not answer.
                                if (!e.isAutoRepeat) root.handle(k)
                                e.accepted = true
                                return
                            }
                            if (!k) return
                            e.accepted = true
                            // Held down, only moving repeats: one press removes one entry.
                            if (e.isAutoRepeat && ["enter", "delete", "clear", "pin", "show", "esc"].includes(k)) return
                            root.handle(k)
                        }
                    }
                    Text {
                        id: found
                        anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        text: root.text.trim() ? root.rows.length + " of " + root.entries.length : ""
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
                }

                Item {
                    id: body
                    x: 1; y: head.y + head.height
                    width: parent.width - 2
                    height: listBox.height + card.belowHeight

                    // ---- The entries ----
                    Item {
                        id: listBox
                        width: card.beside && root.entries.length ? Math.round(parent.width * 0.53) : parent.width
                        height: card.shown * card.rowHeight + 12
                        ListView {
                            id: view
                            anchors { fill: parent; topMargin: 6; bottomMargin: 6 }
                            clip: true
                            // Rows come and go at the end only, each shows entry number `index`:
                            // a new model would throw the list back to its top after each change.
                            model: ListModel { id: slots }
                            readonly property int wanted: root.rows.length
                            onWantedChanged: fill()
                            Component.onCompleted: fill()
                            function fill() {
                                if (slots.count > wanted) slots.remove(wanted, slots.count - wanted)
                                while (slots.count < wanted) slots.append({ used: true })
                            }
                            currentIndex: root.index
                            boundsBehavior: Flickable.StopAtBounds
                            highlightFollowsCurrentItem: false   // see() scrolls
                            cacheBuffer: 0                       // pictures only for what is on screen
                            onCurrentIndexChanged: see()
                            onCountChanged: see()
                            onHeightChanged: see()
                            function choose(at) { root.settle(); root.byMouse = true; root.index = at }
                            // With the keys also half of the row before and after it: not faded at the edge.
                            function see() {
                                const y = currentIndex * card.rowHeight, more = root.byMouse ? 0 : Math.max(0, Math.min(card.rowHeight, height - card.rowHeight)) / 2
                                const to = Math.max(y + card.rowHeight + more - height, Math.min(y - more, contentY))
                                contentY = Math.max(0, Math.min(count * card.rowHeight - height, to))
                            }
                            delegate: ClipRow {
                                required property int index
                                app: root
                                entry: root.rows[index] ?? null
                                sel: index === root.index
                                width: view.width; height: card.rowHeight
                                onChosen: view.choose(index)
                            }
                        }
                        ScrollFade { target: view; color: Theme.background }
                        Text {
                            anchors { left: parent.left; right: parent.right; margins: 20; verticalCenter: parent.verticalCenter }
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            visible: root.loaded && root.rows.length === 0
                            text: root.entries.length ? "Nothing found" : "Nothing copied yet"
                            color: Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 13
                        }
                    }
                    Rectangle {
                        visible: root.entries.length > 0
                        x: card.beside ? listBox.width : 0; y: card.beside ? 0 : listBox.height
                        width: card.beside ? 1 : parent.width; height: card.beside ? parent.height : 1
                        color: Theme.border
                    }
                    ClipPreview {
                        app: root
                        visible: root.entries.length > 0 && (card.beside || card.belowHeight > 0)
                        x: card.beside ? listBox.width + 1 : 0; y: card.beside ? 0 : listBox.height + 1
                        width: parent.width - x; height: parent.height - y
                    }

                    // ---- The question ----
                    Rectangle {
                        anchors.fill: parent
                        visible: root.asking
                        color: Theme.background
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: w => w.accepted = true }
                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 40
                            spacing: 16
                            Text {
                                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                                text: "Clear the clipboard history?"
                                color: Theme.foreground
                                font.family: Theme.font; font.pixelSize: 15; font.bold: true
                            }
                            Text {
                                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                                readonly property int kept: root.entries.length - root.unpinned
                                text: (root.unpinned === 1 ? "1 entry is" : root.unpinned + " entries are") + " removed for good."
                                      + (kept ? (kept === 1 ? " The pinned one stays." : " The " + kept + " pinned ones stay.") : "")
                                color: Theme.darkForeground
                                font.family: Theme.font; font.pixelSize: 12
                            }
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 10
                                Repeater {
                                    model: ["Yes", "No"]
                                    Rectangle {
                                        id: choice
                                        required property int index
                                        required property string modelData
                                        readonly property bool sel: root.yes === (index === 0)
                                        width: 110; height: TouchMode.on ? 46 : 36
                                        color: sel ? Theme.selection : Theme.lighterBackground
                                        border.width: 1; border.color: sel ? Theme.accent : Theme.border
                                        Text {
                                            anchors.centerIn: parent
                                            text: choice.modelData
                                            color: Theme.foreground
                                            font.family: Theme.font; font.pixelSize: 13
                                        }
                                        HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) root.yes = choice.index === 0 }
                                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: root.answer(choice.index === 0) }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---- Help, or what went wrong ----
                Item {
                    id: foot
                    x: 1; y: body.y + body.height
                    width: parent.width - 2; height: TouchMode.on ? 46 : 32
                    Rectangle { width: parent.width; height: 1; color: Theme.border }
                    Text {
                        anchors { left: parent.left; leftMargin: 20; right: clear.visible ? clear.left : parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: root.note ? root.note
                            : root.asking ? "h l move    Enter choose    y / n    Esc back"
                            : !root.entries.length ? "Esc close"
                            : TouchMode.keysOff ? "Tap an entry to copy it"
                            : root.current && root.current.kind === "secret" ? "Enter copy    Alt+S " + (root.shown ? "hide" : "show") + "    Del delete    Alt+P pin"
                            : card.beside ? "Enter copy    Del delete    Alt+P pin    Alt+Del clear all    ↓ ↑ Ctrl+j k move"
                            : "Enter copy    Del delete    Alt+P pin    Alt+Del clear all"
                        textFormat: Text.PlainText
                        color: root.note ? Theme.orange : Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                    // For the mouse and a finger.
                    Text {
                        id: clear
                        anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        visible: root.unpinned > 0 && !root.asking
                        text: "󰃢  Clear all"
                        color: over.containsMouse ? Theme.accent : Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: TouchMode.on ? 13 : 11
                        // A MouseArea: the one behind the card takes the press from a TapHandler here.
                        MouseArea {
                            id: over
                            anchors { fill: parent; margins: -9 }
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.ask()
                        }
                    }
                }
            }
        }
    }
}

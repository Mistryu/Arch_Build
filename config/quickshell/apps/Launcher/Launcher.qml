// App launcher (SUPER+SPACE, the bar's Arch logo, the touch dock).
// Type to search apps, and with two letters also open windows and actions
// (lock, themes, ...). Nothing typed: what you use most comes first.
//   = or a sum   calculator, result while typing; Enter copies it
//   @  open windows    >  actions    #  clipboard history (its own menu)
// Keys: ↓ ↑ or Ctrl+j / k, Enter, Tab = what else the app can do (new private
// window, ...), Esc. The mouse and a finger work too (long press = Tab).
// Apps you never start from here are hidden: Ctrl+H shows only those, Alt+H
// hides the chosen app or brings it back.
//
// Apps are started by their desktop file through `uwsm app`, so terminal apps
// get their terminal and everything runs in its own systemd scope. The list
// is Quickshell's DesktopEntries: a newly installed app is there at once.
// Fallback without Quickshell: rofi (modules/launcher/launcher).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common
import "match.js" as Match

Scope {
    id: root

    property bool open: false
    property string text: ""
    property int index: 0
    property var inside: null                     // the app whose own actions are shown (Tab)
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

    property int insideFrom: 0                    // the row Tab was pressed on
    property bool secret: false                   // showing the hidden apps
    property string notice: ""                    // what Alt+H just did

    function show(t) { inside = null; secret = false; notice = ""; text = t || ""; index = 0; open = true; readWindows.running = true; readActions.running = true; readHidden.running = true; findIcons() }
    function hide() { open = false; inside = null; text = "" }
    onTextChanged: { index = 0; inside = null }

    // ---- What there is to find ----
    readonly property var allApps: DesktopEntries.applications.values.filter(e => !e.noDisplay && !foreign.includes(e.id)).map(e => ({
        kind: "app", id: e.id, name: e.name, generic: e.genericName, keywords: Array.from(e.keywords ?? []),
        sub: e.genericName || e.comment, icon: e.icon, entry: e
    }))
    readonly property var apps: allApps.filter(a => isHidden(a.id) === secret)
    property var foreign: []                      // meant for KDE, GNOME, ... only
    Process {
        id: readHidden
        command: [root.bin + "launcher", "hidden"]
        stdout: StdioCollector { onStreamFinished: root.foreign = text.split("\n").filter(l => l) }
    }

    // ---- Hidden apps: the list beside this file, then your own changes ----
    property var hiddenAtFirst: []
    property var choice: ({})                     // id -> true (hidden) / false (shown)
    function isHidden(id) { return choice[id] ?? hiddenAtFirst.includes(id) }
    FileView {
        path: Qt.resolvedUrl("hidden-apps")
        onLoaded: root.hiddenAtFirst = text().split("\n").map(l => l.trim()).filter(l => l && !l.startsWith("#"))
    }
    FileView {
        id: choiceFile
        path: Quickshell.env("HOME") + "/.config/arch-build/launcher.json"
        printErrors: false                        // none yet
        atomicWrites: true
        onLoaded: { try { root.choice = JSON.parse(text()).hidden ?? {} } catch (e) { root.choice = {} } }
    }
    function toggleHidden(r) {
        if (!r || r.kind !== "app") return
        const c = Object.assign({}, choice), now = !isHidden(r.id)
        if (now === hiddenAtFirst.includes(r.id)) delete c[r.id]; else c[r.id] = now
        choice = c
        choiceFile.setText(JSON.stringify({ hidden: c }, null, 2) + "\n")
        notice = r.name + (now ? " is hidden now" : " is back in the normal list")
        noticeEnd.restart()
    }
    Timer { id: noticeEnd; interval: 4000; onTriggered: root.notice = "" }
    function showSecret(on) { secret = on; inside = null; index = 0; notice = "" }

    // ---- Icons of apps installed since Quickshell started ----
    property var iconFiles: ({})                  // name -> file
    function findIcons() {
        const names = allApps.map(a => a.icon).filter(i => i && !i.includes("/") && !(i in iconFiles) && !Quickshell.iconPath(i, true))
        if (names.length > 0 && !readIcons.running) { readIcons.command = [bin + "launcher", "icon-files"].concat(names); readIcons.running = true }
    }
    onAllAppsChanged: if (open) findIcons()
    Process {
        id: readIcons
        stdout: StdioCollector {
            onStreamFinished: {
                const f = Object.assign({}, root.iconFiles)
                for (const l of text.split("\n")) { const at = l.indexOf("|"); if (at > 0) f[l.slice(0, at)] = "file://" + l.slice(at + 1) }
                root.iconFiles = f
            }
        }
    }
    function iconOf(name) { return Quickshell.iconPath(name || "application-x-executable", true) || iconFiles[name] || "" }

    property var windows: []
    Process {
        id: readWindows
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.windows = JSON.parse(text).filter(w => w.mapped).sort((a, b) => a.focusHistoryID - b.focusHistoryID).map(w => {
                        const e = DesktopEntries.heuristicLookup(w.class)
                        return { kind: "window", id: w.address, name: w.title || w.class, generic: e ? e.name : w.class, keywords: [w.class],
                                 sub: (e ? e.name : w.class) + "  ·  workspace " + w.workspace.name.replace("special:", ""), icon: e ? e.icon : w.class }
                    })
                } catch (e) { root.windows = [] }
            }
        }
    }
    property var actions: []                      // the list is kept in modules/launcher/launcher
    Process {
        id: readActions
        command: [root.bin + "launcher", "list-actions"]
        stdout: StdioCollector {
            onStreamFinished: root.actions = text.split("\n").filter(l => l).map(l => {
                const f = l.split("|")
                return { kind: "action", id: f[0], name: f[0], sub: "Action", glyph: f[1], keywords: [] }
            })
        }
    }

    // ---- Calculator (common/Qalc.qml; nothing leaves the computer) ----
    readonly property string sumText: text.startsWith("=") ? text.slice(1) : Match.isSum(text) ? text : ""
    onSumTextChanged: if (sumText.trim()) qalc.ask(sumText); else qalc.stop()
    Qalc { id: qalc }
    // Enter before the answer: the copy is still made, for what was typed then.
    Qalc { id: late; onWaitingChanged: if (!waiting && result !== "") Quickshell.execDetached(["wl-copy", "--", result]) }

    // ---- Used how often (only names of apps, kept on this computer) ----
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/launcher"
    property var used: ({})
    Component.onCompleted: { Quickshell.execDetached(["mkdir", "-p", stateDir, Quickshell.env("HOME") + "/.config/arch-build"]); readHidden.running = true }
    FileView {
        id: usedFile
        path: root.stateDir + "/used.json"
        printErrors: false                        // none yet
        atomicWrites: true
        onLoaded: { try { root.used = JSON.parse(text()) } catch (e) { root.used = {} } }
    }
    function remember(id) {
        const u = Object.assign({}, used), old = u[id] ?? { n: 0 }
        u[id] = { n: old.n + 1, t: Math.round(Date.now() / 1000) }
        used = u
        usedFile.setText(JSON.stringify(u))
    }

    // ---- The list ----
    readonly property string mode: inside ? "inside" : text.startsWith("=") ? "sum" : text.startsWith("@") ? "windows"
                                 : text.startsWith(">") ? "actions" : text.startsWith("#") ? "clipboard" : "apps"
    readonly property string query: mode === "apps" ? text.trim() : mode === "inside" ? "" : text.slice(1).trim()
    function best(list, q, floor) {
        const now = Date.now() / 1000
        return list.map(a => ({ a: a, s: Match.app(q, a) })).filter(r => r.s > (floor ?? 0))
                   .map(r => ({ a: r.a, s: Match.rank(r.s, root.used[r.a.id], now) }))
                   .sort((x, y) => y.s - x.s || x.a.name.localeCompare(y.a.name)).map(r => r.a)
    }
    readonly property var rows: {
        if (!open) return []
        const q = query
        switch (mode) {
        case "inside": return Array.from(inside.entry.actions).map(a => ({ kind: "extra", id: a.id, name: a.name, sub: inside.name, icon: a.icon || inside.icon }))
            .concat([{ kind: "hide", id: inside.id, name: secret ? "Show in the normal list again" : "Hide from this list", sub: secret ? "" : "Still there with Ctrl+H", glyph: secret ? "󰈈" : "󰈉" }])
        case "sum": return sumRow()
        case "windows": return q ? best(windows, q) : windows
        case "actions": return q ? best(actions, q) : actions
        case "clipboard": return [{ kind: "clipboard", id: "", name: q ? "Search the clipboard history for “" + q + "”" : "Open the clipboard history", sub: "Enter", glyph: "󰅌" }]
        }
        if (!q) {
            const now = Date.now() / 1000
            return apps.slice().sort((a, b) => Match.habit(used[b.id], now) - Match.habit(used[a.id], now) || a.name.localeCompare(b.name))
        }
        if (secret) return best(apps, q)
        if (q.length < 2) return sumRow().concat(best(apps, q))
        // Actions among the apps by how well they fit; open windows below.
        const extra = actions.filter(a => Match.app(q, a) > 50 && !apps.some(b => b.name === a.name))
        return sumRow().concat(best(apps.concat(extra), q), best(windows, q, 50).slice(0, 5))
    }
    function sumRow() {
        return qalc.result !== "" && !qalc.waiting ? [{ kind: "sum", id: "", name: (qalc.about ? "≈ " : "") + qalc.result, value: qalc.result, glyph: "󰃬",
            sub: qalc.note || (qalc.reading ? "read as  " + qalc.reading : "Enter copies it") }]
            : qalc.waiting && sumText.trim() ? [{ kind: "sum", id: "", name: "…", value: "", sub: "", glyph: "󰃬" }] : []
    }
    onRowsChanged: if (index >= rows.length) index = Math.max(0, rows.length - 1)

    // Nothing found, but a hidden app would fit.
    readonly property int fitsHidden: open && !secret && mode === "apps" && query && rows.length === 0 ? best(allApps.filter(a => isHidden(a.id)), query).length : 0

    function start(r) {
        if (!r) return
        if (r.kind === "hide") { const app = inside; back(); toggleHidden(app); return }
        const extraOf = inside
        const words = query, typed = sumText
        hide()
        switch (r.kind) {
        case "app":       remember(r.id); Quickshell.execDetached(["uwsm", "app", "--", r.id + ".desktop"]); break
        case "extra":     remember(extraOf.id); Quickshell.execDetached(["uwsm", "app", "--", extraOf.id + ".desktop:" + r.id]); break
        case "window":    Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = 'address:" + r.id + "' })"]); break
        case "action":    remember(r.id); Quickshell.execDetached([bin + "launcher", "do", r.id]); break
        case "sum":       if (r.value) Quickshell.execDetached(["wl-copy", "--", r.value]); else late.ask(typed); break
        case "clipboard": Quickshell.execDetached([bin + "clipboard-menu", "filter", words]); break
        }
    }
    function extras(r) { return r && r.kind === "app" }
    function back() { inside = null; index = Math.max(0, Math.min(insideFrom, rows.length - 1)) }
    function move(by) { index = Math.max(0, Math.min(rows.length - 1, index + by)) }
    // True when the key was used here; everything else is typed.
    function handle(key) {
        switch (key) {
        case "down":  if (index === rows.length - 1) index = 0; else move(1); break
        case "up":    if (index === 0) index = Math.max(0, rows.length - 1); else move(-1); break
        case "pagedown": move(8); break
        case "pageup":   move(-8); break
        case "enter": start(rows[index]); break
        case "tab":   if (inside) back(); else if (extras(rows[index])) { insideFrom = index; inside = rows[index]; index = 0 } break
        case "esc":   if (inside) back(); else if (secret) showSecret(false); else hide(); break
        case "secret": showSecret(!secret); break
        case "hide":  if (!inside) toggleHidden(rows[index]); break
        default: return false
        }
        return true
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { if (root.open) root.hide(); else root.show("") }
        // With text already typed: "=", "@", ">".
        function open(text: string): void { root.show(text) }
        function close(): void { root.hide() }
        // For checking without looking.
        function type(text: string): void { root.text = text }
        function press(key: string): void { root.handle(key) }
        function list(): string { return JSON.stringify(root.rows.map(r => [r.kind, r.id, r.name])) }
        function status(): string {
            return JSON.stringify({ open: root.open, mode: root.mode, rows: root.rows.length, index: root.index, apps: root.apps.length, secret: root.secret,
                hidden: root.allApps.filter(a => root.isHidden(a.id)).map(a => a.id),
                windows: root.windows.length, actions: root.actions.length, noIcon: root.apps.filter(a => !root.iconOf(a.icon)).map(a => a.id) })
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
            WlrLayershell.namespace: "quickshell-launcher"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            MouseArea { anchors.fill: parent; onClicked: root.hide() }

            Rectangle {
                id: card
                readonly property int rowHeight: TouchMode.on ? 58 : 48
                readonly property int room: Math.floor((win.height - y - 24 - head.height - foot.height) / rowHeight)
                readonly property int shown: Math.max(1, Math.min(8, room))
                width: Math.min(640, parent.width - 24)
                x: (parent.width - width) / 2
                // High up: the list grows down, the field stays where it is.
                y: Math.round(parent.height * (TouchMode.on ? 0.03 : 0.16))
                height: head.height + body.height + foot.height + 2
                color: Theme.background
                border.width: 1; border.color: Theme.accent
                clip: true
                NumberAnimation on opacity { from: 0; to: 1; duration: 90 }

                MouseArea { anchors.fill: parent }       // clicks inside don't close

                // ---- What you type ----
                Item {
                    id: head
                    x: 1; y: 1
                    width: parent.width - 2; height: 58
                    Text {
                        id: glyph
                        x: 20; anchors.verticalCenter: parent.verticalCenter
                        text: ({ sum: "󰃬", windows: "󰖯", actions: "󱐋", clipboard: "󰅌" })[root.mode] ?? (root.secret ? "󰈉" : "󰍉")
                        color: Theme.accent
                        font.family: Theme.font; font.pixelSize: 20
                    }
                    Text {
                        visible: root.inside !== null
                        anchors { left: glyph.right; leftMargin: 16; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: root.inside ? root.inside.name : ""
                        textFormat: Text.PlainText
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 17
                    }
                    Text {
                        visible: input.text === "" && !root.inside
                        anchors { left: input.left; verticalCenter: parent.verticalCenter }
                        text: root.secret ? "Search hidden apps" : "Search apps"
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 17
                    }
                    TextInput {
                        id: input
                        opacity: root.inside ? 0 : 1
                        anchors { left: glyph.right; leftMargin: 16; right: parent.right; rightMargin: 20; top: parent.top; bottom: parent.bottom }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        color: Theme.foreground
                        selectionColor: Theme.selection; selectedTextColor: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 17
                        inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                        Component.onCompleted: { text = root.text; forceActiveFocus() }
                        onTextEdited: root.text = text
                        Connections { target: root; function onTextChanged() { if (input.text !== root.text) input.text = root.text } }
                        Keys.onPressed: e => {
                            const ctrl = e.modifiers & Qt.ControlModifier, alt = e.modifiers & Qt.AltModifier
                            let k = ""
                            switch (e.key) {
                            case Qt.Key_Down: k = "down"; break
                            case Qt.Key_Up: k = "up"; break
                            case Qt.Key_J: case Qt.Key_N: if (ctrl) k = "down"; break
                            case Qt.Key_K: case Qt.Key_P: if (ctrl) k = "up"; break
                            case Qt.Key_H:
                                if (ctrl || alt) { e.accepted = true; if (!e.isAutoRepeat) root.handle(ctrl ? "secret" : "hide") }
                                return
                            case Qt.Key_PageDown: k = "pagedown"; break
                            case Qt.Key_PageUp: k = "pageup"; break
                            case Qt.Key_Return: case Qt.Key_Enter: k = "enter"; break
                            case Qt.Key_Tab: case Qt.Key_Backtab: k = "tab"; break
                            case Qt.Key_Escape: k = "esc"; break
                            case Qt.Key_Backspace: if (root.inside) k = "esc"; break
                            }
                            if (k) { root.handle(k); e.accepted = true }
                        }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
                }

                // ---- What was found ----
                Item {
                    id: body
                    x: 1; y: head.y + head.height
                    width: parent.width - 2
                    height: Math.max(1, Math.min(root.rows.length, card.shown)) * card.rowHeight + 12
                    ListView {
                        id: view
                        anchors { fill: parent; topMargin: 6; bottomMargin: 6 }
                        clip: true
                        model: root.rows.length
                        currentIndex: root.index
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 0
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                        delegate: Item {
                            id: row
                            required property int index
                            readonly property var r: root.rows[index] ?? ({ name: "", sub: "", kind: "" })
                            readonly property bool sel: index === root.index
                            width: view.width; height: card.rowHeight
                            Rectangle {
                                anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                                color: row.sel ? Theme.selection : "transparent"
                                Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: row.sel }
                            }
                            Item {
                                id: pic
                                x: 22; width: 30; height: 30
                                anchors.verticalCenter: parent.verticalCenter
                                readonly property string path: row.r.glyph ? "" : root.iconOf(row.r.icon)
                                                                                 || Quickshell.iconPath("application-x-executable", true)
                                Image {
                                    anchors.fill: parent
                                    source: pic.path
                                    sourceSize: Qt.size(64, 64)
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    visible: pic.path !== ""
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: pic.path === ""
                                    text: row.r.glyph || "󰀻"
                                    color: Theme.accent
                                    font.family: Theme.font; font.pixelSize: 22
                                }
                            }
                            Column {
                                anchors { left: pic.right; leftMargin: 16; right: tag.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                spacing: 2
                                Text {
                                    width: parent.width; elide: Text.ElideRight
                                    text: Match.marked(row.r.name, root.mode === "sum" || row.r.kind === "sum" ? "" : root.query, Theme.accent)
                                    textFormat: Text.StyledText      // `marked` escapes the name
                                    color: Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 14; font.bold: row.r.kind === "sum"
                                }
                                Text {
                                    width: parent.width; elide: Text.ElideRight
                                    visible: text !== ""
                                    text: row.r.sub ?? ""
                                    textFormat: Text.PlainText
                                    color: row.sel ? Theme.darkForeground : Theme.muted
                                    font.family: Theme.font; font.pixelSize: 11
                                }
                            }
                            Text {
                                id: tag
                                anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
                                text: root.mode === "apps" && row.r.kind === "window" ? "open window" : row.sel && root.extras(row.r) ? "Tab  more" : ""
                                color: Theme.darkForeground
                                font.family: Theme.font; font.pixelSize: 11
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                // Only a mouse that moves chooses; one that happens to lie there doesn't.
                                property real lastX: -1
                                property real lastY: -1
                                onPositionChanged: m => {
                                    const p = mapToItem(null, m.x, m.y)
                                    if (lastX >= 0 && (p.x !== lastX || p.y !== lastY)) root.index = row.index
                                    lastX = p.x; lastY = p.y
                                }
                                onClicked: m => {
                                    root.index = row.index
                                    root.handle(m.button === Qt.RightButton ? "tab" : "enter")
                                }
                                // A finger has no right button.
                                onPressAndHold: { root.index = row.index; if (root.extras(row.r)) root.handle("tab") }
                            }
                        }
                    }
                    ScrollFade { target: view; color: Theme.background }
                    Text {
                        anchors.centerIn: parent
                        visible: root.rows.length === 0
                        text: root.mode === "sum" ? (root.query ? qalc.problem || "…" : "Type a sum: 15% of 80, 5 km in miles, sqrt(2)")
                            : root.fitsHidden ? (root.fitsHidden === 1 ? "A hidden app fits" : root.fitsHidden + " hidden apps fit") + (TouchMode.keysOff ? "" : ":  Ctrl+H")
                            : root.secret && !root.query ? "No hidden apps" : "Nothing found"
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 13
                    }
                }

                // ---- Help ----
                Item {
                    id: foot
                    x: 1; y: body.y + body.height
                    width: parent.width - 2; height: 32
                    Rectangle { width: parent.width; height: 1; color: Theme.border }
                    Text {
                        anchors { left: parent.left; leftMargin: 20; right: eye.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: root.notice || (root.inside ? "Enter choose    Esc back"
                            : root.secret ? "Enter open    Alt+H bring back    Esc back"
                            : "= calculate    @ windows    > actions    # clipboard    Alt+H hide")
                        textFormat: Text.PlainText
                        color: root.notice ? Theme.accent : Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                    Text {
                        id: eye
                        anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        text: (root.secret ? "Normal apps" : "Hidden apps") + (TouchMode.keysOff ? "" : "  Ctrl+H")
                        color: eyeHover.hovered ? Theme.accent : Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                        HoverHandler { id: eyeHover; cursorShape: Qt.PointingHandCursor }
                        MouseArea { anchors { fill: parent; margins: -10 } onClicked: root.handle("secret") }
                    }
                }
            }
        }
    }
}

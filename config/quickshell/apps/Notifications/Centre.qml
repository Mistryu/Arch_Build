// The notification centre: what came, newest first, in groups by app
// (Settings > Notifications > Group by app). SUPER+CTRL+comma, the bar's bell,
// or pulling down the left half of the bar in touch mode.
//   j k ↓ ↑  choose     Enter  its main action, else the app's window
//   1-9  its buttons    x  dismiss    X  all of this app    C  everything
//   space  the whole text / fold a group    D  do not disturb    Esc q  close
// The mouse and a finger: tap a card, its buttons or ×, pull it to the side.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.common

Scope {
    id: root

    property bool open: false
    property string cur: ""                      // the chosen row
    property string wide: ""                     // the card shown with its whole text
    property var opened: ({})                    // app -> all of its cards are shown
    property var folded: ({})                    // app -> only its title is shown
    property string said: ""
    readonly property int few: 3                 // cards of an app at first

    function show() { cur = ""; wide = ""; opened = {}; folded = {}; said = ""; open = true; Notes.centreOpen = true; if (rows.length) first() }
    function hide() { open = false; Notes.centreOpen = false }
    Connections {
        target: Notes
        function onCentreWanted(how) {
            if (how === "close" || (how === "toggle" && root.open)) root.hide()
            else if (!root.open) root.show()
        }
        function onCentreKey(key) { if (root.open) root.handle(key) }
    }
    Binding {
        target: Notes; property: "centreStatus"
        value: root.open ? { rows: root.rows.map(r => r.kind + ":" + (r.it ? r.it.summary.slice(0, 40) : r.app)), at: root.index, wide: root.wide !== "", said: root.said } : null
    }

    // ---- The rows: "app" (title of a group), "note", "more" (the rest of a group) ----
    readonly property var rows: {
        if (!open) return []
        const list = Notes.history
        if (!Notes.grouped) return list.map(i => ({ kind: "note", key: i.key, it: i, app: i.app, n: 1 }))
        const groups = new Map()
        for (const i of list) { if (!groups.has(i.app)) groups.set(i.app, []); groups.get(i.app).push(i) }
        const out = []
        for (const [app, own] of groups) {
            out.push({ kind: "app", key: "a" + app, it: null, app: app, n: own.length })
            if (folded[app]) continue
            const all = opened[app] || own.length <= few + 1       // "1 more" would take as much room as the card
            for (const i of all ? own : own.slice(0, few)) out.push({ kind: "note", key: i.key, it: i, app: app, n: 1 })
            if (!all) out.push({ kind: "more", key: "m" + app, it: null, app: app, n: own.length - few })
        }
        return out
    }
    readonly property int index: Math.max(0, rows.findIndex(r => r.key === cur))
    // The chosen one was dismissed: the one that takes its place.
    property int last: 0
    onIndexChanged: if (rows.some(r => r.key === cur)) last = index
    onRowsChanged: {
        if (!open || !rows.length || rows.some(r => r.key === cur)) return
        let i = Math.min(last, rows.length - 1)
        if (rows[i].kind === "app" && i + 1 < rows.length) i++
        cur = rows[i].key
    }
    function first() { const r = rows.find(r => r.kind === "note") ?? rows[0]; cur = r ? r.key : "" }
    function move(by) { const r = rows[Math.max(0, Math.min(rows.length - 1, index + by))]; if (r) { cur = r.key; said = "" } }
    function flip(what, app) { const o = Object.assign({}, root[what]); o[app] = !o[app]; root[what] = o }

    function openNote(it) {
        cur = it.key
        Notes.open(it, done => { if (done) root.hide(); else root.expand(it, "Nothing to open: " + (it.app || "the sender") + " has no window") })
    }
    function expand(it, why) { wide = wide === it.key && !why ? "" : it.key; said = why || "" }
    function pressed(it, b) { if (Notes.press(it, b)) hide(); else if (b && b.kind === "code") said = "Copied" }
    function dismissApp(app) { Notes.closeMany(Notes.items.filter(i => i.app === app)) }
    // True when the key was used here.
    function handle(key) {
        const r = rows[index]
        said = ""
        switch (key) {
        case "j": move(1); break
        case "k": move(-1); break
        case "g": move(-1000); break
        case "G": move(1000); break
        case "pagedown": move(5); break
        case "pageup": move(-5); break
        case "enter":
            if (r) { if (r.kind === "note") openNote(r.it); else if (r.kind === "app") flip("folded", r.app); else flip("opened", r.app) }
            break
        case "space": if (r) { if (r.kind === "note") expand(r.it); else handle("enter") } break
        case "h": if (r && !folded[r.app] && Notes.grouped) { flip("folded", r.app); cur = "a" + r.app } break
        case "l": if (r && r.kind === "more") flip("opened", r.app); else if (r && folded[r.app]) flip("folded", r.app); break
        case "x": if (r) { if (r.kind === "note") Notes.close(r.it); else dismissApp(r.app) } break
        case "X": if (r) dismissApp(r.app); break
        case "C": Notes.clearAll(); break
        case "D": Notes.setDnd(!Notes.dnd); break
        case "esc": case "q": hide(); break
        default:
            if (!/^[1-9]$/.test(key)) return false
            if (r && r.kind === "note") pressed(r.it, Notes.buttons(r.it)[Number(key) - 1])
        }
        return true
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            onVisibleChanged: if (!visible) root.hide()    // its screen was unplugged
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Normal          // below the bar
            WlrLayershell.layer: TouchMode.panelLayer
            WlrLayershell.namespace: "quickshell-notification-centre"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            SystemClock { id: clock; precision: SystemClock.Minutes }
            MouseArea { anchors.fill: parent; onClicked: root.hide() }

            Rectangle {
                id: card
                width: Math.min(Notes.centreWidth, parent.width - 16)
                x: Notes.sideX === "left" ? 8 : Notes.sideX === "center" ? (parent.width - width) / 2 : parent.width - width - 8
                y: Notes.centreLow ? parent.height - height - 8 : 8
                readonly property real most: Math.min(parent.height - 16, Math.max(480, parent.height * 0.75))
                height: Math.min(most, head.height + (root.rows.length ? column.height + 16 : 120) + foot.height + 2)
                Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                color: Theme.background
                border.width: 1; border.color: Theme.accent
                clip: true
                focus: true
                Component.onCompleted: forceActiveFocus()
                NumberAnimation on opacity { from: 0; to: 1; duration: 120 }
                MouseArea { anchors.fill: parent }           // clicks inside don't close

                Keys.onPressed: e => {
                    if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
                    let key = e.text
                    switch (e.key) {
                    case Qt.Key_Escape: key = "esc"; break
                    case Qt.Key_Down: key = "j"; break
                    case Qt.Key_Up: key = "k"; break
                    case Qt.Key_Left: key = "h"; break
                    case Qt.Key_Right: key = "l"; break
                    case Qt.Key_Home: key = "g"; break
                    case Qt.Key_End: key = "G"; break
                    case Qt.Key_PageDown: key = "pagedown"; break
                    case Qt.Key_PageUp: key = "pageup"; break
                    case Qt.Key_Delete: case Qt.Key_Backspace: key = "x"; break
                    case Qt.Key_Return: case Qt.Key_Enter: key = "enter"; break
                    case Qt.Key_Space: key = "space"; break
                    }
                    e.accepted = root.handle(key)
                }

                // ---- Title, do not disturb, clear all ----
                Item {
                    id: head
                    x: 1; y: 1
                    width: parent.width - 2; height: TouchMode.on ? 56 : 50
                    Text {
                        id: headIcon
                        x: 20; anchors.verticalCenter: parent.verticalCenter
                        text: "󰂚"
                        color: Theme.accent
                        font.family: Theme.font; font.pixelSize: 20
                    }
                    Text {
                        anchors { left: headIcon.right; leftMargin: 16; right: tools.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: "Notifications" + (Notes.history.length ? " · " + Notes.history.length : "")
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 17
                    }
                    Row {
                        id: tools
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        Tool { text: Notes.dnd ? "󰂛  Do not disturb" : "󰂚  Do not disturb"; on: Notes.dnd; onUsed: Notes.setDnd(!Notes.dnd) }
                        Tool { text: "Clear all"; visible: Notes.history.length > 0; onUsed: Notes.clearAll() }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
                }

                // ---- The list ----
                Flickable {
                    id: list
                    x: 1; y: head.y + head.height
                    width: parent.width - 2
                    height: card.height - head.height - foot.height - 2
                    contentHeight: column.height + 16
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    // The chosen row stays in view (also when it grows).
                    function reveal() {
                        const r = rowsOf.itemAt(root.index)
                        if (!r) return
                        // With the title of its group when that is right above.
                        const head = root.index > 0 && root.rows[root.index - 1]?.kind === "app" ? rowsOf.itemAt(root.index - 1) : null
                        const top = (head ?? r).y + column.y - 8, end = r.y + column.y + r.height + 8
                        contentY = Math.max(0, Math.min(top, Math.max(contentY, end - height), contentHeight - height))
                    }
                    Connections { target: root; function onCurChanged() { Qt.callLater(list.reveal) } function onWideChanged() { Qt.callLater(list.reveal) } }

                    Column {
                        id: column
                        x: 8; y: 8
                        width: parent.width - 16
                        spacing: 6
                        Repeater {
                            id: rowsOf
                            model: ScriptModel { values: root.rows; objectProp: "key" }
                            Item {
                                id: row
                                required property var modelData
                                readonly property bool sel: root.cur === modelData.key
                                width: column.width
                                height: note.active ? note.height : bar.height
                                Loader {
                                    id: note
                                    active: row.modelData.kind === "note"
                                    width: parent.width
                                    sourceComponent: Note {
                                        id: inner
                                        it: row.modelData.it
                                        now: clock.date
                                        showApp: !Notes.grouped
                                        numbers: true
                                        selected: row.sel
                                        lines: root.wide === row.modelData.key ? 200 : 4
                                        onOpened: root.openNote(it)
                                        onDismissed: Notes.close(it)
                                        onRightClicked: { root.cur = row.modelData.key; root.expand(it) }
                                        onPressed: b => root.pressed(it, b)
                                        Slide { way: 0; onAway: Notes.close(inner.it) }
                                    }
                                }
                                Rectangle {                  // title of a group, "more"
                                    id: bar
                                    visible: !note.active
                                    readonly property bool isApp: row.modelData.kind === "app"
                                    width: parent.width; height: TouchMode.on ? 44 : 28
                                    color: row.sel ? Theme.selection : barHover.hovered ? Theme.lighterBackground : "transparent"
                                    HoverHandler { id: barHover; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0
                                        onTapped: { root.cur = row.modelData.key; root.handle("enter") }
                                    }
                                    Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: row.sel }
                                    Text {
                                        anchors { left: parent.left; leftMargin: 10; right: clear.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                        elide: Text.ElideRight
                                        text: bar.isApp ? (root.folded[row.modelData.app] ? "󰅂  " : "󰅀  ") + (row.modelData.app || "Other") + (row.modelData.n > 1 ? "  ·  " + row.modelData.n : "")
                                                        : "󰇘  " + row.modelData.n + " more"
                                        textFormat: Text.PlainText
                                        color: bar.isApp ? Theme.foreground : Theme.darkForeground
                                        font.family: Theme.font; font.pixelSize: 12; font.bold: bar.isApp
                                    }
                                    Item {
                                        id: clear
                                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                                        width: TouchMode.on ? 48 : 34
                                        visible: bar.isApp && row.modelData.n > 1 && (barHover.hovered || row.sel || TouchMode.on)
                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰅖"
                                            color: clearHover.hovered ? Theme.red : Theme.darkForeground
                                            font.family: Theme.font; font.pixelSize: 15
                                        }
                                        HoverHandler { id: clearHover }
                                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: root.dismissApp(row.modelData.app) }
                                    }
                                }
                            }
                        }
                    }
                }
                ScrollFade { target: list; color: Theme.background }
                Column {
                    anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: list.verticalCenter }
                    visible: root.rows.length === 0
                    spacing: 6
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Notes.dnd ? "󰂛" : "󰂜"
                        color: Theme.accent
                        font.family: Theme.font; font.pixelSize: 26
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Nothing new"
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 13
                    }
                }

                // ---- Help ----
                Item {
                    id: foot
                    x: 1; y: card.height - height - 1
                    width: parent.width - 2; height: 32
                    Rectangle { width: parent.width; height: 1; color: Theme.border }
                    Text {
                        anchors { left: parent.left; leftMargin: 20; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: root.said || (root.rows.length ? "Enter open    space more    x dismiss    X app    C all    D quiet" : "D do not disturb    Esc close")
                        textFormat: Text.PlainText
                        color: Theme.darkForeground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                }
            }
        }
    }

    component Tool: Rectangle {
        id: tool
        property string text: ""
        property bool on: false
        signal used()
        width: label.implicitWidth + 24; height: TouchMode.on ? 38 : 28
        color: over.hovered ? Theme.selection : Theme.lighterBackground
        border.width: 1; border.color: on ? Theme.yellow : over.hovered ? Theme.accent : Theme.border
        Text { id: label; anchors.centerIn: parent; text: tool.text; color: tool.on ? Theme.yellow : Theme.foreground; font.family: Theme.font; font.pixelSize: 12 }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: tool.used() }
    }
}

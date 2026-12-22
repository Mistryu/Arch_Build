// Cheat sheet: every shortcut from docs/shortcuts.md, one page per app.
// Open / close: `qs ipc call cheatsheet toggle` (SUPER+/); `... page <n>`
// opens on page n.
// The doc is the only source: each "## " heading is a page (Desktop, kitty,
// Dolphin, Neovim, ...), each "### " heading a box, each table row a key and
// its short explanation. shortcuts.md here is a link to docs/shortcuts.md.
// Keys: h / l (← →) page, j / k (↓ ↑) scroll, g / G top / bottom,
// 1-9 page by number, Esc / q close. "/" searches every page (KeySearch.qml).
// Fallback: read docs/shortcuts.md.
// Last tab "Packages": what is installed and why (PackagesView.qml).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common

Scope {
    id: sheet

    // Pages first, in this order; the rest follow in the doc's order.
    readonly property var pageOrder: ["Desktop", "kitty", "Vim"]
    // Pages of the doc the cheat sheet leaves out (still in docs/shortcuts.md).
    readonly property var hiddenPages: ["Menus", "Waybar clicks", "git diffs"]

    property bool open: false
    property var pages: []          // [{ title, sections: [{ title, rows: [{ keys, text }] }] }]
    property int page: 0
    // The shortcut a search result pointed at: its box scrolls into view and
    // the row is marked, until the page changes (ids are given in parse()).
    property int markSection: -1
    property int markRow: -1

    // ---- Read docs/shortcuts.md ---------------------------------------------
    function clean(t) {
        return t.replace(/\\\|/g, "\u0001").replace(/\*\*/g, "").replace(/`/g, "").trim()
    }
    // "Vim: Neovim / LazyVim (config/nvim)" -> "Vim"; "kitty (terminal)" -> "kitty"
    function shortTitle(t) {
        t = clean(t).replace(/\s*\(.*\)\s*$/, "")
        return t.includes(":") ? t.split(":")[0].trim() : t
    }
    function parse(md) {
        const lines = md.split("\n")
        const out = []
        let pg = null, sec = null
        let nextId = 0                  // every box and row gets a number (search results point at them)
        for (let i = 0; i < lines.length; i++) {
            const l = lines[i]
            if (l.startsWith("## ")) {
                const t = shortTitle(l.slice(3))
                pg = (t === "To come") ? null : { title: t, sections: [] }
                if (pg) out.push(pg)
                sec = null
            } else if (l.startsWith("### ") && pg) {
                sec = { id: nextId++, title: shortTitle(l.slice(4)), rows: [] }
                pg.sections.push(sec)
            } else if (l.startsWith("|") && pg) {
                const next = lines[i + 1] || ""
                if (/^\|[\s:|-]+\|?\s*$/.test(l) || /^\|[\s:|-]+$/.test(next) && next.includes("---")) continue
                const cells = l.replace(/\\\|/g, "\u0001").split("|").slice(1, -1)
                                .map(c => clean(c).replace(/\u0001/g, "|"))
                if (cells.length < 2 || !cells[0]) continue
                if (!sec) { sec = { id: nextId++, title: "", rows: [] }; pg.sections.push(sec) }
                sec.rows.push({ id: nextId++, keys: cells[0], text: cells.slice(1).filter(c => c).join("  ·  ") })
            }
        }
        const shown = out.filter(p => p.sections.some(s => s.rows.length) && !hiddenPages.includes(p.title))
        const rank = p => { const i = pageOrder.indexOf(p.title); return i < 0 ? pageOrder.length : i }
        const sorted = shown.map((p, i) => ({ p, i }))
                            .sort((a, b) => rank(a.p) - rank(b.p) || a.i - b.i)
                            .map(x => x.p)
        // Last tab: what is installed and why (PackagesView.qml).
        sorted.push({ title: "Packages", special: true, sections: [] })
        return sorted
    }

    FileView {
        id: doc
        path: Quickshell.env("HOME") + "/.config/quickshell/apps/Cheatsheet/shortcuts.md"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: sheet.pages = sheet.parse(text())
    }

    readonly property bool onPackages: pages[page] !== undefined && pages[page].special === true
    function show() {
        doc.reload()
        open = true
        if (onPackages) pkgView.load()
    }
    function hide() { open = false; keySearch.clear(); markSection = markRow = -1 }
    function goPage(i) {
        if (i < 0 || i >= pages.length) return
        keySearch.clear()
        markSection = markRow = -1
        page = i
        scroller.contentY = 0
        if (onPackages) pkgView.load()
    }
    // A search result was chosen: open its page with the shortcut marked.
    function reveal(r) {
        goPage(r.page)
        markRow = r.rid
        markSection = r.sid         // last: the box scrolls itself into view when this is set
    }

    IpcHandler {
        target: "cheatsheet"
        function toggle(): void { if (sheet.open) sheet.hide(); else sheet.show() }
        function open(): void { sheet.show() }
        function close(): void { sheet.hide() }
        // Open on page n (1 = first), e.g. `qs ipc call cheatsheet page 5`.
        function page(n: int): void { sheet.show(); sheet.goPage(n - 1) }
        // Search every page, e.g. `qs ipc call cheatsheet find "group"`.
        function find(text: string): void {
            sheet.show()
            if (sheet.onPackages) sheet.goPage(0)
            keySearch.typing = false
            keySearch.search(text)
        }
        // For checking without looking: page, search, selected result.
        function status(): string {
            const p = sheet.pages[sheet.page], r = keySearch.results[keySearch.sel]
            return (sheet.open ? "open" : "closed") + " | page: " + (p ? p.title : "-")
                 + " | search: \"" + keySearch.query + "\"" + (keySearch.typing ? " (typing)" : "")
                 + " | " + keySearch.results.length + " results"
                 + (r ? " | selected: " + r.keys + " = " + r.text + " [" + r.pageTitle + " › " + r.section + "]" : "")
                 + (sheet.markRow >= 0 ? " | marked row " + sheet.markRow + ", scroll " + Math.round(scroller.contentY) : "")
        }
        // A key, as if typed (for checking): j k g G enter esc slash, or one character.
        function press(key: string): void {
            const keys = { j: Qt.Key_J, k: Qt.Key_K, g: Qt.Key_G, G: Qt.Key_G, enter: Qt.Key_Return, esc: Qt.Key_Escape,
                           slash: Qt.Key_Slash, up: Qt.Key_Up, down: Qt.Key_Down, backspace: Qt.Key_Backspace }
            const special = keys[key] !== undefined && (key.length > 1 || !keySearch.typing)
            keySearch.handleKey({ key: special ? keys[key] : 0, text: special ? "" : key,
                                  modifiers: key === "G" ? Qt.ShiftModifier : 0 })
        }
    }

    // ---- Window --------------------------------------------------------------------
    PanelWindow {
        id: win
        visible: sheet.open
        color: "#99000000"   // dims the desktop behind
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: TouchMode.panelExclusion
        WlrLayershell.layer: TouchMode.panelLayer
        WlrLayershell.namespace: "quickshell-cheatsheet"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        MouseArea { anchors.fill: parent; onClicked: sheet.hide() }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: parent.width * 0.9
            height: parent.height * 0.85
            color: Theme.darkerBackground
            border.width: 2
            border.color: Theme.accent
            focus: true

            MouseArea { anchors.fill: parent }   // clicks inside don't close

            Keys.onPressed: event => {
                // The Packages tab uses most keys itself (j / k, Tab, /, Enter, Esc).
                if (sheet.onPackages && pkgView.handleKey(event)) { event.accepted = true; return }
                // Key pages: "/" search (uses every key while typing).
                if (!sheet.onPackages && keySearch.handleKey(event)) { event.accepted = true; return }
                const step = 90
                switch (event.key) {
                case Qt.Key_H: case Qt.Key_Left:  sheet.goPage(sheet.page - 1); break
                case Qt.Key_L: case Qt.Key_Right: sheet.goPage(sheet.page + 1); break
                case Qt.Key_J: case Qt.Key_Down:  scroller.scrollBy(step); break
                case Qt.Key_K: case Qt.Key_Up:    scroller.scrollBy(-step); break
                case Qt.Key_PageDown: case Qt.Key_Space: scroller.scrollBy(scroller.height * 0.8); break
                case Qt.Key_PageUp:               scroller.scrollBy(-scroller.height * 0.8); break
                case Qt.Key_G:
                    scroller.contentY = (event.modifiers & Qt.ShiftModifier)
                        ? Math.max(0, scroller.contentHeight - scroller.height) : 0
                    break
                case Qt.Key_Escape: case Qt.Key_Q: sheet.hide(); break
                default:
                    if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) { sheet.goPage(event.key - Qt.Key_1); break }
                    return
                }
                event.accepted = true
            }

            // Page tabs: like the bar's workspaces (accent line under the active one).
            Row {
                id: tabs
                x: 24; y: 18
                spacing: 26
                Repeater {
                    model: sheet.pages
                    Item {
                        required property var modelData
                        required property int index
                        width: tabText.width; height: tabText.height + 8
                        Text {
                            id: tabText
                            text: (index + 1) + " " + modelData.title
                            color: index === sheet.page ? Theme.foreground : Theme.muted
                            font.family: Theme.font; font.pixelSize: 16; font.bold: index === sheet.page
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width; height: 2
                            color: index === sheet.page ? Theme.accent : "transparent"
                        }
                        MouseArea { anchors.fill: parent; onClicked: sheet.goPage(index) }
                    }
                }
            }
            Text {
                anchors.right: parent.right; anchors.rightMargin: 24
                anchors.verticalCenter: tabs.verticalCenter
                visible: !sheet.onPackages && (keySearch.active || implicitWidth < card.width - tabs.width - 72)
                text: keySearch.active ? "/ " + keySearch.query + (keySearch.typing ? "▏" : "")
                                       : "/  search    h l  page    j k  scroll    g G  top / end    Esc  close"
                color: keySearch.typing ? Theme.foreground : Theme.muted
                font.family: Theme.font; font.pixelSize: 13
            }
            Rectangle {
                id: rule
                x: 0; y: tabs.y + tabs.height + 12
                width: parent.width; height: 1
                color: Theme.border
            }

            // The Packages tab (its own boxes, see PackagesView.qml).
            PackagesView {
                id: pkgView
                visible: sheet.onPackages
                anchors { top: rule.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                anchors.margins: 24
                anchors.topMargin: 18
            }

            // Search results over all pages (shown instead of the page while searching).
            KeySearch {
                id: keySearch
                visible: !sheet.onPackages && active
                pages: sheet.pages
                anchors { top: rule.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                anchors.margins: 24
                anchors.topMargin: 18
                onChosen: result => sheet.reveal(result)
            }

            // Boxes in lanes (columns): each box goes to the shortest lane.
            Flickable {
                id: scroller
                visible: !sheet.onPackages && !keySearch.active
                anchors { top: rule.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                anchors.margins: 24
                anchors.topMargin: 18
                clip: true
                contentWidth: width
                contentHeight: lanesRow.height
                boundsBehavior: Flickable.StopAtBounds
                function scrollBy(d) {
                    contentY = Math.max(0, Math.min(contentHeight - height, contentY + d))
                }
                // Scroll so that `item` (a box) starts a little below the top.
                function showItem(item) {
                    const y = item.mapToItem(lanesRow, 0, 0).y
                    contentY = Math.max(0, Math.min(contentHeight - height, y - 24))
                }

                readonly property int laneCount: Math.max(2, Math.floor(width / 440))
                readonly property real laneWidth: (width - (laneCount - 1) * 22) / laneCount
                readonly property var lanes: {
                    const p = sheet.pages[sheet.page]
                    const lanes = [], heights = []
                    for (let i = 0; i < laneCount; i++) { lanes.push([]); heights.push(0) }
                    if (!p) return lanes
                    for (const s of p.sections) {
                        let k = 0
                        for (let i = 1; i < laneCount; i++) if (heights[i] < heights[k]) k = i
                        lanes[k].push(s)
                        heights[k] += 50 + s.rows.length * 27
                    }
                    return lanes
                }

                Row {
                    id: lanesRow
                    spacing: 22
                    Repeater {
                        model: scroller.lanes
                        Column {
                            required property var modelData
                            width: scroller.laneWidth
                            spacing: 22
                            Repeater {
                                model: modelData
                                // One box: title + rows of "keys  explanation".
                                Column {
                                    id: box
                                    required property var modelData
                                    width: parent.width
                                    spacing: 6
                                    // Chosen in the search: scroll here (after the layout is done).
                                    readonly property bool marked: sheet.markSection === modelData.id
                                    onMarkedChanged: if (marked) Qt.callLater(scroller.showItem, box)
                                    Component.onCompleted: if (marked) Qt.callLater(scroller.showItem, box)
                                    Text {
                                        visible: modelData.title !== ""
                                        text: modelData.title
                                        color: Theme.accent
                                        font.family: Theme.font; font.pixelSize: 16; font.bold: true
                                    }
                                    Repeater {
                                        model: modelData.rows
                                        Item {
                                            required property var modelData
                                            readonly property bool marked: sheet.markRow === modelData.id
                                            // Fixed key column (40 % of the lane): explanations line up;
                                            // long key combinations wrap instead of being cut.
                                            readonly property real keyCol: scroller.laneWidth * 0.4
                                            width: scroller.laneWidth
                                            height: Math.max(keyBox.height, desc.implicitHeight)
                                            Rectangle {
                                                id: keyBox
                                                width: Math.min(keyText.implicitWidth, parent.keyCol - 14) + 14
                                                height: keyText.height + 6
                                                color: parent.marked ? Theme.accent : Theme.lighterBackground
                                                Text {
                                                    id: keyText
                                                    x: 7; y: 3
                                                    width: Math.min(implicitWidth, parent.parent.keyCol - 14)
                                                    text: modelData.keys
                                                    wrapMode: Text.Wrap
                                                    color: parent.parent.marked ? Theme.background : Theme.foreground
                                                    font.family: Theme.font; font.pixelSize: 13
                                                }
                                            }
                                            Text {
                                                id: desc
                                                x: parent.keyCol + 10
                                                y: 3
                                                width: parent.width - x
                                                text: modelData.text
                                                wrapMode: Text.WordWrap
                                                color: parent.marked ? Theme.foreground : Theme.darkForeground
                                                font.family: Theme.font; font.pixelSize: 13
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            ScrollFade { target: scroller; visible: scroller.visible; color: Theme.darkerBackground }
        }

        onVisibleChanged: if (visible) card.forceActiveFocus()
    }
}

// The cheat sheet's "Packages" tab: what is installed and why.
// Data: ./packages-data (pacman + packages.txt), loaded when the tab opens.
// Lists (Tab switches): User (packages.txt lines tagged [user]: apps I open,
// commands I type), System (the rest of packages.txt), both by section with
// its comments; All. Left: the list; right: the selected package's details.
// Keys: j / k move, Tab / Shift+Tab list, / search, Enter = go into the
// dependency list (then j / k + Enter follows one), Esc / Backspace = back.
// Read-only: it never installs or removes anything.
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.common
import "Search.js" as Search

Item {
    id: view

    property var pkgData: null   // not "data": every Item already has a "data" property (its children)
    property bool loading: false
    readonly property var filters: ["user", "system", "all"]
    readonly property var filterNames: ({ user: "User", system: "System", all: "All" })
    property int filter: 0
    property string query: ""
    property bool searching: false

    property var rows: []        // [{ header: "Section" } | { name: "pkg" }]
    property int sel: -1         // selected row (never a header)
    property string detail: ""   // package shown on the right
    property var history: []     // packages followed through dependencies (Esc goes back)
    property bool inDetails: false
    property int depSel: 0

    function load() {
        if (loading) return
        loading = true
        proc.running = true
    }
    Process {
        id: proc
        command: [Quickshell.env("HOME") + "/.config/quickshell/apps/Cheatsheet/packages-data"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { view.pkgData = JSON.parse(text) } catch (e) { console.warn("Packages: bad data", e) }
                view.loading = false
                view.rebuild()
            }
        }
    }

    function pkg(n) { return pkgData ? pkgData.packages[n] : null }
    function count(f) { return pkgData ? pkgData[f].length : 0 }

    function rebuild() {
        if (!pkgData) { rows = []; return }
        const f = filters[filter], q = query.trim()
        const out = []
        let lastSection = null
        for (const n of pkgData[f]) {
            const p = pkgData.packages[n]
            if (!p) continue
            if (q && !Search.matches(q, [n, p.desc, p.comment])) continue
            if (f !== "all" && !q && p.section !== lastSection) {
                out.push({ header: p.section })
                lastSection = p.section
            }
            out.push({ name: n })
        }
        rows = out
        sel = itemFrom(0, 1)
        showSelected()
    }
    function itemFrom(i, dir) {
        while (i >= 0 && i < rows.length && rows[i].header !== undefined) i += dir
        return (i >= 0 && i < rows.length) ? i : -1
    }
    function move(d) {
        const i = itemFrom(sel + d, d)
        if (i >= 0) { sel = i; showSelected() }
    }
    function jump(toEnd) {
        const i = toEnd ? itemFrom(rows.length - 1, -1) : itemFrom(0, 1)
        if (i >= 0) { sel = i; showSelected() }
    }
    function showSelected() {
        history = []
        inDetails = false
        depSel = 0
        detail = sel >= 0 ? rows[sel].name : ""
        if (sel >= 0) list.positionViewAtIndex(sel, ListView.Contain)
    }

    // Packages you can follow from the details: what it needs, then what needs it.
    readonly property var depList: {
        const p = pkg(detail)
        return p ? p.dependsOn.concat(p.requiredBy).filter(n => pkg(n)) : []
    }
    function follow(n) {
        if (!pkg(n)) return
        history = history.concat([detail])
        detail = n
        depSel = 0
    }
    function back() {
        if (history.length) {
            detail = history[history.length - 1]
            history = history.slice(0, -1)
            depSel = 0
            return true
        }
        if (inDetails) { inDetails = false; return true }
        return false
    }

    // Keys while this tab is shown. Returns true if used (else the cheat
    // sheet handles it: h / l pages, Esc / q close).
    function handleKey(e) {
        if (searching) {
            if (e.key === Qt.Key_Escape) { searching = false; query = ""; rebuild() }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) searching = false
            else {
                const typed = Search.typed(query, e)
                if (typed !== null) { query = typed; rebuild() }
            }
            return true
        }
        switch (e.key) {
        case Qt.Key_Slash: searching = true; return true
        case Qt.Key_Tab: filter = (filter + 1) % filters.length; query = ""; rebuild(); return true
        case Qt.Key_Backtab: filter = (filter + filters.length - 1) % filters.length; query = ""; rebuild(); return true
        case Qt.Key_J: case Qt.Key_Down:
            if (inDetails) depSel = Math.min(depSel + 1, depList.length - 1); else move(1)
            return true
        case Qt.Key_K: case Qt.Key_Up:
            if (inDetails) depSel = Math.max(depSel - 1, 0); else move(-1)
            return true
        case Qt.Key_G:
            if (!inDetails) jump(e.modifiers & Qt.ShiftModifier)
            return true
        case Qt.Key_Return: case Qt.Key_Enter:
            if (!inDetails) { if (depList.length) { inDetails = true; depSel = 0 } }
            else if (depList.length) follow(depList[depSel])
            return true
        case Qt.Key_Escape: case Qt.Key_Backspace:
            return back()
        }
        return false
    }

    // ---- Top: lists + search ------------------------------------------------------
    Row {
        id: chips
        spacing: 26
        Repeater {
            model: view.filters
            Item {
                required property string modelData
                required property int index
                width: chipText.width; height: chipText.height + 8
                Text {
                    id: chipText
                    text: view.filterNames[modelData] + " " + view.count(modelData)
                    color: index === view.filter ? Theme.foreground : Theme.muted
                    font.family: Theme.font; font.pixelSize: 15; font.bold: index === view.filter
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: index === view.filter ? Theme.accent : "transparent" }
                MouseArea { anchors.fill: parent; onClicked: { view.filter = index; view.query = ""; view.rebuild() } }
            }
        }
        Text {
            text: view.searching || view.query ? "/ " + view.query + (view.searching ? "▏" : "") : "/ search"
            color: view.searching ? Theme.foreground : Theme.muted
            font.family: Theme.font; font.pixelSize: 15
        }
    }
    Text {
        anchors.right: parent.right
        anchors.verticalCenter: chips.verticalCenter
        text: "Tab list   / search   Enter dependencies   Esc back"
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 13
    }

    Text {
        anchors.centerIn: parent
        visible: view.loading && !view.pkgData
        text: "Reading pacman..."
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 16
    }

    // ---- Left: the list -----------------------------------------------------------
    ListView {
        id: list
        anchors { top: chips.bottom; topMargin: 16; left: parent.left; bottom: parent.bottom }
        width: parent.width * 0.42
        clip: true
        model: view.rows
        boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            required property var modelData
            required property int index
            readonly property bool isHeader: modelData.header !== undefined
            readonly property var p: isHeader ? null : view.pkg(modelData.name)
            width: list.width
            height: isHeader ? 34 : 26

            Text {
                visible: isHeader
                anchors.bottom: parent.bottom; anchors.bottomMargin: 4
                text: isHeader ? modelData.header : ""
                color: Theme.accent
                font.family: Theme.font; font.pixelSize: 14; font.bold: true
            }
            Rectangle {
                visible: !isHeader
                anchors.fill: parent
                color: index === view.sel ? Theme.lighterBackground : "transparent"
                Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: index === view.sel }
                Text {
                    id: nameText
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.38
                    text: modelData.name || ""
                    elide: Text.ElideRight
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13
                }
                Text {
                    x: nameText.x + nameText.width + 10; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 8
                    text: p ? (p.note || p.desc) : ""
                    elide: Text.ElideRight
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 13
                }
                MouseArea { anchors.fill: parent; onClicked: { view.sel = index; view.showSelected() } }
            }
        }
    }

    ScrollFade { target: list; color: Theme.darkerBackground }

    // ---- Right: details of one package ----------------------------------------------
    Flickable {
        id: details
        anchors { top: chips.bottom; topMargin: 16; left: list.right; leftMargin: 30; right: parent.right; bottom: parent.bottom }
        clip: true
        contentHeight: detailCol.height
        boundsBehavior: Flickable.StopAtBounds
        readonly property var p: view.pkg(view.detail)
        readonly property var guide: p && p.guide ? p.guide : null

        Column {
            id: detailCol
            width: details.width
            spacing: 10
            visible: details.p !== null

            Text {
                visible: view.history.length > 0
                text: "← " + view.history.join("  →  ")
                color: Theme.muted
                width: parent.width; elide: Text.ElideLeft
                font.family: Theme.font; font.pixelSize: 12
            }
            Text {
                text: details.p ? details.p.name : ""
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 24; font.bold: true
            }
            Text {
                text: details.p ? details.p.version + "   ·   " + details.p.size : ""
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 13
            }
            // Why it is installed.
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                color: Theme.accent
                font.family: Theme.font; font.pixelSize: 14
                text: {
                    const p = details.p
                    if (!p) return ""
                    if (p.listed) return "You chose it: packages.txt, " + p.stage + (p.section && p.section !== p.stage ? " / " + p.section : "")
                    if (p.explicit) return "Installed on purpose, but NOT in packages.txt"
                    if (p.requiredBy.length) return "Needed by " + p.requiredBy.length + " package" + (p.requiredBy.length > 1 ? "s" : "")
                    if (p.optionalFor.length) return "Optional extra for: " + p.optionalFor.join(", ")
                    return "Orphan: nothing needs it any more (sudo pacman -Rns " + p.name + ")"
                }
            }
            Text {
                visible: details.p && details.p.note ? true : false
                width: parent.width; wrapMode: Text.WordWrap
                text: details.p && details.p.note ? "“" + details.p.note + "”" : ""
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 14
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: details.p ? details.p.desc : ""
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 14
            }
            // From docs/package-guide.md: what it's for, and the most common uses.
            Text {
                visible: details.guide !== null && details.guide.text !== ""
                width: parent.width; wrapMode: Text.WordWrap
                text: details.guide ? details.guide.text : ""
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 14
            }
            Column {
                visible: details.guide !== null && details.guide.examples.length > 0
                width: parent.width
                spacing: 6
                Text {
                    text: "Examples"
                    color: Theme.accent
                    font.family: Theme.font; font.pixelSize: 14; font.bold: true
                }
                Repeater {
                    model: details.guide ? details.guide.examples : []
                    Item {
                        required property var modelData
                        width: parent.width
                        height: Math.max(cmdBox.height, whatText.implicitHeight)
                        Rectangle {
                            id: cmdBox
                            width: Math.min(cmdText.implicitWidth, parent.width * 0.55 - 14) + 14
                            height: cmdText.height + 6
                            color: Theme.lighterBackground
                            Text {
                                id: cmdText
                                x: 7; y: 3
                                width: Math.min(implicitWidth, parent.parent.width * 0.55 - 14)
                                text: modelData.cmd
                                wrapMode: Text.WrapAnywhere
                                color: Theme.foreground
                                font.family: Theme.font; font.pixelSize: 13
                            }
                        }
                        Text {
                            id: whatText
                            x: cmdBox.width + 12; y: 3
                            width: parent.width - x
                            text: modelData.what
                            wrapMode: Text.WordWrap
                            color: Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 13
                        }
                    }
                }
            }

            Text {
                text: details.p ? details.p.url : ""
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 12
            }

            // Dependencies (needs) and reverse dependencies (needed by), as chips.
            Repeater {
                model: [
                    { title: "Needs", key: "dependsOn", offset: 0 },
                    { title: "Needed by", key: "requiredBy", offset: -1 }
                ]
                Column {
                    required property var modelData
                    readonly property var names: details.p ? details.p[modelData.key].filter(n => view.pkg(n)) : []
                    readonly property int offset: modelData.offset < 0 && details.p
                        ? details.p.dependsOn.filter(n => view.pkg(n)).length : 0
                    width: detailCol.width
                    spacing: 6
                    visible: names.length > 0
                    Text {
                        text: modelData.title + " (" + names.length + ")"
                        color: Theme.accent
                        font.family: Theme.font; font.pixelSize: 14; font.bold: true
                    }
                    Flow {
                        width: parent.width
                        spacing: 6
                        Repeater {
                            model: names
                            Rectangle {
                                required property string modelData
                                required property int index
                                readonly property bool chosen: view.inDetails && view.depSel === index + offset
                                width: chip.implicitWidth + 14; height: chip.implicitHeight + 6
                                color: chosen ? Theme.accent : Theme.lighterBackground
                                Text {
                                    id: chip
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: chosen ? Theme.background : Theme.foreground
                                    font.family: Theme.font; font.pixelSize: 12
                                }
                                MouseArea { anchors.fill: parent; onClicked: view.follow(modelData) }
                            }
                        }
                    }
                }
            }
        }
    }
    ScrollFade { target: details; color: Theme.darkerBackground }
}

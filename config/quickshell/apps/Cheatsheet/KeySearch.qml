// Search over every shortcut of the cheat sheet (all pages at once).
// "/" starts typing; each word must be in the keys, the explanation or the
// box title. ↓ ↑ move while typing; Enter ends typing, then j / k (↓ ↑) and
// g / G move too; Enter on a result opens its page with the shortcut marked;
// Esc clears the search. Same filter and typing as the Packages tab (Search.js).
import QtQuick
import qs
import qs.common
import "Search.js" as Search

Item {
    id: view

    property var pages: []          // the cheat sheet's pages (Cheatsheet.qml)
    property string query: ""
    property bool typing: false
    readonly property bool active: typing || query !== ""
    property var results: []        // [{ page, pageTitle, section, sid, rid, keys, text }]
    property int sel: 0

    signal chosen(var result)       // Enter / click on a result

    function start() { typing = true }
    function clear() { typing = false; query = ""; results = []; sel = 0 }
    function search(q) { query = q; rebuild() }

    function rebuild() {
        const out = []
        if (query.trim() !== "") {
            pages.forEach((p, pi) => {
                for (const s of p.sections)
                    for (const r of s.rows)
                        if (Search.matches(query, [r.keys, r.text, s.title]))
                            out.push({ page: pi, pageTitle: p.title, section: s.title,
                                       sid: s.id, rid: r.id, keys: r.keys, text: r.text })
            })
        }
        results = out
        sel = 0
    }
    function move(d) {
        if (!results.length) return
        sel = Math.max(0, Math.min(results.length - 1, sel + d))
        list.positionViewAtIndex(sel, ListView.Contain)
    }
    function choose() { if (results[sel]) chosen(results[sel]) }

    // Returns true if the key was used (else the cheat sheet handles it).
    function handleKey(e) {
        if (!active) {
            if (e.key === Qt.Key_Slash) { start(); return true }
            return false
        }
        const enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter
        if (e.key === Qt.Key_Escape) { clear(); return true }
        if (e.key === Qt.Key_Down) { move(1); return true }
        if (e.key === Qt.Key_Up) { move(-1); return true }
        if (e.key === Qt.Key_PageDown) { move(10); return true }
        if (e.key === Qt.Key_PageUp) { move(-10); return true }
        if (typing) {
            if (enter) { typing = false; if (query.trim() === "") clear(); return true }
            const q = Search.typed(query, e)
            if (q !== null) search(q)
            return true                         // while typing every key is ours
        }
        switch (e.key) {
        case Qt.Key_J: move(1); return true
        case Qt.Key_K: move(-1); return true
        case Qt.Key_G: move((e.modifiers & Qt.ShiftModifier) ? results.length : -results.length); return true
        case Qt.Key_Slash: typing = true; return true
        case Qt.Key_Backspace: typing = true; search(query.slice(0, -1)); return true
        }
        if (enter) { choose(); return true }
        return false                            // h / l, 1-9, q: the cheat sheet
    }

    Text {
        id: head
        text: view.query.trim() === "" ? "Type to search every page"
            : view.results.length + (view.results.length === 1 ? " shortcut" : " shortcuts")
              + (view.typing ? "     ↓ ↑ move   Enter done   Esc clear"
                             : "     j k move   Enter open its page   / edit   Esc clear")
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 13
    }

    ListView {
        id: list
        anchors { top: head.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: view.results
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property real keyCol: Math.min(360, list.width * 0.3)
            width: list.width
            height: Math.max(keyBox.height, desc.implicitHeight) + 8
            color: index === view.sel ? Theme.lighterBackground : "transparent"

            Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: index === view.sel }
            Rectangle {
                id: keyBox
                x: 12; y: 4
                width: Math.min(keyText.implicitWidth, parent.keyCol - 14) + 14
                height: keyText.height + 6
                color: index === view.sel ? Theme.background : Theme.lighterBackground
                Text {
                    id: keyText
                    x: 7; y: 3
                    width: Math.min(implicitWidth, parent.parent.keyCol - 14)
                    text: modelData.keys
                    wrapMode: Text.Wrap
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13
                }
            }
            Text {
                id: desc
                x: parent.keyCol + 24; y: 7
                width: where.x - x - 16
                text: modelData.text
                wrapMode: Text.WordWrap
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 13
            }
            Text {                              // where it is: "Desktop › Windows"
                id: where
                anchors.right: parent.right; anchors.rightMargin: 12
                y: 7
                text: modelData.pageTitle + (modelData.section ? "  ›  " + modelData.section : "")
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 12
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { view.sel = index; view.choose() }
            }
        }
    }
    ScrollFade { target: list; color: Theme.darkerBackground }
}

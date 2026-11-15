pragma Singleton

// Keyboard focus inside the settings app's page. Every row registers here;
// j / k walk through the visible ones in screen order (like PanelFocus in the
// quick panel). `page` is the page now shown (rows read their values from it).
import QtQuick
import Quickshell

Singleton {
    id: nav

    property var stops: []
    property Item current: null
    property Item page: null

    // A text field is done: give the keys back to the window (Settings.qml listens).
    signal wantKeys()
    function keysBack() { wantKeys() }

    function register(s) { stops.push(s) }
    function unregister(s) {
        stops = stops.filter(x => x !== s)
        if (current === s) current = null
    }

    // Visible rows of the current page, top to bottom.
    function ordered() {
        if (!page) return []
        return stops.filter(s => s.visible && s.enabled && s.focusable)
                    .map(s => ({ s: s, p: s.mapToItem(page.contentItem, 0, 0) }))
                    .sort((a, b) => (a.p.y - b.p.y) || (a.p.x - b.p.x))
                    .map(x => x.s)
    }
    function go(item) {
        current = item
        if (item && page) page.ensureVisible(item)
        return item
    }
    // Move by `d` rows (+1 next, -1 previous).
    function move(d) {
        const o = ordered()
        if (!o.length) return null
        let i = o.indexOf(current)
        if (i < 0) i = d > 0 ? 0 : o.length - 1
        else i = Math.max(0, Math.min(o.length - 1, i + d))
        return go(o[i])
    }
    function first() { const o = ordered(); return o.length ? go(o[0]) : null }
    function last() { const o = ordered(); return o.length ? go(o[o.length - 1]) : null }
    // Run `fn` (something that rebuilds rows: new page data); if the focused
    // row is gone afterwards, focus the row that is now at its place.
    function keepPlace(fn) {
        const i = ordered().indexOf(current)
        fn()
        if (i < 0) return
        Qt.callLater(() => {
            if (current) return
            const o = ordered()
            if (o.length) go(o[Math.min(i, o.length - 1)])
        })
    }
    // The row with this search id (see Catalog.qml), if the page has it.
    function find(sid) {
        const o = ordered()
        for (const s of o) if (s.sid === sid) return go(s)
        return null
    }
}

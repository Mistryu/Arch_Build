pragma Singleton

// Keyboard focus inside the quick panel. Every focusable piece (tile, slider,
// list row, button) registers here; j / k (↓ ↑, Tab) walk through the visible
// ones in screen order (top to bottom, left to right).
import QtQuick
import Quickshell

Singleton {
    id: root

    property var stops: []
    property Item current: null

    function register(s) { stops.push(s) }
    function unregister(s) {
        stops = stops.filter(x => x !== s)
        if (current === s) current = null
    }

    function inside(s, rootItem) {
        for (let p = s; p; p = p.parent) if (p === rootItem) return true
        return false
    }

    // Visible stops inside `rootItem`, sorted by their position in it. (The
    // calendar card of the bar's clock reuses Calendar.qml: its buttons
    // register here too, but belong to another window.)
    function ordered(rootItem) {
        return stops.filter(s => s.visible && s.enabled && inside(s, rootItem))
                    .map(s => ({ s: s, p: s.mapToItem(rootItem, 0, 0) }))
                    .sort((a, b) => (a.p.y - b.p.y) || (a.p.x - b.p.x))
                    .map(x => x.s)
    }

    // Move by `d` stops (+1 next, -1 previous). Returns the new current one.
    function move(rootItem, d) {
        const o = ordered(rootItem)
        if (!o.length) return null
        let i = o.indexOf(current)
        if (i < 0) i = d > 0 ? 0 : o.length - 1
        else i = Math.max(0, Math.min(o.length - 1, i + d))
        current = o[i]
        return current
    }
}

// A swipe on the item this is put in: put a finger down on it and pull away.
// Taps on buttons inside keep working (only a clear movement is a swipe), and
// each swipe counts once. Used by the touch dock and the bar.
//
// Made to be hard to do by accident: the finger must travel `distance`, and
// clearly more along one axis than the other; a slanted move does nothing.
import QtQuick

DragHandler {
    id: swipe

    property real distance: 60
    property point from                        // where the finger went down
    property bool done: false
    signal up()
    signal down()
    signal left()
    signal right()

    target: null
    dragThreshold: 32                          // less is a tap with an unsteady finger
    onActiveChanged: { done = false; from = centroid.pressPosition }
    onActiveTranslationChanged: {
        if (!active || done) return
        const x = activeTranslation.x, y = activeTranslation.y
        const ax = Math.abs(x), ay = Math.abs(y)
        if (Math.max(ax, ay) < distance || Math.max(ax, ay) < 2 * Math.min(ax, ay)) return
        done = true
        if (ay > ax) { if (y < 0) up(); else down() }
        else { if (x < 0) left(); else right() }
    }
}

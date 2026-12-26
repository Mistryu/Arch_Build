// Pull a card to the side to dismiss it (a finger or the mouse); let go too
// early and it comes back. Put it into the card; `target` moves.
import QtQuick

DragHandler {
    id: slide
    property int way: 1                          // 1 = to the right, -1 = left, 0 = both
    signal away()
    readonly property real far: Math.min(140, (parent ? parent.width : 400) * 0.3)
    target: null
    yAxis.enabled: false
    dragThreshold: 16
    property real start: 0
    onActiveChanged: {
        if (active) { back.stop(); return }
        if (Math.abs(parent.x) > far) away()
        else back.start()
    }
    onActiveTranslationChanged: {
        if (!active) return
        const x = activeTranslation.x
        parent.x = way > 0 ? Math.max(0, x) : way < 0 ? Math.min(0, x) : x
    }
    readonly property NumberAnimation back: NumberAnimation { target: slide.parent; property: "x"; to: 0; duration: 140; easing.type: Easing.OutCubic }
}

// CoverFlow: a horizontal carousel of slanted cards (a "cover flow"). The
// chosen card is large and in the middle; its neighbours are smaller, darker
// and tucked half behind it. Used by the wallpaper picker and the theme menu.
// The look follows pocket-dots' wallpaper picker (see modules/wallpaper/README.md).
//
// Use it like a ListView whose delegate is a CoverSlot:
//     CoverFlow { model: ...; delegate: CoverSlot { Image { anchors.fill: parent } }
//                 onActivated: index => ... }
// Each slot is a fixed-width step of the list; the card inside is always the
// same size and only its scale / opacity change with the distance to the
// middle, so scrolling never re-lays anything out (smooth, cheap).
import QtQuick

ListView {
    id: flow

    property real cardW: 720          // size of the middle card
    property real cardH: 406
    property real slant: -0.3         // lean of the cards: sideways shift per pixel of height
    property real sideScale: 0.56     // size of the direct neighbours (1 = like the middle card)
    readonly property real slotW: cardW / 2   // distance between two cards

    signal activated(int index)       // Enter / click on the middle card

    // How big a card is drawn, `away` slots from the middle.
    function scaleAt(away) {
        if (away <= 1) {
            const k = away * away * (3 - 2 * away)          // smooth 0 -> 1
            return 1 - (1 - sideScale) * k
        }
        return Math.max(0.3, sideScale * (1 - 0.13 * (away - 1)))
    }
    function step(n) { currentIndex = Math.max(0, Math.min(count - 1, currentIndex + n)) }
    function first() { currentIndex = 0 }
    function last() { currentIndex = Math.max(0, count - 1) }
    // Start on card `i`, without the scroll animation. The list can only
    // place itself once it has a width (its window is on screen) and its
    // cards, so the wish is kept until then.
    property int wanted: -1
    function startAt(i) { wanted = i; settleSoon() }
    // Later in this frame: a list whose model was just replaced first resets itself.
    function settleSoon() { Qt.callLater(settle) }
    function settle() {
        if (wanted < 0 || width <= 0 || count <= wanted) return
        const d = highlightMoveDuration
        highlightMoveDuration = 0
        currentIndex = wanted
        positionViewAtIndex(wanted, ListView.Center)
        highlightMoveDuration = d
        wanted = -1
    }
    onWidthChanged: settleSoon()
    onCountChanged: settleSoon()

    height: cardH + 40
    orientation: ListView.Horizontal
    clip: false
    cacheBuffer: 2400                  // keep cards around the visible ones alive
    // The current slot always sits in the middle of the view.
    highlightRangeMode: ListView.StrictlyEnforceRange
    preferredHighlightBegin: (width - slotW) / 2
    preferredHighlightEnd: (width + slotW) / 2
    highlightMoveDuration: 360
    highlightMoveVelocity: -1          // use the duration, not a speed
    snapMode: ListView.SnapToItem
    boundsBehavior: Flickable.StopAtBounds

    // Mouse wheel: one card per notch.
    WheelHandler {
        onWheel: event => flow.step(event.angleDelta.y < 0 || event.angleDelta.x < 0 ? 1 : -1)
    }
}

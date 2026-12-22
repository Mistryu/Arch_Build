// Hover preview ("peek") of an app's card, for the Quickshell bar.
//
// Resting the mouse on the bar's weather, clock, network, CPU, RAM or
// battery shows that app's
// card as a peek: no keyboard focus (typing still goes to your window), and
// only the card itself takes clicks (everything else on the screen works as
// usual). It closes when the mouse has left both the bar item and the card.
// A click on the bar item (the same `qs ipc call <app> toggle` as before)
// "pins" a peek: it becomes the normal card with keys, Esc closes it.
//
// Each app that can be peeked keeps one of these and offers
//   peekOpen(screen, owner, page)   show the card as a peek (ignored when it is open normally);
//                             `page` only matters to an app with several (System)
//   peekClose(owner)          close it, if it is still a peek opened by that owner
// The bar side is apps/Bar/PeekLink.qml.
import QtQuick

QtObject {
    property bool active: false        // the card is open as a peek
    property var screen: null          // the bar's screen (null = where the compositor puts it)
    property var owner: null           // the bar item that opened it (one per screen)
    property bool cardHovered: false   // the mouse is on the card (set by the app)

    function take(s, o) { screen = s; owner = o; active = true }
    function pin() { active = false; owner = null }      // now a normal card
    function reset() { active = false; owner = null; screen = null }
}

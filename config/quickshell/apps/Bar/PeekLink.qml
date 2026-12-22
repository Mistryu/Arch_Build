// Hover card for one bar item: shows `app`'s card as a peek when the mouse
// rests on the item, closes it when the mouse has left both the item and the
// card (common/Peek.qml has the app side).
//
// The short waits keep it calm: a mouse passing over the bar opens nothing,
// and moving from the item down into the card does not close it on the way.
import QtQuick

Item {
    id: link

    property var app: null          // Weather / ClockCard / System (shell.qml)
    property string page: ""       // the page to show, for an app with several (System)
    property bool hovered: false    // the mouse is on the bar item
    property var screen: null       // the bar's screen: the card opens there
    property bool blocked: false    // another card is open normally: no peek

    Timer {
        id: openWait
        interval: 400
        onTriggered: if (link.hovered && link.app && !link.blocked) link.app.peekOpen(link.screen, link, link.page)
    }
    Timer {
        id: closeWait
        interval: 300
        onTriggered: if (link.app && !link.hovered && !link.app.peek.cardHovered) link.app.peekClose(link)
    }
    onHoveredChanged: {
        if (hovered) { closeWait.stop(); openWait.restart() }
        else { openWait.stop(); closeWait.restart() }
    }
    Connections {
        target: link.app ? link.app.peek : null
        function onCardHoveredChanged() { if (!link.app.peek.cardHovered) closeWait.restart() }
    }
    // The bar of this screen goes away (hidden, screen unplugged): no orphan peek.
    Component.onDestruction: if (app) app.peekClose(link)
}

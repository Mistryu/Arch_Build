// The quick panel's notifications: the newest four that swaync holds, newest
// on top. The data comes from NotifyWatch (a mirror of swaync, see there).
//
//   click / Enter   continue with it: focus the sending app's window and
//                   dismiss it; no window found = open swaync's centre, where
//                   its own buttons are (why: NotifyWatch.qml)
//   × / x / Delete  dismiss it (in swaync too); the next older one moves in
//                   at the bottom
//
// The section never shrinks while the panel is open: after dismissing, the
// freed room stays empty, so nothing jumps under the mouse. It gets its real
// size again the next time the panel opens.
import QtQuick
import Quickshell
import qs

Block {
    id: sec

    property var watch: null             // the NotifyWatch
    property date now                    // the panel's clock, for "5 min ago"
    property bool open: false            // the panel is open
    signal acted()                       // a notification was opened: close the panel
    signal centre()                      // open swaync's notification centre

    readonly property int slots: 4
    readonly property var shown: (watch.items || []).slice(0, slots)
    // what swaync holds beyond the cards shown here
    readonly property int more: Math.max(0, watch.count - shown.length)

    // The tallest the list has been since the panel opened.
    property real held: 0
    onOpenChanged: if (open) held = list.height

    function ago(t) {
        const m = Math.floor((now - t) / 60000)
        return m < 1 ? "now" : m < 60 ? m + " min ago"
             : m < 1440 ? Math.floor(m / 60) + " h ago" : Qt.formatDateTime(t, "d MMM")
    }
    function act(note) {
        watch.open(note, found => { if (found) sec.acted(); else sec.centre() })
    }
    // Dismiss the card at `index`; keyboard focus stays at that place (the
    // card that moves up, else the one above).
    function dismissAt(index, hadFocus) {
        watch.dismiss(shown[index])
        if (hadFocus) Qt.callLater(() => {
            PanelFocus.current = cards.itemAt(Math.min(index, cards.count - 1))
        })
    }

    Item {
        width: parent.width; height: 18
        Heading {
            anchors.verticalCenter: parent.verticalCenter
            text: "Notifications" + (sec.watch.count ? " · " + sec.watch.count : "")
        }
        Text {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            visible: sec.watch.count > 0
            text: "Clear all"
            color: clearHover.hovered ? Theme.accent : Theme.muted
            font.family: Theme.font; font.pixelSize: 11; font.underline: clearHover.hovered
            HoverHandler { id: clearHover }
            MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: sec.watch.clearAll() }
        }
    }

    Item {
        width: parent.width
        height: Math.max(list.height, sec.held, 30)

        Column {
            id: list
            width: parent.width
            spacing: 6
            onHeightChanged: if (sec.open) sec.held = Math.max(sec.held, height)

            Repeater {
                id: cards
                // ScriptModel keeps the cards that stay (a plain list would
                // rebuild all of them on every change).
                model: ScriptModel { values: sec.shown }
                NoteCard {
                    required property var modelData
                    required property int index
                    width: list.width
                    note: modelData
                    when: modelData ? sec.ago(modelData.time) : ""
                    onActivated: sec.act(modelData)
                    onDismissed: sec.dismissAt(index, kb)
                }
            }
            ListRow {
                width: parent.width
                visible: sec.watch.count > 0
                icon: "󰂚"
                text: sec.more > 0 ? sec.more + " more in the notification centre" : "Open the notification centre"
                onActivated: sec.centre()
            }
        }
        Text {                           // nothing left: sits in the kept room
            anchors.centerIn: parent
            visible: sec.watch.count === 0 && sec.shown.length === 0
            text: "󰂚  No notifications"
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 12
        }
    }
}

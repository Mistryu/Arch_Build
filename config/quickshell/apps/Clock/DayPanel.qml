// The selected day, on the right of the calendar app: its date and every
// event with its details. `focused` (Enter in the app): j / k choose an
// event, x removes one that was added here (calendars/local/).
import QtQuick
import qs
import qs.common
import "Dates.js" as Dates

Item {
    id: panel

    property date day: new Date()
    property date today: new Date()
    property var store: null
    property bool focused: false
    property int sel: 0
    property string confirmUid: ""           // x pressed once on this event: once more removes it

    readonly property var events: store ? store.on(day) : []
    onEventsChanged: { sel = Math.max(0, Math.min(sel, events.length - 1)); confirmUid = "" }
    onDayChanged: { sel = 0; confirmUid = "" }

    function move(d) {
        sel = Math.max(0, Math.min(events.length - 1, sel + d))
        confirmUid = ""
        list.positionViewAtIndex(sel, ListView.Contain)
    }
    // x: ask first (the row turns red), remove on the second press.
    function removeSelected() {
        const e = events[sel]
        if (!e) return
        if (!e.local) { store.error = "Read-only: this event is not from calendars/local/"; return }
        if (confirmUid === e.uid) { confirmUid = ""; store.remove(e.uid) }
        else confirmUid = e.uid
    }

    Column {
        id: head
        width: parent.width
        spacing: 2
        Text {
            text: Qt.formatDate(panel.day, "dddd")
            color: Dates.same(panel.day, panel.today) ? Theme.accent : Theme.foreground
            font.family: Theme.font; font.pixelSize: 22; font.bold: true
        }
        Text {
            text: Qt.formatDate(panel.day, "d MMMM yyyy")
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 15
        }
        Text {
            text: "week " + Dates.isoWeek(panel.day) + "   ·   " + Dates.distance(panel.today, panel.day)
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 12
        }
    }

    Text {
        visible: panel.events.length === 0
        anchors.top: head.bottom; anchors.topMargin: 22
        text: "No events.   n  new event"
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 13
    }
    ListView {
        id: list
        anchors { top: head.bottom; topMargin: 18; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: panel.events
        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool chosen: panel.focused && index === panel.sel
            readonly property bool asking: chosen && panel.confirmUid !== "" && panel.confirmUid === modelData.uid
            width: list.width
            height: body.height + 14
            color: Theme.background
            border.width: chosen ? 2 : 0
            border.color: asking ? Theme.red : Theme.accent

            Rectangle { width: 3; height: parent.height; color: panel.store.colorOf(modelData) }
            Column {
                id: body
                x: 12; y: 7
                width: parent.width - 20
                spacing: 2
                Text {
                    width: parent.width
                    text: modelData.when + (modelData.days > 1 ? "   (day " + modelData.dayNo + " of " + modelData.days + ")" : "")
                          + (modelData.repeats ? "   ↻" : "")
                    color: Theme.muted
                    font.family: Theme.font; font.pixelSize: 11
                }
                Text {
                    width: parent.width
                    textFormat: Text.PlainText       // never rich text: event files come from outside
                    text: modelData.title
                    wrapMode: Text.Wrap
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13; font.bold: true
                }
                Text {
                    visible: modelData.place !== ""
                    width: parent.width
                    textFormat: Text.PlainText
                    text: "@ " + modelData.place
                    wrapMode: Text.Wrap
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 12
                }
                Text {
                    visible: modelData.notes !== ""
                    width: parent.width
                    textFormat: Text.PlainText
                    text: modelData.notes
                    wrapMode: Text.Wrap
                    maximumLineCount: 4; elide: Text.ElideRight
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 12
                }
                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    text: asking ? "x again: remove this event   ·   Esc: keep it"
                                 : modelData.calendar + (modelData.local ? "" : "   (read-only)")
                    color: asking ? Theme.red : Theme.border
                    font.family: Theme.font; font.pixelSize: 11
                }
            }
        }
    }
    ScrollFade { target: list; color: Theme.darkerBackground }
}

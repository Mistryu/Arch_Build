// The calendar tab of the card under the clock (ClockCard.qml): the time, the
// date, a month and what is coming up. Keys and data are ClockCard's.
import QtQuick
import qs
import "Dates.js" as Dates

Column {
    id: page
    required property var cc                     // ClockCard
    readonly property var events: cc.store
    readonly property string keys: "h l  month    t  today    Enter  calendar    Tab  media"
    readonly property bool busy: false
    property real room: 0
    spacing: 10

    Column {
        spacing: 2
        Text {
            text: Qt.formatDateTime(page.cc.now, "HH:mm")
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 28; font.bold: true
        }
        Text {
            // "Thursday, 12 November 2026 · week 46"
            text: Qt.formatDate(page.cc.now, "dddd, d MMMM yyyy") + "  ·  week " + Dates.isoWeek(page.cc.now)
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 12
        }
    }

    // ‹ November 2026 ›  (the name goes back to today's month)
    Item {
        width: parent.width; height: 24
        Text {
            text: "‹"; color: Theme.muted
            font.family: Theme.font; font.pixelSize: 18
            MouseArea { anchors.fill: parent; anchors.margins: -14; onClicked: page.cc.handle("h") }
        }
        Text {
            anchors.centerIn: parent
            text: Qt.formatDate(page.cc.shown, "MMMM yyyy")
            color: page.cc.shown.getMonth() === page.cc.today.getMonth() && page.cc.shown.getFullYear() === page.cc.today.getFullYear()
                   ? Theme.foreground : Theme.accent
            font.family: Theme.font; font.pixelSize: 13; font.bold: true
            MouseArea { anchors.fill: parent; onClicked: page.cc.handle("t") }
        }
        Text {
            anchors.right: parent.right
            text: "›"; color: Theme.muted
            font.family: Theme.font; font.pixelSize: 18
            MouseArea { anchors.fill: parent; anchors.margins: -14; onClicked: page.cc.handle("l") }
        }
    }
    MonthView {
        width: parent.width
        height: implicitHeight
        compact: true
        showSelection: false
        selected: page.cc.shown; today: page.cc.today; store: page.events
        onPicked: day => page.cc.openApp(day)         // a click on a day: the full calendar there
    }

    // Coming up.
    Column {
        width: parent.width
        spacing: 4
        visible: page.cc.upcoming.length > 0
        Rectangle { width: parent.width; height: 1; color: Theme.border }
        Repeater {
            model: page.cc.upcoming
            Item {
                required property var modelData
                width: parent.width; height: 18
                Rectangle { width: 3; height: 12; y: 3; color: page.events.colorOf(modelData.ev) }
                Text {
                    x: 9; width: parent.width - 9
                    textFormat: Text.PlainText
                    text: (Dates.same(modelData.day, page.cc.today) ? "" : Qt.formatDate(modelData.day, "ddd d") + "  ")
                          + (modelData.ev.start ? modelData.ev.start + "  " : "") + modelData.ev.title
                    elide: Text.ElideRight
                    color: Dates.same(modelData.day, page.cc.today) ? Theme.foreground : Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 12
                }
            }
        }
    }
}

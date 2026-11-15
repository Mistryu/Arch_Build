// Month calendar for the quick panel (opens from the date in the header).
// Weeks start on Monday; today is filled with the accent colour.
// ‹ › (or focus them with j / k + Enter) change the month; the month name
// goes back to today's month.
import QtQuick
import qs

Column {
    id: cal

    property date today: new Date()
    property int offset: 0                     // months from today's month
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + offset, 1)

    spacing: 6

    Item {
        width: parent.width; height: 30
        IconButton { size: 28; icon: "󰅁"; tip: "Previous month"; onActivated: cal.offset-- }
        Text {
            anchors.centerIn: parent
            text: Qt.formatDate(cal.shown, "MMMM yyyy")
            color: cal.offset === 0 ? Theme.foreground : Theme.accent
            font.family: Theme.font; font.pixelSize: 13; font.bold: true
            MouseArea { anchors.fill: parent; onClicked: cal.offset = 0 }
        }
        IconButton { anchors.right: parent.right; size: 28; icon: "󰅂"; tip: "Next month"; onActivated: cal.offset++ }
    }

    Grid {
        id: grid
        columns: 7
        width: parent.width
        readonly property real cell: width / 7

        Repeater {                             // weekday names, Monday first
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Text {
                required property string modelData
                width: grid.cell; height: 22
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 11; font.bold: true
            }
        }
        Repeater {                             // 6 weeks, padded with the neighbour months
            model: 42
            Rectangle {
                required property int index
                readonly property int lead: (cal.shown.getDay() + 6) % 7          // Monday = 0
                readonly property date day: new Date(cal.shown.getFullYear(), cal.shown.getMonth(), index - lead + 1)
                readonly property bool inMonth: day.getMonth() === cal.shown.getMonth()
                readonly property bool isToday: day.toDateString() === cal.today.toDateString()
                width: grid.cell; height: 26
                color: isToday ? Theme.accent : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: parent.day.getDate()
                    color: parent.isToday ? Theme.background : parent.inMonth ? Theme.foreground : Theme.border
                    font.family: Theme.font; font.pixelSize: 12; font.bold: parent.isToday
                }
            }
        }
    }
}

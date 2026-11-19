// A month: six weeks, Monday first, ISO week numbers on the left. Today is
// filled with the accent colour, the selected day has a frame.
// compact (the card under the clock): a dot under days with events.
// full (the calendar app): the day's first events written into its cell.
import QtQuick
import qs
import "Dates.js" as Dates

Item {
    id: month

    property date selected: new Date()
    property date today: new Date()
    property var store: null                 // Events.qml
    property bool compact: false
    property bool showSelection: true

    signal picked(date day)                  // a day was clicked

    readonly property date first: new Date(selected.getFullYear(), selected.getMonth(), 1)
    readonly property date gridStart: Dates.monday(first)
    readonly property real weekCol: compact ? 26 : 40        // the week-number column
    readonly property real headH: compact ? 22 : 26
    readonly property real cellW: (width - weekCol) / 7
    readonly property real cellH: compact ? 28 : (height - headH) / 6

    implicitHeight: headH + 6 * (compact ? 28 : 90)

    // Weekday names.
    Row {
        x: month.weekCol
        Repeater {
            model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            Text {
                required property string modelData
                required property int index
                width: month.cellW; height: month.headH
                horizontalAlignment: Text.AlignHCenter
                text: month.compact ? modelData.slice(0, 2) : modelData
                color: index > 4 ? Theme.border : Theme.muted
                font.family: Theme.font; font.pixelSize: month.compact ? 11 : 12; font.bold: true
            }
        }
    }

    Repeater {
        model: 6                             // weeks
        Item {
            id: week
            required property int index
            readonly property date monday: Dates.addDays(month.gridStart, index * 7)
            y: month.headH + index * month.cellH
            width: month.width; height: month.cellH

            Text {                           // ISO week number
                width: month.weekCol - 6; height: month.compact ? parent.height : 26
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
                text: Dates.isoWeek(week.monday)
                color: Theme.border
                font.family: Theme.font; font.pixelSize: month.compact ? 10 : 11
            }
            Repeater {
                model: 7                     // days
                Rectangle {
                    id: cell
                    required property int index
                    readonly property date day: Dates.addDays(week.monday, index)
                    readonly property bool inMonth: day.getMonth() === month.first.getMonth()
                    readonly property bool isToday: Dates.same(day, month.today)
                    readonly property bool isSelected: month.showSelection && Dates.same(day, month.selected)
                    readonly property var events: month.store ? month.store.on(day) : []
                    // How many event lines fit under the day number (full view).
                    readonly property int lines: Math.max(0, Math.floor((height - 30) / 17))

                    x: month.weekCol + index * month.cellW
                    width: month.cellW; height: month.cellH
                    color: isSelected && !month.compact ? Theme.lighterBackground : "transparent"
                    border.width: isSelected ? 2 : (month.compact ? 0 : 1)
                    border.color: isSelected ? Theme.accent : Theme.lighterBackground

                    Rectangle {              // the day number (today: filled)
                        id: number
                        x: month.compact ? (parent.width - width) / 2 : 5
                        y: month.compact ? 2 : 4
                        width: month.compact ? 24 : 26; height: month.compact ? 18 : 20
                        color: cell.isToday ? Theme.accent : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: cell.day.getDate()
                            color: cell.isToday ? Theme.background : cell.inMonth ? Theme.foreground : Theme.border
                            font.family: Theme.font; font.pixelSize: 12; font.bold: cell.isToday
                        }
                    }
                    // compact: up to three dots, one per event, in its calendar's colour
                    Row {
                        visible: month.compact
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 22
                        spacing: 2
                        Repeater {
                            model: month.compact ? cell.events.slice(0, 3) : []
                            Rectangle {
                                required property var modelData
                                width: 4; height: 4; radius: 2
                                color: month.store.colorOf(modelData)
                                opacity: cell.inMonth ? 1 : 0.4
                            }
                        }
                    }
                    // full: the first events of the day, then "+ n more"
                    Column {
                        visible: !month.compact
                        x: 4; y: 27
                        width: parent.width - 8
                        spacing: 1
                        opacity: cell.inMonth ? 1 : 0.45
                        Repeater {
                            model: month.compact ? []
                                 : cell.events.slice(0, cell.events.length > cell.lines ? Math.max(0, cell.lines - 1) : cell.lines)
                            Item {
                                required property var modelData
                                width: parent.width; height: 16
                                Rectangle { width: 3; height: 12; y: 2; color: month.store.colorOf(modelData) }
                                Text {
                                    x: 7; width: parent.width - 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    textFormat: Text.PlainText
                                    text: (modelData.start ? modelData.start + " " : "") + modelData.title
                                    elide: Text.ElideRight
                                    color: Theme.darkForeground
                                    font.family: Theme.font; font.pixelSize: 11
                                }
                            }
                        }
                        Text {
                            visible: cell.events.length > cell.lines && cell.lines > 0
                            x: 7
                            text: "+ " + (cell.events.length - Math.max(0, cell.lines - 1)) + " more"
                            color: Theme.muted
                            font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: month.picked(cell.day) }
                }
            }
        }
    }
}

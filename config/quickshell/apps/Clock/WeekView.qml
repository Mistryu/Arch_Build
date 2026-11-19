// A week: seven columns (Monday first), each listing the day's events in
// time order. A column with more events than fit scrolls (mouse wheel) and
// fades at its edges.
import QtQuick
import qs
import qs.common
import "Dates.js" as Dates

Item {
    id: week

    property date selected: new Date()
    property date today: new Date()
    property var store: null
    signal picked(date day)

    readonly property date monday: Dates.monday(selected)
    readonly property real colW: width / 7

    Repeater {
        model: 7
        Rectangle {
            id: col
            required property int index
            readonly property date day: Dates.addDays(week.monday, index)
            readonly property bool isToday: Dates.same(day, week.today)
            readonly property bool isSelected: Dates.same(day, week.selected)
            readonly property var events: week.store ? week.store.on(day) : []

            x: index * week.colW
            width: week.colW; height: week.height
            color: isSelected ? Theme.lighterBackground : "transparent"
            border.width: isSelected ? 2 : 1
            border.color: isSelected ? Theme.accent : Theme.lighterBackground

            MouseArea { anchors.fill: parent; onClicked: week.picked(col.day) }

            Rectangle {                      // "Mon 16" (today: filled)
                id: head
                x: 6; y: 8
                width: headText.implicitWidth + 12; height: 22
                color: col.isToday ? Theme.accent : "transparent"
                Text {
                    id: headText
                    anchors.centerIn: parent
                    text: Qt.formatDate(col.day, "ddd d")
                    color: col.isToday ? Theme.background : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13; font.bold: true
                }
            }
            ListView {
                id: list
                anchors { top: head.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom
                          leftMargin: 6; rightMargin: 6; bottomMargin: 6 }
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: col.events
                delegate: Rectangle {
                    required property var modelData
                    width: list.width
                    height: what.y + what.implicitHeight + 6
                    color: Theme.background
                    Rectangle { width: 3; height: parent.height; color: week.store.colorOf(modelData) }
                    Text {
                        id: when
                        x: 9; y: 5
                        text: modelData.when
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 11
                    }
                    Text {
                        id: what
                        x: 9; y: when.y + when.height + 1
                        width: parent.width - 14
                        textFormat: Text.PlainText
                        text: modelData.title
                        wrapMode: Text.Wrap
                        maximumLineCount: 3; elide: Text.ElideRight
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    MouseArea { anchors.fill: parent; onClicked: week.picked(col.day) }
                }
            }
            ScrollFade { target: list; size: 20; color: col.color.a > 0 ? col.color : Theme.darkerBackground }
            Text {
                visible: col.events.length === 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: head.y + head.height + 14
                text: "–"
                color: Theme.border
                font.family: Theme.font; font.pixelSize: 13
            }
        }
    }
}

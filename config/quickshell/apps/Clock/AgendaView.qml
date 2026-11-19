// Agenda: every event from the selected day on, as one list with a heading
// per day (the next 120 days; days without events are left out).
import QtQuick
import qs
import qs.common
import "Dates.js" as Dates

Item {
    id: agenda

    property date selected: new Date()
    property date today: new Date()
    property var store: null
    readonly property int span: 120          // days ahead
    signal picked(date day)

    // [{ day: Date } | { ev: event }]
    readonly property var rows: {
        const out = []
        if (!store) return out
        for (let i = 0; i < span; i++) {
            const d = Dates.addDays(selected, i)
            const evs = store.on(d)
            if (!evs.length) continue
            out.push({ day: d })
            for (const e of evs) out.push({ ev: e, of: d })
        }
        return out
    }

    Text {
        visible: agenda.rows.length === 0
        anchors.centerIn: parent
        text: "Nothing in the " + agenda.span + " days from " + Qt.formatDate(agenda.selected, "d MMMM")
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 14
    }
    ListView {
        id: list
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: agenda.rows
        delegate: Item {
            required property var modelData
            readonly property bool isHeader: modelData.day !== undefined
            width: list.width
            height: isHeader ? 40 : 28

            Text {                           // "Monday, 16 November  ·  tomorrow"
                visible: isHeader
                anchors.bottom: parent.bottom; anchors.bottomMargin: 5
                text: isHeader ? Qt.formatDate(modelData.day, "dddd, d MMMM") + "   ·   "
                                 + Dates.distance(agenda.today, modelData.day) : ""
                color: isHeader && Dates.same(modelData.day, agenda.today) ? Theme.accent : Theme.foreground
                font.family: Theme.font; font.pixelSize: 14; font.bold: true
            }
            Rectangle {
                visible: !isHeader
                anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: 1
                color: Theme.background
                Rectangle { width: 3; height: parent.height; color: isHeader ? "transparent" : agenda.store.colorOf(modelData.ev) }
                Text {
                    x: 12; width: 110
                    anchors.verticalCenter: parent.verticalCenter
                    text: isHeader ? "" : modelData.ev.when
                    color: Theme.muted
                    font.family: Theme.font; font.pixelSize: 12
                }
                Text {
                    x: 126; width: parent.width - x - calName.width - 24
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: isHeader ? "" : modelData.ev.title + (modelData.ev.place ? "   @ " + modelData.ev.place : "")
                    elide: Text.ElideRight
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13
                }
                Text {
                    id: calName
                    anchors.right: parent.right; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: isHeader ? "" : modelData.ev.calendar
                    color: Theme.border
                    font.family: Theme.font; font.pixelSize: 11
                }
                MouseArea { anchors.fill: parent; onClicked: agenda.picked(modelData.of) }
            }
        }
    }
    ScrollFade { target: list; color: Theme.darkerBackground }
}

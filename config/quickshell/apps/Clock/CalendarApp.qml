// The calendar app: month, week and agenda views with the events of the
// iCalendar files under ~/.local/share/calendars/ (Events.qml).
// Open: Enter / a click on a day in the card under the bar's clock, or
// `qs ipc call calendar app`.
// Keys: h / l (← →) day, j / k (↓ ↑) week, H / L (PageUp / PageDown) month,
// t today, m / w / a month / week / agenda (Tab: next view), Enter the day's
// events (j / k choose, x removes one added here, Esc back), n new event,
// r read the files again, Esc / q close.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import "Dates.js" as Dates

Scope {
    id: app

    required property var store              // Events.qml
    property date today: new Date()

    property bool open: false
    property date selected: new Date()
    readonly property var views: ["month", "week", "agenda"]
    property string view: "month"
    property bool inDay: false               // keys go to the day's events (right side)

    onSelectedChanged: if (open) store.ensure(selected)

    function show(day) {
        selected = Dates.day(day || today)
        inDay = false
        store.error = ""
        store.load(selected)                 // read the files again at every opening
        open = true
    }
    function hide() { open = false; dialog.shown = false }
    function go(days) { selected = Dates.addDays(selected, days) }
    function newEvent() { inDay = false; dialog.openFor(Dates.key(selected)) }

    // One place for keys: real key presses and the `press` IPC call.
    function handle(key) {
        if (dialog.shown) {                  // the form's own fields take the real keys
            if (key === "esc") dialog.cancel(); else if (key === "enter") dialog.submit(); else return false
            return true
        }
        if (inDay && dayPanel.events.length === 0) inDay = false     // its last event was removed
        if (inDay) {
            switch (key) {
            case "j": dayPanel.move(1); return true
            case "k": dayPanel.move(-1); return true
            case "x": dayPanel.removeSelected(); return true
            case "esc": case "h":
                if (dayPanel.confirmUid !== "") dayPanel.confirmUid = ""; else inDay = false
                return true
            case "enter": return true
            }
            inDay = false                    // any other key: back to the days, then as usual
        }
        switch (key) {
        case "h": go(-1); break
        case "l": go(1); break
        case "j": go(7); break
        case "k": go(-7); break
        case "H": selected = Dates.addMonths(selected, -1); break
        case "L": selected = Dates.addMonths(selected, 1); break
        case "t": selected = Dates.day(today); break
        case "m": view = "month"; break
        case "w": view = "week"; break
        case "a": view = "agenda"; break
        case "tab": view = views[(views.indexOf(view) + 1) % views.length]; break
        case "enter": if (dayPanel.events.length) { inDay = true; dayPanel.sel = 0 } break
        case "n": newEvent(); break
        case "r": store.reload(); break
        case "esc": case "q": hide(); break
        default: return false
        }
        return true
    }
    function keyName(event) {
        const shift = event.modifiers & Qt.ShiftModifier
        switch (event.key) {
        case Qt.Key_Left: return "h"
        case Qt.Key_Right: return "l"
        case Qt.Key_Down: return "j"
        case Qt.Key_Up: return "k"
        case Qt.Key_PageUp: case Qt.Key_BracketLeft: return "H"
        case Qt.Key_PageDown: case Qt.Key_BracketRight: return "L"
        case Qt.Key_H: return shift ? "H" : "h"
        case Qt.Key_L: return shift ? "L" : "l"
        case Qt.Key_Home: return "t"
        case Qt.Key_Tab: return "tab"
        case Qt.Key_Return: case Qt.Key_Enter: return "enter"
        case Qt.Key_Escape: return "esc"
        case Qt.Key_Delete: return "x"
        }
        return event.text.toLowerCase()
    }
    function status() {
        const evs = dayPanel.events
        return (open ? "open" : "closed") + " | " + view + " | " + Dates.key(selected) + " week " + Dates.isoWeek(selected)
             + " | " + evs.length + " events that day" + (evs.length ? ": " + evs.map(e => e.when + " " + e.title).join("; ") : "")
             + " | loaded " + store.from + ".." + store.to + ", " + store.total + " entries, " + store.calendars.length + " calendars"
             + (inDay ? " | in day, event " + (dayPanel.sel + 1) + (dayPanel.confirmUid ? " (remove?)" : "") : "")
             + (dialog.shown ? " | new-event form" + (dialog.problem ? ": " + dialog.problem : "") : "")
             + (store.error ? " | error: " + store.error : "")
    }
    // For scripts and checking: fill the form and save it.
    function addEvent(day, start, end, title, place) {
        show(Dates.fromKey(day))
        dialog.openFor(day)
        dialog.fields[0].text = title; dialog.fields[2].text = start
        dialog.fields[3].text = end; dialog.fields[4].text = place
        dialog.submit()
    }

    PanelWindow {
        visible: app.open
        color: "#99000000"                   // dims the desktop behind
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: TouchMode.panelExclusion
        WlrLayershell.layer: TouchMode.panelLayer
        WlrLayershell.namespace: "quickshell-calendar-app"
        WlrLayershell.keyboardFocus: app.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: app.hide() }
        onVisibleChanged: if (visible) card.forceActiveFocus()

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.9, 1360)
            height: Math.min(parent.height * 0.85, 860)
            color: Theme.darkerBackground
            border.width: 2
            border.color: Theme.accent
            focus: true

            MouseArea { anchors.fill: parent }       // clicks inside don't close
            Keys.onPressed: event => event.accepted = app.handle(app.keyName(event))

            // ---- Top line: month, views, keys ---------------------------------------
            Text {
                id: title
                x: 24; y: 16
                text: app.view === "week"
                    ? "Week " + Dates.isoWeek(app.selected) + "   ·   " + Qt.formatDate(Dates.monday(app.selected), "d MMM")
                      + " – " + Qt.formatDate(Dates.addDays(Dates.monday(app.selected), 6), "d MMM yyyy")
                    : Qt.formatDate(app.selected, "MMMM yyyy")
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 22; font.bold: true
            }
            Row {
                id: tabs
                anchors.left: title.right; anchors.leftMargin: 40
                anchors.verticalCenter: title.verticalCenter
                spacing: 24
                Repeater {
                    model: app.views
                    Item {
                        required property string modelData
                        width: tabText.width; height: tabText.height + 8
                        Text {
                            id: tabText
                            text: modelData[0] + " " + modelData[0].toUpperCase() + modelData.slice(1)
                            color: modelData === app.view ? Theme.foreground : Theme.muted
                            font.family: Theme.font; font.pixelSize: 14; font.bold: modelData === app.view
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width; height: 2
                            color: modelData === app.view ? Theme.accent : "transparent"
                        }
                        MouseArea { anchors.fill: parent; onClicked: app.view = modelData }
                    }
                }
            }
            Text {
                anchors.right: parent.right; anchors.rightMargin: 24
                anchors.verticalCenter: title.verticalCenter
                text: app.inDay && dayPanel.events.length ? "j k  event    x  remove    Esc  back"
                                : "h l  day    j k  week    H L  month    t  today    n  new    Enter  events    Esc  close"
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 13
            }
            Rectangle { id: rule; y: title.y + title.height + 14; width: parent.width; height: 1; color: Theme.border }

            // ---- Left: the view -----------------------------------------------------
            Item {
                id: main
                anchors { top: rule.bottom; left: parent.left; right: side.left; bottom: foot.top }
                anchors.margins: 20
                anchors.bottomMargin: 10

                MonthView {
                    anchors.fill: parent
                    visible: app.view === "month"
                    selected: app.selected; today: app.today; store: app.store
                    onPicked: day => { app.selected = day; app.inDay = false }
                }
                WeekView {
                    anchors.fill: parent
                    visible: app.view === "week"
                    selected: app.selected; today: app.today; store: app.store
                    onPicked: day => { app.selected = day; app.inDay = false }
                }
                AgendaView {
                    anchors.fill: parent
                    visible: app.view === "agenda"
                    selected: app.selected; today: app.today; store: app.store
                    onPicked: day => { app.selected = day; app.inDay = false }
                }
            }

            // ---- Right: the selected day ----------------------------------------------
            Rectangle { anchors { top: rule.bottom; bottom: parent.bottom; right: side.left; rightMargin: 0 } width: 1; color: Theme.border }
            DayPanel {
                id: dayPanel
                anchors { top: rule.bottom; right: parent.right; bottom: foot.top }
                anchors.margins: 20
                anchors.bottomMargin: 10
                width: 320
                day: app.selected; today: app.today; store: app.store
                focused: app.inDay && events.length > 0
            }
            Item { id: side; anchors { top: rule.bottom; right: parent.right; bottom: parent.bottom } width: 360 }

            // ---- Bottom line: where the events come from, problems -------------------------
            Text {
                id: foot
                anchors { left: parent.left; leftMargin: 24; right: side.left; rightMargin: 20; bottom: parent.bottom; bottomMargin: 12 }
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: app.store.error !== "" ? app.store.error
                    : !app.store.loaded ? "Reading the calendars..."
                    : app.store.calendars.length === 0
                        ? "No calendars yet: put .ics files into " + app.store.folder + "/<name>/, or press n"
                    : app.store.calendars.join(", ")
                      + (app.store.unsupported ? "   ·   " + app.store.unsupported + " repeating event(s) with an unknown rule: shown once" : "")
                      + (app.store.problems.length ? "   ·   could not read: " + app.store.problems[0] : "")
                color: app.store.error !== "" || app.store.problems.length ? Theme.yellow : Theme.muted
                font.family: Theme.font; font.pixelSize: 12
            }

            EventDialog {
                id: dialog
                store: app.store
                z: 20
                onClosed: card.forceActiveFocus()
            }
        }
    }
}

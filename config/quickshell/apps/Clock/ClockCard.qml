// Calendar card under the bar's clock: the time, today's date, the month
// (ISO week numbers, a dot on days with events) and what is coming up.
// It is the calendar app's compact view: Enter or a click on a day opens the
// full app (CalendarApp.qml: month / week / agenda, new events).
// Open / close: click the clock (`qs ipc call calendar toggle`). Closes on a
// second click, a click anywhere else, Esc or q. h / l (← →) = previous /
// next month, t = back to today, Enter / c = the full calendar.
//
// Hover: with the Quickshell bar, resting the mouse on the clock shows this
// card as a "peek" (no keys, closes when the mouse leaves; common/Peek.qml);
// scrolling over the clock then changes the month; a click pins it.
//
// Fallback without Quickshell: hovering the clock shows Waybar's own month
// calendar tooltip.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common
import "Dates.js" as Dates

Scope {
    id: cc

    property bool open: false
    property date shown: new Date()          // a day of the month the card shows
    readonly property date today: Dates.day(clock.date)

    function show() {
        if (!(open && peek.active)) { shown = today; events.load(today) }   // pinning keeps the month
        peek.pin()
        open = true
    }
    function hide() { open = false; peek.reset() }

    // Hover preview from the bar (see common/Peek.qml).
    Peek { id: peekState; cardHovered: cardHover.hovered }
    property alias peek: peekState             // read by the bar (PeekLink)
    function peekOpen(screen, owner) {
        if (open && !peek.active) return              // open normally: leave it
        if (!open) { shown = today; events.load(today) }
        peek.take(screen, owner)
        open = true
    }
    function peekClose(owner) { if (peek.active && peek.owner === owner) hide() }
    function openApp(day) { hide(); app.show(day || today) }

    function handle(key) {
        switch (key) {
        case "esc": case "q": hide(); break
        case "h": shown = Dates.addMonths(shown, -1); events.ensure(shown); break
        case "l": shown = Dates.addMonths(shown, 1); events.ensure(shown); break
        case "t": shown = today; break
        case "enter": case "c": openApp(today); break
        default: return false
        }
        return true
    }

    IpcHandler {
        target: "calendar"
        // A peek counts as "not open": the click pins it instead of closing it.
        function toggle(): void {
            if (cc.open && !cc.peek.active) cc.hide()
            else if (!cc.open && app.open) app.hide()
            else cc.show()
        }
        function open(): void { cc.show() }
        function close(): void { cc.hide(); app.hide() }
        // The full calendar app; `day` = "YYYY-MM-DD" opens it on that day.
        function app(): void { cc.openApp(cc.today) }
        function day(day: string): void { cc.openApp(Dates.fromKey(day)) }
        // New event, as the form would save it (start / end "HH:MM" or "").
        function add(day: string, start: string, end: string, title: string, place: string): void {
            cc.hide(); app.addEvent(day, start, end, title, place)
        }
        // For checking without looking, and a key as if typed (h l j k H L t m w a n x r tab enter esc).
        function status(): string {
            return cc.open ? "card open | " + Qt.formatDate(cc.shown, "MMMM yyyy") + " | next: "
                             + cc.upcoming.map(r => Dates.key(r.day) + " " + r.ev.when + " " + r.ev.title).join("; ")
                           : app.status()
        }
        function press(key: string): void { if (cc.open) cc.handle(key); else if (app.open) app.handle(key) }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Events { id: events }
    CalendarApp { id: app; store: events; today: cc.today }

    // The next events from today on (at most 4, within 30 days).
    readonly property var upcoming: {
        const out = []
        for (let i = 0; i < 30 && out.length < 4; i++) {
            const d = Dates.addDays(today, i)
            for (const e of events.on(d)) { if (out.length < 4) out.push({ day: d, ev: e }) }
        }
        return out
    }

    PanelWindow {
        visible: cc.open
        screen: cc.peek.screen                       // a peek opens on the bar's screen
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal          // below the bar
        WlrLayershell.layer: TouchMode.panelLayer
        WlrLayershell.namespace: "quickshell-calendar"
        // A peek takes no keys, and only the card takes clicks (mask).
        WlrLayershell.keyboardFocus: cc.open && !cc.peek.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: cc.peek.active ? cardRegion : null
        Region { id: cardRegion; item: card }

        MouseArea { anchors.fill: parent; onClicked: cc.hide() }     // a click elsewhere closes
        onVisibleChanged: if (visible) card.forceActiveFocus()
        Connections {                                // pinned: the keys go to the card
            target: cc.peek
            function onActiveChanged() { if (!cc.peek.active && cc.open) card.forceActiveFocus() }
        }

        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            width: 340
            height: body.height + 32
            color: Theme.background
            border.width: 1
            border.color: Theme.border
            focus: true

            MouseArea { anchors.fill: parent }       // clicks inside don't close
            HoverHandler { id: cardHover }

            Rectangle {                              // accent line on top
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 3
                color: Theme.accent
            }

            Keys.onPressed: e => {
                let key = e.text.toLowerCase()
                switch (e.key) {
                case Qt.Key_Escape: key = "esc"; break
                case Qt.Key_Left: key = "h"; break
                case Qt.Key_Right: key = "l"; break
                case Qt.Key_Return: case Qt.Key_Enter: key = "enter"; break
                }
                e.accepted = cc.handle(key)
            }

            Column {
                id: body
                x: 16; y: 18
                width: parent.width - 32
                spacing: 10

                Column {
                    spacing: 2
                    Text {
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 28; font.bold: true
                    }
                    Text {
                        // "Thursday, 12 November 2026 · week 46"
                        text: Qt.formatDate(clock.date, "dddd, d MMMM yyyy") + "  ·  week " + Dates.isoWeek(clock.date)
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 12
                    }
                }

                // ‹ November 2026 ›  (the name goes back to today's month)
                Item {
                    width: parent.width; height: 24
                    Text {
                        text: "‹"; color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 18
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: cc.handle("h") }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: Qt.formatDate(cc.shown, "MMMM yyyy")
                        color: cc.shown.getMonth() === cc.today.getMonth() && cc.shown.getFullYear() === cc.today.getFullYear()
                               ? Theme.foreground : Theme.accent
                        font.family: Theme.font; font.pixelSize: 13; font.bold: true
                        MouseArea { anchors.fill: parent; onClicked: cc.handle("t") }
                    }
                    Text {
                        anchors.right: parent.right
                        text: "›"; color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 18
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: cc.handle("l") }
                    }
                }
                MonthView {
                    width: parent.width
                    height: implicitHeight
                    compact: true
                    showSelection: false
                    selected: cc.shown; today: cc.today; store: events
                    onPicked: day => cc.openApp(day)         // a click on a day: the full calendar there
                }

                // Coming up.
                Column {
                    width: parent.width
                    spacing: 4
                    visible: cc.upcoming.length > 0
                    Rectangle { width: parent.width; height: 1; color: Theme.border }
                    Repeater {
                        model: cc.upcoming
                        Item {
                            required property var modelData
                            width: parent.width; height: 18
                            Rectangle { width: 3; height: 12; y: 3; color: events.colorOf(modelData.ev) }
                            Text {
                                x: 9; width: parent.width - 9
                                textFormat: Text.PlainText
                                text: (Dates.same(modelData.day, cc.today) ? "" : Qt.formatDate(modelData.day, "ddd d") + "  ")
                                      + (modelData.ev.start ? modelData.ev.start + "  " : "") + modelData.ev.title
                                elide: Text.ElideRight
                                color: Dates.same(modelData.day, cc.today) ? Theme.foreground : Theme.darkForeground
                                font.family: Theme.font; font.pixelSize: 12
                            }
                        }
                    }
                }
                Text {
                    text: "h l  month    t  today    Enter  calendar"
                    color: Theme.border
                    font.family: Theme.font; font.pixelSize: 11
                }
            }
        }
    }
}

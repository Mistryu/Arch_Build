// The card under the bar's clock, with two tabs: Media (what plays, Spotify;
// apps/Media/MediaPage.qml) and Calendar (CalendarPage.qml). Media comes first,
// but Calendar when no player exists.
// The calendar tab is the calendar app's compact view: Enter or a click on a
// day opens the full app (CalendarApp.qml: month / week / agenda, new events).
// Open / close: click the clock (`qs ipc call calendar toggle`), or SUPER+M
// for the media tab (`qs ipc call media toggle`). Closes on a second click, a
// click anywhere else, Esc or q. Tab = the other tab. Calendar: h / l (← →) =
// month, t = today, Enter / c = the full calendar. Media: docs/shortcuts.md.
//
// Hover: with the Quickshell bar, resting the mouse on the clock shows this
// card as a "peek" (no keys, closes when the mouse leaves; common/Peek.qml);
// scrolling over the clock then changes the month, or the volume of what
// plays; a click pins it.
//
// Fallback without Quickshell: hovering the clock shows Waybar's own month
// calendar tooltip; the media keys work everywhere (playerctl).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common
import "../Media"
import "Dates.js" as Dates

Scope {
    id: cc

    property bool open: false
    property date shown: new Date()          // a day of the month the card shows
    readonly property alias now: clock.date
    readonly property alias store: events
    readonly property date today: Dates.day(clock.date)
    property string tab: "calendar"           // media | calendar
    readonly property var tabs: [{ id: "media", icon: "󰎆", name: "Media", source: "../Media/MediaPage.qml" },
                                 { id: "calendar", icon: "󰃭", name: "Calendar", source: "CalendarPage.qml" }]
    signal takeKeys()                         // after typing in a field: keys to the card again

    // `which`: a tab, or nothing = the one shown (pinning a peek), else the first that has something.
    function show(which) {
        if (!open) begin()
        if (which) tab = which
        peek.pin()
        open = true
    }
    function begin() {
        Players.hold("card")                  // what is shown stays, see common/Players.qml
        shown = today; events.load(today)
        tab = Players.list.length ? "media" : "calendar"
    }
    function hide() { open = false; peek.reset(); Players.release("card") }
    function pin() { if (open && peek.active) peek.pin() }

    // Hover preview from the bar (see common/Peek.qml).
    Peek { id: peekState; cardHovered: cardHover.hovered || (view.item !== null && view.item.busy) }
    property alias peek: peekState             // read by the bar (PeekLink)
    function peekOpen(screen, owner) {
        if (open && !peek.active) return              // open normally: leave it
        if (!open) begin()
        peek.take(screen, owner)
        open = true
    }
    function peekClose(owner) { if (peek.active && peek.owner === owner) hide() }
    function openApp(day) { hide(); app.show(day || today) }

    // The wheel over the bar's clock while the card is open.
    function wheel(steps) {
        if (tab === "calendar") handle(steps > 0 ? "l" : "h")
        else if (view.item) view.item.wheel(steps)
    }
    function handle(key) {
        if (key === "tab") { tab = tab === "media" ? "calendar" : "media"; return true }
        if (tab === "media" && view.item && view.item.handle(key)) return true
        if (key === "esc" || key === "q") { hide(); return true }
        if (tab === "media") return false
        switch (key) {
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
        function open(): void { cc.show("calendar") }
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
            return cc.open && cc.tab === "media" ? "card open | media"
                 : cc.open ? "card open | " + Qt.formatDate(cc.shown, "MMMM yyyy") + " | next: "
                             + cc.upcoming.map(r => Dates.key(r.day) + " " + r.ev.when + " " + r.ev.title).join("; ")
                           : app.status()
        }
        // Always the calendar: these letters mean something else in the media tab.
        function press(key: string): void { if (cc.open) { cc.tab = "calendar"; cc.handle(key) } else if (app.open) app.handle(key) }
    }

    IpcHandler {
        target: "media"
        function toggle(): void { if (cc.open && !cc.peek.active && cc.tab === "media") cc.hide(); else cc.show("media") }
        function open(): void { cc.show("media") }
        function close(): void { cc.hide() }
        // For checking without looking, and a key as if typed (space n p , . - + m s r f a o e j k i back 1 2 3 u c tab enter esc).
        function status(): string {
            return JSON.stringify(Object.assign({ open: cc.open, peek: cc.peek.active, tab: cc.tab, helper: spotifyData.running,
                width: Math.round(card.width), height: Math.round(card.height), loggingIn: spotifyData.loggingIn },
                cc.open && cc.tab === "media" && view.item ? view.item.status() : {}))
        }
        function press(key: string): void { if (cc.open) cc.handle(key === "space" ? " " : key) }
    }
    Spotify {                                         // here, not in the page: a login goes on while the card is closed
        id: spotifyData
        active: cc.open && cc.tab === "media"
        track: {
            const p = Players.list.find(q => Players.isSpotify(q))
            const find = v => /^(?:\/com\/spotify\/|spotify:|https:\/\/open\.spotify\.com\/)(track|episode)[\/:]([A-Za-z0-9]{10,40})$/.exec(String(v ?? ""))
            const m = p ? find(p.metadata["mpris:trackid"]) ?? find(p.metadata["xesam:url"]) : null
            return m ? "spotify:" + m[1] + ":" + m[2] : ""
        }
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
        Connections { target: cc; function onTakeKeys() { card.forceActiveFocus() } }
        Connections {                                // pinned: the keys go to the card
            target: cc.peek
            function onActiveChanged() { if (!cc.peek.active && cc.open) card.forceActiveFocus() }
        }

        Rectangle {
            id: card
            // The player or calendar stays under the clock; Spotify's lists open
            // beside it, to the right (moved left as far as the screen needs it).
            readonly property real main: Math.min(480, parent.width - 16)
            readonly property real beside: Math.min(440, parent.width - 16 - main)
            readonly property bool wide: cc.tab === "media" && view.item !== null && view.item.lists === true && beside >= 340
            x: Math.max(8, Math.min((parent.width - main) / 2, parent.width - 8 - width))
            y: 8
            width: main + (wide ? beside : 0)
            Behavior on width { enabled: cc.open; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            readonly property real most: parent.height - 16
            readonly property real foot: hints.height + 22
            height: Math.min(most, Math.max(wide ? 400 : 0, body.y + (view.item ? view.item.implicitHeight : 300) + foot + 4))
            Behavior on height { enabled: cc.open; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            color: Theme.background
            border.width: 1
            border.color: Theme.border
            focus: true
            clip: true

            opacity: cc.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }

            MouseArea { anchors.fill: parent }       // clicks inside don't close
            HoverHandler { id: cardHover }

            Rectangle {                              // the cover's colour, fading out before the lists
                x: 1; y: tabs.height + 1
                width: card.main - 2; height: Math.min(320, parent.height - y - 1)
                visible: cc.tab === "media" && view.item !== null
                gradient: Gradient {
                    GradientStop { position: 0; color: view.item && view.item.tint ? view.item.tint : Theme.background }
                    GradientStop { position: 1; color: Theme.background }
                }
            }

            Keys.onPressed: e => {
                let key = e.text === "G" || e.text === "P" ? e.text : e.text.toLowerCase()
                switch (e.key) {
                case Qt.Key_Escape: key = "esc"; break
                case Qt.Key_Left: key = "h"; break
                case Qt.Key_Right: key = "l"; break
                case Qt.Key_Down: key = "j"; break
                case Qt.Key_Up: key = "k"; break
                case Qt.Key_Home: key = "g"; break
                case Qt.Key_End: key = "G"; break
                case Qt.Key_Tab: case Qt.Key_Backtab: key = "tab"; break
                case Qt.Key_Backspace: key = "back"; break
                case Qt.Key_Return: case Qt.Key_Enter: key = "enter"; break
                }
                e.accepted = cc.handle(key)
            }

            // ---- The tabs ----
            Row {
                id: tabs
                width: card.main; height: TouchMode.on ? 48 : 40
                Repeater {
                    model: cc.tabs
                    Item {
                        id: tab
                        required property var modelData
                        readonly property bool on: cc.tab === modelData.id
                        width: tabs.width / cc.tabs.length; height: tabs.height
                        Rectangle { anchors.fill: parent; anchors.margins: 1; color: Theme.lighterBackground; visible: tabHover.hovered && !tab.on }
                        Text {
                            anchors.centerIn: parent
                            text: tab.modelData.icon + "  " + tab.modelData.name
                            color: tab.on ? Theme.foreground : Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 13; font.bold: tab.on
                        }
                        HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: { cc.tab = tab.modelData.id; card.forceActiveFocus() } }
                    }
                }
            }
            Rectangle { y: tabs.height; width: card.main; height: 1; color: Theme.border }
            Rectangle { x: card.main; width: 1; height: parent.height; color: Theme.border; visible: card.width > card.main }
            Item { id: slot; x: card.main; width: card.beside; height: card.height }      // filled by MediaPage
            Rectangle {                              // slides below the chosen tab
                y: tabs.height - 2
                width: tabs.width / cc.tabs.length; height: 3
                x: Math.max(0, cc.tabs.findIndex(t => t.id === cc.tab)) * width
                color: cc.tab === "media" && view.item && view.item.accent ? view.item.accent : Theme.accent
                Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }

            Flickable {                              // scrolls only on a screen too small for the page
                id: body
                x: 20; y: tabs.height + 16
                width: card.main - 40
                height: card.height - y - card.foot
                contentHeight: view.height
                interactive: contentHeight > height + 1
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                Loader {
                    id: view
                    width: parent.width
                    active: cc.open
                    Component.onCompleted: load()
                    onActiveChanged: load()
                    function load() {
                        const t = cc.tabs.find(x => x.id === cc.tab)
                        if (!active) return
                        body.contentY = 0
                        setSource(t.source, t.id === "media" ? { host: cc, spotify: spotifyData, room: Qt.binding(() => card.most - body.y - card.foot - 4),
                                                           sideSlot: Qt.binding(() => card.beside >= 340 ? slot : null) } : { cc: cc })
                    }
                    Connections { target: cc; function onTabChanged() { view.load() } }
                }
            }

            Text {
                id: hints
                x: 20; width: card.main - 40
                anchors { bottom: parent.bottom; bottomMargin: 11 }
                elide: Text.ElideRight
                text: cc.peek.active ? "Click the clock to keep this open" : view.item ? view.item.keys : ""
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 11
            }
        }
    }
}

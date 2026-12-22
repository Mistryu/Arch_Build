// Weather forecast: a card under the bar's centre. Now, the next 12 hours,
// the next 7 days.
// Open / close: click the weather in the bar (`weather window` ->
// `qs ipc call weather toggle`). Closes on a second click, a click anywhere
// else, Esc or q. r = fetch again now.
//
// Snappy: the data is fetched in the background (`weather data`, at start and
// every 30 minutes) and kept here, so opening never waits for the network.
// If it is older than 10 minutes when the card opens, it is refreshed
// behind the scenes. The data and the icon / text of every weather code come
// from modules/weather/weather (one source for bar, card and terminal).
//
// Hover: with the Quickshell bar, resting the mouse on the weather shows this
// card as a "peek" (no keys, closes when the mouse leaves; common/Peek.qml);
// a click pins it.
//
// Fallback without Quickshell: hovering the weather in the bar shows the
// whole forecast in Waybar's tooltip.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common

Scope {
    id: wx

    property bool open: false
    property var d: null                  // the last `weather data` answer
    property real fetchedAt: 0            // ms; 0 = never

    function show() {
        peek.pin()                        // a click on a peek keeps it open, with keys
        open = true
        if (Date.now() - fetchedAt > 10 * 60 * 1000) refresh()
    }
    function hide() { open = false; peek.reset() }
    function refresh() { if (!fetch.running) fetch.running = true }

    // Hover preview from the bar (see common/Peek.qml).
    Peek { id: peekState; cardHovered: cardHover.hovered }
    property alias peek: peekState             // read by the bar (PeekLink)
    function peekOpen(screen, owner) {
        if (open && !peek.active) return              // open normally: leave it
        peek.take(screen, owner)
        open = true
        if (Date.now() - fetchedAt > 10 * 60 * 1000) refresh()
    }
    function peekClose(owner) { if (peek.active && peek.owner === owner) hide() }

    IpcHandler {
        target: "weather"
        // A peek counts as "not open": the click pins it instead of closing it.
        function toggle(): void { if (wx.open && !peek.active) wx.hide(); else wx.show() }
        function open(): void { wx.show() }
        function close(): void { wx.hide() }
        function refresh(): void { wx.refresh() }
    }

    Process {
        id: fetch
        command: [Quickshell.env("HOME") + "/.local/bin/weather", "data"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { wx.d = JSON.parse(text); wx.fetchedAt = Date.now() }
                catch (e) { wx.d = { error: "Weather unavailable (bad answer)" } }
            }
        }
    }
    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: wx.refresh() }

    // Weather colour names (from the script) -> theme colours.
    function tint(name) {
        return { sun: Theme.yellow, moon: Theme.foreground, cloud: Theme.darkForeground,
                 fog: Theme.muted, drizzle: Theme.cyan, rain: Theme.blue, heavy: Theme.blue,
                 snow: Theme.foreground, ice: Theme.cyan, storm: Theme.magenta }[name] ?? Theme.foreground
    }

    PanelWindow {
        visible: wx.open
        screen: peek.screen                          // a peek opens on the bar's screen
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal          // below the bar
        WlrLayershell.layer: TouchMode.panelLayer
        WlrLayershell.namespace: "quickshell-weather"
        // A peek takes no keys, and only the card takes clicks (mask).
        WlrLayershell.keyboardFocus: wx.open && !peek.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: peek.active ? cardRegion : null
        Region { id: cardRegion; item: card }
        Connections {                                // pinned: the keys go to the card
            target: peek
            function onActiveChanged() { if (!peek.active && wx.open) card.forceActiveFocus() }
        }

        MouseArea { anchors.fill: parent; onClicked: wx.hide() }     // a click elsewhere closes

        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            width: body.width + 36
            height: body.height + 32
            color: Theme.background
            border.width: 1
            border.color: Theme.border
            focus: true

            MouseArea { anchors.fill: parent }       // clicks inside don't close
            HoverHandler { id: cardHover }

            Rectangle {                              // accent line on top, like the quick panel
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 3
                color: Theme.accent
            }

            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape || e.key === Qt.Key_Q) wx.hide()
                else if (e.key === Qt.Key_R) wx.refresh()
                else return
                e.accepted = true
            }

            Column {
                id: body
                x: 18; y: 18
                spacing: 14

                // Not loaded yet, or an error from the script.
                Text {
                    visible: !wx.d || !!wx.d.error
                    width: 360
                    wrapMode: Text.Wrap
                    text: !wx.d ? "Loading the weather…" : (wx.d.error ?? "")
                    color: Theme.muted
                    font.family: Theme.font; font.pixelSize: 13
                }

                // ---- Now ---- (right: the city; as wide as the lists below)
                Item {
                    visible: !!(wx.d && wx.d.now)
                    width: 600
                    height: nowRow.height
                    Text {
                        // Level with the description, in the space it leaves free.
                        y: nowText.y
                        anchors.right: parent.right
                        width: parent.width - nowText.x - nowTitle.width - 16
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: wx.d?.city ?? ""
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 15; font.bold: true
                    }
                    Row {
                        id: nowRow
                        spacing: 16
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: wx.d?.now?.icon ?? ""
                            color: wx.tint(wx.d?.now?.colour)
                            font.family: Theme.font; font.pixelSize: 54
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (wx.d?.now?.temp ?? "") + "C"
                            color: Theme.foreground
                            font.family: Theme.font; font.pixelSize: 40; font.bold: true
                        }
                        Column {
                            id: nowText
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            readonly property var n: wx.d?.now ?? {}
                            Text {
                                id: nowTitle
                                text: parent.n.text ?? ""
                                color: Theme.foreground
                                font.family: Theme.font; font.pixelSize: 15; font.bold: true
                            }
                            Small { text: "Feels like " + parent.n.feels + "C" }
                            Small { text: "Today: low " + parent.n.min + ", high " + parent.n.max }
                            Small { text: " " + parent.n.wind + " km/h " + parent.n.dir + ", gusts " + parent.n.gusts
                                          + "    " + parent.n.humidity + "%    " + parent.n.rain }
                            Small { text: " " + parent.n.sunrise + "    " + parent.n.sunset }
                        }
                    }
                }

                // ---- Next 12 hours: one column per hour ----
                Column {
                    visible: !!(wx.d && wx.d.hours)
                    spacing: 6
                    Heading { text: "Next 12 hours" }
                    Row {
                        Repeater {
                            model: wx.d?.hours ?? []
                            Column {
                                required property var modelData
                                width: 50
                                spacing: 3
                                Cell { text: modelData.time; color: Theme.muted }
                                Cell { text: modelData.icon; color: wx.tint(modelData.colour); font.pixelSize: 20 }
                                Cell { text: modelData.temp; font.bold: true }
                                Cell { text: modelData.chance; color: Theme.blue }
                                Cell { text: modelData.mm.replace(" ", ""); color: Theme.muted; font.pixelSize: 10 }
                            }
                        }
                    }
                }

                // ---- Next 7 days: one line per day ----
                Column {
                    visible: !!(wx.d && wx.d.days)
                    spacing: 5
                    Heading { text: "Next 7 days" }
                    Repeater {
                        model: wx.d?.days ?? []
                        Row {
                            required property var modelData
                            spacing: 0
                            Line { width: 96;  text: modelData.name }
                            Line { width: 30;  text: modelData.icon; color: wx.tint(modelData.colour); font.pixelSize: 16 }
                            Line { width: 170; text: modelData.text; elide: Text.ElideRight }
                            Line { width: 44;  text: modelData.min; color: Theme.muted; horizontalAlignment: Text.AlignRight }
                            Line { width: 44;  text: modelData.max; font.bold: true; horizontalAlignment: Text.AlignRight }
                            Line { width: 56;  text: modelData.chance; color: Theme.blue; horizontalAlignment: Text.AlignRight }
                            Line { width: 66;  text: modelData.mm; color: Theme.muted; horizontalAlignment: Text.AlignRight }
                            Line { width: 92;  text: modelData.wind + " km/h"; color: Theme.muted; horizontalAlignment: Text.AlignRight }
                        }
                    }
                }
            }
        }
    }

    component Heading: Text {
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 11; font.bold: true
        font.capitalization: Font.AllUppercase
    }
    component Small: Text {
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 12
    }
    component Cell: Text {
        width: 50
        horizontalAlignment: Text.AlignHCenter
        color: Theme.foreground
        font.family: Theme.font; font.pixelSize: 12
    }
    component Line: Text {
        height: 22
        verticalAlignment: Text.AlignVCenter
        color: Theme.foreground
        font.family: Theme.font; font.pixelSize: 13
    }
}

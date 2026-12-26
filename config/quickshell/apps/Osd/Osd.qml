// The small popup at the right edge of the screen after a volume, microphone,
// audio output, brightness or keyboard light key. It only SHOWS: the script
// modules/media-keys/media changes the values and then calls, once per key press,
//   qs ipc call -- osd show <kind> <value> <muted> <text> <stamp>   -> "ok"
//     kind    volume | brightness | kbd (icon, bar, number) or
//             mic | output (icon, short text)
//     value   whole percent ("" for mic and output); volume may be over 100
//     muted   yes | no
//     text    the output's name, else ""
//     stamp   microseconds, taken just before the value was read
// Nobody else calls it, so sliders (quick panel, settings, media card) and the
// login never make it appear.
//
// It takes no keys and no clicks, also not to drag the bar: it is there for
// 1.5 s after a key press, and must never catch a click meant for what is
// below it (a scroll bar, a video's controls). The quick panel has sliders.
// It lies above fullscreen windows and ignores do-not-disturb: it answers a
// key press, it is not news.
//
// Fallback without Quickshell: the script sends the old notification.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: osd

    property bool shown: false
    property string kind: "volume"
    property int value: 0
    property bool muted: false
    property string text: ""
    property real stamp: 0
    property var screen: null
    property bool lost: false                   // the window's screen was unplugged
    property int count: 0                       // calls shown, for `status`

    readonly property bool bar: kind === "volume" || kind === "brightness" || kind === "kbd"
    readonly property int top: kind === "volume" ? 150 : 100      // the value of a full bar
    readonly property bool loud: kind === "volume" && value > 100 && !muted
    readonly property string icon: {
        switch (kind) {
        case "volume":     return muted ? "󰝟" : value < 34 ? "󰕿" : value < 67 ? "󰖀" : "󰕾"    // as in the bar
        case "mic":        return muted ? "󰍭" : "󰍬"
        case "output":     return "󰓃"
        case "brightness": return value < 34 ? "󰃞" : value < 67 ? "󰃟" : "󰃠"
        default:           return "󰌌"
        }
    }
    readonly property string label: kind === "mic" ? (muted ? "Microphone muted" : "Microphone on")
        : kind === "output" ? text
        : muted ? "muted" : kind === "kbd" && value === 0 ? "off" : value + " %"

    function show(k, v, m, t, s) {
        const withBar = ["volume", "brightness", "kbd"].includes(k)
        if (!withBar && k !== "mic" && k !== "output") return "bad kind"
        if (withBar ? !/^\d{1,3}$/.test(v) : v !== "") return "bad value"
        if (m !== "yes" && m !== "no") return "bad muted"
        if (!/^\d{1,16}$/.test(s)) return "bad stamp"
        const name = t.replace(/[\x00-\x1f\x7f]/g, " ").trim().slice(0, 120)
        if (k === "output" && !name) return "bad text"
        // While a key is held several scripts run at once, and the one with the
        // older value may be the last to arrive. Only while the popup is there, and
        // not if much older: then the clock was set back.
        const at = Number(s)
        if (shown && at < stamp && stamp - at < 2e6) return "ok"
        stamp = at
        // A visible popup moves along when another screen got the focus.
        const mon = Hyprland.focusedMonitor
        const now = mon ? Quickshell.screens.find(q => q.name === mon.name) ?? null : null
        if (now !== screen) screen = now
        lost = false
        kind = k; value = withBar ? parseInt(v) : 0; muted = m === "yes"; text = name
        count++
        shown = true                            // last: the bar must not grow from the old value
        away.restart()
        return "ok"
    }

    Timer { id: away; interval: 1500; onTriggered: osd.shown = false }

    IpcHandler {
        target: "osd"
        function show(kind: string, value: string, muted: string, text: string, stamp: string): string {
            return osd.show(kind, value, muted, text, stamp)
        }
        function close(): void { away.stop(); osd.shown = false }
        // For checking without looking.
        function status(): string {
            return JSON.stringify({ open: osd.shown, window: win.visible, screen: win.screen ? win.screen.name : "",
                kind: osd.kind, value: osd.value, muted: osd.muted, label: osd.label, count: osd.count,
                width: Math.round(card.width), height: Math.round(card.height) })
        }
    }

    PanelWindow {
        id: win
        screen: osd.screen
        visible: !osd.lost && (osd.shown || card.opacity > 0)
        // Unplugging its screen closes the window behind the binding's back; it
        // would stay closed while presses go on. `lost` lets the next one open it.
        onVisibleChanged: if (!visible && osd.shown) osd.lost = true
        color: "transparent"
        anchors.right: true                      // one edge only: the middle of it
        // Always the same size, only the card inside changes: resizing a
        // window for every step would flicker.
        implicitWidth: 300; implicitHeight: 240
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}                          // clicks go through
        WlrLayershell.layer: WlrLayer.Overlay    // above fullscreen windows
        WlrLayershell.namespace: "quickshell-osd"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            id: card
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            anchors.rightMargin: osd.shown ? 16 : 0
            width: osd.bar ? 64 : Math.min(260, words.implicitWidth + 64)
            height: osd.bar ? 216 : Math.max(56, words.height + 28)
            color: Theme.background
            border { width: 1; color: Theme.border }
            clip: true

            opacity: osd.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on anchors.rightMargin { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            // ---- Volume, brightness, keyboard light ----
            Item {
                anchors.fill: parent
                visible: osd.bar
                Text {
                    anchors { top: parent.top; topMargin: 14; horizontalCenter: parent.horizontalCenter }
                    text: osd.icon
                    color: osd.muted ? Theme.red : osd.loud ? Theme.orange : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 22
                }
                Rectangle {
                    id: track
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 52; bottom: parent.bottom; bottomMargin: 42 }
                    width: 8
                    color: Theme.lighterBackground
                    // 0..1 of the track; the part over 100 % in the warning colour.
                    property real level: Math.min(1, osd.value / osd.top)
                    readonly property real normal: 100 / osd.top
                    Behavior on level { enabled: osd.shown; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width; height: parent.height * Math.min(track.level, track.normal)
                        color: osd.muted ? Theme.muted : Theme.accent
                    }
                    Rectangle {
                        y: parent.height * (1 - track.level)
                        width: parent.width; height: parent.height * Math.max(0, track.level - track.normal)
                        color: osd.muted ? Theme.muted : Theme.orange
                    }
                    Rectangle {                  // the 100 % line of the volume, in a gap: both
                        visible: osd.top > 100   // colours of the bar can be the same in a theme
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.round(parent.height * (1 - track.normal)) - 2
                        width: parent.width; height: 5
                        color: card.color
                        Rectangle { anchors.centerIn: parent; width: 20; height: 1; color: Theme.darkForeground }
                    }
                }
                Text {
                    anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter }
                    text: osd.label
                    textFormat: Text.PlainText
                    color: Theme.foreground      // only the icon is coloured: red words are weak in some themes
                    font.family: Theme.font; font.pixelSize: 13
                }
            }

            // ---- Microphone, output ----
            Item {
                anchors.fill: parent
                visible: !osd.bar
                Text {
                    id: sign
                    anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    width: 26
                    text: osd.icon
                    color: osd.muted ? Theme.red : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 22
                }
                Text {
                    id: words
                    anchors { left: sign.right; leftMargin: 6; verticalCenter: parent.verticalCenter }
                    width: Math.min(implicitWidth, 196)
                    text: osd.bar ? "" : osd.label
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13
                }
            }
        }
    }
}

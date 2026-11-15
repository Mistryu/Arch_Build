// Calendar card under the bar's clock: today's date and the month view.
// Open / close: click the clock (`qs ipc call calendar toggle`). Closes on a
// second click, a click anywhere else, Esc or q. h / l (← →) = previous /
// next month, t = back to today. A fuller calendar app comes later.
//
// Fallback without Quickshell: hovering the clock shows Waybar's own month
// calendar tooltip.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.apps.QuickPanel        // Calendar.qml (the quick panel uses the same month view)

Scope {
    id: cc

    property bool open: false
    function show() { cal.offset = 0; open = true }
    function hide() { open = false }

    IpcHandler {
        target: "calendar"
        function toggle(): void { if (cc.open) cc.hide(); else cc.show() }
        function open(): void { cc.show() }
        function close(): void { cc.hide() }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    PanelWindow {
        visible: cc.open
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal          // below the bar
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-calendar"
        WlrLayershell.keyboardFocus: cc.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: cc.hide() }     // a click elsewhere closes

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            width: 320
            height: body.height + 32
            color: Theme.background
            border.width: 1
            border.color: Theme.border
            focus: true

            MouseArea { anchors.fill: parent }       // clicks inside don't close

            Rectangle {                              // accent line on top
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 3
                color: Theme.accent
            }

            Keys.onPressed: e => {
                switch (e.key) {
                case Qt.Key_Escape: case Qt.Key_Q: cc.hide(); break
                case Qt.Key_H: case Qt.Key_Left:  cal.offset--; break
                case Qt.Key_L: case Qt.Key_Right: cal.offset++; break
                case Qt.Key_T: cal.offset = 0; break
                default: return
                }
                e.accepted = true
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
                        text: Qt.formatDate(clock.date, "dddd, d MMMM yyyy") + "  ·  week " + cc.isoWeek(clock.date)
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 12
                    }
                }
                Calendar {
                    id: cal
                    width: parent.width
                    today: clock.date
                }
            }
        }
    }

    // ISO 8601 week number (weeks start on Monday; week 1 holds the first Thursday).
    function isoWeek(date) {
        const d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
        d.setUTCDate(d.getUTCDate() + 4 - (d.getUTCDay() || 7))
        const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1))
        return Math.ceil(((d - yearStart) / 86400000 + 1) / 7)
    }
}

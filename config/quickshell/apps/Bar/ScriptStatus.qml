// One bar item fed by a script that prints Waybar's JSON, one line:
//   {"text": "...", "class": "...", "tooltip": "...", "alt": "..."}
// The same scripts Waybar's custom modules run (stay-awake, night-light,
// modectl, sysup, privacy), so both bars always show the same thing.
// It runs when the bar appears, every `interval` seconds, and on refresh()
// (`qs ipc call bar refresh <item>`, which the scripts call after a change,
// next to the signal they send Waybar). Empty output = the item hides.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: st

    required property var command
    property int interval: 60                 // seconds, like Waybar's "interval"
    property bool running: false              // only while the bar is shown

    property string text: ""
    property string cls: ""                   // Waybar's "class": colours the item
    property string tooltip: ""
    property string alt: ""

    property bool again: false                // asked again while still running
    function refresh() {
        if (!running) return
        if (proc.running) again = true
        else proc.running = true
    }

    Process {
        id: proc
        command: st.command
        stdout: StdioCollector { onStreamFinished: st.take(text) }
        onExited: if (st.again) { st.again = false; Qt.callLater(st.refresh) }
    }
    function take(out) {
        const line = out.trim().split("\n").pop()
        if (!line) { text = ""; cls = ""; tooltip = ""; alt = ""; return }
        try {
            const j = JSON.parse(line)
            text = j.text ?? ""; cls = j["class"] ?? ""; tooltip = j.tooltip ?? ""; alt = j.alt ?? ""
        } catch (e) {
            text = line; cls = ""; tooltip = ""; alt = ""      // plain text: shown as it is
        }
    }

    Timer {
        interval: st.interval * 1000
        running: st.running
        repeat: true
        triggeredOnStart: true
        onTriggered: st.refresh()
    }
}

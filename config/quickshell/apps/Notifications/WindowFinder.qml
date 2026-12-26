// Goes to the window of the app that sent a notification. It is looked for by
// the app's desktop entry / name (= window class) and by the process that sent it.
import QtQuick
import Quickshell
import Quickshell.Io

Process {
    id: finder

    property var names: []
    property int pid: 0
    property var done: null

    // `pid` or `sender` (a bus address like ":1.42"): whichever is known.
    // done(true) = found and focused, done(false) = there is no such window.
    function find(names, pid, sender, done) {
        if (running) return
        finder.names = names; finder.pid = pid; finder.done = done
        command = ["sh", "-c",
            // line 1: "u <pid>" of the sender (empty when it has left the bus); then the windows
            "[ -n \"$1\" ] && busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus "
            + "GetConnectionUnixProcessID s \"$1\" 2>/dev/null || echo; hyprctl clients -j", "sh", sender || ""]
        running = true
    }
    function windowFor(pid, clients) {
        // "org.mozilla.firefox" also matches the class "firefox"
        const all = names.concat(names.map(n => (n || "").split(".").pop())).filter(n => n).map(n => n.toLowerCase())
        const hits = clients.filter(c => c.mapped && ((pid > 0 && c.pid === pid)
            || all.includes((c.class || "").toLowerCase()) || all.includes((c.initialClass || "").toLowerCase())))
        // several windows: the one used last
        hits.sort((a, b) => a.focusHistoryID - b.focusHistoryID)
        return hits[0] || null
    }
    stdout: StdioCollector {
        onStreamFinished: {
            let win = null
            try {
                const nl = text.indexOf("\n")
                win = finder.windowFor(finder.pid || parseInt(text.slice(0, nl).replace(/^u\s+/, "")) || 0, JSON.parse(text.slice(nl + 1)))
            } catch (e) {}
            // A moment later: a closing panel hands the keyboard back to the
            // window used before, which would undo this.
            if (win) Quickshell.execDetached(["sh", "-c", "sleep 0.3; exec hyprctl dispatch \"$1\"", "sh",
                "hl.dsp.focus({ window = \"address:" + win.address + "\" })"])
            const cb = finder.done
            finder.done = null
            if (cb) cb(win !== null)
        }
    }
}

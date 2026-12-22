// Read-only mirror of the notifications swaync is holding, for the quick panel.
//
// swaync stays the one notification daemon. This only *listens* on the
// session bus with `busctl --user monitor` (no root needed: it is your own
// bus) and remembers the notifications in memory: nothing is written to disk.
//   - Notify call        -> a new notification (app, summary, body, time)
//   - its method return  -> the id swaync gave it (needed to dismiss it)
//   - NotificationClosed -> dismissed in swaync, or by us: drop it
// `swaync-client -s` streams the count; when it reaches 0 (Clear all in
// swaync) the list is emptied too. Notifications sent before Quickshell
// started are not known here: swaync has no D-Bus call that lists what it
// holds (only the count), so those stay in swaync's own list (bell).
// The list survives config reloads, not a restart of Quickshell.
//
// "Open" a notification (`open()`): swaync offers no way to run the action of
// one chosen notification from outside (its only call, LatestInvokeAction,
// presses a *button* of the newest *popup*; the ActionInvoked signal can only
// come from the daemon itself). So the next best thing is done here: focus the
// window of the app that sent it, then dismiss it, as swaync does after an
// action. No window found: the caller opens swaync's centre instead.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: w

    // newest first: { id, app, summary, body, time, entry, sender }.
    property var items: []
    // Kept across Quickshell config reloads (still only in memory) as JSON
    // text: live JavaScript objects cannot move to the reloaded engine.
    PersistentProperties {
        id: keep
        reloadableId: "quickpanel-notes"
        property string json: "[]"
        property bool ready: false
        onLoaded: {                      // the old list is back (or this is the first start)
            let old = []
            try { old = JSON.parse(json).map(x => Object.assign(x, { time: new Date(x.time) })) } catch (e) {}
            ready = true
            w.items = w.items.concat(old)
        }
    }
    onItemsChanged: if (keep.ready) keep.json = JSON.stringify(items)
    property int count: 0           // what swaync holds
    property bool dnd: false
    readonly property int max: 30

    property var pending: ({})      // "sender/cookie" -> item waiting for its id

    function dismiss(it) {
        if (it.id > 0)
            Quickshell.execDetached(["busctl", "--user", "call", "org.freedesktop.Notifications",
                "/org/freedesktop/Notifications", "org.freedesktop.Notifications",
                "CloseNotification", "u", String(it.id)])
        items = items.filter(x => x !== it)
    }
    // Focus the sender's window, then dismiss the notification. `done(found)`
    // is called with false when no window was found (nothing is dismissed).
    // The window is looked for by the app's desktop entry / name (= window
    // class) and by the process id behind the sender's bus connection.
    function open(it, done) {
        if (finder.running) return
        finder.note = it
        finder.done = done
        finder.command = ["sh", "-c",
            // line 1: "u <pid>" of the sender (empty when it has left the bus); then the windows
            "busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus "
            + "GetConnectionUnixProcessID s \"$1\" 2>/dev/null || echo; hyprctl clients -j",
            "sh", it.sender || ""]
        finder.running = true
    }
    function windowFor(it, pid, clients) {
        // "org.mozilla.firefox" also matches the class "firefox"
        const names = [it.entry, (it.entry || "").split(".").pop(), it.app]
            .filter(x => x).map(x => x.toLowerCase())
        const hits = clients.filter(c => c.mapped && (
            (pid > 0 && c.pid === pid)
            || names.includes((c.class || "").toLowerCase())
            || names.includes((c.initialClass || "").toLowerCase())))
        // several windows: the one used last
        hits.sort((a, b) => a.focusHistoryID - b.focusHistoryID)
        return hits[0] || null
    }
    Process {
        id: finder
        property var note: null
        property var done: null
        stdout: StdioCollector {
            onStreamFinished: {
                let win = null
                try {
                    const nl = text.indexOf("\n")
                    const pid = parseInt(text.slice(0, nl).replace(/^u\s+/, "")) || 0
                    win = w.windowFor(finder.note, pid, JSON.parse(text.slice(nl + 1)))
                } catch (e) {}
                if (win) {
                    // A moment later: the closing panel hands the keyboard
                    // back to the window used before, which would undo this.
                    Quickshell.execDetached(["sh", "-c", "sleep 0.3; exec hyprctl dispatch \"$1\"", "sh",
                        "hl.dsp.focus({ window = \"address:" + win.address + "\" })"])
                    w.dismiss(finder.note)
                }
                if (finder.done) finder.done(win !== null)
                finder.note = finder.done = null
            }
        }
    }

    function clearAll() {
        Quickshell.execDetached(["swaync-client", "-C", "-sw"])
        items = []
    }

    // Plain text: drop markup tags (<b>, <a href>...) and decode basic entities.
    function plain(s) {
        return (s || "").replace(/<[^>]*>/g, "")
                        .replace(/&lt;/g, "<").replace(/&gt;/g, ">")
                        .replace(/&quot;/g, "\"").replace(/&apos;/g, "'").replace(/&amp;/g, "&")
    }

    function handle(m) {
        if (m.type === "method_call" && m.member === "Notify") {
            const d = m.payload.data            // app, replaces_id, icon, summary, body, actions, hints, timeout
            // Volume / brightness popups (modules/media-keys sends them as app
            // "OSD") and other short-lived ones are not news: keep them out.
            // (hints arrive as { name: { type, data } })
            const hints = d[6] || {}
            const hint = k => hints[k] ? hints[k].data : undefined
            // (Not "x-canonical-private-synchronous": battery and screen messages use
            // it only to replace their previous one, and they are news.)
            if (d[0] === "OSD" || hint("transient")) return
            const it = { id: 0, app: plain(d[0]), summary: plain(d[3]), body: plain(d[4]), time: new Date(),
                         entry: String(hint("desktop-entry") || ""), sender: m.sender }
            const old = d[1] ? items.find(x => x.id === d[1]) : null
            if (old) { it.id = old.id; items = [it].concat(items.filter(x => x !== old)) }
            else items = [it].concat(items).slice(0, max)
            pending[m.sender + "/" + m.cookie] = it
        } else if (m.type === "method_return") {
            const key = m.destination + "/" + m.reply_cookie
            const it = pending[key]
            if (it && m.payload.type === "u") { it.id = m.payload.data[0]; items = items.slice() }
            delete pending[key]
        } else if (m.type === "signal" && m.member === "NotificationClosed") {
            const [id, reason] = m.payload.data
            if (reason !== 1) items = items.filter(x => x.id !== id)   // 1 = popup timed out: swaync keeps it
        }
    }

    Process {
        id: monitor
        running: true
        command: ["busctl", "--user", "monitor", "--json=short",
            "--match=type='method_call',interface='org.freedesktop.Notifications',member='Notify'",
            "--match=type='method_return',sender='org.freedesktop.Notifications'",
            "--match=type='signal',interface='org.freedesktop.Notifications',member='NotificationClosed'"]
        stdout: SplitParser {
            onRead: line => { try { w.handle(JSON.parse(line)) } catch (e) {} }
        }
        onExited: restart.start()
    }

    Process {
        id: sub
        running: true
        command: ["swaync-client", "-s"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line)
                    w.count = s.count ?? 0
                    w.dnd = !!s.dnd
                    if (w.count === 0) w.items = []
                } catch (e) {}
            }
        }
        onExited: restart.start()
    }

    // If swaync restarts, the streams end: start them again after a pause.
    Timer {
        id: restart
        interval: 3000
        onTriggered: { monitor.running = true; sub.running = true }
    }
}

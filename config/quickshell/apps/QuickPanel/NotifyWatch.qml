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
// started are not known here; swaync's own list (bell) has everything.
// The list survives config reloads, not a restart of Quickshell.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: w

    // newest first: { id, app, summary, body, time }. Kept across Quickshell
    // config reloads (PersistentProperties: still only in memory).
    property alias items: keep.items
    PersistentProperties {
        id: keep
        reloadableId: "quickpanel-notes"
        property var items: []
    }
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
            const hints = d[6] || {}
            if (d[0] === "OSD" || hints["x-canonical-private-synchronous"] || hints["transient"]) return
            const it = { id: 0, app: plain(d[0]), summary: plain(d[3]), body: plain(d[4]), time: new Date() }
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

// Read-only mirror of the notifications swaync is holding, while swaync is the
// notification daemon (the choice, or the fallback): for the quick panel, and
// for taking over from swaync without losing any (Notes.qml).
//
// This only *listens* on the session bus with `busctl --user monitor` (no root
// needed: it is your own bus) and remembers the notifications in memory:
//   - Notify call        -> a new notification (app, summary, body, time)
//   - its method return  -> the id swaync gave it (needed to dismiss it)
//   - NotificationClosed -> dismissed in swaync, or by us: drop it
//   - NameOwnerChanged   -> swaync came or went
// `swaync-client -s` streams the count; when it stays 0 (Clear all in
// swaync) the list is emptied too. Notifications sent before Quickshell
// started are not known here: swaync has no D-Bus call that lists what it
// holds (only the count), so those stay in swaync's own list (bell).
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
import "text.js" as T

Scope {
    id: w

    property bool active: false          // swaync is the daemon now
    property bool leaving: false         // swaync is being stopped: only listen (its client would start it again)
    onLeavingChanged: if (leaving) sub.running = false
    property bool counted: false         // the count is known
    property double last: 0              // when the last one came (ms), also a short-lived one
    signal ended()                       // the name has a new owner, perhaps
    onActiveChanged: { counted = false; count = 0; if (active) { monitor.running = true; sub.running = true } else { leaving = false; monitor.running = false; sub.running = false; items = []; pending = ({}) } }

    // newest first: { id, app, summary, body, time, entry, sender }.
    property var items: []
    // Kept across Quickshell config reloads (still only in memory) as JSON
    // text: live JavaScript objects cannot move to the reloaded engine.
    PersistentProperties {
        id: keep
        reloadableId: "swaync-notes"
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
    function open(it, done) {
        finder.find([it.entry, it.app], 0, it.sender, found => { if (found) dismiss(it); done(found) })
    }
    WindowFinder { id: finder }

    function clearAll() {
        Quickshell.execDetached(["swaync-client", "-C", "-sw"])
        items = []
    }

    function handle(m) {
        if (m.type === "method_call" && m.member === "Notify") {
            const d = m.payload.data            // app, replaces_id, icon, summary, body, actions, hints, timeout
            // Volume / brightness popups (modules/media-keys sends them as app
            // "OSD") and other short-lived ones are not news: keep them out.
            // (hints arrive as { name: { type, data } })
            const hints = d[6] || {}
            w.last = Date.now()
            const hint = k => hints[k] ? hints[k].data : undefined
            // (Not "x-canonical-private-synchronous": battery and screen messages use
            // it only to replace their previous one, and they are news.)
            if (d[0] === "OSD" || hint("transient")) return
            const it = { id: 0, app: T.line(d[0], 80), summary: T.line(d[3], 300), body: T.body(d[4], 4000), time: new Date(),
                         urgency: Number(hint("urgency") ?? 1),
                         entry: T.line(hint("desktop-entry"), 200), sender: m.sender }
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
        } else if (m.type === "signal" && m.member === "NameOwnerChanged") {
            lostAt = Date.now(); emptied.stop(); settle.restart()
            ended()
        }
    }

    Process {
        id: monitor
        command: ["busctl", "--user", "monitor", "--json=short",
            "--match=type='method_call',interface='org.freedesktop.Notifications',member='Notify'",
            "--match=type='method_return',sender='org.freedesktop.Notifications'",
            "--match=type='signal',interface='org.freedesktop.Notifications',member='NotificationClosed'",
            "--match=type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged',arg0='org.freedesktop.Notifications'"]
        stdout: SplitParser {
            onRead: line => { try { w.handle(JSON.parse(line)) } catch (e) {} }
        }
        onExited: if (w.active) { restart.start(); w.ended() }
    }

    Process {
        id: sub
        command: ["swaync-client", "-s"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line)
                    w.count = s.count ?? 0
                    w.dnd = !!s.dnd
                    if (w.count === 0) emptied.restart(); else emptied.stop()
                    w.counted = true
                } catch (e) {}
            }
        }
        onExited: if (w.active) { restart.start(); w.ended() }
    }

    function follow() { if (active) { counted = false; restart.start() } }

    // swaync-client also says 0 when swaync itself goes away. Then the items are
    // still needed (Notes.qml takes them over), so: empty only if it stayed.
    property double lostAt: 0
    Timer { id: emptied; interval: 400; onTriggered: w.items = [] }
    Timer { id: settle; interval: 3000; onTriggered: if (w.active) w.items = w.items.filter(x => x.time.getTime() > w.lostAt) }

    // If swaync restarts, the streams end: start them again after a pause.
    Timer {
        id: restart
        interval: 3000
        onTriggered: if (w.active) { monitor.running = true; sub.running = !w.leaving }
    }
}

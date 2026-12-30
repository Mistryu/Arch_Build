pragma Singleton

// The notifications of this desktop: Quickshell is the notification daemon
// (org.freedesktop.Notifications), swaync the fallback. This file keeps the
// list; Popups.qml and Centre.qml show it, the bar's bell and the quick panel
// read it too.
//
// Who is the daemon (README.md, "Notifications"):
//   settingsctl notifications quickshell | swaync | status
// writes overrides/notifications.json, read here at start. "quickshell": this
// takes the name on the session bus as soon as it is free, and asks swaync to
// go once swaync holds nothing you may not have seen. "swaync", or no file
// (never chosen on this machine): nothing here touches the name.
// Quickshell can't give the name back while it runs: going to swaync restarts it.
//
// The list is only in memory and limited; it survives a reload of this
// configuration, not a restart of Quickshell. Everything a sender gives is
// cleaned first (NoteItem.qml, text.js, notes-data).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "text.js" as T

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: home + "/.config/quickshell/apps/Notifications/"
    readonly property string ctl: dir + "notifyctl"

    // ---- Settings (written by settingsctl) ------------------------------------
    property var cfg: ({})
    readonly property bool chosen: cfg.app === "quickshell"
    function num(key, or, lo, hi) { const v = Number(cfg[key] ?? or); return isFinite(v) ? Math.max(lo, Math.min(hi, v)) : or }
    readonly property string sideX: ["left", "center"].includes(cfg.positionX) ? cfg.positionX : "right"
    readonly property string sideY: ["top", "center"].includes(cfg.positionY) ? cfg.positionY : "bottom"
    readonly property bool centreLow: cfg["control-center-positionY"] === "bottom"
    readonly property int popupWidth: num("notification-window-width", 500, 250, 900)
    readonly property int centreWidth: num("control-center-width", 500, 300, 900)
    readonly property bool grouped: cfg["notification-grouping"] !== false
    readonly property bool codes: cfg["notification-2fa-action"] !== false
    readonly property bool overFullscreen: cfg.layer === "overlay"
    FileView {
        id: cfgFile
        path: root.home + "/.config/arch-build/overrides/notifications.json"
        blockLoading: true                     // known before the first notification can come
        watchChanges: true
        printErrors: false                     // no file = swaync, nothing to report
        onFileChanged: reload()
        onLoaded: root.configure(text())
    }
    function configure(text) {
        try { cfg = JSON.parse(text) || {} } catch (e) { if (text) console.warn("Notifications: bad notifications.json", e) }
        if (chosen && !server) server = serverMaker.createObject(root)
        look.restart()
    }
    Component.onCompleted: { configure(cfgFile.text()); if (!chosen) ask() }

    // ---- The daemon ---------------------------------------------------------
    property var server: null
    Component {
        id: serverMaker
        NotificationServer {
            keepOnReload: true
            bodySupported: true
            bodyMarkupSupported: true          // = senders escape < and &; shown is plain text
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true
            extraHints: ["synchronous", "private-synchronous", "x-canonical-private-synchronous"]
            onNotification: n => root.receive(n)
        }
    }

    property string owner: ""                   // of the name: quickshell (this one) | swaync | other | none | "" not known yet
    readonly property bool mine: owner === "quickshell"
    readonly property bool leaving: mirror.leaving
    // swaync is (or, not chosen here, will be) the daemon: mirror it.
    readonly property bool swaync: !mine && (!chosen ? owner !== "" : owner === "swaync")
    property bool stuck: false                  // swaync does not go (not started by systemd?): tried enough
    property int tries: 0
    function ask() { if (!asker.running) asker.running = true }
    Process {
        id: asker
        command: [root.ctl, "owner", String(Quickshell.processId)]
        stdout: StdioCollector { onStreamFinished: root.owned(text.trim()) }
    }
    function owned(who) {
        if (who === "quickshell" && !mine) {
            tries = 0; stuck = false
            for (const x of mirror.items.slice().reverse()) adopt(x)   // came to swaync in its last moment
            readDnd.running = true
        }
        owner = who || "none"
        // Still there after we asked it to go: follow it again.
        if (who === "swaync" && !taker.running && mirror.leaving) { mirror.leaving = false; mirror.follow() }
    }
    Timer { id: look; interval: 200; onTriggered: if (root.chosen) root.ask() }
    // Only while something else has the name: look again now and then.
    Timer { interval: 20000; repeat: true; running: root.chosen && root.owner !== "" && !root.mine; onTriggered: { root.stuck = false; root.ask() } }
    SwayncWatch {
        id: mirror
        active: root.swaync
        onEnded: if (root.chosen) look.restart()
    }
    // Taking over: swaync holds nothing, and its last popup had its time.
    Timer {
        interval: 1000; repeat: true
        running: root.chosen && root.owner === "swaync" && !root.stuck && mirror.counted && mirror.count === 0
        onTriggered: {
            if (Date.now() - mirror.last < 12000 || taker.running) return
            if (++root.tries > 3) { root.stuck = true; root.tries = 0; console.warn("Notifications: swaync does not stop, it stays the notification daemon"); return }
            mirror.leaving = true
            taker.running = true
        }
    }
    Process {
        id: taker
        command: [root.ctl, "take"]
        onExited: look.restart()
    }

    // ---- Do not disturb: swaync's own switch, so both always agree ------------
    property bool dndHere: false
    readonly property bool dnd: swaync ? mirror.dnd : dndHere
    Process {
        id: readDnd
        running: true
        command: ["gsettings", "get", "org.erikreider.swaync", "dnd-state"]
        stdout: StdioCollector { onStreamFinished: root.dndHere = text.trim() === "true" }
    }
    function setDnd(on) {
        if (swaync) { Quickshell.execDetached(["swaync-client", on ? "-dn" : "-df", "-sw"]); return }
        dndHere = on
        Quickshell.execDetached(["gsettings", "set", "org.erikreider.swaync", "dnd-state", on ? "true" : "false"])
    }

    // ---- The list -----------------------------------------------------------
    property var items: []                      // NoteItem, newest first; also short-lived ones while they show
    readonly property var history: items.filter(i => i.kept)
    readonly property int most: 100             // in all
    readonly property int mostPerApp: 40
    property int counter: 0
    property bool centreOpen: false
    property var recent: ({})                   // app -> times (ms) of its last ones

    Component { id: maker; NoteItem {} }

    // Kept over a reload of the configuration: what the daemon's own objects don't know.
    PersistentProperties {
        id: keep
        reloadableId: "notes"
        property string json: "{}"
        property int counter: 0
    }
    property bool saveDue: false
    function save() {
        if (saveDue) return
        saveDue = true
        Qt.callLater(() => {
            saveDue = false
            const o = {}
            for (const i of items) if (i.src) o[i.nid] = { t: i.time.getTime(), p: i.popup, f: i.file, g: i.iconFile }
            keep.json = JSON.stringify(o); keep.counter = counter
        })
    }

    function make(n) {
        const it = maker.createObject(root, { key: "n" + (++counter) })
        it.changed.connect(() => { it.read(); it.stamp++; it.time = new Date(); arrive(it, false) })
        it.closed.connect(() => gone(it))
        it.setFile.connect((what, path) => picture(it, what, path))
        it.wantFile.connect((what, path) => copies.want(it, what, path))
        if (n) { it.src = n; it.read() }
        return it
    }
    function receive(n) {
        n.tracked = true
        if (!mine && !look.running) look.start()               // it came to us, so the name is ours
        if (n.lastGeneration) { restore(n); return }
        // Longer than anything meant to be read: keep a cut copy, not the original.
        const huge = n.body.length + n.summary.length + n.appName.length > 200000
        const it = make(n)
        const old = it.tag ? items.find(i => i !== it && i.tag === it.tag && i.app === it.app) : null
        if (old) {                              // the same entry goes on with the new text
            const before = old.src
            if (it.src) it.src = null
            old.src = n; old.read()
            it.destroy()
            if (before) before.expire()
            old.stamp++; old.time = new Date()
            arrive(old, false)
            if (huge) detach(old)
            return
        }
        items = [it].concat(items)
        arrive(it, true)
        if (huge) detach(it)
        limit()
    }
    // The text stays, the sender's object goes (with its buttons).
    function detach(it) { const s = it.src; it.src = null; it.actions = []; it.main = false; if (s) s.dismiss() }
    // It is new or has changed: show it?
    function arrive(it, isNew) {
        if (!isNew && !centreOpen && items[0] !== it) items = [it].concat(items.filter(i => i !== it))
        if (!it.popup) it.seq = ++counter
        it.popup = it.critical ? !centreOpen : !quiet && !centreOpen && !(isNew && flooding(it.app))
        if (!it.popup && !it.kept && !centreOpen) close(it)
        else trim()
        save()
    }
    // One app sending many at once: the first few pop up, the rest only go to the centre.
    function flooding(app) {
        const now = Date.now()
        const list = (recent[app] ?? []).filter(t => now - t < 10000).concat([now]).slice(-20)
        if (Object.keys(recent).length > 50) recent = {}
        recent[app] = list
        return list.length > 8
    }
    // Too many: the app with the most loses its oldest, urgent ones last. So
    // one noisy app never pushes out another one's.
    function limit() {
        for (let guard = 0; guard < 20; guard++) {
            const n = {}
            let worst = ""
            for (const i of items) { n[i.app] = (n[i.app] ?? 0) + 1; if (!worst || n[i.app] > n[worst]) worst = i.app }
            if (items.length <= most && (n[worst] ?? 0) <= mostPerApp) return
            const own = items.filter(i => i.app === worst)
            close(own.slice().reverse().find(i => !i.critical) ?? own[own.length - 1])
        }
    }

    // Its picture is now this private copy (notes-data); the old copy is deleted
    // unless another notification shows it too.
    function picture(it, what, path) {
        const old = it[what]
        if (old === path) return
        it[what] = path
        tidy(old, null)
        save()
    }
    function tidy(path, but) {
        if (path.includes("/arch-build-notes/") && !items.some(i => i !== but && (i.file === path || i.iconFile === path)))
            Quickshell.execDetached(["rm", "-f", "--", path])
    }
    function gone(it) {
        tidy(it.file, it); tidy(it.iconFile, it)
        it.src = null
        it.popup = false
        items = items.filter(i => i !== it)
        it.destroy(1000)                        // it may still be fading out
        save()
    }
    // Closed by you: the sender is told, it leaves the list.
    function close(it) {
        if (!it || !items.includes(it)) return
        if (it.src) it.src.dismiss()            // -> closed -> gone()
        else gone(it)
    }
    function closeMany(list) { for (const i of list.slice()) close(i) }

    function restore(n) {
        let o = {}
        try { o = JSON.parse(keep.json)[n.id] ?? {} } catch (e) {}
        const it = make(n)
        counter = Math.max(counter, keep.counter + 1)
        it.key = "n" + (++counter); it.seq = counter
        if (o.t) it.time = new Date(o.t)
        if (o.f) it.file = o.f
        if (o.g) it.iconFile = o.g
        it.popup = o.p === true
        items = items.concat([it]).sort((a, b) => b.time - a.time)
        save()
    }
    // One that only swaync got: text without its buttons.
    function adopt(x) {
        if (items.some(i => i.app === x.app && i.summary === x.summary && i.body === x.body && Date.now() - i.time < 15000)) return
        const it = make(null)
        it.app = x.app; it.entry = x.entry; it.summary = x.summary; it.body = x.body; it.time = x.time
        it.urgency = x.urgency === 2 ? 2 : 1; it.code = T.code(x.body, x.summary)
        items = [it].concat(items)
        arrive(it, true)
    }

    // ---- Popups ---------------------------------------------------------------
    // Quiet: they go to the centre without a popup. Urgent ones (battery) always
    // pop up, over fullscreen windows too, as swaync does.
    readonly property var front: ToplevelManager.activeToplevel
    readonly property bool fullscreen: !!front && front.activated && (front.fullscreen || front.maximized)
    readonly property bool quiet: dnd || (fullscreen && !overFullscreen)
    onQuietChanged: if (quiet) hide(items.filter(i => i.popup && !i.critical))
    onCentreOpenChanged: if (centreOpen) hide(items.filter(i => i.popup))
    property int room: 5                        // at most; fewer when they are tall (Popups.qml)
    onRoomChanged: trim()
    // Oldest first: a new one is added at the far end, the others stay where they are.
    readonly property var popups: {
        const all = items.filter(i => i.popup).sort((a, b) => a.seq - b.seq)
        const urgent = all.filter(i => i.critical).slice(-room)       // more urgent ones than fit come back when there is room
        return all.filter(i => !i.critical || urgent.includes(i)).slice(-Math.max(room, 1))
    }
    // More than fit: the oldest goes to the centre early, urgent ones stay.
    function trim() {
        const all = items.filter(i => i.popup).sort((a, b) => a.seq - b.seq)
        const calm = all.filter(i => !i.critical)
        // So with a screen full of urgent ones a normal one goes straight to the centre.
        const over = Math.min(calm.length, all.length - room)
        if (over > 0) hide(calm.slice(0, over))
    }
    // The popup goes; the notification stays in the centre, unless it is a short-lived one.
    function hide(list) {
        for (const i of list) {
            i.popup = false
            if (!i.kept) { if (i.src) i.src.expire(); else gone(i) }
        }
        save()
    }
    function lifetime(it) {                     // ms, 0 = until dismissed
        if (it.critical) return num("timeout-critical", 0, 0, 600) * 1000
        if (it.timeout === 0) return 0
        if (it.timeout > 0) return Math.max(1000, it.timeout)
        return (it.urgency === 0 ? num("timeout-low", 5, 1, 120) : num("timeout", 10, 1, 120)) * 1000
    }

    // ---- What you can do with one -------------------------------------------
    WindowFinder { id: finder }
    // (A web app's window has the browser's process: looked for by its class only.)
    // Its main action, and the window of its app. done(true) = something happened.
    function open(it, done) {
        const cb = done || (() => {})
        if (swaync) { mirror.open(it, cb); return }
        const acted = it.main && it.src !== null
        finder.find([it.webapp ? it.webapp.id : it.entry, it.app], it.site ? 0 : it.pid, "", found => { if (found && !acted) close(it); cb(found || acted) })
        if (acted) act(it, "default")
    }
    function act(it, id) { it.invoke(id) }      // the sender decides whether it stays ("resident")
    function copyCode(it) { if (it.code) Quickshell.execDetached(["wl-copy", "--", it.code]) }
    function openLink(it) { if (it.link) Quickshell.execDetached(["xdg-open", it.link.url]) }
    // Everything a card offers as buttons, in order (keys 1-9 in the centre).
    function buttons(it) {
        const out = it.actions.map(a => ({ kind: "act", id: a.id, text: a.text }))
        if (codes && it.code) out.push({ kind: "code", id: "", text: "󰆏  Copy " + it.code })
        if (it.link) out.push({ kind: "link", id: "", text: "󰌹  " + (it.link.host.length > 34 ? it.link.host.slice(-33).replace(/^/, "…") : it.link.host) })
        return out
    }
    // True = done with it (the centre may close).
    function press(it, b) {
        if (!b) return false
        if (b.kind === "code") { copyCode(it); return false }
        if (b.kind === "link") { openLink(it); return true }
        // To its app: Quickshell gives the sender no activation token, so the app
        // can't come forward itself. Not for one that stays (a player's "next").
        if (!it.resident) finder.find([it.webapp ? it.webapp.id : it.entry, it.app], it.site ? 0 : it.pid, "", () => {})
        act(it, b.id)
        return true
    }

    // ---- For the quick panel and the bar, whoever is the daemon ----------------
    readonly property var latest: swaync ? mirror.items : history
    readonly property int count: swaync ? mirror.count : history.length
    function dismiss(it) { if (swaync) mirror.dismiss(it); else close(it) }
    function clearAll() { if (swaync) mirror.clearAll(); else closeMany(items) }
    signal centreWanted(string how)             // open | toggle
    function openCentre() { if (swaync) Quickshell.execDetached(["swaync-client", "-op", "-sw"]); else centreWanted("open") }
    // The bell, in the words of swaync's feed for Waybar.
    readonly property var bell: ({
        alt: (dnd ? "dnd-" : "") + (count ? "notification" : "none"),
        tooltip: (count === 0 ? "No notifications" : count === 1 ? "1 notification" : count + " notifications") + (dnd ? "\nDo not disturb is on" : "")
    })

    // The keys, through notifyctl. "ok" = done here, "no" = swaync's business.
    function run(cmd, arg) {
        if (!mine) return "no"
        const newest = popups.length ? popups[popups.length - 1] : null
        switch (cmd) {
        case "close-latest": if (newest) close(newest); break      // only what you see, as swaync
        case "close-all": clearAll(); break
        case "action": {
            if (!newest) break
            const b = buttons(newest)
            if (arg !== "") press(newest, b[Number(arg)])
            else if (newest.main) open(newest)
            else press(newest, b[0])
            break
        }
        case "toggle": centreWanted("toggle"); break
        case "open": centreWanted("open"); break
        case "dnd": setDnd(arg === "toggle" ? !dnd : arg === "on"); break
        default: return "no"
        }
        return "ok"
    }

    // ---- Pictures (notes-data) -----------------------------------------------
    Process {
        id: guard
        running: root.mine
        command: [root.dir + "notes-data", "watch"]
        stdout: SplitParser {
            onRead: line => {
                let v = null
                try { v = JSON.parse(line) } catch (e) { return }
                const it = root.items.find(i => i.nid === v.id && i.src)
                if (!it) { if (v.file) root.tidy(v.file, null); return }
                // Sent again exactly as it was: Quickshell says nothing then.
                if (v.again) it.changed()
                if (it.pixels) root.picture(it, "file", v.file)
                else root.tidy(v.file, null)
                if (v.big) root.detach(it)                       // don't keep that much
            }
        }
        onExited: if (root.mine) guardAgain.start()
    }
    Timer { id: guardAgain; interval: 5000; onTriggered: if (root.mine) guard.running = Qt.binding(() => root.mine) }
    Process {
        id: copies
        property var queue: []
        property var job: null
        function want(it, what, path) { queue.push({ it: it, what: what, path: path }); if (queue.length > 50) queue.shift(); next() }
        function next() {
            if (running || !queue.length) return
            job = queue.shift()
            command = ["timeout", "5", root.dir + "notes-data", "copy", job.path]
            running = true
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const j = copies.job
                if (j && root.items.includes(j.it)) root.picture(j.it, j.what, text.trim())
            }
        }
        onExited: Qt.callLater(next)
    }

    IpcHandler {
        target: "notifications"
        function run(cmd: string, arg: string): string { return root.run(cmd, arg) }
        function toggle(): void { Quickshell.execDetached([root.ctl, "toggle"]) }
        function open(): void { Quickshell.execDetached([root.ctl, "open"]) }
        function close(): void { root.centreWanted("close") }
        function owns(): bool { return root.mine }
        function count(): int { return root.count }
        function bell(): string { return JSON.stringify(Object.assign({ text: String(root.count), class: root.bell.alt }, root.bell)) }
        function dnd(): bool { return root.dnd }
        function reload(): void { cfgFile.reload(); look.restart() }       // settingsctl: notifications.json changed
        // For checking without looking: no texts of real notifications but their titles.
        function press(key: string): void { root.centreKey(key) }
        function status(): string {
            return JSON.stringify({ chosen: root.chosen, owner: root.owner, swayncHolds: root.swaync ? mirror.count : 0, dnd: root.dnd, fullscreen: root.fullscreen, quiet: root.quiet,
                count: root.count, room: root.room, popups: root.popups.map(i => i.summary.slice(0, 40)), centre: root.centreStatus })
        }
    }
    signal centreKey(string key)
    property var centreStatus: null
}

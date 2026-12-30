// One notification: a cleaned copy of what the sender gave (text.js), kept up
// to date when the sender changes it. `src` is Quickshell's own object; it is
// null for one that only the fallback saw (Notes.adopt).
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "text.js" as T

QtObject {
    id: it

    property var src: null
    property int nid: 0
    property string key                          // stays the same as long as the entry exists
    property int seq: 0                          // order of the popups
    property int stamp: 0                        // counts its changes: a changed popup starts its time again
    property bool popup: false
    property bool kept: true                     // false = short-lived ("transient"): a popup only, no history

    property string app
    property string entry
    property var site: null                      // a web app with its own look (text.js SITES)
    // Its launcher entry (logo, window class). Not looked up only once: just
    // after login the list of apps is still being read.
    readonly property var webapp: site ? DesktopEntries.applications.values.find(e => e.id.includes(site.id)) ?? null : null
    property bool resident: false                // stays after a button was pressed
    property string icon                         // a theme name or a file
    property string summary
    property string body
    property string code                         // a login code in the body
    property var link: null                      // { url, host }
    property var actions: []                     // [{ id, text }], without "default"
    property bool main: false                    // has a "default" action
    property int urgency: 1                      // 0 low, 1 normal, 2 critical
    property int progress: -1                    // percent, -1 = none
    property real timeout: -1                    // ms, as the sender wants it; 0 = never, -1 = not said
    property string tag                          // replaces the one with the same tag
    property int pid: 0
    property date time: new Date()
    readonly property bool critical: urgency === 2

    // The picture: only ever a copy that notes-data has checked and written, never
    // Quickshell's own picture of the sender's pixels (it would read past the end
    // of one that is shorter than it claims).
    readonly property string raw: src ? src.image : ""
    property string file: ""                     // copy of the pixels or of image-path (Notes.picture sets both)
    property string iconFile: ""                 // copy of an icon given as a file
    readonly property bool pixels: raw.startsWith("image://qsimage/")      // notes-data tells about them by itself
    onRawChanged: if (src) setFile("file", "")    // not the old picture with a new text
    signal setFile(string what, string path)
    // The name of an icon as image-path: shown when there is no app icon.
    readonly property string rawName: raw.startsWith("image://icon/") && !path(raw.slice(13)) ? raw.slice(13) : ""
    signal wantFile(string what, string path)

    function path(s) {
        const p = s.startsWith("file://") ? decodeURIComponentSafe(s.slice(7)) : s
        return p.startsWith("/") && p.length < 1000 ? p : ""
    }
    function decodeURIComponentSafe(s) { try { return decodeURIComponent(s) } catch (e) { return s } }

    function read() {
        const n = src
        if (!n) return
        nid = n.id
        app = T.line(n.appName, 80)
        entry = T.line(n.desktopEntry, 200)
        summary = T.line(n.summary, 300)
        const web = T.site(n.body, app, entry)
        site = web ? web.site : null
        if (web) {                               // WhatsApp, not "Brave · web.whatsapp.com"
            app = web.site.name
        }
        body = T.body(web ? web.body : n.body, 4000)
        link = web ? null : T.link(n.body)
        code = T.code(body, summary)
        urgency = n.urgency === NotificationUrgency.Critical ? 2 : n.urgency === NotificationUrgency.Low ? 0 : 1
        timeout = n.expireTimeout
        kept = !n.transient
        resident = n.resident
        const h = n.hints ?? {}
        const v = Number(h["value"] ?? -1)
        progress = isFinite(v) && v >= 0 ? Math.min(100, Math.round(v)) : -1
        tag = T.line(h["x-canonical-private-synchronous"] ?? h["private-synchronous"] ?? h["synchronous"], 100)
        pid = Number(h["sender-pid"] ?? 0) || 0
        const all = []
        let first = false
        for (let i = 0; i < n.actions.length && i < 12; i++) {
            const a = n.actions[i]
            if (a.identifier === "default") first = true
            else if (site && a.identifier === "settings") continue      // Brave's own settings
            else if (all.length < 6) all.push({ id: a.identifier, text: T.line(a.text, 40) || "Open" })
        }
        main = first; actions = all
        // Files are read each time: the same path can hold a new picture.
        const shown = pixels ? "" : path(raw.replace(/^image:\/\/icon\//, ""))
        if (shown) wantFile("file", shown)
        const wanted = String(n.appIcon ?? "").slice(0, 1000)
        if (wanted !== icon) { icon = wanted; setFile("iconFile", "") }
        if (path(icon)) wantFile("iconFile", path(icon))
    }
    function invoke(id) {
        const list = src ? src.actions : []
        for (let i = 0; i < list.length; i++) if (list[i].identifier === id) { list[i].invoke(); return true }
        return false
    }

    // The sender changed it ("replaces"): several signals at once, read once.
    signal changed()
    property bool due: false
    function later() { if (!due) { due = true; Qt.callLater(() => { due = false; if (src) changed() }) } }
    signal closed()
    property Connections watch: Connections {
        target: it.src
        function onSummaryChanged() { it.later() }
        function onBodyChanged() { it.later() }
        function onAppNameChanged() { it.later() }
        function onAppIconChanged() { it.later() }
        function onUrgencyChanged() { it.later() }
        function onActionsChanged() { it.later() }
        function onHintsChanged() { it.later() }
        function onImageChanged() { it.later() }
        function onClosed(reason) { it.closed() }
    }
}

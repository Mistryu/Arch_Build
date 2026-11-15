// Base of every page: a scrolling column of Sections. If `name` is set, the
// page's data comes from `settingsctl page <name>` (one JSON object):
//   d            the whole object (lists, states)
//   vals         d.v: { key: value } for rows with a `skey`: what is in effect
//   changedKeys  d.changed: keys that differ from the repo default
//
// Nothing changes until Apply (like KDE's System Settings). A row only
// STAGES its new value:
//   pend         { id: value } waiting for Apply. An id is a settingsctl key,
//                or "kind:name" for a setting another script owns (theme,
//                time zone...): the page's commit() knows how to apply those.
//   stage(id, value, applied)   remember a change (equal to `applied` = no change)
//   unstage(id)                 cancel one change
//   apply(done) / discard()     the window's Apply / Cancel buttons
import QtQuick
import qs

Flickable {
    id: page

    property string name: ""
    property var d: ({})                 // not "data": every Item already has that
    property var vals: ({})
    property var changedKeys: []
    property bool loaded: name === ""
    default property alias items: col.data
    signal dataLoaded()

    // ---- Changes waiting for Apply ----
    readonly property string resetMark: "@default@"   // staged value meaning "back to the repo default"
    property var pend: ({})
    property int ownCount: 0             // changes a page keeps itself (the screen layout)
    property bool busy: false            // Apply is running
    readonly property int pendCount: Object.keys(pend).length + ownCount
    readonly property bool dirty: pendCount > 0

    function isPending(id) { return pend[id] !== undefined }
    // The value a row shows: the staged one, else what is in effect.
    function view(id, applied) { return pend[id] !== undefined ? pend[id] : applied }
    function stage(id, value, applied) {
        const n = Object.assign({}, pend)
        if (JSON.stringify(value) === JSON.stringify(applied)) delete n[id]
        else n[id] = value
        Nav.keepPlace(() => pend = n)
    }
    function unstage(id) {
        if (pend[id] === undefined) return
        const n = Object.assign({}, pend)
        delete n[id]
        Nav.keepPlace(() => pend = n)
    }
    // A settingsctl key as the page shows it now (staged, else in effect).
    function cur(key) { const p = pend[key]; return (p === undefined || p === resetMark) ? vals[key] : p }
    function put(key, value) { stage(key, value, vals[key]) }
    // Back to the repo default (staged like any other change).
    function reset(key) { if (changedKeys.indexOf(key) >= 0) stage(key, resetMark, undefined) }
    function resetAll() { for (const key of changedKeys) reset(key) }
    function discard() { Nav.keepPlace(() => { pend = ({}); ownDiscard() }) }

    // For pages to override:
    function commit(id, value, done) { done(false) }     // apply one "kind:name" change, then done(ok)
    function ownChanges() { return {} }                  // extra settingsctl keys to send with Apply
    function ownDiscard() {}

    function apply(done) {
        if (busy || !dirty) { if (done) done(!busy); return }
        const keys = Object.assign({}, ownChanges()), own = []
        for (const id in pend) {
            if (id.indexOf(":") >= 0) own.push(id)
            else keys[id] = pend[id] === resetMark ? null : pend[id]
        }
        busy = true
        const finish = ok => {
            busy = false
            reload()
            if (ok) Ctl.say("Applied")
            if (done) done(ok)
        }
        // The page's own changes, one after the other; a failed one stays staged.
        const runOwn = (i, ok) => {
            if (i >= own.length) { finish(ok); return }
            const id = own[i]
            commit(id, pend[id], good => {
                if (good !== false) unstage(id)
                runOwn(i + 1, ok && good !== false)
            })
        }
        if (!Object.keys(keys).length) { runOwn(0, true); return }
        Ctl.change(keys, ok => {
            if (!ok) { busy = false; if (done) done(false); return }     // refused: nothing changed
            const n = {}
            for (const id of own) n[id] = pend[id]
            Nav.keepPlace(() => { pend = n; ownDiscard() })
            runOwn(0, true)
        })
    }
    // Helpers for commit(): run a command, report failure in the status bar.
    function run(cmd, done) {
        Ctl.exec(cmd, (out, code, err) => {
            if (code !== 0) Ctl.say(err.trim().split("\n").pop() || "Failed: " + cmd[0], true)
            done(code === 0)
        }, true)
    }
    function runPrompt(cmd, done) { Ctl.prompt(cmd, ok => done(ok), true) }     // root: polkit asks

    function reload() {
        if (name === "") return
        Ctl.exec([Ctl.settingsctl, "page", name], (out, code, err) => {
            if (Nav.page !== page) return            // another page was opened meanwhile
            try {
                const o = JSON.parse(out)
                Nav.keepPlace(() => {
                    d = o
                    vals = o.v || {}
                    changedKeys = o.changed || []
                })
                loaded = true
                dataLoaded()
            } catch (e) {
                Ctl.say("Could not read this page: " + (err.trim().split("\n").pop() || e), true)
            }
        }, true)
    }
    function spec(key) { return (d.spec || {})[key] || {} }
    function has(key) { return vals[key] !== undefined && vals[key] !== null }

    function ensureVisible(item) {
        const p = item.mapToItem(contentItem, 0, 0)
        if (p.y < contentY + 8) contentY = Math.max(0, p.y - 40)
        else if (p.y + item.height > contentY + height - 8)
            contentY = Math.min(Math.max(0, contentHeight - height), p.y + item.height - height + 24)
    }
    function scrollBy(dy) { contentY = Math.max(0, Math.min(Math.max(0, contentHeight - height), contentY + dy)) }

    clip: true
    contentWidth: width
    contentHeight: col.height + 28
    boundsBehavior: Flickable.StopAtBounds
    Component.onCompleted: reload()

    // A risky change was kept or went back: show what is in effect now.
    Connections { target: Ctl; function onSettled() { page.reload() } }

    Column {
        id: col
        x: 4; y: 4
        width: page.width - 22
        spacing: 20
    }
    // Scroll bar (shown when the page is longer than the window).
    Rectangle {
        parent: page
        visible: page.contentHeight > page.height
        anchors.right: parent.right
        width: 4
        y: page.height * (page.contentY / page.contentHeight)
        height: page.height * (page.height / page.contentHeight)
        color: Theme.border
    }
}

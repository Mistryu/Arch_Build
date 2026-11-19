// The calendar's events: asks ./calendar-data (Python) for every event of
// about 16 months around the day shown and keeps them by day. The files are
// iCalendar (*.ics) under ~/.local/share/calendars/; only calendars/local/
// is ever written (add / remove), everything else is read-only.
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "Dates.js" as Dates

Scope {
    id: store

    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/apps/Clock/calendar-data"
    property var byDay: ({})        // { "2026-11-15": [event, ...] }, sorted by time
    property var calendars: []      // calendar names (folders), for the colours
    property string from: ""        // the days loaded, "YYYY-MM-DD"
    property string to: ""
    property string folder: "~/.local/share/calendars"
    property int total: 0
    property int unsupported: 0     // repeating events with a rule we can't follow
    property var problems: []       // files that could not be read
    property string error: ""       // why the last add / remove failed
    property bool loaded: false

    signal saved()                  // an event was added or removed

    function on(day) { return byDay[Dates.key(day)] || [] }

    // Colour of an event: its calendar's own (vdirsyncer's `color` file), else
    // one of the theme's colours by calendar.
    function colorOf(ev) {
        if (ev.color) return ev.color
        const palette = [Theme.blue, Theme.green, Theme.yellow, Theme.magenta, Theme.cyan, Theme.red]
        return palette[Math.max(0, calendars.indexOf(ev.calendar)) % palette.length]
    }

    // Make sure `day` is inside the loaded range (2 months back, 14 ahead).
    function ensure(day) {
        const k = Dates.key(day)
        if (!loaded || k < from || k > to) load(day)
    }
    property date around: new Date()
    function load(day) {
        around = day
        if (lister.running) { again = true; return }
        lister.command = [script, "list",
                          Dates.key(new Date(day.getFullYear(), day.getMonth() - 2, 1)),
                          Dates.key(new Date(day.getFullYear(), day.getMonth() + 14, 0))]
        lister.running = true
    }
    function reload() { load(around) }
    property bool again: false      // asked again while loading

    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    const days = {}
                    for (const e of d.events) (days[e.day] = days[e.day] || []).push(e)
                    store.calendars = d.calendars
                    store.from = d.from; store.to = d.to
                    store.folder = d.folder
                    store.total = d.events.length
                    store.unsupported = d.unsupported
                    store.problems = d.problems
                    store.byDay = days
                    store.loaded = true
                } catch (e) {
                    console.warn("Calendar: bad data from calendar-data:", e)
                }
                if (store.again) { store.again = false; store.reload() }
            }
        }
    }

    // ---- add / remove (calendars/local/ only) ---------------------------------------
    function add(day, start, end, title, place) {
        if (writer.running) return
        error = ""
        writer.command = [script, "add", day, start, end, title, place]
        writer.running = true
    }
    function remove(uid) {
        if (writer.running) return
        error = ""
        writer.command = [script, "delete", uid]
        writer.running = true
    }
    Process {
        id: writer
        stdout: StdioCollector {
            onStreamFinished: {
                let r = null
                try { r = JSON.parse(text) } catch (e) {}
                if (r && r.ok) { store.reload(); store.saved() }
                else store.error = r && r.error ? r.error : "calendar-data failed"
            }
        }
    }
}

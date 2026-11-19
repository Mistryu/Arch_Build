// Day arithmetic for the calendar (weeks start on Monday, ISO week numbers).
.pragma library

function pad(n) { return (n < 10 ? "0" : "") + n }
// "2026-11-15": the key events are stored under, and what calendar-data takes.
function key(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
function fromKey(k) { const p = k.split("-"); return new Date(+p[0], +p[1] - 1, +p[2]) }
function day(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()) }   // without the time
function addDays(d, n) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n) }
// Same day of another month; the 31st becomes the last day of a shorter month.
function addMonths(d, n) {
    const last = new Date(d.getFullYear(), d.getMonth() + n + 1, 0).getDate()
    return new Date(d.getFullYear(), d.getMonth() + n, Math.min(d.getDate(), last))
}
function monday(d) { return addDays(d, -((d.getDay() + 6) % 7)) }
function same(a, b) { return key(a) === key(b) }
function daysBetween(a, b) { return Math.round((day(b) - day(a)) / 86400000) }

// ISO 8601 week number (week 1 holds the year's first Thursday).
function isoWeek(date) {
    const d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
    d.setUTCDate(d.getUTCDate() + 4 - (d.getUTCDay() || 7))
    const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1))
    return Math.ceil(((d - yearStart) / 86400000 + 1) / 7)
}

// "today", "tomorrow", "in 5 days", "3 days ago"
function distance(today, d) {
    const n = daysBetween(today, d)
    if (n === 0) return "today"
    if (n === 1) return "tomorrow"
    if (n === -1) return "yesterday"
    return n > 0 ? "in " + n + " days" : -n + " days ago"
}

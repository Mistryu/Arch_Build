.pragma library
// How well a search fits a name, and what of it to highlight. Used by
// Launcher.qml; plain functions, so they can be tested without a window.

// Lower case, without accents: "lodz" finds "Łódź".
function plain(s) {
    return (s || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/ł/g, "l")
}

// 0 = no match, up to 100 = the whole name.
function word(query, text) {
    const t = plain(text)
    if (!query || !t) return 0
    if (t === query) return 100
    if (t.startsWith(query)) return 90
    const at = t.indexOf(query)
    if (at > 0 && /[^a-z0-9]/.test(t[at - 1])) return 80            // the start of a later word
    if (at > 0) return 60
    // First letters: "vsc" -> Visual Studio Code.
    const initials = t.split(/[^a-z0-9]+/).filter(w => w).map(w => w[0]).join("")
    if (query.length > 1 && initials.startsWith(query)) return 70
    // "wifi" -> Wi-Fi
    const joined = t.replace(/[^a-z0-9]/g, "")
    if (joined !== t && query.length > 1 && joined.startsWith(query)) return 85
    return 0
}

// One or two wrong letters in the start of a word: "dolfin" -> Dolphin.
function typo(query, text) {
    if (query.length < 4) return 0
    const allowed = query.length < 6 ? 1 : 2
    for (const w of plain(text).split(/[^a-z0-9]+/)) {
        if (w[0] !== query[0]) continue
        // Edit distance from the query to the closest start of the word.
        let row = Array.from({ length: w.length + 1 }, (_, i) => i)
        for (let i = 1; i <= query.length; i++) {
            const next = [i]
            for (let j = 1; j <= w.length; j++)
                next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (query[i - 1] === w[j - 1] ? 0 : 1))
            row = next
        }
        if (Math.min(...row) <= allowed) return 25
    }
    return 0
}

// All letters in this order, close together (a forgotten or skipped letter).
function loose(query, text) {
    if (query.length < 3) return 0
    const t = plain(text)
    let from = t.indexOf(query[0]), at = from
    if (from !== 0 && !(from > 0 && /[^a-z0-9]/.test(t[from - 1]))) return 0
    for (const ch of query.slice(1)) {
        at = t.indexOf(ch, at + 1)
        if (at < 0) return 0
    }
    return at - from < query.length * 2 ? 30 : 0
}

// app: { name, generic, keywords: [], id }. Every typed word has to fit somewhere.
function app(query, a) {
    const q = plain(query).trim()
    if (!q) return 0
    const one = w => Math.max(word(w, a.name),
                              word(w, a.generic) * 0.7,
                              word(w, (a.id || "").split(".").pop()) * 0.75,
                              ...(a.keywords || []).map(k => word(w, k) * 0.55),
                              loose(w, a.name), typo(w, a.name))
    const whole = one(q)
    const words = q.split(/\s+/)
    if (words.length === 1) return whole
    const each = words.map(one)
    return Math.max(whole, each.some(s => s === 0) ? 0 : 0.9 * each.reduce((x, y) => x + y, 0) / each.length)
}

// How often and how lately something was used: { n, t (seconds) }.
function habit(u, now) {
    if (!u) return 0
    const days = (now - u.t) / 86400
    return Math.min(u.n, 50) * (days < 1 ? 4 : days < 7 ? 2 : days < 30 ? 1 : 0.4)
}
// Habit decides between equally good matches and helps a little otherwise.
function rank(score, u, now) { return score + 14 * (1 - 1 / (1 + habit(u, now) / 6)) }

function escape(s) { return (s || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }
// The name as styled text, the typed part in `color`.
function marked(name, query, color) {
    const q = plain(query).trim(), p = plain(name)
    const at = q && p.length === name.length ? p.indexOf(q) : -1
    if (at < 0) return escape(name)
    return escape(name.slice(0, at)) + '<font color="' + color + '">' + escape(name.slice(at, at + q.length)) + "</font>"
           + escape(name.slice(at + q.length))
}

// Is this a sum, without "=" in front? Only clear cases: digits and a sign.
function isSum(text) {
    const t = text.trim()
    return /\d/.test(t) && /^[\d\s.,()+\-*\/^%]+$/.test(t) && /[\d)%]\s*[+\-*\/^]\s*[\d(.\-]/.test(t)
           && !/^\d+([\-\/.]\d+){2,}$/.test(t)                      // a date or a version
        || /^\d[\d.,]*\s*%\s*of\s*\d[\d.,]*$/i.test(t)
}
// What people type -> what qalc understands.
function forQalc(text) {
    return text.trim().replace(/([\d.]+)\s*%\s*of\s+/gi, "($1/100)*")
        // "-": one unit (3.1 mi), not a mix (3 mi + 188 yd + ...).
        .replace(/\s+(?:in|to)\s+(?=[a-z€$£°])/gi, " to -")
}
// qalc can also draw, load and run things, and build such a call from pieces of
// text. So no text (quotes) and only these functions; what gets past this still
// meets the closed box qalc runs in (Launcher.qml).
var FUNCTIONS = ("sqrt cbrt root abs exp ln log log2 log10 sin cos tan asin acos atan sinh cosh tanh round floor ceil trunc "
    + "min max mean average sum factorial gcd lcm mod rem").split(" ")
function safeSum(text) {
    text = text.replace(/(\d)\s?['"](?![\p{L}_])/gu, "$1 ")             // 5'3": feet and inches
    if (text.length >= 200 || /["'`\\;{}\n]/.test(text)) return false
    if (/command|plot|load|save|export|include|concatenate|char|function|base|dec\s*\(/i.test(text)) return false
    const calls = text.match(/[\p{L}_][\p{L}\p{N}_]*(?=\s*\()/gu) || []
    return calls.every(name => FUNCTIONS.indexOf(name.toLowerCase()) >= 0 || /^(in|to|of|pi|e|x)$/i.test(name))
}

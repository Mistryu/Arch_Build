// Text of a notification. It comes from anybody (a web page, a chat message):
// here it becomes plain text of a sane length; nothing is ever shown as markup.
.pragma library

// Characters that could hide or turn text around, and control characters.
const ODD = /[\u0000-\u0008\u000b-\u001f\u007f-\u009f\u200e\u200f\u202a-\u202e\u2066-\u2069]/g
// Only the tags notifications may use; "a < b" and unknown tags stay readable.
const TAGS = /<\/?(?:b|i|u|s|a|em|strong|tt|small|big|sub|sup|span|p|div|br|img|font|code|pre|ul|ol|li)(?:\s[^<>]*)?\s*\/?>/gi

function decode(s) {
    return s.replace(/&(lt|gt|quot|apos|nbsp|#\d{1,7}|#x[0-9a-f]{1,6});/gi, (all, e) => {
        const named = { lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " " }[e.toLowerCase()]
        if (named) return named
        const n = /^#x/i.test(e) ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10)
        return n > 0 && n <= 0x10ffff ? String.fromCodePoint(n) : all
    }).replace(/&amp;/g, "&")
}
function cut(s, most) {
    if (s.length <= most) return s
    // Not through the middle of an emoji.
    const c = s.charCodeAt(most - 1)
    return s.slice(0, c >= 0xd800 && c < 0xdc00 ? most - 1 : most) + "…"
}
// One line (names, titles, buttons). Titles are no markup, but some apps escape them anyway.
function line(s, most) {
    return cut(decode(String(s ?? "").slice(0, most * 4)).replace(/\s+/g, " ").replace(ODD, "").trim(), most)
}
function body(s, most) {
    const t = String(s ?? "").slice(0, most * 4).replace(/<br\s*\/?>|<\/p>/gi, "\n").replace(TAGS, "")
    return cut(decode(t).replace(/\r\n?/g, "\n").replace(ODD, "").replace(/\n[ \t]*(?:\n[ \t]*)+/g, "\n\n").trim(), most)
}
// A login code in the text ("123 456", "123-456", 4 to 8 digits), without its dash or
// space; "" = none. Only when title or text also speak of a code: a number alone is
// often a size, a year or a price (swaync offers those too).
const CODEWORD = /c[oó]d|kod|\bpin\b|\botp\b|passw|passc|has[łl]o|verif|weryf|2fa|one[- ]time|token/i
function code(text, title) {
    if (!CODEWORD.test(String(title ?? "") + " " + text)) return ""
    const m = /(?:^| )(\d{3}[- ]\d{3}|\d{4,8})(?= |$|\.|,)/m.exec(text)
    return m ? m[1].replace(/\D/g, "") : ""
}
// The address of the first web link (<a href>): offered as a button that
// names the real host. Only http and https; { url, host } or null.
function link(raw) {
    const m = /<a\s[^<>]*?href\s*=\s*(?:"([^"<>]*)"|'([^'<>]*)')/i.exec(String(raw ?? "").slice(0, 16000))
    const url = m ? decode(m[1] ?? m[2] ?? "").trim() : ""
    const h = /^https?:\/\/([a-z0-9.-]+(?::\d{1,5})?)(?:[\/?#][!-~]*)?$/i.exec(url)     // no user@, no spaces, plain ASCII
    return h && url.length <= 2000 ? { url: url, host: h[1].toLowerCase() } : null
}
// Web apps that get a look of their own (Note.qml). Brave sends their
// notifications as "Brave", with the site's address as the first line of the
// text; Brave writes that line itself, so a page can't pretend to be another.
// `id`: the web app's id, part of its launcher entry (= window class).
const SITES = {
    "web.whatsapp.com": { name: "WhatsApp", color: "#25d366", id: "hnpfjngllnobngcgfapefoaidbinmjnm" }
}
// { site, body } with the address taken out of the text, or null.
function site(raw, app, entry) {
    if (!/^(brave|chromium|google[- ]chrome)/i.test(app) && !/^(brave|chromium|google-chrome)/i.test(entry)) return null
    const s = String(raw ?? "").slice(0, 16000)
    const m = /^\s*(?:<a\s+href="https:\/\/([a-z0-9.-]+)\/?[^"<>]*">[^<]*<\/a>|([a-z0-9.-]+)[ \t]*(?=\n|$))\s*/i.exec(s)
    const host = m ? (m[1] ?? m[2]).toLowerCase() : ""
    if (Object.prototype.hasOwnProperty.call(SITES, host)) return { site: SITES[host], body: s.slice(m[0].length) }
    // Installed as an app, Brave may name the app itself and leave the address out.
    for (const h in SITES) if (entry.includes(SITES[h].id)) return { site: SITES[h], body: s }
    return null
}
function ago(t, now) {
    const m = Math.floor((now - t) / 60000)
    return m < 1 ? "now" : m < 60 ? m + " min ago"
         : m < 1440 ? Math.floor(m / 60) + " h ago" : Math.floor(m / 1440) + " d ago"
}

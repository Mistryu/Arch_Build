.pragma library
// What an entry of the clipboard history is, judged from its first characters,
// and how the list shows it. Plain functions, so they can be tested without a
// window. Everything here is only shown, nothing is opened or run.

const LINK = /^(?:https?:\/\/|ftp:\/\/|mailto:|www\.)\S+$/i
const PATH = /^(?:file:\/\/\/|~\/|\/)[^\0]*$/
// Code: one sure sign, or two of the weaker ones.
const SURE = [/^#!\s*\/\S+/, /^#include\s*[<"]/, /^\s*(?:def|class|fn|func)\s+\w+\s*\(.*\)\s*(?:->.*)?[:{]/, /^\s*\[?\s*\{\s*"[^"]*"\s*:.*[}\]…]\s*$/,
    /^(?:sudo|pacman|systemctl|journalctl|docker|npm|yay) \S/, /^git (?:add|commit|push|pull|clone|status|log|diff|checkout|switch|rebase|merge|reset)\b/]
const HINTS = [/[;{]\s*\}?\s*$/, /\b(?:function|def|class|fn|func|struct|interface|enum)\s+\w+\s*[({:<]/,
    /\b(?:const|let|var|local|readonly property)\s+[\w ]+\s*[=:]/, /^(?:import|from|using|package|require)\b\s*[\w<"'{(*.]/, /=>|->|::|===|!==|&&|\|\|/,
    /<\/[a-z][\w-]*>/i, /\b(?:return|elif|endif|esac|fi)\b[^.]*[;)}]/, /\$\(|\$\{|"\$\w/, /\bselect\b.+\bfrom\b/i, /\w\([^)]*\)\s*[;{]/]

// Looks like a password or a key: one "word" with at least three of small,
// capital, digit and sign, or a known start. Only a guess, so it is hidden, not
// removed. A password made of plain words is not noticed.
const KEYS = /^(?:gh[pousr]_|github_pat_|glpat-|sk-|xox[abprs]-|AKIA|eyJ[\w-]+\.)\S+$|^-----BEGIN [A-Z ]*PRIVATE KEY/
function secret(text) {
    const t = text.trim()
    if (KEYS.test(t)) return true
    if (/\s/.test(t) || t.length < 8 || t.length > 128) return false
    if (/^[\w.+-]+@[\w-]+(?:\.[\w-]+)+$/.test(t)) return false                      // mail address
    if (/^[\w.-]+\.[a-z][a-z0-9]{0,4}$/i.test(t)) return false                     // file name, web address
    if (/^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(t)) return false      // UUID
    return [/[a-z]/, /[A-Z]/, /[0-9]/, /[^A-Za-z0-9]/].filter(c => c.test(t)).length > 2
}

// "#rgb", "#rrggbbaa", "rgb(1, 2, 3)", "hsl(120 50% 50% / 0.5)" as { r, g, b, a }, 0..1.
function colour(text) {
    const t = text.trim().toLowerCase()
    let m = /^#([0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$/.exec(t)
    if (m) {
        const h = m[1].length < 6 ? m[1].replace(/./g, "$&$&") : m[1]
        const v = i => parseInt(h.slice(i, i + 2), 16) / 255
        return { r: v(0), g: v(2), b: v(4), a: h.length === 8 ? v(6) : 1 }
    }
    m = /^(rgb|hsl)a?\(\s*([\d.]+)(?:deg)?[\s,]+([\d.]+)(%?)[\s,]+([\d.]+)(%?)(?:\s*[,\/]\s*([\d.]+)(%?))?\s*\)$/.exec(t)
    if (!m) return null
    const one = v => Math.max(0, Math.min(1, v))
    const a = m[7] === undefined ? 1 : one(m[7] / (m[8] ? 100 : 1))
    if (m[1] === "rgb") return { r: one(m[2] / 255), g: one(m[3] / 255), b: one(m[5] / 255), a: a }
    const h = m[2] % 360 / 60, s = one(m[3] / 100), l = one(m[5] / 100)
    const c = (1 - Math.abs(2 * l - 1)) * s, x = c * (1 - Math.abs(h % 2 - 1)), n = l - c / 2
    const [r, g, b] = [[c, x, 0], [x, c, 0], [0, c, x], [0, x, c], [x, 0, c], [c, 0, x]][Math.floor(h)]
    return { r: one(r + n), g: one(g + n), b: one(b + n), a: a }
}

// row: one entry from clipboard-data. Adds kind, glyph, name, sub (second line, may be "") and what the search looks at.
function describe(row) {
    const t = row.text, r = Object.assign({ colour: null, sub: "" }, row)
    const as = (kind, label, glyph, name, sub) => {
        r.kind = kind; r.label = label; r.glyph = glyph; r.name = name; r.sub = sub
        r.find = label + " " + (kind === "image" || kind === "binary" ? sub : t)
        return r
    }
    if (row.image) return as("image", "Image", "󰋩", "Image", row.image.w + " × " + row.image.h + "  ·  " + row.image.format + (row.image.size ? "  ·  " + row.image.size : ""))
    if (row.binary) return as("binary", "Data", "󰈔", "Data", "Neither text nor a picture")
    r.colour = colour(t)
    if (r.colour) return as("colour", "Colour", "󰏘", t, "Colour")
    if (LINK.test(t)) {
        const host = t.replace(/^[a-z]+:(\/\/)?/i, "").split(/[\/?#]/)[0]
        return as("link", "Link", "󰌹", t, "Link  ·  " + host.slice(host.lastIndexOf("@") + 1))
    }
    // One path; several copied files come with more "/x" after a space.
    if (PATH.test(t) && t.length > 1 && t.length < 400 && !/^\/[\/*]/.test(t) && !/ (?:file:\/)?\//.test(t) && !/[;{}|]/.test(t) && !/^\/\S+ -/.test(t)) {
        const p = t.replace(/^file:\/\//, "").replace(/\/$/, "")
        const at = p.lastIndexOf("/")
        return as("path", "File", t.endsWith("/") ? "󰉋" : "󰈔", p.slice(at + 1) || p, p.slice(0, at) || "/")
    }
    if (secret(t)) {
        as("secret", "Hidden", "󰌾", "••••••••••••", "Looks like a password")
        r.find = "hidden password"                    // typing must not find out what is in it
        return r
    }
    if (SURE.some(h => h.test(t)) || HINTS.filter(h => h.test(t)).length > 1) return as("code", "Code", "󰅩", t, "")
    return as("text", "Text", "󰈙", t, "")
}

// The part of a long text with the typed word in it, so the match can be seen.
function around(text, at) { return at > 50 ? "…" + text.slice(at - 20, at + 260) : text.slice(0, 280) }

function size(bytes) {
    return bytes < 1024 ? bytes + (bytes === 1 ? " byte" : " bytes") : bytes < 1048576 ? (bytes / 1024).toFixed(1) + " KiB" : (bytes / 1048576).toFixed(1) + " MiB"
}

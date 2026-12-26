.pragma library
// What people type -> what qalc understands, and what qalc says -> what is
// shown. Used by Qalc.qml; plain functions, so they can be tested without a
// window. The rule: a sum that can be read in two ways is asked back or
// explained, never answered silently.

// ---- What may reach qalc ----
// qalc has functions that run programs, read and write files, and others that build
// such a call from pieces of text. So: only the functions named here, and no text.
// A harmless function written without brackets can still get through ("latex 5");
// nothing here is the last barrier: that is the closed box (`box` below).
// The launcher script reads this line too (rofi fallback): keep it one line.
var FUNCTIONS = "sqrt cbrt root abs sgn exp ln log log2 log10 lg lb sin cos tan cot sec csc asin acos atan atan2 arcsin arccos arctan arccot sinh cosh tanh asinh acosh atanh round floor ceil trunc int frac min max mean average median sum total product factorial binomial perm gcd lcm mod rem div hypot pow solve isprime days"
const allowed = FUNCTIONS.split(" ")
// Other names for them, also Polish ones.
const names = { tg: "tan", ctg: "cot", ctan: "cot", arctg: "arctan", arcctg: "arccot", nwd: "gcd", nww: "lcm", ncr: "binomial", npr: "perm" }
const forbidden = /command|plot|load|save|export|include|exrates|concat|expression|^(char|function|code|process|processm|replace|register|stack|title|message|error|warning|while|for|foreach|if|dsolve|genvector|matrix|rand|randn|string)$/i
// Functions of one number: a comma inside is a decimal comma ("sqrt(2,25)").
const single = ["sqrt", "cbrt", "sin", "cos", "tan", "cot", "sec", "csc", "asin", "acos", "atan", "arcsin", "arccos", "arctan", "arccot", "sinh", "cosh", "tanh",
                "asinh", "acosh", "atanh", "ln", "log2", "log10", "lg", "lb", "exp", "abs", "sgn", "floor", "ceil", "trunc", "int", "frac", "factorial", "isprime"]
const angles = /^(sin|cos|tan|cot|sec|csc)$/
const between = /^(mod|rem|div|and|or|xor|not)$/i
// After "to": ways to write a number. Everything else is a unit.
const forms = /^(hex|hexadecimal|bin|binary|oct|octal|dec|decimal|decimals|duo|duodecimal|roman|base|bases|bcd|time|sexa|sexagesimal|fp\d+|fraction|factors|factor|sci|scientific|eng|engineering|simple|unicode|utc|calendars|optimal|mixed|prefix|rectangular|polar|cis|angle|phasor|exponential|bijective|partial)\d*$/i
const amounts = { tys: "1000", thousand: "1000", mln: "1000000", million: "1000000", mld: "1000000000" }
const units = { "zł": "PLN", zl: "PLN", kmh: "(km/h)", kbps: "(kbit/s)", mbps: "(Mbit/s)", gbps: "(Gbit/s)",
                degc: "°C", degf: "°F", celsius: "°C", fahrenheit: "°F", grad: "gon" }
// qalc knows some units only as a product (kWh, Nm).
function unit(w) {
    const m = /^([kKMGTm]?)([wW]|A|VA)h$/.exec(w)
    if (m) return "(" + (m[1] === "K" ? "k" : m[1]) + m[2].replace("w", "W") + "*h)"
    if (/^[kMGT]b$/.test(w)) return w + "it"       // qalc's Mb is a megabarn
    return w === "Nm" ? "(N*m)" : units[w.toLowerCase()] ?? w
}
// The last look at what goes to qalc, whatever the reading above it did: only
// dates in quotes, only known calls.
function safe(expr) {
    const bare = expr.replace(/"\d{4}-\d\d-\d\d"/g, "0")
    if (/["'`\\\[\]{}#@?\n\r:]/.test(bare)) return false
    return (bare.match(/[^\s\d.+\-*\/^()%!;,=<>&|×²³¹⁰⁴-⁹][^\s+\-*\/^()%!;,=<>&|×]*(?=\s*\()/g) ?? [])
        .every(w => allowed.includes(w) || between.test(w) || w === "to")
}
// The box: qalc sees programs and libraries, read-only, and its exchange rates.
// No home folder, no network, no desktop. At most 2 seconds and 700 MB; when
// `timeout` or bwrap ends, everything inside ends too. No bubblewrap = no answer.
function box(home, data) {
    return ["prlimit", "--core=0", "--cpu=2", "--as=700000000", "timeout", "2",
        "bwrap", "--unshare-all", "--die-with-parent", "--new-session", "--clearenv",
        "--ro-bind", "/usr", "/usr", "--symlink", "usr/lib", "/lib", "--symlink", "usr/lib", "/lib64", "--symlink", "usr/bin", "/bin",
        "--ro-bind-try", "/etc/localtime", "/etc/localtime", "--dev", "/dev", "--proc", "/proc", "--tmpfs", "/tmp", "--tmpfs", "/home",
        "--ro-bind-try", (data || home + "/.local/share") + "/qalculate", "/home/.local/share/qalculate",
        // "." in, "." out, and messages in English, which `explain` reads.
        "--setenv", "HOME", "/home", "--setenv", "PATH", "/usr/bin", "--setenv", "LC_ALL", "C.UTF-8", "qalc"]
}

// ---- Reading ----
// One written number, with its comma or dots. inList: between the brackets of a
// function, where a comma may also stand between two values.
function number(raw, inList) {
    const commas = raw.split(",").length - 1, dots = raw.split(".").length - 1
    const bad = { problem: "Unclear number: " + raw }
    if (commas && dots) {                         // 1.234,5 and 1,234.5: the last one is the decimal sign
        const dec = raw.lastIndexOf(",") > raw.lastIndexOf(".") ? "," : ".", at = raw.lastIndexOf(dec)
        const whole = raw.slice(0, at)
        if (inList || whole.includes(dec) || !/^\d{1,3}([.,]\d{3})+$/.test(whole)) return bad
        return { text: whole.replace(/[.,]/g, "") + "." + raw.slice(at + 1) }
    }
    if (commas > 1 || dots > 1) {
        // max(1,500,2): 1500 and 2, or three numbers?
        if (inList && commas > 1) return /,\d{3}(?!\d)/.test(raw) ? { problem: "Write ; between the values: " + raw.replace(/,/g, "; ") } : { text: raw.replace(/,/g, ";") }
        return /^\d{1,3}(,\d{3})+$|^\d{1,3}(\.\d{3})+$/.test(raw) ? { text: raw.replace(/[.,]/g, "") } : bad
    }
    if (commas && inList) return { problem: "Is " + raw + " one number or two? Write " + raw.replace(",", ".") + " or " + raw.replace(",", "; ") }
    const text = raw.replace(",", ".").replace(/^\./, "0.")
    const note = /^[1-9]\d{0,2}[.,]\d{3}$/.test(raw)
        ? raw + " is read as " + parseFloat(text) + ". Thousands: " + raw.replace(/[.,]/, "") : ""
    return { text: text, note: note }
}
function date(y, m, d) {
    const t = new Date(Date.UTC(+y, +m - 1, +d))
    return t.getUTCMonth() === +m - 1 && t.getUTCDate() === +d ? '"' + y + "-" + ("0" + +m).slice(-2) + "-" + ("0" + +d).slice(-2) + '"' : ""
}

// { expr, unit } for qalc (unit: what it should be turned into), with a note to
// show and `base`, the sum without its "to ..."; or { problem }; or
// { incomplete: true } while something is missing.
function read(typed) {
    if (typed.length > 300) return { problem: "Too long for one calculation" }
    let note = ""
    const s = typed.replace(/[\s\u00a0\u2000-\u200a\u202f]/g, " ").replace(/[−–—]/g, "-").replace(/[·⋅∙•∗]/g, "*").replace(/[÷⁄∕]/g, "/").replace(/→/g, "->")
        .replace(/[’‘´′]/g, "'").replace(/[″”]/g, '"').replace(/√/g, " sqrt").replace(/µ/g, "μ")
        .replace(/° +(?=[CFK]\b)/g, "°").replace(/^ *=+|[ =]+$/g, "").trim()
        // 1h30m, 2 h 30 min, 10:30: one time. Any other ":" divides, as in school.
        .replace(/(^|[^\d.,])(\d+) ?h ?([0-5]?\d) ?(?:min|m)(?![A-Za-z\d\/^²³])|(^|[^\d.,])(\d+)h([0-5]\d)(?![A-Za-z\d.,:])/g,
                 (all, a, h, m, a2, h2, m2) => (a ?? a2) + "(" + (h ?? h2) + " h+" + (m ?? m2) + " min)")
        .replace(/(^|[^\d.,:])(\d{1,2}):([0-5]\d)(?::([0-5]\d))?(?![\d:.,])/g, (all, a, h, m, sec) => {
            note = all.slice(a.length) + " is read as a time" + (sec ? "" : ". To divide: " + h + "/" + m)
            return a + "(" + h + " h+" + m + " min" + (sec ? "+" + sec + " s" : "") + ")"
        })
    if (!s) return { incomplete: true }
    const odd = /[^ -~°€£¥²³¹⁰⁴-⁹×πμΩ±∞≈≤≥≠¼½¾ÅąćęłńóśźżĄĆĘŁŃÓŚŹŻ]|[#\\`@\[\]{}?_~]|:=/.exec(s)
    if (odd) return { problem: "“" + odd[0] + "” does not belong in a calculation" }

    // Which brackets hold a list written with ";" or ", ": there "2,5" is a number.
    const lists = {}, open = []
    for (let i = 0; i < s.length; i++) {
        if (s[i] === "(") open.push(i)
        else if (s[i] === ")") { if (!open.length) return { problem: "A bracket closes that was never opened" }; open.pop() }
        else if (open.length && (s[i] === ";" || (s[i] === "," && s[i + 1] === " "))) lists[open[open.length - 1]] = true
    }

    const out = []                                // { t: "num" | "word" | "fn" | "op" | "(" | ")", v, at: where in s }
    const frames = []                             // the open brackets: can a comma be a separator here?
    let i = 0
    const last = () => out.length ? out[out.length - 1] : null
    const add = (t, v, more) => out.push(Object.assign({ t: t, v: v, at: i }, more))
    while (i < s.length) {
        const rest = s.slice(i), p = last(), frame = frames[frames.length - 1]
        const afterValue = p && (p.t === "num" || p.t === ")" || p.t === "word" || p.v === "%" || p.v === "!")
        let m
        if (rest[0] === " ") { i++; continue }
        if ((m = /^0[xX][0-9a-fA-F]+|^0[bB][01]+(?!\d)|^0[oO][0-7]+(?!\d)/.exec(rest))) { add("num", m[0].toLowerCase(), { raw: m[0] }); i += m[0].length; continue }
        // 2026-12-24 and 24.12.2026 are days, not sums.
        if ((!p || p.t !== "num") && ((m = /^(\d{4})-(\d\d)-(\d\d)(?![\d.,-])/.exec(rest)) || (m = /^(\d\d?)\.(\d\d?)\.(\d{4})(?![\d.,])/.exec(rest)))) {
            const day = m[1].length === 4 ? date(m[1], m[2], m[3]) : date(m[3], m[2], m[1])
            if (day) { add("num", day, { raw: m[0], day: true }); i += m[0].length; continue }
        }
        if (/^\d/.test(rest) || (/^[.,]\d/.test(rest) && !afterValue)) {
            m = /^\d{1,3}(?:'\d{3})+(?![\d'])(?:[.,]\d+)?|^\d{1,3}(?: \d{3})+(?![\d ]*\d)(?:[.,]\d+)?(?![\d.,]*\d)/.exec(rest)
            const raw = m ? m[0] : /^(?:\d|[.,](?=\d))+/.exec(rest)[0]
            if (p && p.t === "num") return { problem: "Something is missing between " + p.raw + " and " + raw }
            const n = number(raw.replace(/[ ']/g, ""), !!frame && frame.comma)
            if (n.problem) return n
            if (n.note) note = n.note
            if (p && p.t === ")") add("op", "*")
            const at = i
            i += raw.length
            const e = /^[eE][+-]?\d+/.exec(s.slice(i))
            if (e) i += e[0].length
            else if (/^\.(?![.\d])/.test(s.slice(i))) i++          // "5." is 5
            out.push({ t: "num", v: n.text + (e ? e[0] : ""), raw: raw, at: at })
            continue
        }
        if (/^% *$/.test(rest) && p && (p.v === "->" || /^(to|in|as)$/i.test(p.v))) { add("word", "percent"); break }
        // 2x3: a times sign. "x" stays the unknown everywhere else.
        if (/^[xX] *[\d(.,]/.test(rest) && p && (p.t === "num" || p.t === ")")) { add("op", "*"); i++; continue }
        if (rest[0] === "'" || rest[0] === '"') {                  // 5'3": feet and inches, nothing else
            if (!p || p.t !== "num" || p.day) return { problem: "“" + rest[0] + "” does not belong here" }
            add("word", rest[0] === "'" ? "foot" : "inch"); i++; continue
        }
        if ((m = /^°?[A-Za-zμΩπÅąćęłńóśźżĄĆĘŁŃÓŚŹŻ]+\d*|^[€£¥$°]/.exec(rest))) {
            const w = m[0], low = w.toLowerCase(), call = /^ *\(/.test(rest.slice(w.length))
            if (p && p.t === "num" && amounts[low]) { p.v = "(" + p.v + "*" + amounts[low] + ")"; i += w.length; continue }
            // base, dec, ...: only after "to", as a way to write the result. As calls they
            // work out a text, and qalc takes them without brackets too.
            const after = p && /^(->|to|in|as)$/i.test(p.v)
            if (!after && /^(base|dec|hex|oct|bin|duo|roman|bijective|bcd|number)$/.test(low))
                return { problem: call ? "Unknown function: " + w : "“" + w + "” comes after to: 255 to hex" }
            if (forbidden.test(low)) return { problem: "Not possible in this calculator" }
            if (low === "gr" && p) return { problem: "gr is not clear: write g for grams, or 0.50 zł" }
            const fn = names[low] ?? low
            if (allowed.includes(fn) && !between.test(fn) && !(rest[w.length] !== "(" && (fn === "days" || (p && (p.t === "num" || p.t === ")") && /^(min|sec)$/.test(fn))))
                && !after) add("fn", fn)
            else if (between.test(fn) && call && (!p || p.t !== "num" && p.t !== ")" && p.t !== "word")) add("fn", fn)
            else if (call && rest[w.length] === "(" && !/^(pi|π|e|x|to|in|as|of|z)$/i.test(w) && !between.test(w)) return { problem: "Unknown function: " + w }
            else add("word", w)
            i += w.length; continue
        }
        if (rest[0] === "(") {
            // 8/2(2+2): from left to right, like a written "×" (16, as on a phone).
            // A bracket after any other word multiplies too: no call but the known ones.
            if (p && (p.t === "num" || p.t === ")" || (p.t === "word" && !between.test(p.v) && !/^(to|in|as|of|z)$/i.test(p.v)))) add("op", "*")
            frames.push({ comma: !lists[i] && !!p && p.t === "fn" && !single.includes(p.v), fn: p && p.t === "fn" ? out.length - 1 : -1 })
            add("(", "("); i++; continue
        }
        if (rest[0] === ")") {
            if (p && p.t === "(") return { problem: "Nothing between the brackets" }
            const f = frames.pop()
            // sum(1; 2; 3) adds up; qalc's own sum() is a series over x.
            if (f && f.fn >= 0 && out[f.fn].v === "sum" && !out.slice(f.fn).some(x => x.v === "x")) out[f.fn].v = "total"
            add(")", ")"); i++; continue
        }
        if (rest[0] === "," || rest[0] === ";") {
            if (i === s.length - 1) return { incomplete: true }
            if (!frame) return { problem: rest[0] === "," ? "What does the comma do here?" : "One calculation at a time" }
            add("op", ";"); i++; continue
        }
        if (rest[0] === ":") { add("op", "/"); i++; continue }
        m = /^(->|\*\*|\/\/|<<|>>|<=|>=|==|!=|&&|\|\||\+\/-)/.exec(rest)
        if (rest[0] === "=" && out.length === 1 && p.t === "word") return { problem: "Nothing can be stored here" }
        add("op", m ? m[0] : rest[0]); i += m ? m[0].length : 1
    }

    // ---- Still being typed ----
    const end = last(), before = out[out.length - 2]
    if (end.t === "(" || end.t === "fn" || (end.t === "op" && !/^[%!²³¹⁰⁴-⁹|¼½¾∞]$/.test(end.v))
        || (end.t === "word" && (/^(to|of|as|mod|rem|div)$/i.test(end.v) || (end.v === "in" && before && before.t === "word")))) return { incomplete: true }
    if (out[0].t === "word" && /^(to|as|of)$/i.test(out[0].v)) return { problem: "A sign is out of place" }
    // Every bracket and the end of the sum need a value in front.
    for (let k = 1; k < out.length; k++)
        if (out[k].t === ")" && out[k - 1].t === "op" && !/^[%!²³¹⁰⁴-⁹|¼½¾∞]$/.test(out[k - 1].v)) return { problem: "A sign is out of place" }

    // "sin 30°" is sin(30°); qalc would take the sine of 30 and turn that into degrees.
    for (let k = 0; k < out.length - 2; k++) {
        if (out[k].t !== "fn" || !angles.test(out[k].v) || out[k + 1].t === "(") continue
        const at = out[k + 1].v === "-" ? k + 2 : k + 1
        if (out[at].t === "num" && out[at + 1] && /^(°|deg|degrees?|rad|radians?|grad|gon)$/i.test(out[at + 1].v)) {
            out.splice(at + 2, 0, { t: ")", v: ")", at: out[at + 1].at })
            out.splice(k + 1, 0, { t: "(", v: "(", at: out[k].at })
        }
    }

    // ---- "in" / "to" a unit: the last one counts (5 in to cm; 5 ft 3 in) ----
    let to = -1
    for (let k = 1; k < out.length - 1; k++)
        if ((out[k].v === "->" || (out[k].t === "word" && /^(in|to|as)$/i.test(out[k].v))) && (out[k + 1].t === "word" || out[k + 1].t === "(")
            && (out[k - 1].t !== "op" || /^[%!²³]$/.test(out[k - 1].v))) to = k
    if (to < 0 && out.some((x, k) => k > 0 && (x.v === "->" || /^to$/i.test(x.v)))) return { problem: "“to” needs a unit: 5 km to miles" }
    const form = to > 0 && forms.test(out[to + 1].v)
    if (to > 0 && !form && out.slice(to + 1).some(x => /^[-+%=<>;]$/.test(x.v))) return { problem: "“to” comes last: (5 m + 1 cm) to cm" }
    if (to > 0 && form && out[to + 1].v.toLowerCase() !== "utc" && out.slice(to + 2).some(x => x.t !== "num" && x.t !== "word")) return { problem: "“to” comes last: (5 + 1) to hex" }

    // ---- Temperatures ----
    // "20 C to F" and "20 C + 5 C" are about the weather, not about coulombs and farads.
    const words = out.filter((x, k) => x.t === "word" && k !== to && !/^(of|z)$/i.test(x.v) && !between.test(x.v))
    const degree = x => x.t === "word" && /^°[CF]$/.test(unit(x.v))
    if (words.length && words.every(x => /^[CFK]$/.test(x.v) || degree(x)))
        for (const x of words) if (/^[CF]$/.test(x.v)) { x.v = "°" + x.v; x.sign = true }
    const main = to > 0 ? out.slice(0, to) : out
    if (main.some(degree)) {
        const terms = [[]]
        let depth = 0
        main.forEach((x, k) => {
            depth += x.t === "(" ? 1 : x.t === ")" ? -1 : 0
            if (depth === 0 && /^[-+]$/.test(x.v) && k > 0 && (main[k - 1].t !== "op" || main[k - 1].v === "%")) terms.push([])
            else terms[terms.length - 1].push(x)
        })
        const kinds = main.filter(degree).map(x => unit(x.v))
        if (terms.length > 1 && terms.some(t => !t.some(x => degree(x) || x.v === "K") && t[t.length - 1].v !== "%"))
            return { problem: "Degrees of what? Write the unit on both sides: 20 °C + 5 °C" }
        if (terms.length > 1 && kinds.some(k => k !== kinds[0])) return { problem: "Temperatures in two units cannot be added" }
    }

    const kind = to < 0 && main.find(degree)      // 20 °C stays that; qalc would show °F

    // ---- Percent, and back to text ----
    // The value that ends at k: where does it start?
    const start = k => {
        for (let depth = 0; k >= 0; k--) {
            if (out[k].t === ")") depth++
            else if (out[k].t === "(") depth--
            if (depth === 0) break
        }
        return k > 0 && out[k - 1].t === "fn" ? k - 1 : Math.max(0, k)
    }
    const parts = out.map((x, k) => k === to ? "to" : x.t === "word" ? unit(x.v) : x.v)
    out.forEach((x, k) => {
        const n = out[k + 1]
        if (x.v !== "%" || !k || (out[k - 1].t !== "num" && out[k - 1].t !== ")")) return
        const from = start(k - 1), of = n && /^(of|z)$/i.test(n.v)
        let b = from - 1
        if (b > 0 && /^[-+]$/.test(out[b].v) && /^(\^|\*\*)$/.test(out[b - 1].v)) b--          // 2^-10%
        const f = b >= 0 ? out[b].v : ""
        const factor = /^[*\/×]$/.test(f) && !(n && (n.t === "num" || n.t === "word" || n.t === "(" || n.t === "fn"))
        // "* 10%", "/ 10%" and powers: a factor. "200 + 10%" stays: qalc means 220 too.
        if (!of && !factor && !/^(\^|\*\*)$/.test(f) && !(n && /^(\^|\*\*|[²³¹⁰⁴-⁹])$/.test(n.v))) return
        parts[from] = "(" + parts[from]
        parts[k] = of ? "/100)*" : "/100)"
        if (of) parts[k + 1] = ""
    })
    let expr = "", target = ""
    parts.forEach((v, k) => {
        if (v === "") return
        if (k === to) {
            target = form ? "" : parts.slice(k + 1).join(" ").trim()
            // "-": one unit (3.1 mi), not a mix (3 mi + 188 yd + ...).
            expr += target ? " to -" : " to "
            return
        }
        const p = out[k - 1]
        const tight = k === 0 || k - 1 === to || (out[k].t === "(" && p.t === "fn") || out[k].t === "op" || out[k].t === ")" || p.t === "op" || p.t === "("
        expr += (tight ? "" : " ") + v
    })
    // Words that are operators need their spaces, also next to a sign ("5 mod -3").
    expr = expr.replace(/\b(mod|rem|div|and|or|xor|not)(?=[-+\d])/gi, "$1 ").trim()
    if (kind) expr += " to -" + unit(kind.v)
    if (!safe(expr)) return { problem: "Not possible in this calculator" }

    let base = to > 0 ? s.slice(0, out[to].at) : s
    for (const x of words.filter(w => w.sign && w.at < base.length).reverse()) base = base.slice(0, x.at) + "°" + base.slice(x.at)
    base = base.trim() + ")".repeat(Math.max(0, base.split("(").length - base.split(")").length))
    return { expr: expr, unit: target, asked: target ? s.slice(out[to + 1].at) : "", form: form, note: note, base: base, isDate: out.some(x => x.day) }
}
// What to go on with after a result: the number itself when it is all there,
// otherwise the sum in brackets ("1/3", "255 to oct" and "5 km to miles" show
// something else than what they are). "" = there is nothing to go on with.
function again(sum, result, about) {
    if (/^(true|false)$/.test(result) || / or |=/.test(result) || /=|<|>/.test(sum.base)) return ""
    if (!about && !sum.unit && !sum.form && /^-?\d+(\.\d+)?$/.test(result)) return result[0] === "-" ? "(" + result + ")" : result
    return /^[\d.]+$/.test(sum.base) || /^\([^()]*\)$/.test(sum.base) ? sum.base : "(" + sum.base + ")"
}

// The last line of `qalc -t`, with signs that other programs understand (a real "-").
function result(text) {
    const lines = text.trim().split("\n")
    return lines[lines.length - 1].replace(/−/g, "-").replace(/"/g, "").replace(/ {2,}/g, " ").trim()
}
// Did a value come out, or only the question again ("1 / 0", "tan(1.57)", "9^387420489")?
function solved(r) { return r !== "" && !/[A-Za-z∫]\(|\/ 0(?!\.?\d)|^-?[\d.]+\^|^0⁰$|∫/.test(r) }

// The long answer: { reading, about, note, problem }.
function explain(text) {
    const at = text.indexOf("Parsing mode:")       // it asks how to read "1/2pi", and goes on
    const lines = (at < 0 ? text : text.slice(at + 13)).split("\n").map(l => l.trim()).filter(l => l)
    const said = lines.filter(l => /^(error|warning):/.test(l)).join("\n")
    const main = lines.find(l => !/^(error|warning):/.test(l)) ?? ""
    let cut = 0                                    // the first " = " outside brackets
    for (let i = 0, depth = 0; i < main.length && !cut; i++) {
        if (main[i] === "(") depth++
        else if (main[i] === ")") depth--
        else if (depth === 0 && /^ [=≈] /.test(main.slice(i, i + 3))) cut = i
    }
    if (lines.some(l => /^x (=|<|>|≤|≥|≠) /.test(l))) cut = 0         // an equation: its answer says it all
    const a = { reading: main.slice(0, cut).trim().replace(/"/g, ""), about: main.includes("≈"), note: "", problem: "" }
    let m
    if ((m = /(?:characters )?"([^"]*)" (?:is not a|\(not a) valid/.exec(said))) a.problem = "Unknown: " + m[1]
    else if (/Division by zero/i.test(said)) a.problem = "Cannot divide by zero"
    else if (/overflow|too large/i.test(said)) a.problem = "Too large to work out"
    else if (/Misplaced|Empty expression/i.test(said)) a.problem = "A sign is out of place"
    else if ((m = /^error: (.*)/m.exec(said))) a.problem = m[1]
    else if ((m = /been (\d+) days since the exchange rates/.exec(said))) {
        const d = new Date()
        d.setDate(d.getDate() - Number(m[1]))
        a.note = "Exchange rates of " + d.getDate() + " " + ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.getMonth()] + " " + d.getFullYear() + " (not updated by itself)"
    } else if (/log\(\) with a single/.test(said)) a.note = "log is ln here. Base 10: log10"
    else if ((m = /^warning: (.*)/m.exec(said))) a.note = m[1]
    return a
}
// Worth showing how it was read? Not when it only repeats what was typed.
function same(reading, typed) {
    const bare = t => t.replace(/[\s()]/g, "").replace(/−/g, "-").replace(/×/g, "*")
    return bare(reading) === bare(typed)
}
// "5 kg to m" gives 5 kg without a word: is the result in the unit asked for?
// one: what "1 <unit>" looks like.
function inUnit(result, one) {
    const bare = t => t.replace(/[-+]?\d+(\.\d+)?(E[-+]?\d+)?/g, "").trim()
    const single = t => bare(t).replace(/([a-z]{3,})s(?![A-Za-z])/g, "$1")   // 80 megabits/s, 1 megabit/s
    const a = single(result), b = single(one)
    return b === "" || a === b
}

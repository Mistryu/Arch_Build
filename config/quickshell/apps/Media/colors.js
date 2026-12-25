.pragma library
// Colours of the media card: taken from the cover, but always readable.
// Contrast as in WCAG: 4.5 is needed for text, 3 for big shapes.

function light(c) {
    const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
    return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b)
}
function contrast(a, b) {
    const x = light(a), y = light(b)
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
}
function mix(a, b, part) {                      // part 0 = a, 1 = b
    return Qt.rgba(a.r + (b.r - a.r) * part, a.g + (b.g - a.g) * part, a.b + (b.b - a.b) * part, 1)
}

// The most colourful of the cover's main colours; null for a grey cover.
function lively(colors) {
    let best = null, most = 0.12
    for (let i = 0; i < colors.length; i++) {
        const c = colors[i]
        const chroma = Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b)
        if (chroma > most) { most = chroma; best = c }
    }
    return best
}

// `c` moved towards white (dark theme) or black (light theme) until it stands
// out from the background.
function accent(c, back, ratio) {
    const goal = light(back) < 0.3 ? Qt.rgba(1, 1, 1, 1) : Qt.rgba(0, 0, 0, 1)
    for (let part = 0; part <= 1; part += 0.05) {
        const m = mix(c, goal, part)
        if (contrast(m, back) >= ratio) return m
    }
    return goal
}

// A background with some of `c` in it, as much as the texts on it allow.
// `texts`: [colour, contrast it needs] ...; a theme that is below that anyway
// keeps nine tenths of its own contrast.
function tint(c, back, texts, most) {
    for (let part = most; part > 0.02; part -= 0.02) {
        const m = mix(back, c, part)
        if (texts.every(t => contrast(t[0], m) >= Math.min(t[1], 0.9 * contrast(t[0], back)))) return m
    }
    return back
}

// Black or white, whichever reads better on `c`.
function on(c) { return light(c) > 0.18 ? Qt.rgba(0.05, 0.05, 0.08, 1) : Qt.rgba(1, 1, 1, 1) }

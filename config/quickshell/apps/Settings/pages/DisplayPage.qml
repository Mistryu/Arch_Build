// Display & Monitor: per screen mode, scale, rotation, position, on / off,
// mirror; night light; brightness.
//
// Screen changes are edited here (nothing happens) and sent with Apply.
// settingsctl only TRIES them: the window asks "Keep these settings?" with a
// 15 s countdown; without an answer settingsctl's own timer goes back to the
// saved config, even if this app has gone away. Like KDE's "keep display
// configuration?". Kept layouts are saved per machine (settings overrides).
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "display"

    property var edit: null              // output name -> settings, while something was changed here
    readonly property var monitors: d.monitors || []
    readonly property var now: currentLayout()
    readonly property var layout: edit || now          // what the rows and the preview show

    function modeOf(m) { return m.width + "x" + m.height + "@" + m.refreshRate.toFixed(2) }
    // The modes to offer: what the screen reports, each once. A virtual machine's
    // screen (Virtual-1) reports only a few usual sizes but can show any, so the
    // laptop sizes missing there are added. The mode in use is always listed.
    readonly property var virtualModes: ["3840x2400@60.00", "2880x1800@60.00", "2560x1600@60.00", "1920x1200@60.00"]
    function modesFor(m) {
        const size = v => v.split("@")[0]
        const out = [...new Set((m.availableModes || []).map(v => v.replace("Hz", "")))]
        const add = v => { if (!out.some(o => size(o) === size(v))) out.push(v) }
        if (!m.disabled && out.indexOf(modeOf(m)) < 0) out.unshift(modeOf(m))
        if (/^Virtual-/.test(m.name)) virtualModes.forEach(add)
        // Largest first, then the fastest: virtual screens report them unsorted.
        const key = v => v.split(/[x@]/).map(Number)
        return out.sort((a, b) => {
            const p = key(a), q = key(b)
            return q[0] * q[1] - p[0] * p[1] || q[0] - p[0] || q[2] - p[2]
        })
    }
    function currentLayout() {
        const out = {}
        for (const m of monitors) {
            out[m.name] = m.disabled ? { disabled: true }
                : { mode: modeOf(m), x: m.x, y: m.y, scale: m.scale, transform: m.transform,
                    mirror: m.mirrorOf === "none" ? "" : m.mirrorOf }
        }
        return out
    }
    function same(a, b) { return JSON.stringify(a) === JSON.stringify(b) }
    function setEdit(n) { edit = same(n, now) ? null : n }
    function change(name, field, value) {
        const n = JSON.parse(JSON.stringify(layout))
        if (field === "disabled") {
            // Switching back on: start from the preferred mode, next to the others.
            n[name] = value ? { disabled: true } : (now[name].disabled ? { mode: "preferred", scale: 1, transform: 0, mirror: "" } : now[name])
        } else {
            n[name][field] = value
        }
        setEdit(n)
    }
    // Was this field of this screen changed here? (yellow bar; `u` puts it back)
    function touched(name, field) {
        if (!edit) return false
        const a = edit[name] || {}, b = now[name] || {}
        return field === "disabled" ? !!a.disabled !== !!b.disabled : !same(a[field], b[field])
    }
    function restore(name, field) {
        const n = JSON.parse(JSON.stringify(layout))
        if (field === "disabled" || n[name].disabled) n[name] = now[name]
        else n[name][field] = now[name][field]
        setEdit(n)
    }
    // Apply sends only the screens that differ, as "monitor.<output>" keys.
    function ownChanges() {
        const out = {}
        if (edit) for (const name in edit) if (!same(edit[name], now[name])) out["monitor." + name] = edit[name]
        return out
    }
    function ownDiscard() { edit = null }
    ownCount: Object.keys(ownChanges()).length

    // Size on the desktop: pixels / scale, sides swapped when rotated by 90°.
    function logical(e) {
        const m = /^(\d+)x(\d+)/.exec(e.mode || "")
        if (!m) return { w: 1920, h: 1080 }
        const w = m[1] / (e.scale || 1), h = m[2] / (e.scale || 1)
        return (e.transform % 2 === 1) ? { w: h, h: w } : { w: w, h: h }
    }
    // Hyprland wants a scale that gives whole pixels: offer only those.
    function scalesFor(e) {
        const m = /^(\d+)x(\d+)/.exec(e.mode || "")
        const all = [1, 1.2, 1.25, 1.333333, 1.5, 1.6, 1.666667, 1.75, 2, 2.5, 3]
        if (!m) return [1]
        const whole = v => Math.abs(v - Math.round(v)) < 0.01
        return all.filter(s => whole(m[1] / s) && whole(m[2] / s))
    }
    // Put screen `name` on one side of screen `other`.
    function place(name, side, other) {
        const n = JSON.parse(JSON.stringify(layout))
        const a = n[name], b = n[other]
        if (!a || !b || a.disabled || b.disabled) return
        if (b.x === undefined) { b.x = 0; b.y = 0 }
        const la = logical(a), lb = logical(b)
        a.mirror = ""
        if (side === "left")       { a.x = Math.round(b.x - la.w); a.y = b.y }
        else if (side === "right") { a.x = Math.round(b.x + lb.w); a.y = b.y }
        else if (side === "above") { a.x = b.x; a.y = Math.round(b.y - la.h) }
        else if (side === "below") { a.x = b.x; a.y = Math.round(b.y + lb.h) }
        else if (side === "mirror") { a.mirror = other }
        setEdit(n)
    }

    // ---- Arrangement preview: the edited layout, to scale ----
    Section {
        title: "Arrangement"
        note: "How the screens sit next to each other (with the changes made here). Change it with the rows below, then Apply: the new layout is tried for 15 seconds and goes back unless you keep it."
        Item {
            id: preview
            width: parent.width; height: 170
            readonly property var boxes: {
                const out = []
                for (const name in page.layout) {
                    const e = page.layout[name]
                    if (e.disabled) continue
                    const l = page.logical(e)
                    out.push({ name: name, x: e.x || 0, y: e.y || 0, w: l.w, h: l.h, mirror: e.mirror || "" })
                }
                return out
            }
            readonly property real minX: Math.min(...boxes.map(b => b.x), 0)
            readonly property real minY: Math.min(...boxes.map(b => b.y), 0)
            readonly property real maxX: Math.max(...boxes.map(b => b.x + b.w), 1)
            readonly property real maxY: Math.max(...boxes.map(b => b.y + b.h), 1)
            readonly property real k: Math.min((width - 40) / (maxX - minX), (height - 30) / (maxY - minY))
            Repeater {
                model: preview.boxes
                Rectangle {
                    required property var modelData
                    x: (preview.width - (preview.maxX - preview.minX) * preview.k) / 2 + (modelData.x - preview.minX) * preview.k
                    y: 15 + (modelData.y - preview.minY) * preview.k
                    width: modelData.w * preview.k; height: modelData.h * preview.k
                    color: Theme.lighterBackground
                    border.width: 2; border.color: Theme.accent
                    Text {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.name + "\n" + Math.round(modelData.w) + " × " + Math.round(modelData.h)
                              + (modelData.mirror ? "\nmirrors " + modelData.mirror : "")
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 11
                    }
                }
            }
        }
    }

    // ---- One section per screen ----
    Repeater {
        model: page.monitors
        Section {
            id: mon
            required property var modelData
            required property int index
            readonly property string name: modelData.name
            readonly property var e: page.layout[name] || ({})
            readonly property bool off: e.disabled === true
            readonly property var others: page.monitors.filter(m => m.name !== name && !(page.layout[m.name] || {}).disabled)
            title: name + "  ·  " + modelData.description
            note: (page.d.saved && page.d.saved[name]) ? "Saved by this app for this machine."
                                                        : "Not changed here: follows config/hypr/monitors.lua and local.lua."

            SwitchRow {
                sid: mon.index === 0 ? "monitors" : ""
                label: "Use this screen"
                hint: "Off: the screen goes dark and its windows move to another one"
                checked: !mon.off
                pendingExtra: page.touched(mon.name, "disabled")
                onResetRequested: page.restore(mon.name, "disabled")
                onToggled: on => page.change(mon.name, "disabled", !on)
            }
            PickRow {
                visible: !mon.off
                label: "Resolution and refresh rate"
                hint: /^Virtual-/.test(mon.name) ? "A virtual screen: laptop sizes are offered too. Larger than the window? Let the viewer scale it"
                                                 : "The modes the screen reports; the best one is usually first"
                current: mon.e.mode
                pendingExtra: page.touched(mon.name, "mode")
                onResetRequested: page.restore(mon.name, "mode")
                options: (mon.e.mode === "preferred" ? [{ value: "preferred", text: "Preferred (the screen's own choice)" }] : [])
                    .concat(page.modesFor(mon.modelData).map(m => ({ value: m, text: m.replace("@", "  @  ") + " Hz" })))
                onChosen: v => {
                    page.change(mon.name, "mode", v)
                    // A scale that fitted the old mode may not fit the new one.
                    if (page.scalesFor(page.layout[mon.name]).indexOf(page.layout[mon.name].scale) < 0) page.change(mon.name, "scale", 1)
                }
            }
            PickRow {
                visible: !mon.off
                label: "Scale"
                hint: "Bigger = larger text and windows. Only scales that give whole pixels are offered"
                current: mon.e.scale
                pendingExtra: page.touched(mon.name, "scale")
                onResetRequested: page.restore(mon.name, "scale")
                options: page.scalesFor(mon.e).map(s => ({ value: s, text: Math.round(s * 100) + " %" }))
                onChosen: v => page.change(mon.name, "scale", v)
            }
            ChoiceRow {
                visible: !mon.off
                label: "Rotation"
                current: mon.e.transform
                pendingExtra: page.touched(mon.name, "transform")
                onResetRequested: page.restore(mon.name, "transform")
                options: [{ value: 0, text: "Normal" }, { value: 1, text: "90°" }, { value: 2, text: "180°" }, { value: 3, text: "270°" }]
                onChosen: v => page.change(mon.name, "transform", v)
            }
            TextRow {
                visible: !mon.off
                label: "Position"
                hint: "x,y of the top left corner on the desktop, in pixels (0,0 = the first screen)"
                text: mon.e.x !== undefined ? mon.e.x + "," + mon.e.y : "auto"
                pendingExtra: page.touched(mon.name, "x") || page.touched(mon.name, "y")
                onResetRequested: { page.restore(mon.name, "x"); page.restore(mon.name, "y") }
                validator: /^-?\d{1,5}\s*,\s*-?\d{1,5}$/
                onCommitted: t => {
                    const p = t.split(",").map(n => parseInt(n))
                    page.change(mon.name, "x", p[0]); page.change(mon.name, "y", p[1])
                }
            }
            PickRow {
                visible: !mon.off && mon.others.length > 0
                label: "Place it"
                hint: "Next to another screen, or showing the same picture (mirror)"
                placeholder: mon.e.mirror ? "Mirrors " + mon.e.mirror : "Choose…"
                pendingExtra: page.touched(mon.name, "mirror")
                onResetRequested: page.restore(mon.name, "mirror")
                current: ""
                options: {
                    const out = []
                    for (const o of mon.others)
                        for (const s of [["left", "Left of "], ["right", "Right of "], ["above", "Above "], ["below", "Below "], ["mirror", "Same picture as "]])
                            out.push({ value: s[0] + "|" + o.name, text: s[1] + o.name })
                    return out
                }
                onChosen: v => page.place(mon.name, v.split("|")[0], v.split("|")[1])
            }
            ActionRow {
                visible: !!(page.d.saved && page.d.saved[mon.name])
                pkey: "monitor." + mon.name
                label: "Forget the saved setting"
                hint: "This screen follows the config files again (tried first, like every screen change)"
                button: pending ? "Will be forgotten" : "Forget"
                onActivated: page.stage(pkey, page.resetMark, undefined)
            }
        }
    }

    Section {
        title: "Night light"
        note: "A warmer screen in the evening (hyprsunset), switched on and off by this schedule."
        SliderRow { skey: "night.warm"; label: "Warmth"; hint: "Lower = warmer. 6000 K is neutral"; from: 1500; to: 6000; step: 100; unit: " K" }
        TextRow {
            skey: "night.start"; label: "On at"; hint: "HH:MM"
            validator: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
        TextRow {
            skey: "night.end"; label: "Off at"; hint: "HH:MM"
            validator: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
    }

    Section {
        title: "Right now"
        live: true
        SwitchRow {
            sid: "night-now"
            label: "Night light"
            hint: "Until the next scheduled switch (also SUPER+CTRL+ALT+N)"
            checked: page.d.nightOn === true
            onToggled: on => Ctl.exec([Ctl.bin + "night-light", on ? "on" : "off"], () => page.reload())
        }
        SliderRow {
            visible: page.d.backlight >= 0
            sid: "brightness"
            label: "Screen brightness"
            hint: "The laptop panel (also the brightness keys)"
            from: 1; to: 100; step: 5; unit: " %"
            value: Math.max(1, page.d.backlight || 1)
            onMoved: v => Ctl.launch(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(v) + "%"])
        }
        // No backlight (external monitors, a VM): software dimming through
        // hyprsunset's gamma, as in the quick panel. It dims but saves no power;
        // never below 20 %, and the night-light schedule resets it to 100 %.
        SliderRow {
            visible: !(page.d.backlight >= 0) && page.d.gamma >= 0
            sid: "brightness"
            label: "Brightness (software dimming)"
            hint: "No backlight found: this darkens the picture instead. Reset by the night-light schedule; a monitor's own buttons do the real thing"
            from: 20; to: 100; step: 5; unit: " %"
            value: Math.max(20, page.d.gamma || 100)
            onMoved: v => Ctl.launch(["hyprctl", "hyprsunset", "gamma", String(Math.round(v))])
        }
        InfoRow {
            visible: !(page.d.backlight >= 0) && !(page.d.gamma >= 0)
            sid: "brightness"
            label: "Screen brightness"
            value: "No backlight found and hyprsunset is not running."
        }
    }
}

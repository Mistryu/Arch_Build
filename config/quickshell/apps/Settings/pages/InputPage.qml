// Input: keyboard layouts and switching, key repeat, mouse, touchpad.
// Every row is a Hyprland option (config/hypr/input.lua holds the defaults).
// Layout, key-option and pointer changes are tried first: after Apply the
// window asks "keep?" and goes back by itself (a wrong layout or a pointer
// that hardly moves could make it hard to change anything back).
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "input"

    // ---- Layouts: Hyprland keeps two lists, "us,pl" and their variants ",dvorak" ----
    // Here: one list of "layout" or "layout:variant", the first is the primary.
    readonly property var entries: {
        const l = (cur("hypr.input.kb_layout") || "").split(",").map(x => x.trim())
        const v = (cur("hypr.input.kb_variant") || "").split(",").map(x => x.trim())
        return l.map((id, i) => v[i] ? id + ":" + v[i] : id).filter(e => e !== "" && e[0] !== ":")
    }
    function layoutName(code) {
        const l = (d.layouts || []).find(x => x.id === code)
        return l ? l.name : code
    }
    function setEntries(list) {
        if (!list.length) { Ctl.say("At least one layout is needed", true); return }
        const variants = list.map(e => e.split(":")[1] || "")
        put("hypr.input.kb_layout", list.map(e => e.split(":")[0]).join(","))
        put("hypr.input.kb_variant", variants.some(v => v) ? variants.join(",") : "")
    }
    function moveEntry(from, to) {
        to = Math.max(0, Math.min(entries.length - 1, to))
        if (to === from) return
        const list = entries.slice()
        list.splice(to, 0, list.splice(from, 1)[0])
        setEntries(list)
        // The keyboard focus follows the layout that was moved.
        Qt.callLater(() => { const r = rows.itemAt(to); if (r) Nav.go(r) })
    }
    readonly property bool layoutsPending: isPending("hypr.input.kb_layout") || isPending("hypr.input.kb_variant")
    function undoLayouts() { unstage("hypr.input.kb_layout"); unstage("hypr.input.kb_variant") }

    // ---- Key options: one text, "grp:alt_shift_toggle,caps:escape". One per kind here ----
    readonly property var kbOptions: (cur("hypr.input.kb_options") || "").split(",").map(o => o.trim()).filter(o => o)
    function optionOf(kind) { return kbOptions.find(o => o.startsWith(kind)) || "" }
    function setOption(kind, id) {
        const list = kbOptions.filter(o => !o.startsWith(kind))
        if (id) list.push(id)
        put("hypr.input.kb_options", list.join(","))
    }
    function optionList(kind, none) {
        return [{ value: "", text: none }].concat((d.options || []).filter(o => o.id.startsWith(kind))
                                                                   .map(o => ({ value: o.id, text: o.name })))
    }

    Section {
        title: "Keyboard layouts"
        note: "The first layout is the primary one. Drag a layout by its handle to reorder (or SHIFT+J / SHIFT+K), "
              + "\"Set as primary\" moves it to the top. SUPER+I switches between them"
              + (d.keymap ? "  ·  typing now: " + d.keymap : "")
        Repeater {
            id: rows
            model: page.entries
            LayoutRow {
                required property string modelData
                required property int index
                sid: index === 0 ? "hypr.input.kb_layout" : ""
                position: index
                count: page.entries.length
                name: page.layoutName(modelData)
                code: modelData
                pendingExtra: page.layoutsPending
                changedExtra: page.changedKeys.indexOf("hypr.input.kb_layout") >= 0
                onResetRequested: page.layoutsPending ? page.undoLayouts()
                                                      : (page.reset("hypr.input.kb_layout"), page.reset("hypr.input.kb_variant"))
                onMakePrimary: page.moveEntry(index, 0)
                onMoveBy: d => page.moveEntry(index, index + d)
                onRemove: {
                    if (page.entries.length > 1) page.setEntries(page.entries.filter((e, i) => i !== index))
                    else Ctl.say("At least one layout is needed", true)
                }
            }
        }
        PickRow {
            label: "Add a layout"
            hint: "Languages and their variants (Dvorak, no dead keys...); / filters the list"
            placeholder: "Add…"
            current: ""
            options: (page.d.layouts || []).filter(l => page.entries.indexOf(l.id) < 0)
                         .map(l => ({ value: l.id, text: l.name, detail: l.id }))
            onChosen: v => {
                if (page.entries.length >= 4) Ctl.say("xkb takes at most four layouts", true)
                else page.setEntries(page.entries.concat([v]))
            }
        }
    }

    Section {
        title: "Switching and special keys"
        PickRow {
            sid: "hypr.input.kb_options"
            pendingExtra: page.isPending("hypr.input.kb_options")
            onResetRequested: page.unstage("hypr.input.kb_options")
            label: "Switch layouts with"
            hint: "An extra key combination; SUPER+I always works"
            current: page.optionOf("grp:")
            options: page.optionList("grp:", "SUPER+I only")
            onChosen: v => page.setOption("grp:", v)
        }
        PickRow {
            pendingExtra: page.isPending("hypr.input.kb_options")
            onResetRequested: page.unstage("hypr.input.kb_options")
            label: "Caps Lock key"
            hint: "As an extra Esc or Ctrl, switched off..."
            current: page.optionOf("caps:")
            options: page.optionList("caps:", "Caps Lock (unchanged)")
            onChosen: v => page.setOption("caps:", v)
        }
        PickRow {
            pendingExtra: page.isPending("hypr.input.kb_options")
            onResetRequested: page.unstage("hypr.input.kb_options")
            label: "Compose key"
            hint: "Compose, then two keys, types a special character: Compose  \"  a  =  ä"
            current: page.optionOf("compose:")
            options: page.optionList("compose:", "None")
            onChosen: v => page.setOption("compose:", v)
        }
    }

    Section {
        title: "Key repeat"
        SliderRow { skey: "hypr.input.repeat_delay"; label: "Repeat delay"; hint: "How long to hold a key before it repeats"; from: 150; to: 1000; step: 25; unit: " ms" }
        SliderRow { skey: "hypr.input.repeat_rate"; label: "Repeat rate"; hint: "Repeats per second while held"; from: 5; to: 80; step: 1; unit: " /s" }
        SwitchRow { skey: "hypr.input.numlock_by_default"; label: "NumLock on at start"; hint: "Counts from the next login" }
        TextRow { label: "Try it here"; hint: "Hold a key to feel the repeat settings (after Apply)"; placeholder: "Enter, then hold a key" }
    }

    Section {
        title: "Mouse"
        note: (d.mice || []).length ? "Found: " + d.mice.join(", ") : ""
        SliderRow { skey: "hypr.input.sensitivity"; label: "Pointer speed"; hint: "0 = as the device reports it"; from: -1; to: 1; step: 0.05 }
        ChoiceRow {
            skey: "hypr.input.accel_profile"; label: "Acceleration"
            hint: "Flat: pointer speed = hand speed. Adaptive: faster moves travel further"
            options: [{ value: "flat", text: "Flat" }, { value: "adaptive", text: "Adaptive" }]
        }
        SwitchRow { skey: "hypr.input.natural_scroll"; label: "Natural scrolling"; hint: "The content follows the wheel (like a phone)" }
        SliderRow { skey: "hypr.input.scroll_factor"; label: "Scroll speed"; from: 0.25; to: 4; step: 0.25; unit: " ×" }
        SwitchRow { skey: "hypr.input.left_handed"; label: "Left-handed"; hint: "Swaps the left and right buttons" }
    }

    Section {
        title: "Touchpad"
        note: d.touchpad === false ? "No touchpad found on this machine: the settings are kept for when there is one." : ""
        SwitchRow { skey: "hypr.input.touchpad.tap_to_click"; label: "Tap to click"; hint: "1 / 2 / 3 fingers = left / right / middle click" }
        SwitchRow { skey: "hypr.input.touchpad.natural_scroll"; label: "Natural scrolling"; hint: "The content follows the fingers" }
        SwitchRow { skey: "hypr.input.touchpad.disable_while_typing"; label: "Off while typing"; hint: "Ignores the touchpad briefly after a key press (palm rejection)" }
        SliderRow { skey: "hypr.input.touchpad.scroll_factor"; label: "Scroll speed"; from: 0.25; to: 4; step: 0.25; unit: " ×" }
        SwitchRow { skey: "hypr.input.touchpad.clickfinger_behavior"; label: "Click with 2 / 3 fingers"; hint: "A press with two fingers = right click, three = middle (instead of button areas)" }
        SwitchRow { skey: "hypr.input.touchpad.middle_button_emulation"; label: "Left + right press = middle click" }
        SwitchRow { skey: "hypr.input.touchpad.drag_lock"; label: "Drag lock"; hint: "A tap-drag continues after lifting the finger briefly" }
    }
}

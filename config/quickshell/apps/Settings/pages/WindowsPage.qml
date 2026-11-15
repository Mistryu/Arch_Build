// Workspace & Windows: tiling layouts, where new windows go, focus, the
// drop-down terminal and scratchpad, an overview of the window rules.
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "windows"

    // A workspace's layout is layoutctl's (modules/layouts): staged as "ws:<id>".
    function commit(id, value, done) {
        if (id.startsWith("ws:")) run([Ctl.bin + "layoutctl", "set", value, id.slice(3)], done)
        else done(false)
    }
    readonly property var layouts: [{ value: "dwindle", text: "Tiles" }, { value: "scrolling", text: "Columns" }, { value: "monocle", text: "One window" }]

    Section {
        title: "Tiling layout"
        note: "Tiles: windows split the screen. Columns: side by side, the view scrolls. One window: each fills the screen."
        ChoiceRow {
            skey: "hypr.general.layout"
            label: "Layout for every workspace"
            hint: "The starting layout; kept across logins"
            options: page.layouts.concat([{ value: "master", text: "Master" }])
        }
        Repeater {
            model: page.d.workspaces || []
            ChoiceRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "ws-layouts" : ""
                pkey: "ws:" + modelData.id
                label: "Workspace " + modelData.name + (modelData.id === page.d.active ? "  (this one)" : "")
                hint: modelData.windows + (modelData.windows === 1 ? " window" : " windows") + "  ·  until log out (SUPER+Y does the same)"
                current: page.view(pkey, modelData.layout)
                options: page.layouts
                onChosen: v => page.stage(pkey, v, modelData.layout)
            }
        }
    }

    Section {
        title: "New windows and focus"
        ChoiceRow {
            skey: "hypr.dwindle.force_split"
            label: "Where a new window opens"
            hint: "In the Tiles layout, relative to the focused window"
            options: [{ value: 2, text: "Right / below" }, { value: 1, text: "Left / above" }, { value: 0, text: "At the pointer" }]
        }
        SwitchRow { skey: "hypr.dwindle.preserve_split"; label: "Keep split directions"; hint: "A split stays horizontal / vertical when windows resize (SUPER+V flips it)" }
        ChoiceRow {
            skey: "hypr.input.follow_mouse"
            label: "Keyboard focus follows"
            hint: "Click: a stray touchpad touch can't steal the keyboard"
            options: [{ value: 2, text: "Click" }, { value: 1, text: "Pointer" }, { value: 0, text: "Never" }]
        }
        SwitchRow { skey: "hypr.misc.focus_on_activate"; label: "Apps may take the focus"; hint: "When an app asks for attention (a link opened in the browser), switch to it" }
        SwitchRow { skey: "hypr.cursor.no_warps"; label: "Leave the pointer alone"; hint: "Off: the pointer jumps to the window focused with the keyboard" }
        SwitchRow { skey: "hypr.general.resize_on_border"; label: "Resize by dragging borders"; hint: "Besides SUPER + right drag" }
        SwitchRow { skey: "hypr.binds.workspace_back_and_forth"; label: "Same workspace key goes back"; hint: "SUPER+2 while on workspace 2 returns to the previous one" }
        SwitchRow { skey: "hypr.scrolling.fullscreen_on_one_column"; label: "Columns: a single window fills the screen" }
    }

    Section {
        title: "Drop-down terminal and scratchpad"
        SliderRow { skey: "dropdown.height"; label: "Drop-down terminal height"; hint: "Share of the screen under the bar (SUPER+`). 100 % fills it. A drop-down terminal that is already running is resized too"; from: 20; to: 100; step: 5; unit: " %" }
        ActionRow { label: "Drop-down terminal"; hint: "A kitty that slides from the top and keeps running"; button: "Show"
                    onActivated: Ctl.leave(["hyprctl", "dispatch", "hl.dsp.workspace.toggle_special(\"dropdown\")"]) }
        ActionRow { sid: "scratchpad"; label: "Scratchpad"; hint: "A hidden workspace over the current one: SUPER+S shows it, SUPER+SHIFT+S sends a window there"; button: "Show"
                    onActivated: Ctl.leave(["hyprctl", "dispatch", "hl.dsp.workspace.toggle_special(\"scratchpad\")"]) }
    }

    Section {
        title: "Workspaces"
        note: "Ten workspaces (SUPER+1..0); the bar always shows 1-5, others while they have windows. They are created when first used."
        InfoRow {
            label: "In use now"
            value: (page.d.workspaces || []).map(w => w.name + " (" + w.windows + ")").join("   ")
        }
    }

    Section {
        title: "Window rules"
        note: "Rules that float, size or place certain windows. Read-only here: they are written in config/hypr/windows.lua."
        Repeater {
            model: page.d.rules || []
            InfoRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "rules" : ""
                label: modelData.name
                hint: modelData.match
                value: modelData.does
            }
        }
        ActionRow { label: "Edit the window rules"; hint: "config/hypr/windows.lua; Hyprland reloads when the file is saved"; button: "Edit file"
                    onActivated: Ctl.edit(Ctl.home + "/.config/hypr/windows.lua") }
    }
}

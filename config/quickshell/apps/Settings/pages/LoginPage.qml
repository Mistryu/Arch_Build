// Login Screen (SDDM): background (image or video), style, colours.
// The work is done by `login-theme` (modules/login): "Preview" shows it in a
// window; "Install" copies it to the system (root: the script asks with
// sudo in a terminal, nothing is stored here).
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "login"

    // The choices on this page (start: the file's line in backgrounds.conf).
    property string file: ""
    property var opt: ({ style: "float", shift: 0, zoom: 1, shade: 0.6, colors: "auto" })
    function base(f) { return f.split("/").pop() }
    function pick(f) {
        file = f
        const o = { style: "float", shift: 0, zoom: 1, shade: 0.6, colors: "auto" }
        const saved = (d.perFile || {})[base(f)] || {}
        for (const k in saved) o[k] = (k === "style" || k === "colors") ? saved[k] : parseFloat(saved[k])
        opt = o
    }
    function setOpt(k, v) { const o = Object.assign({}, opt); o[k] = v; opt = o }
    function args() { return [file].concat(["style", "shift", "zoom", "shade", "colors"].map(k => k + "=" + opt[k])) }
    onDataLoaded: {
        if (file !== "") return
        const cur = (d.files || []).find(f => base(f) === (d.current || {}).source)
        if (cur) {
            pick(cur)
            // What is installed now wins over the file's defaults.
            const c = d.current, o = Object.assign({}, opt)
            if (c.style) o.style = c.style
            for (const k of ["shift", "zoom", "shade"]) if (c[k] !== undefined) o[k] = parseFloat(c[k])
            opt = o
        } else if ((d.files || []).length) pick(d.files[0])
    }

    Section {
        title: "Now"
        InfoRow {
            label: "Installed login screen"
            value: (page.d.current || {}).source ? page.d.current.source + "  ·  " + page.d.current.style
                 : page.d.sddmTheme ? "SDDM theme: " + page.d.sddmTheme : "SDDM's default (nothing installed yet)"
        }
    }

    Section {
        title: "Background and style"
        note: "Videos and pictures in " + (d.folder || "~/Pictures/Live_wallpepers") + " and the wallpaper folder (not part of the repo)."
        PickRow {
            sid: "login-bg"
            label: "Background"
            hint: "A video plays in a loop behind the login block"
            current: page.file
            options: (page.d.files || []).map(f => ({ value: f, text: page.base(f), detail: /\.(mp4|webm|mkv|mov|m4v)$/i.test(f) ? "video" : "image" }))
            onChosen: v => page.pick(v)
        }
        ChoiceRow {
            sid: "login-style"
            label: "Login block"
            current: page.opt.style
            options: [{ value: "float", text: "No box" }, { value: "card", text: "Card" }]
            onChosen: v => page.setOpt("style", v)
        }
        SliderRow { label: "Shade"; hint: "How dark the gradient behind the login block is"; from: 0; to: 1; step: 0.05; value: page.opt.shade; onMoved: v => page.setOpt("shade", v) }
        SliderRow { label: "Shift the picture right"; hint: "Part of the screen width (moves the subject out from under the login block)"; from: 0; to: 0.5; step: 0.05; value: page.opt.shift; onMoved: v => page.setOpt("shift", v) }
        SliderRow { label: "Zoom"; from: 1; to: 2; step: 0.05; unit: " ×"; value: page.opt.zoom; onMoved: v => page.setOpt("zoom", v) }
        PickRow {
            label: "Colours"
            hint: "From the background itself, or one of the theme presets"
            current: page.opt.colors
            options: [{ value: "auto", text: "From the background" }].concat((page.d.themes || []).map(t => ({ value: t, text: t })))
            onChosen: v => page.setOpt("colors", v)
        }
    }

    Section {
        title: "Apply"
        ActionRow {
            label: "Preview in a window"
            hint: "SDDM's test mode: nothing changes; close the window to come back here"
            button: "Preview"
            enabled: page.file !== ""
            onActivated: Ctl.prompt([Ctl.bin + "login-theme", "test"].concat(page.args()))
        }
        ActionRow {
            label: "Install as the login screen"
            hint: "Copies the theme to /usr/share/sddm/themes (root): a terminal opens and sudo asks for your password. Shows at the next log out"
            button: "Install"
            enabled: page.file !== ""
            onActivated: {
                Ctl.terminal([Ctl.bin + "login-theme", "set"].concat(page.args()), true)
                Ctl.launch(["qs", "ipc", "call", "settings", "close"])
            }
        }
        ActionRow { label: "Defaults per background"; hint: "modules/login/backgrounds.conf: the shared starting values for each file"; button: "Edit file"
                    onActivated: Ctl.edit(page.d.conf) }
    }
}

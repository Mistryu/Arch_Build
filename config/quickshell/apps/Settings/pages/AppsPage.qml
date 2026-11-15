// Default Applications: which app opens which kind of file or link.
// `settingsctl apps <category|type> <app>` sets it with xdg-mime (written to
// ~/.config/mimeapps.list) and remembers it, so the installer's defaults
// (modules/default-apps/defaults.list) don't come back. Choices are staged as
// "apps:<category|type>" and set on Apply; u = back to the repo's default.
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "apps"

    function commit(id, value, done) {
        if (!id.startsWith("apps:")) { done(false); return }
        const what = id.slice(5)
        Ctl.call(value === resetMark ? ["apps", "unset", what] : ["apps", what, value], ok => done(ok))
    }

    Section {
        title: "By kind"
        note: "A choice covers every file type of that kind (all image formats, all video formats...)."
        Repeater {
            model: page.d.categories || []
            PickRow {
                required property var modelData
                sid: modelData.id
                pkey: "apps:" + modelData.id
                placeholder: toDefault ? "the repo default: " + modelData.default : "Choose…"
                label: modelData.title
                hint: modelData.changed ? "Changed here  ·  repo default: " + modelData.default
                    : modelData.candidates.length < 2 ? "Only one installed app opens this" : ""
                current: toDefault ? "" : page.view(pkey, modelData.app)
                fallbackText: modelData.name
                options: modelData.candidates.map(a => ({ value: a.id, text: a.name, detail: a.id.replace(".desktop", "") }))
                changedExtra: modelData.changed
                onResetRequested: page.stage(pkey, page.resetMark, undefined)
                onChosen: v => page.stage(pkey, v, modelData.app)
            }
        }
        InfoRow { label: "Terminal for terminal apps"; hint: "Neovim, btop... (modules/default-apps/xdg-terminals.list)"; value: (page.d.terminal || "").replace(".desktop", "") }
    }

    Section {
        title: "File associations"
        note: "Every type that has a default, one by one (the type name is what `xdg-mime query filetype <file>` prints)."
        Repeater {
            model: page.d.all || []
            PickRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "all-types" : ""
                pkey: "apps:" + modelData.type
                placeholder: toDefault ? "the repo default" : "Choose…"
                label: modelData.type
                current: toDefault ? "" : page.view(pkey, modelData.app)
                fallbackText: modelData.name
                options: modelData.candidates.map(a => ({ value: a.id, text: a.name, detail: a.id.replace(".desktop", "") }))
                changedExtra: modelData.changed
                onResetRequested: page.stage(pkey, page.resetMark, undefined)
                onChosen: v => page.stage(pkey, v, modelData.app)
            }
        }
    }
}

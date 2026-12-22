pragma Singleton

// Touch mode, for every Quickshell app: TouchMode.on, TouchMode.keysOff.
// config/hypr/touch.lua decides and writes the file; here it is only read.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var s: ({})
    readonly property bool on: s.touch === "on"
    readonly property bool keysOff: on && s.keyboard === "off"

    function ctl(args) { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/touchctl"].concat(args)) }

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr-touch"
        watchChanges: true
        printErrors: false                     // no file yet = laptop mode
        onFileChanged: reload()
        onLoaded: {
            const o = {}
            for (const l of text().split("\n")) { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1) }
            root.s = o
        }
        onLoadFailed: root.s = ({})
    }
    // `touchctl sync` calls this too: the file may not exist yet when the
    // watch starts, and a watch on a missing file sees nothing.
    IpcHandler {
        target: "touchmode"
        function reload(): void { file.reload() }
        function status(): string { return JSON.stringify(root.s) }
    }
}

// About this system: hardware, versions, disk use. Read-only (Enter copies a
// value). Data: `settingsctl page about`.
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "about"

    function gb(bytes) { return (bytes / 1073741824).toFixed(1) + " GB" }
    function uptime(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
        return (d ? d + " d " : "") + (h ? h + " h " : "") + m + " min"
    }

    Section {
        title: "System"
        InfoRow { sid: "about"; label: "Operating system"; value: page.d.os || "" }
        InfoRow { label: "Kernel"; value: page.d.kernel || "" }
        InfoRow { label: "Computer name"; value: page.d.host || "" }
        InfoRow { label: "Up for"; value: page.d.uptime ? page.uptime(page.d.uptime) : "" }
        InfoRow { label: "Packages installed"; value: String(page.d.packages || "") }
    }
    Section {
        title: "Hardware"
        InfoRow { label: "Machine"; value: page.d.machine || "unknown" }
        InfoRow { label: "Processor"; value: (page.d.cpu || "") + (page.d.cores ? "  ·  " + page.d.cores + " threads" : "") }
        InfoRow {
            label: "Memory"
            value: page.d.memTotal ? page.gb(page.d.memTotal - page.d.memFree) + " used of " + page.gb(page.d.memTotal) : ""
        }
        Repeater {
            model: page.d.gpus || []
            InfoRow { required property string modelData; label: "Graphics"; value: modelData }
        }
    }
    Section {
        title: "Disks"
        Repeater {
            model: page.d.disks || []
            RowBase {
                id: disk
                required property var modelData
                readonly property real part: modelData.size ? modelData.used / modelData.size : 0
                label: modelData.mount
                hint: modelData.fs
                Rectangle {
                    anchors { left: parent.left; right: txt.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    height: 8
                    color: Theme.lighterBackground
                    Rectangle {
                        width: parent.width * disk.part; height: parent.height
                        color: disk.part > 0.9 ? Theme.red : disk.part > 0.75 ? Theme.yellow : Theme.accent
                    }
                }
                Text {
                    id: txt
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: page.gb(disk.modelData.used) + " of " + page.gb(disk.modelData.size) + "  ·  " + page.gb(disk.modelData.free) + " free"
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 12
                }
            }
        }
        ActionRow { label: "What fills the disk"; hint: "Disk Usage Analyzer (baobab)"; button: "Open"; onActivated: Ctl.app(["baobab"]) }
    }
    Section {
        title: "Versions"
        Repeater {
            model: Object.keys(page.d.versions || {})
            InfoRow { required property string modelData; label: modelData; value: page.d.versions[modelData] || "not found" }
        }
    }
    Section {
        title: "This build"
        InfoRow { label: "Config repo"; value: page.d.repo || "" }
        InfoRow { label: "Settings changed in this app"; value: (page.d.changed || 0) + "  ·  kept in " + (page.d.settings || "") }
        ActionRow { label: "List the changed settings"; hint: "settingsctl list, in a terminal"; button: "Show"; onActivated: Ctl.terminal([Ctl.settingsctl, "list"], true) }
        ActionRow { label: "System summary"; hint: "fastfetch in a terminal"; button: "Open"; onActivated: Ctl.terminal(["fastfetch"], true) }
        ActionRow { label: "Activity monitor"; hint: "btop: CPU, memory, processes"; button: "Open"; onActivated: Ctl.terminal(["btop"]) }
        ActionRow { label: "Installed packages"; hint: "The cheat sheet's Packages tab: what is installed and why"; button: "Open"; onActivated: Ctl.leave(["qs", "ipc", "call", "cheatsheet", "page", "99"]) }
    }
}

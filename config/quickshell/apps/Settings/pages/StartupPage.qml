// Startup & Services: the systemd user units this desktop runs (state,
// restart, log) and the autostart entries. Which units are enabled is decided
// by install-config.sh (USER_UNITS); this page only restarts them.
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "startup"

    // Autostart switches are staged as "auto:<file>" (true / false).
    function commit(id, value, done) {
        if (id.startsWith("auto:")) run([Ctl.settingsctl, "autostart", id.slice(5), value ? "on" : "off"], done)
        else done(false)
    }

    Section {
        title: "Desktop services"
        note: "Parts of the desktop that run in the background (systemd user units). Restart one when it misbehaves (the button works at once)."
        InfoRow {
            visible: (page.d.failed || []).length > 0
            label: "Failed"
            value: (page.d.failed || []).join(", ")
            valueColor: Theme.red
        }
        Repeater {
            model: page.d.units || []
            ActionRow {
                required property var modelData
                required property int index
                readonly property bool self: modelData.unit === "quickshell.service"
                sid: index === 0 ? "units" : ""
                label: modelData.unit.replace(".service", "")
                hint: modelData.what + (self ? " (restarting it closes this window)" : "")
                value: (modelData.active === "active" ? "● " : "○ ") + modelData.sub
                       + (modelData.enabled === "enabled" ? "" : "  ·  " + modelData.enabled)
                button: "Restart"
                onActivated: {
                    Ctl.say("Restarting " + modelData.unit + "…")
                    Ctl.exec(["systemctl", "--user", "restart", modelData.unit], (out, code, err) => {
                        Ctl.say(code === 0 ? modelData.unit + " restarted" : err.trim(), code !== 0)
                        page.reload()
                    })
                }
            }
        }
        ActionRow { label: "Log of this session"; hint: "journalctl --user -b: what the services wrote since login"; button: "Open"
                    onActivated: Ctl.terminal(["journalctl", "--user", "-b", "-e"]) }
    }

    Section {
        title: "Autostart"
        note: "Apps that start at login (XDG autostart). Switching one off writes a small file into ~/.config/autostart; entries marked for another desktop never start here."
        InfoRow { sid: "autostart"; visible: (page.d.autostart || []).length === 0; label: "No autostart entries"; value: "" }
        Repeater {
            model: page.d.autostart || []
            SwitchRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "autostart" : ""
                label: modelData.name
                hint: modelData.exec + (modelData.note ? "  ·  " + modelData.note + " (not started on this desktop)" : "")
                pkey: "auto:" + modelData.file
                checked: page.view(pkey, modelData.enabled)
                onToggled: on => page.stage(pkey, on, modelData.enabled)
            }
        }
        InfoRow { label: "Started by Hyprland"; value: "Nothing: everything else is a service above (config/hypr/autostart.lua is empty on purpose)" }
    }
}

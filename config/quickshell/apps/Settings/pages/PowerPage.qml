// Power & Lock: power profile, the idle timeline (dim, lock, screen off,
// sleep), stay awake, lid and power button, what the power menu offers.
// Idle times are settingsctl keys (hypridle re-reads them at once); lid and
// power button are system settings and go through polkit (password prompt).
import QtQuick
import Quickshell.Services.UPower
import qs
import qs.apps.Settings

Page {
    id: page
    name: "power"

    readonly property var battery: UPower.displayDevice
    function span(s) {
        if (s === 0) return "never"
        if (s < 60) return s + " s"
        const m = s / 60
        return m < 60 ? Number(m.toFixed(1)) + " min" : Number((m / 60).toFixed(2)) + " h"
    }
    // Power profile, lid and power button belong to other programs: staged
    // as "own:..." and run on Apply (lid / power button: polkit asks).
    function commit(id, value, done) {
        if (id === "own:profile") run(["powerprofilesctl", "set", value], done)
        else if (id === "own:lid") runPrompt([Ctl.settingsctl, "system", "lid", value], done)
        else if (id === "own:power-key") runPrompt([Ctl.settingsctl, "system", "power-key", value], done)
        else done(false)
    }
    readonly property var hidden: (cur("powermenu.hide") || "").split("|").filter(x => x)
    readonly property var hiddenNow: (vals["powermenu.hide"] || "").split("|").filter(x => x)
    function setEntry(name, on) {
        const list = hidden.filter(x => x !== name)
        if (!on) list.push(name)
        if (list.length >= 5) { Ctl.say("The power menu needs at least one entry", true); return }
        // Keep the menu's own order.
        const order = ["Lock", "Sleep", "Log out", "Reboot", "Shut down"]
        put("powermenu.hide", order.filter(x => list.indexOf(x) >= 0).join("|"))
    }

    Section {
        title: "Power"
        ChoiceRow {
            sid: "profile"
            pkey: "own:profile"
            label: "Power profile"
            hint: (page.d.profiles || []).length ? "From power-profiles-daemon. Performance mode (SUPER+CTRL+P) switches it too"
                                               : "power-profiles-daemon offers no profiles on this machine"
            visible: (page.d.profiles || []).length > 0
            current: page.view(pkey, page.d.profile)
            options: (page.d.profiles || []).map(p => ({ value: p, text: p === "power-saver" ? "Power saver" : p.charAt(0).toUpperCase() + p.slice(1) }))
            onChosen: v => page.stage(pkey, v, page.d.profile)
        }
        InfoRow {
            visible: page.battery !== null && page.battery.isLaptopBattery
            label: "Battery"
            value: page.battery ? Math.round((page.battery.percentage > 1 ? page.battery.percentage : page.battery.percentage * 100)) + " %"
                   + (page.battery.timeToEmpty > 0 ? "  ·  " + page.span(Math.round(page.battery.timeToEmpty / 60) * 60) + " left" : "") : ""
        }
        InfoRow { visible: page.d.battery === false; label: "Battery"; value: "None found (desktop or virtual machine)" }
    }

    Section {
        title: "Right now"
        live: true
        SwitchRow {
            sid: "stay-awake"
            label: "Stay awake"
            hint: "Pauses the idle steps below until switched off or log out (the eye in the bar). The screen does not lock by itself while on"
            checked: page.d.stayAwake === true
            onToggled: on => Ctl.exec([Ctl.bin + "stay-awake", on ? "on" : "off"], () => page.reload())
        }
        ActionRow { label: "Lock now"; hint: "SUPER+CTRL+L"; button: "Lock"; onActivated: Ctl.leave(["loginctl", "lock-session"]) }
    }

    Section {
        title: "When idle"
        note: "Idle = no key press and no pointer movement. Each step counts from the start of the idle time, so keep them in order: dim, lock, screen off, sleep."
        SliderRow { skey: "idle.dim"; label: "Dim the screen after"; hint: "Also turns the keyboard light off (laptop). Slider at the left end: never"; from: 0; to: 1800; step: 30; format: page.span }
        SliderRow { skey: "idle.lock"; label: "Lock after"; hint: "The idle lock can't be switched off here; use Stay awake (above) for a film or a talk"; from: 60; to: 3600; step: 30; format: page.span }
        SliderRow { skey: "idle.grace"; label: "Unlock without password for"; hint: "Right after the idle lock, any key unlocks (\"I was just reading\"). 0 = always ask"; from: 0; to: 60; step: 5; format: page.span }
        SliderRow { skey: "idle.screen_off"; label: "Screen off after"; from: 0; to: 3600; step: 30; format: page.span }
        SliderRow { skey: "idle.suspend"; label: "Sleep after"; hint: "Suspend to RAM; the session is locked first"; from: 0; to: 14400; step: 300; format: page.span }
    }

    Section {
        title: "Lid and power button"
        note: "System settings (systemd-logind): changing them asks for your password. Closing the lid or sleeping always locks first."
        ChoiceRow {
            sid: "lid"
            pkey: "own:lid"
            label: "When the lid closes"
            hint: (page.d.lid ? "" : "No lid found on this machine. ") + "Ignore: keeps running and does NOT lock (for use with an external screen)"
            current: page.view(pkey, (page.d.logind || {})["lid"])
            options: [{ value: "suspend", text: "Sleep" }, { value: "lock", text: "Lock" }, { value: "ignore", text: "Ignore" }]
            onChosen: v => page.stage(pkey, v, (page.d.logind || {})["lid"])
        }
        ChoiceRow {
            sid: "power-key"
            pkey: "own:power-key"
            label: "Power button"
            hint: "A short press. Holding it for several seconds always cuts the power"
            current: page.view(pkey, (page.d.logind || {})["power-key"])
            options: [{ value: "poweroff", text: "Shut down" }, { value: "suspend", text: "Sleep" }, { value: "lock", text: "Lock" }, { value: "ignore", text: "Nothing" }]
            onChosen: v => page.stage(pkey, v, (page.d.logind || {})["power-key"])
        }
    }

    Section {
        title: "Power menu"
        note: "What SUPER+ESCAPE offers. Reboot, log out and shut down always ask \"No / Yes\" first."
        Repeater {
            model: ["Lock", "Sleep", "Log out", "Reboot", "Shut down"]
            SwitchRow {
                required property string modelData
                required property int index
                sid: index === 0 ? "powermenu" : ""
                label: modelData
                checked: page.hidden.indexOf(modelData) < 0
                pendingExtra: checked !== (page.hiddenNow.indexOf(modelData) < 0)
                changedExtra: !checked
                onResetRequested: page.setEntry(modelData, pendingExtra ? page.hiddenNow.indexOf(modelData) < 0 : true)
                onToggled: on => page.setEntry(modelData, on)
            }
        }
        ActionRow { label: "Power menu"; button: "Open"; onActivated: Ctl.leave([Ctl.bin + "power-menu"]) }
    }
}

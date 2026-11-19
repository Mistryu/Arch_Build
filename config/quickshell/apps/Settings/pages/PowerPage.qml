// Power & Lock: power profile (also by charger), battery warnings and the
// critical-battery action, battery saver, the idle timeline (dim, lock,
// screen off, sleep; sooner on battery), stay awake, lid and power button,
// what the power menu offers.
// The battery rows are settingsctl keys read by modules/power/powerctl, a
// small service that works without this app and without Quickshell.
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
        SwitchRow {
            skey: "power.auto_profile"
            label: "Switch the profile with the charger"
            hint: "In Normal mode: one profile when plugged in, another on battery. Performance mode and Battery saver keep their own profile"
                  + (page.d.battery === false ? ". No battery here: the plugged-in profile is always used" : "")
        }
        ChoiceRow {
            skey: "power.profile_ac"
            label: "Plugged in"
            hint: "Also the profile of Normal mode when the switch above is off"
            options: [{ value: "balanced", text: "Balanced" }, { value: "performance", text: "Performance" }]
        }
        ChoiceRow {
            skey: "power.profile_battery"
            label: "On battery"
            options: [{ value: "power-saver", text: "Power saver" }, { value: "balanced", text: "Balanced" }]
        }
    }

    Section {
        title: "Battery"
        note: "Watched by a small background service (power-watch), not by this app: the warnings and the action also work when Quickshell is not running."
              + (page.d.battery === false ? " This machine has no battery, so nothing here does anything." : "")
        SliderRow { skey: "power.low"; label: "Warn at"; hint: "A \"battery low\" notification, once"; from: 5; to: 50; step: 1; unit: " %" }
        SliderRow { skey: "power.critical"; label: "Critical at"; hint: "A notification that stays; 30 seconds later the action below, unless the charger was plugged in. Keep it under the warning"; from: 2; to: 25; step: 1; unit: " %" }
        ChoiceRow {
            skey: "power.critical_action"
            label: "When critical"
            hint: "Sleep and hibernate lock the screen first. " + (page.d.hibernate ? "" : "Hibernate is not set up on this machine (it needs swap): it would sleep instead")
            options: [{ value: "none", text: "Only warn" }, { value: "suspend", text: "Sleep" }, { value: "hibernate", text: "Hibernate" }, { value: "poweroff", text: "Shut down" }]
        }
        SliderRow { skey: "power.saver_at"; label: "Battery saver by itself at"; hint: "Switches Battery saver on at this charge and off again with the charger. Slider at the left end: never"; from: 0; to: 50; step: 5; format: v => v === 0 ? "never" : v + " %" }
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
        SwitchRow {
            sid: "saver"
            label: "Battery saver"
            hint: "Animations, blur and shadows off, power profile \"power-saver\" (a mode like Performance: modectl). Until switched off or log out; also a right click on the bar's gauge"
            checked: page.d.mode === "saver"
            onToggled: on => Ctl.exec([Ctl.bin + "modectl", on ? "saver" : "normal"], () => page.reload())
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
        SliderRow { skey: "idle.suspend"; label: "Sleep after"; hint: "Suspend to RAM; the session is locked first. Left end: never (e.g. sleep only on battery)"; from: 0; to: 14400; step: 300; format: page.span }
    }

    Section {
        title: "When idle, on battery"
        note: "The same steps while a laptop runs on battery" + (page.d.source === "battery" ? " (as now)" : "") + ". The lock time above counts for both."
              + (page.d.battery === false ? " No battery here: these are never used." : "")
        SliderRow { skey: "idle.battery_dim"; label: "Dim the screen after"; from: 0; to: 1800; step: 30; format: page.span }
        SliderRow { skey: "idle.battery_screen_off"; label: "Screen off after"; from: 0; to: 3600; step: 30; format: page.span }
        SliderRow { skey: "idle.battery_suspend"; label: "Sleep after"; from: 0; to: 14400; step: 300; format: page.span }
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

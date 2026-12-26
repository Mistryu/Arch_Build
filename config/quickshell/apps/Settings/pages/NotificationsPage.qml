// Notifications: which program shows them (Quickshell, or swaync), do not disturb, where popups appear, how long
// they stay. The keys are swaync's own option names; settingsctl hands
// them to both (Quickshell: overrides/notifications.json, swaync: a merged config).
import QtQuick
import qs
import qs.apps.Settings
import qs.apps.Notifications

Page {
    id: page
    name: "notifications"

    function secs(v) { return v === 0 ? "until dismissed" : v + " s" }

    Section {
        title: "Right now"
        live: true
        SwitchRow {
            sid: "dnd"
            label: "Do not disturb"
            hint: "Popups are hidden; notifications still collect in the centre (SUPER+CTRL+ALT+comma, right click on the bell)"
            checked: page.d.dnd === true
            onToggled: on => Ctl.exec([Notes.ctl, "dnd", on ? "on" : "off"], () => page.reload())
        }
        ActionRow { label: "Notification centre"; hint: (page.d.count || "0") + " waiting  ·  SUPER+CTRL+comma"; button: "Open"
                    onActivated: Ctl.leave([Notes.ctl, "open"]) }
        ActionRow { sid: "notify-test"; label: "Send a test notification"; hint: "Shows where and how long popups appear, with the applied settings (hidden behind this window until you close it)"; button: "Send"
                    onActivated: Ctl.launch(["notify-send", "-a", "Settings", "Test notification", "This is how a normal notification looks."]) }
    }

    Section {
        title: "Program"
        ChoiceRow {
            skey: "notify.app"
            label: "Shown by"
            hint: "swaync is the fallback and starts by itself if Quickshell fails. Quickshell takes over once swaync holds nothing more. Choosing swaync restarts Quickshell: this window closes and its list is emptied. Now: " + (page.d.owner || "?")
            options: [{ value: "swaync", text: "swaync" }, { value: "quickshell", text: "Quickshell" }]
        }
    }

    Section {
        title: "Position"
        ChoiceRow { skey: "notify.positionX"; label: "Popups: side"; options: [{ value: "left", text: "Left" }, { value: "center", text: "Centre" }, { value: "right", text: "Right" }] }
        ChoiceRow { skey: "notify.positionY"; label: "Popups: top or bottom"; hint: "Bottom keeps them away from the bar"; options: [{ value: "top", text: "Top" }, { value: "bottom", text: "Bottom" }] }
        ChoiceRow { skey: "notify.control-center-positionY"; label: "Notification centre"; options: [{ value: "top", text: "Top" }, { value: "bottom", text: "Bottom" }] }
        SliderRow { skey: "notify.notification-window-width"; label: "Popup width"; from: 250; to: 900; step: 10; unit: " px" }
        SliderRow { skey: "notify.control-center-width"; label: "Centre width"; from: 300; to: 900; step: 10; unit: " px" }
    }

    Section {
        title: "How long popups stay"
        SliderRow { skey: "notify.timeout"; label: "Normal"; from: 1; to: 60; step: 1; format: page.secs }
        SliderRow { skey: "notify.timeout-low"; label: "Low priority"; hint: "Volume / brightness popups set their own time"; from: 1; to: 60; step: 1; format: page.secs }
        SliderRow { skey: "notify.timeout-critical"; label: "Urgent"; hint: "Left end: stays until dismissed"; from: 0; to: 120; step: 5; format: page.secs }
    }

    Section {
        title: "Behaviour"
        ChoiceRow {
            skey: "notify.layer"
            label: "Fullscreen windows"
            hint: "Under: a film or game is not interrupted (popups go straight to the centre). Over: popups show on top"
            options: [{ value: "top", text: "Popups under" }, { value: "overlay", text: "Popups over" }]
        }
        SwitchRow { skey: "notify.notification-grouping"; label: "Group by app"; hint: "Several notifications of one app fold into one" }
        SwitchRow { skey: "notify.notification-2fa-action"; label: "Copy button for login codes"; hint: "A notification with a code (123 456) gets a COPY button" }
        ActionRow { label: "Everything else (swaync)"; hint: "modules/notifications/swaync/config.json (all options: /etc/xdg/swaync/configSchema.json)"; button: "Edit file"
                    onActivated: Ctl.edit(Ctl.home + "/.config/swaync/config.json") }
    }
}

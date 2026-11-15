// Accessibility: what Hyprland, GTK and Qt offer to make things bigger,
// calmer or easier to follow. The same keys as on the other pages, gathered.
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "accessibility"

    Section {
        title: "Seeing"
        SliderRow { skey: "look.text_scale"; label: "Text scaling"; hint: "GTK apps, at once. For everything at once use the screen's Scale on the Display page"; from: 0.8; to: 2; step: 0.05; unit: " ×" }
        SliderRow { skey: "look.font_size"; label: "Interface font size"; hint: "GTK, KDE and Qt apps (newly started ones)"; from: 7; to: 18; step: 1; unit: " pt" }
        SliderRow { skey: "kitty.font_size"; label: "Terminal font size"; from: 7; to: 24; step: 0.5; unit: " pt" }
        SliderRow { skey: "look.cursor_size"; label: "Cursor size"; from: 16; to: 64; step: 1; unit: " px" }
        SliderRow { skey: "hypr.cursor.zoom_factor"; label: "Screen zoom"; hint: "A magnifier that follows the pointer. 1 = off"; from: 1; to: 5; step: 0.25; unit: " ×" }
        ActionRow { label: "Display scale"; hint: "Makes everything bigger, sharply"; button: "Display page"; onActivated: Ctl.launch(["qs", "ipc", "call", "settings", "page", "display"]) }
    }

    Section {
        title: "Following the focus"
        SwitchRow { skey: "hypr.decoration.dim_inactive"; label: "Dim inactive windows"; hint: "The window with the keyboard stands out" }
        SliderRow { skey: "hypr.decoration.dim_strength"; label: "How much to dim"; from: 0.1; to: 0.9; step: 0.05 }
        SliderRow { skey: "hypr.general.border_size"; label: "Border width"; hint: "The coloured frame of the active window"; from: 0; to: 8; step: 1; unit: " px" }
        ChoiceRow {
            skey: "hypr.input.follow_mouse"; label: "Keyboard focus follows"
            options: [{ value: 2, text: "Click" }, { value: 1, text: "Pointer" }, { value: 0, text: "Never" }]
        }
    }

    Section {
        title: "Motion"
        SwitchRow { skey: "hypr.animations.enabled"; label: "Animations"; hint: "Off: windows and workspaces appear at once (reduced motion)" }
        SliderRow { skey: "hypr.cursor.inactive_timeout"; label: "Hide the pointer when idle"; hint: "Seconds without movement. 0 = never hide"; from: 0; to: 30; step: 1; unit: " s" }
    }

    Section {
        title: "Typing and reading time"
        SliderRow { skey: "hypr.input.repeat_delay"; label: "Key repeat delay"; hint: "Longer = fewer accidental repeats"; from: 150; to: 1000; step: 25; unit: " ms" }
        SliderRow { skey: "hypr.input.repeat_rate"; label: "Key repeat rate"; from: 5; to: 80; step: 1; unit: " /s" }
        SliderRow { skey: "notify.timeout"; label: "Notifications stay for"; from: 1; to: 60; step: 1; unit: " s" }
        InfoRow { label: "Not available"; value: "Sticky / slow keys and a screen reader are not set up in this build (Hyprland has no built-in ones)" }
    }
}

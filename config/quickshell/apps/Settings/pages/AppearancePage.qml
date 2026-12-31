// Appearance: theme, wallpaper, mode, cursor, fonts, icons, the look of
// windows (gaps, borders, blur, shadows, animations) and the bar.
// Theme and mode are owned by their scripts (themectl, modectl), which keep
// their own state: staged here as "own:theme" / "own:mode" and run on Apply.
// The wallpaper has its own picker (it sets the picture itself). The rest
// are settingsctl keys.
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "appearance"

    readonly property bool perf: d.mode === "performance" || d.mode === "saver"
    function commit(id, value, done) {
        if (id === "own:theme") run(value === "wallpaper" ? [Ctl.bin + "themectl", "wallpaper"] : [Ctl.bin + "themectl", "set", value], done)
        else if (id === "own:mode") run([Ctl.bin + "modectl", value], done)
        else done(false)
    }

    Section {
        title: "Theme"
        note: "One palette recolours every app (modules/theme). Presets are dark or light; \"From the wallpaper\" follows each wallpaper change."
        PickRow {
            sid: "theme"
            pkey: "own:theme"
            label: "Theme"
            hint: "Recolours the bar, terminal, editor, menus, GTK and Qt apps"
            current: page.view(pkey, page.d.theme)
            options: (page.d.themes || []).map(t => ({ value: t.id, text: t.name, detail: t.mode }))
                         .concat([{ value: "wallpaper", text: "From the wallpaper", detail: "generated" }])
            onChosen: v => page.stage(pkey, v, page.d.theme)
        }
        ChoiceRow {
            skey: "look.wallpaper_mode"
            label: "From the wallpaper: dark or light"
            hint: "Only for the theme made from the wallpaper; presets are dark or light by themselves"
            options: [{ value: "dark", text: "Dark" }, { value: "light", text: "Light" }]
        }
        ChoiceRow {
            skey: "look.wallpaper_color"
            label: "From the wallpaper: built on colour"
            hint: "Which of the picture's main colours the theme starts from (1 = the most dominant). A picture with few colours may not have all four"
            options: [{ value: 0, text: "1" }, { value: 1, text: "2" }, { value: 2, text: "3" }, { value: 3, text: "4" }]
        }
        ActionRow {
            label: "Theme menu with live previews"
            hint: "SUPER+CTRL+SHIFT+SPACE"
            button: "Open"
            onActivated: Ctl.leave(["qs", "ipc", "call", "themes", "open"])
        }
    }

    Section {
        title: "Wallpaper"
        note: "Pictures in " + (d.wallpaperDir || "~/Pictures/Wallpapers") + " (not part of the repo: add your own). The picker changes the wallpaper at once."
        WallpaperRow {
            sid: "wallpaper"
            label: "Wallpaper"
            hint: "Opens the wallpaper picker (SUPER+CTRL+SPACE)"
            file: page.d.wallpaper || ""
            // The Quickshell picker; without it, the rofi one.
            onActivated: Ctl.leave(["sh", "-c", "qs ipc call wallpaper open || exec \"$HOME/.local/bin/wallpaper\" menu"])
        }
        ActionRow {
            label: "A picture from somewhere else"
            hint: "A file dialog; the picture is copied into the wallpaper folder and set"
            button: "Select picture…"
            onActivated: Ctl.leave([Ctl.bin + "wallpaper", "choose"])
        }
    }

    Section {
        title: "Effects"
        ChoiceRow {
            sid: "mode"
            pkey: "own:mode"
            label: "Mode"
            hint: "Performance: animations, blur and shadows off, power profile \"performance\" (SUPER+CTRL+P). Battery saver: the same effects off, profile \"power-saver\". Every login starts in Normal"
            current: page.view(pkey, page.d.mode)
            options: [{ value: "normal", text: "Normal" }, { value: "performance", text: "Performance" }, { value: "saver", text: "Battery saver" }]
            onChosen: v => page.stage(pkey, v, page.d.mode)
        }
        SwitchRow { skey: "hypr.animations.enabled"; label: "Animations"; hint: page.perf ? "Off now by Performance / Battery saver mode; this is the setting for Normal mode" : "Windows slide, fade and move smoothly" }
        ChoiceRow {
            skey: "anim.window_style"
            label: "Windows open and close"
            options: [{ value: "slide", text: "Slide" }, { value: "popin", text: "Pop" }, { value: "gnomed", text: "Fold" }]
        }
        SliderRow { skey: "anim.window_speed"; label: "Open / close duration"; from: 0.5; to: 10; step: 0.5; format: v => Math.round(v * 100) + " ms" }
        SliderRow { skey: "anim.border_spin"; label: "Rotating border gradient"; hint: "Seconds per turn around the active window. Left end: the gradient stands still"; from: 0; to: 30; step: 1; format: v => v === 0 ? "still" : v + " s" }
        SliderRow { skey: "anim.border_rest"; label: "Window borders fade away"; hint: "Seconds after another window got the focus. Left end: always visible"; from: 0; to: 30; step: 0.5; format: v => v === 0 ? "never" : v + " s" }
        ChoiceRow {
            skey: "anim.scratchpad"
            label: "Scratchpad and drop-down terminal"
            options: [{ value: "slidevert", text: "Drop from the top" }, { value: "fade", text: "Fade" }]
        }
        SwitchRow { skey: "hypr.decoration.blur.enabled"; label: "Blur behind see-through windows"; hint: page.perf ? "Off now by Performance / Battery saver mode" : "" }
        SliderRow { skey: "hypr.decoration.blur.size"; label: "Blur strength"; from: 1; to: 12; step: 1 }
        SliderRow { skey: "hypr.decoration.blur.passes"; label: "Blur passes"; hint: "More = smoother and more work for the GPU"; from: 1; to: 4; step: 1 }
        SwitchRow { skey: "hypr.decoration.shadow.enabled"; label: "Window shadows"; hint: page.perf ? "Off now by Performance / Battery saver mode" : "Visible on floating windows" }
        SliderRow { skey: "hypr.decoration.shadow.range"; label: "Shadow size"; from: 0; to: 40; step: 1; unit: " px" }
        ActionRow { label: "Every animation and curve"; hint: "config/hypr/looknfeel.lua"; button: "Edit file"
                    onActivated: Ctl.edit(page.d.files.looknfeel) }
    }

    Section {
        title: "Windows"
        SliderRow { skey: "hypr.general.gaps_in"; label: "Gaps between windows"; from: 0; to: 30; step: 1; unit: " px" }
        SliderRow { skey: "hypr.general.gaps_out"; label: "Gaps at the screen edge"; from: 0; to: 40; step: 1; unit: " px" }
        SliderRow { skey: "hypr.general.border_size"; label: "Border width"; from: 0; to: 8; step: 1; unit: " px" }
        SliderRow { skey: "hypr.decoration.rounding"; label: "Corner rounding"; from: 0; to: 24; step: 1; unit: " px" }
        SwitchRow { skey: "hypr.decoration.dim_inactive"; label: "Dim inactive windows" }
        SliderRow { skey: "hypr.decoration.inactive_opacity"; label: "Opacity of inactive windows"; from: 0.5; to: 1; step: 0.05 }
        SliderRow { skey: "hypr.decoration.active_opacity"; label: "Opacity of the active window"; from: 0.5; to: 1; step: 0.05 }
    }

    Section {
        title: "Cursor"
        note: "Hyprland and newly started apps change at once; apps that are already open keep the old cursor until they restart (all of them after the next login)."
        PickRow { skey: "look.cursor_theme"; label: "Cursor theme"; options: page.d.cursors || [] }
        SliderRow { skey: "look.cursor_size"; label: "Cursor size"; hint: "24, 32, 48 are sharp sizes for most themes"; from: 16; to: 64; step: 1; unit: " px" }
    }

    Section {
        title: "Fonts"
        note: "Interface font of GTK, KDE and Qt apps (newly started apps pick it up). The bar, menus and these panels keep JetBrains Mono (their icons need a Nerd Font)."
        PickRow { skey: "look.font_family"; label: "Interface font"; options: page.d.fonts || [] }
        SliderRow { skey: "look.font_size"; label: "Interface font size"; from: 7; to: 18; step: 1; unit: " pt" }
        SliderRow { skey: "kitty.font_size"; label: "Terminal font size"; hint: "kitty; open windows change too"; from: 7; to: 24; step: 0.5; unit: " pt" }
        SliderRow { skey: "kitty.opacity"; label: "Terminal background opacity"; hint: "1 = solid"; from: 0.3; to: 1; step: 0.05 }
    }

    Section {
        title: "Icons"
        note: "Two sets: one for dark themes, one for light ones; the theme's mode picks."
        PickRow { skey: "look.icons_dark"; label: "Icons for dark themes"; options: page.d.icons || [] }
        PickRow { skey: "look.icons_light"; label: "Icons for light themes"; options: page.d.icons || [] }
    }

    Section {
        title: "Bar"
        ChoiceRow { skey: "bar.app"; label: "Bar program"
                    hint: "The Quickshell bar (with hover cards) is the default; Waybar is the fallback and starts by itself if it fails. Terminal: settingsctl bar waybar"
                    options: [{ value: "waybar", text: "Waybar" }, { value: "quickshell", text: "Quickshell" }] }
        ChoiceRow { skey: "bar.position"; label: "Position"; options: [{ value: "top", text: "Top" }, { value: "bottom", text: "Bottom" }] }
        SliderRow { skey: "bar.height"; label: "Height"; from: 22; to: 50; step: 1; unit: " px" }
        ActionRow { label: "Bar design"; hint: "The look lives in config/waybar/style.css (design B, \"underline\")"; button: "Edit file"
                    onActivated: Ctl.edit(Ctl.home + "/.config/waybar/style.css") }
        ActionRow { label: "Bar items"; hint: "What the bar shows and what clicks do: config/waybar/config.jsonc"; button: "Edit file"
                    onActivated: Ctl.edit(Ctl.home + "/.config/waybar/config.jsonc") }
    }
}

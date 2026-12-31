pragma Singleton

// The list of pages (sidebar order) and the search index.
//   pages: id (also the name for `qs ipc call settings page <id>` and
//          `settingsctl page <id>`), title, icon, file in pages/, about line
//   index: per page, rows "sid | Name | extra search words". The sid is the
//          row's `sid` (its settingsctl key, or a name given in the page), so
//          a search result can jump to the row. Add a line here when a page
//          gets a new row.
import QtQuick
import Quickshell

Singleton {
    readonly property var pages: [
        { id: "display",       title: "Display & Monitor",   icon: "󰍹", file: "DisplayPage.qml",       about: "Screens, night light, brightness" },
        { id: "appearance",    title: "Appearance",          icon: "󰏘", file: "AppearancePage.qml",    about: "Theme, wallpaper, cursor, fonts, window look, bar" },
        { id: "windows",       title: "Workspace & Windows", icon: "󰕰", file: "WindowsPage.qml",       about: "Layouts, focus, window rules, drop-down terminal" },
        { id: "input",         title: "Input",               icon: "󰌌", file: "InputPage.qml",         about: "Keyboard layouts, key repeat, mouse, touchpad" },
        { id: "shortcuts",     title: "Shortcuts",           icon: "󰌏", file: "ShortcutsPage.qml",     about: "Every key binding of the desktop" },
        { id: "sound",         title: "Sound",               icon: "󰕾", file: "SoundPage.qml",         about: "Outputs, inputs, volume per app" },
        { id: "network",       title: "Network & Bluetooth", icon: "󰖩", file: "NetworkPage.qml",       about: "Wi-Fi, wired, Bluetooth devices" },
        { id: "power",         title: "Power & Lock",        icon: "󰌾", file: "PowerPage.qml",         about: "Power profile, idle timeline, lid, power menu" },
        { id: "notifications", title: "Notifications",       icon: "󰂚", file: "NotificationsPage.qml", about: "Do not disturb, popups, position" },
        { id: "apps",          title: "Default Applications", icon: "󰀻", file: "AppsPage.qml",         about: "Which app opens which kind of file" },
        { id: "startup",       title: "Startup & Services",  icon: "󰐥", file: "StartupPage.qml",       about: "The desktop's services, autostart" },
        { id: "login",         title: "Login Screen",        icon: "󰍂", file: "LoginPage.qml",         about: "SDDM background and style" },
        { id: "regional",      title: "Regional",            icon: "󰗊", file: "RegionalPage.qml",      about: "Language, formats, time zone, clock" },
        { id: "updates",       title: "Updates",             icon: "󰚰", file: "UpdatesPage.qml",       about: "Waiting updates, checks, snapshots" },
        { id: "accessibility", title: "Accessibility",       icon: "󰖙", file: "AccessibilityPage.qml", about: "Bigger text and cursor, fewer animations, zoom" },
        { id: "about",         title: "About this System",   icon: "󰋼", file: "AboutPage.qml",         about: "Hardware, versions, disk use" },
    ]

    readonly property var index: ({
        display: [
            "monitors | Screens: resolution, refresh rate, scale | monitor mode hz display output",
            "monitors | Screen position, arrangement, rotation | left right above below rotate transform mirror",
            "monitors | Switch a screen off, mirror screens | disable duplicate projector",
            "night-now | Night light on / off | warm blue light hyprsunset",
            "night.warm | Night light warmth | colour temperature kelvin",
            "night.start | Night light start time | schedule evening",
            "night.end | Night light end time | schedule morning",
            "brightness | Screen brightness | backlight",
        ],
        appearance: [
            "theme | Theme | colours from the wallpaper matugen palette tokyo night catppuccin nord everforest kanagawa rose pine dark light",
            "look.wallpaper_mode | Theme from the wallpaper: light or dark | mode",
            "wallpaper | Wallpaper | background picture picker choose select",
            "mode | Normal / Performance mode | effects animations blur",
            "look.cursor_theme | Cursor theme | pointer",
            "look.cursor_size | Cursor size | pointer",
            "look.font_family | Interface font | text",
            "look.font_size | Interface font size | text",
            "kitty.font_size | Terminal font size | kitty",
            "kitty.opacity | Terminal transparency | kitty opacity",
            "look.icons_dark | Icons (dark themes) | icon theme",
            "look.icons_light | Icons (light themes) | icon theme",
            "hypr.general.gaps_in | Gaps between windows | spacing",
            "hypr.general.gaps_out | Gaps at the screen edge | spacing",
            "hypr.general.border_size | Border width | window frame",
            "hypr.decoration.rounding | Corner rounding | radius",
            "hypr.decoration.blur.enabled | Blur | transparency background",
            "hypr.decoration.shadow.enabled | Shadows | window shadow",
            "hypr.decoration.shadow.range | Shadow size | window shadow",
            "hypr.decoration.dim_inactive | Dim inactive windows | focus",
            "hypr.decoration.inactive_opacity | Opacity of inactive windows | transparency",
            "hypr.animations.enabled | Animations | effects motion",
            "anim.window_style | Window open / close animation | slide pop",
            "anim.window_speed | Window open / close duration | animation speed",
            "anim.border_spin | Rotating border gradient | borderangle animation",
            "anim.border_rest | Window borders fade away | hide border focus seconds distracting",
            "anim.scratchpad | Scratchpad animation | drop down fade",
            "look.wallpaper_color | Which wallpaper colour the theme uses | matugen source",
            "bar.app | Bar program: Waybar or Quickshell | waybar quickshell panel switch hover",
            "bar.position | Bar position | waybar top bottom panel",
            "bar.height | Bar height | waybar panel",
        ],
        windows: [
            "hypr.general.layout | Default tiling layout | dwindle scrolling monocle master",
            "ws-layouts | Layout per workspace | dwindle scrolling monocle layoutctl",
            "hypr.dwindle.force_split | Where new windows open | split left right",
            "hypr.input.follow_mouse | Keyboard focus follows the pointer | focus click sloppy",
            "hypr.general.resize_on_border | Resize windows by dragging borders | mouse",
            "hypr.misc.focus_on_activate | Apps may take the focus | urgent activate",
            "hypr.binds.workspace_back_and_forth | Same workspace key goes back | toggle previous",
            "hypr.cursor.no_warps | Keep the pointer where it is on focus change | warp",
            "dropdown.height | Drop-down terminal height | quake kitty",
            "scratchpad | Scratchpad | special workspace",
            "rules | Window rules | float size class",
        ],
        input: [
            "hypr.input.kb_layout | Keyboard layouts | language us pl xkb primary order variant",
            "hypr.input.kb_options | Switch layouts with, Caps Lock, Compose key | alt shift xkb options",
            "hypr.input.repeat_rate | Key repeat rate | keyboard speed",
            "hypr.input.repeat_delay | Key repeat delay | keyboard hold",
            "hypr.input.numlock_by_default | NumLock on at start | keypad",
            "hypr.input.sensitivity | Pointer speed | mouse sensitivity",
            "hypr.input.accel_profile | Pointer acceleration | mouse flat adaptive",
            "hypr.input.natural_scroll | Mouse: natural scrolling | reverse wheel",
            "hypr.input.left_handed | Left-handed mouse | swap buttons",
            "hypr.input.scroll_factor | Mouse scroll speed | wheel",
            "hypr.input.touchpad.natural_scroll | Touchpad: natural scrolling | reverse",
            "hypr.input.touchpad.tap_to_click | Touchpad: tap to click | tapping",
            "hypr.input.touchpad.disable_while_typing | Touchpad off while typing | palm",
            "hypr.input.touchpad.scroll_factor | Touchpad scroll speed | two finger",
            "hypr.input.touchpad.clickfinger_behavior | Touchpad: click with 2 / 3 fingers | right click",
            "hypr.input.touchpad.drag_lock | Touchpad: drag lock | tap drag",
        ],
        shortcuts: [ "binds | Keyboard shortcuts | keys bindings hotkeys cheat sheet" ],
        sound: [
            "out-volume | Output volume | speaker headphones mute",
            "outputs | Output device | speaker hdmi headphones",
            "in-volume | Microphone volume | input mute",
            "inputs | Input device | microphone",
            "streams | Volume per app | mixer playback",
            "recording | Apps using the microphone | recording privacy mute app mic",
            "camera | Camera and screen in use | webcam privacy screen share",
            "profiles | Sound card profile | hdmi analog headset configuration pavucontrol",
        ],
        network: [
            "wifi | Wi-Fi on / off | wireless",
            "wifi-list | Wi-Fi networks | connect password wireless",
            "wired | Wired network | ethernet cable",
            "bluetooth | Bluetooth on / off |",
            "bt-list | Bluetooth devices | pair connect headphones",
            "net-advanced | Advanced network settings | vpn 802.1x nm-connection-editor",
        ],
        power: [
            "profile | Power profile | performance balanced power saver battery",
            "idle.dim | Dim the screen after | idle timeout",
            "idle.lock | Lock the screen after | idle timeout hyprlock",
            "idle.grace | Unlock without password right after locking | grace",
            "idle.screen_off | Screen off after | idle dpms",
            "idle.suspend | Sleep after | suspend idle",
            "idle.battery_dim | On battery: dim the screen after | idle laptop",
            "idle.battery_screen_off | On battery: screen off after | idle laptop dpms",
            "idle.battery_suspend | On battery: sleep after | idle laptop suspend",
            "idle.sleep_mode | How to sleep when idle | hibernate suspend",
            "power.auto_profile | Switch the power profile with the charger | plug unplug ac battery automatic",
            "power.profile_ac | Power profile when plugged in | charger ac",
            "power.profile_battery | Power profile on battery | power saver",
            "power.low | Battery low warning at | notification percent",
            "power.critical | Battery critical at | notification percent",
            "power.critical_action | When the battery is critical | sleep hibernate shut down suspend",
            "power.saver_at | Battery saver by itself at | automatic percent",
            "saver | Battery saver | power saver mode effects",
            "stay-awake | Stay awake | caffeine inhibit no lock",
            "lid | When the lid closes | laptop suspend hibernate",
            "hibernate-after | Sleep, then hibernate: after | lid power button idle",
            "power-key | Power button | shut down suspend",
            "powermenu | Power menu entries | lock sleep hibernate log out reboot shut down",
        ],
        notifications: [
            "dnd | Do not disturb | silence popups",
            "notify.app | Notifications: Quickshell or swaync | program daemon",
            "notify.positionX | Popup position (left / right) | corner",
            "notify.positionY | Popup position (top / bottom) | corner",
            "notify.control-center-positionY | Notification centre position | history",
            "notify.timeout | How long popups stay | timeout seconds",
            "notify.timeout-low | How long low-priority popups stay | timeout",
            "notify.timeout-critical | How long urgent popups stay | timeout critical",
            "notify.notification-window-width | Popup width | size",
            "notify.layer | Popups over fullscreen windows | layer overlay",
            "notify.notification-grouping | Group notifications by app |",
            "notify.notification-2fa-action | Copy button for login codes | 2fa otp",
            "notify-test | Send a test notification |",
        ],
        apps: [
            "browser | Default web browser | brave firefox links",
            "mail | Default email app | mailto",
            "files | Default file manager | dolphin folders",
            "text | Default text editor | neovim code",
            "pdf | Default PDF viewer | okular",
            "images | Default image viewer | gwenview pictures",
            "video | Default video player | mpv vlc",
            "audio | Default music player | mpv",
            "archives | Default archive tool | ark zip",
            "all-types | File associations | mime type open with",
        ],
        startup: [
            "units | Desktop services: status, restart | systemd waybar swaync hypridle",
            "autostart | Autostart apps | login startup",
        ],
        login: [
            "login-bg | Login screen background | sddm video image",
            "login-style | Login screen style | sddm float card shade",
        ],
        regional: [
            "timezone | Time zone | clock",
            "ntp | Set the time automatically | ntp network time",
            "lang | Language | locale",
            "formats | Formats: dates, numbers, currency | locale region",
        ],
        updates: [
            "update-now | Update the system | sysup pacman upgrade",
            "check-now | Check for updates now |",
            "updates.interval | How often to check for updates | timer",
            "snapshots | Snapshots | snapper btrfs rollback",
            "news | Arch news |",
        ],
        accessibility: [
            "look.cursor_size | Bigger cursor | pointer size",
            "look.text_scale | Text scaling | bigger text font",
            "look.font_size | Interface font size | bigger text",
            "hypr.animations.enabled | Reduce animations | motion",
            "hypr.cursor.zoom_factor | Screen zoom (magnifier) | magnify",
            "hypr.cursor.inactive_timeout | Hide the idle pointer | cursor",
            "hypr.decoration.dim_inactive | Dim inactive windows | focus highlight",
            "hypr.general.border_size | Thicker window border | focus highlight",
            "hypr.input.repeat_delay | Slower key repeat | keyboard",
            "notify.timeout | Notifications stay longer | timeout",
        ],
        about: [ "about | System information | hardware kernel version cpu memory disk" ],
    })

    // Everything searchable: [{ page, pageTitle, sid, name, words }]
    readonly property var entries: {
        const out = []
        for (const p of pages) {
            out.push({ page: p.id, pageTitle: p.title, sid: "", name: p.title, words: (p.about + " " + p.id).toLowerCase(), icon: p.icon })
            for (const line of (index[p.id] || [])) {
                const f = line.split("|").map(s => s.trim())
                out.push({ page: p.id, pageTitle: p.title, sid: f[0], name: f[1], words: (f[2] || "").toLowerCase(), icon: p.icon })
            }
        }
        return out
    }
    // Every word of the query must be in the name, the extra words or the page title.
    function search(query) {
        const words = query.toLowerCase().split(/\s+/).filter(w => w)
        if (!words.length) return []
        const hits = []
        for (const e of entries) {
            const hay = e.name.toLowerCase() + " " + e.words + " " + e.pageTitle.toLowerCase()
            if (words.every(w => hay.includes(w)))
                hits.push({ e: e, rank: e.name.toLowerCase().startsWith(words[0]) ? 0 : e.name.toLowerCase().includes(words[0]) ? 1 : 2 })
        }
        return hits.sort((a, b) => a.rank - b.rank).map(h => h.e).slice(0, 40)
    }
    function pageIndex(id) { return pages.findIndex(p => p.id === id) }
}

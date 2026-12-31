// One bar on one screen (Bar.qml makes one per screen). Same items, order,
// clicks and look as Waybar (config/waybar/config.jsonc and style.css,
// design B "underline"); the comments name the Waybar module each item copies.
// Every click runs the command written in Waybar's config, as it is written.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.common

PanelWindow {
    id: win

    required property var modelData              // the screen (Variants)
    required property var bar                     // Bar.qml: the data
    readonly property bool top: bar.position === "top"
    readonly property bool narrow: width < 1000   // a laptop screen turned upright

    screen: modelData
    anchors { left: true; right: true; top: win.top; bottom: !win.top }
    implicitHeight: bar.size
    exclusiveZone: bar.size                       // windows stay clear of it
    color: Theme.darkerBackground                 // Waybar's @bg
    WlrLayershell.layer: WlrLayer.Top             // "layer": "top": fullscreen windows cover it
    WlrLayershell.namespace: "quickshell-bar"

    Component.onCompleted: bar.windows++
    Component.onDestruction: bar.windows--

    // The thin line between bar and windows (design B).
    Rectangle {
        anchors { left: parent.left; right: parent.right }
        y: win.top ? parent.height - 2 : 0
        height: 2
        color: Theme.border
    }

    // Items sit above the line (top bar) or below it (bottom bar).
    Item {
        id: strip
        anchors { left: parent.left; right: parent.right }
        y: win.top ? 0 : 2
        height: parent.height - 2

        // Touch mode: pull down from the bar (up, when it is at the bottom).
        // Right half: quick panel. Left half: notifications.
        Swipe {
            enabled: TouchMode.on
            acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Stylus
            function pull() {
                win.bar.run(from.x > strip.width / 2 ? "qs ipc call quickpanel toggle" : "~/.config/quickshell/apps/Notifications/notifyctl toggle")
            }
            onDown: if (win.top) pull()
            onUp: if (!win.top) pull()
        }

        // ---- Left: launcher, workspaces -----------------------------------
        Row {
            id: leftItems
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }

            Chip {                                // custom/launcher
                text: "\uf303"                    // Arch logo
                color: Theme.accent; fontSize: 15
                tip: "Apps (SUPER+SPACE)"; below: win.top
                onLeftClicked: win.bar.run("uwsm app -- ~/.local/bin/launcher")
            }
            Workspaces {                          // hyprland/workspaces
                screen: win.screen
                height: parent.height
            }
        }

        // ---- Centre: clock, weather, notifications, toggles, privacy --------
        Row {
            // The clock itself is in the exact middle, the rest follows it; but
            // never over the neighbours (screen turned upright).
            x: Math.max(leftItems.width, Math.min((parent.width - clockChip.width) / 2, rightItems.x - width))
            anchors { top: parent.top; bottom: parent.bottom }

            Chip {                                // clock: hover = media / calendar card, wheel = volume / months
                id: clockChip
                text: win.bar.clockText
                peekApp: win.bar.calendar; screen: win.screen; peekBlocked: win.bar.anyPinned
                onLeftClicked: win.bar.run("qs ipc call calendar toggle")
                onRightClicked: win.bar.clockAlt = !win.bar.clockAlt
                onScrolled: steps => {
                    const c = win.bar.calendar
                    if (c && c.open) c.wheel(steps)
                }
            }
            Chip {                                // custom/weather: hover = forecast card
                text: win.bar.weatherText
                peekApp: win.bar.weather; screen: win.screen; peekBlocked: win.bar.anyPinned
                onLeftClicked: win.bar.run("~/.local/bin/weather window")
                onRightClicked: if (win.bar.weather) win.bar.weather.refresh()     // Waybar: update now
            }
            Chip {                                // custom/notifications (Quickshell or swaync)
                text: win.bar.notesIcon
                color: (win.bar.notes.alt ?? "").startsWith("dnd") ? Theme.yellow : Theme.foreground
                tip: win.bar.notes.tooltip ?? ""; below: win.top
                onLeftClicked: win.bar.run("~/.config/quickshell/apps/Notifications/notifyctl toggle")
                onRightClicked: win.bar.run("~/.config/quickshell/apps/Notifications/notifyctl dnd")
            }
            Chip {                                // custom/stay-awake
                text: win.narrow ? "" : win.bar.stayAwake.text      // also in the quick panel
                color: win.bar.stayAwake.cls === "on" ? Theme.yellow : Theme.foreground
                tip: win.bar.stayAwake.tooltip; below: win.top
                onLeftClicked: win.bar.run("~/.local/bin/stay-awake toggle")
            }
            Chip {                                // custom/night-light
                text: win.narrow ? "" : win.bar.nightLight.text
                color: win.bar.nightLight.cls === "on" ? Theme.yellow : Theme.foreground
                tip: win.bar.nightLight.tooltip; below: win.top
                onLeftClicked: win.bar.run("~/.local/bin/night-light toggle")
            }
            Chip {                                // privacy: only while mic / screen are used
                text: (win.bar.screenUsers ? "󰍹" : "") + (win.bar.screenUsers && win.bar.micUsers ? " " : "")
                      + (win.bar.micUsers ? "󰍬" : "")
                color: Theme.red
                tip: (win.bar.screenUsers ? "Screen shared with: " + win.bar.screenUsers : "")
                     + (win.bar.screenUsers && win.bar.micUsers ? "\n" : "")
                     + (win.bar.micUsers ? "Microphone used by: " + win.bar.micUsers : "")
                below: win.top
                onLeftClicked: win.bar.run("qs ipc call settings find recording || uwsm app -- pavucontrol --tab=2")
            }
            Chip {                                // custom/camera: only while in use
                text: win.bar.camera.text
                color: Theme.red
                tip: win.bar.camera.tooltip; below: win.top
                onLeftClicked: win.bar.run("qs ipc call quickpanel open")
            }
        }

        // ---- Right: updates ... quick panel --------------------------------
        Row {
            id: rightItems
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }

            Chip {                                // custom/updates: only when updates wait
                text: win.bar.updates.text ? "󰚰 " + win.bar.updates.text : ""
                color: win.bar.updates.cls === "security" ? Theme.red
                     : win.bar.updates.cls === "error" ? Theme.orange : Theme.foreground
                tip: win.bar.updates.tooltip; below: win.top
                onLeftClicked: win.bar.run("uwsm app -- kitty --hold --class updates -e ~/.local/bin/sysup")
                onRightClicked: win.bar.run("~/.local/bin/sysup check")
            }
            Tray {                                // group/tray-drawer
                window: win
                below: win.top
                height: parent.height
            }
            Chip {                                // hyprland/language
                text: win.bar.layout
                onLeftClicked: win.bar.run("hyprctl switchxkblayout all next")
            }
            Chip {                                // wireplumber (speaker)
                text: win.bar.sink ? win.bar.speakerIcon : ""
                color: win.bar.mutedOf(win.bar.sink) ? Theme.orange : Theme.foreground
                tip: win.bar.nodeName(win.bar.sink) + ": " + win.bar.volumeOf(win.bar.sink) + "%"; below: win.top
                onLeftClicked: win.bar.run("qs ipc call settings page sound || uwsm app -- pavucontrol --tab=3")
                onRightClicked: win.bar.run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                onScrolled: steps => win.bar.run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%" + (steps > 0 ? "+" : "-"))
            }
            Chip {                                // wireplumber#mic
                text: win.bar.source ? (win.bar.mutedOf(win.bar.source) ? "󰍭" : "󰍬") : ""
                color: win.bar.mutedOf(win.bar.source) ? Theme.orange : Theme.foreground
                tip: win.bar.nodeName(win.bar.source) + ": " + win.bar.volumeOf(win.bar.source) + "%"; below: win.top
                onLeftClicked: win.bar.run("qs ipc call settings find microphone || uwsm app -- pavucontrol --tab=4")
                onRightClicked: win.bar.run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
                onScrolled: steps => win.bar.run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SOURCE@ 5%" + (steps > 0 ? "+" : "-"))
            }
            Chip {                                // bluetooth: hidden without an adapter; hover = system panel
                readonly property var bt: win.bar.bt
                text: !bt ? "" : !bt.enabled ? "󰂲" : win.bar.btConnected.length ? "󰂱" : "󰂯"
                peekApp: win.bar.system; peekPage: "bluetooth"; screen: win.screen; peekBlocked: win.bar.anyPinned
                onLeftClicked: win.bar.run("qs ipc call system toggle bluetooth || uwsm app -- blueman-manager")
                onRightClicked: win.bar.run("uwsm app -- blueman-manager")
            }
            Chip {                                // network: hover = system panel
                text: win.bar.netIcon
                peekApp: win.bar.system; peekPage: "network"; screen: win.screen; peekBlocked: win.bar.anyPinned
                onLeftClicked: win.bar.run("qs ipc call system toggle network || uwsm app -- nm-connection-editor")
                onRightClicked: win.bar.run("qs ipc call system networks || uwsm app -- nm-connection-editor")
            }
            Chip {                                // custom/vpn: hidden without Windscribe and Tailscale; hover = VPN card
                readonly property string cls: win.bar.vpnState.cls
                text: win.bar.vpnState.text
                color: cls === "connected" ? Theme.green : cls === "blocked" ? Theme.orange : cls === "busy" ? Theme.yellow : Theme.muted
                peekApp: win.bar.vpn; screen: win.screen; peekBlocked: win.bar.anyPinned
                onLeftClicked: win.bar.run("qs ipc call vpn toggle || uwsm app -- /opt/windscribe/Windscribe")
                onRightClicked: win.bar.run("uwsm app -- /opt/windscribe/Windscribe")
            }
            Chip {                                // cpu: hover = system panel
                text: "\uf4bc " + win.bar.cpuUsage + "%"
                peekApp: win.bar.system; peekPage: "cpu"; screen: win.screen; peekBlocked: win.bar.anyPinned
                onLeftClicked: win.bar.run("qs ipc call system toggle cpu || uwsm app -- kitty -e btop")
                onRightClicked: win.bar.run("uwsm app -- kitty -e btop")
            }
            Chip {                                // memory: hover = system panel
                text: "\uefc5 " + win.bar.memPercent + "%"
                peekApp: win.bar.system; peekPage: "memory"; screen: win.screen; peekBlocked: win.bar.anyPinned
                onLeftClicked: win.bar.run("qs ipc call system toggle memory || uwsm app -- kitty -e btop")
                onRightClicked: win.bar.run("uwsm app -- kitty -e btop")
            }
            Chip {                                // custom/mode
                text: win.bar.mode.text
                color: win.bar.mode.cls === "performance" || win.bar.mode.cls === "saver" ? Theme.yellow : Theme.foreground
                tip: win.bar.mode.tooltip; below: win.top
                onLeftClicked: win.bar.run("~/.local/bin/modectl toggle")
                onRightClicked: win.bar.run("~/.local/bin/modectl toggle-saver")
            }
            Chip {                                // battery: hidden without one; hover = system panel
                text: win.bar.batteryText
                color: win.bar.batteryPercent <= 10 ? Theme.red
                     : win.bar.batteryPercent <= 20 ? Theme.orange : Theme.foreground
                peekApp: win.bar.system; peekPage: "battery"; screen: win.screen; peekBlocked: win.bar.anyPinned
                onLeftClicked: win.bar.run("qs ipc call system toggle battery")
                onRightClicked: win.bar.run("qs ipc call quickpanel open")
            }
            Chip {                                // custom/quickpanel
                text: "\uf1de"                    // sliders
                color: Theme.accent; fontSize: 15; pad: 12
                tip: "Quick panel (SUPER+A)"; below: win.top
                onLeftClicked: win.bar.run("qs ipc call quickpanel toggle")
            }
        }
    }
}

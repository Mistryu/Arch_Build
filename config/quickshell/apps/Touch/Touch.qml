// The touch dock: a row of big buttons at the bottom while touch mode is on
// (modules/touch/README.md). Also where two of the swipes start:
//   up from the dock          overview of all workspaces
//   left / right on the dock  next / previous workspace
// (Down from the bar: apps/Bar/BarWindow.qml. From the screen's left / right
// edge: Hyprland itself, config/hypr/touch.lua.)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.common

Scope {
    id: root

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    function lua(code) { Quickshell.execDetached(["hyprctl", "dispatch", code]) }

    // For checking without a finger: does what a button or swipe does.
    IpcHandler {
        target: "touch"
        function press(what: string): void { root.act(what) }
        function status(): string { return JSON.stringify({ on: TouchMode.on, keysOff: TouchMode.keysOff, docks: docks.instances.length }) }
    }
    function act(what) {
        switch (what) {
        case "apps":       run("uwsm app -- ~/.local/bin/launcher"); break
        case "overview":   run("qs ipc call overview toggle"); break
        case "full":       lua("hl.dsp.window.fullscreen({ mode = 'maximized' })"); break
        case "close":      lua("hl.dsp.window.close()"); break
        case "next":       lua("hl.dsp.focus({ workspace = 'r+1' })"); break
        case "previous":   lua("hl.dsp.focus({ workspace = 'r-1' })"); break
        case "keyboard":   TouchMode.ctl(["osk"]); break
        case "keys":       TouchMode.ctl(["keys"]); break
        case "auto":       TouchMode.ctl(["auto"]); break
        case "rotate":     TouchMode.ctl(["rotate"]); break
        case "laptop":     TouchMode.ctl(["laptop"]); break
        }
    }

    Variants {
        id: docks
        // The laptop's own screen (the one with the touch panel), else the first.
        model: {
            if (!TouchMode.on) return []
            const own = Quickshell.screens.filter(s => s.name.startsWith("eDP"))
            return own.length ? own : Quickshell.screens.slice(0, 1)
        }
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { left: true; right: true; bottom: true }
            implicitHeight: 64
            exclusiveZone: 64
            color: Theme.darkerBackground
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell-touch"

            Item {
                id: dock
                anchors.fill: parent
                // Nine buttons side by side, also when the screen is upright.
                readonly property bool narrow: width < 1000
                readonly property int cell: narrow ? (width - 10 * 8) / 9 : 84
                Swipe {
                    onUp: root.act("overview")
                    onLeft: root.act("next")           // the content moves with the finger
                    onRight: root.act("previous")
                }
                Rectangle { width: parent.width; height: 1; color: Theme.border }
                Row {
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    DockButton { width: dock.cell; icon: "\uf303"; label: "Apps";     onActivated: root.act("apps") }
                    DockButton { width: dock.cell; icon: "󰕮"; label: "Overview"; onActivated: root.act("overview") }
                    DockButton { width: dock.cell; icon: "󰊓"; label: "Maximise"; onActivated: root.act("full") }
                }
                DockButton {
                    // Middle of the screen, or fourth in the row when there is no room.
                    x: dock.narrow ? 8 + 3 * (dock.cell + 8) : (dock.width - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: dock.narrow ? dock.cell : 150
                    icon: "󰌌"; label: dock.narrow ? "Keyboard" : "On-screen keyboard"
                    onActivated: root.act("keyboard")
                }
                Row {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    layoutDirection: Qt.LeftToRight
                    DockButton { width: dock.cell; icon: "󰑵"; label: "Rotate"; onActivated: root.act("rotate") }
                    DockButton { width: dock.cell; icon: TouchMode.turnLocked ? "󰌾" : "󰑵"; label: TouchMode.turnLocked ? "Turn: locked" : "Turn: auto"; on: TouchMode.turnLocked; onActivated: root.act("auto") }
                    DockButton { width: dock.cell; icon: "󰌐"; label: TouchMode.keysOff ? "Keys off" : "Keys on"; on: TouchMode.keysOff; onActivated: root.act("keys") }
                    // Folded, this leaves neither a keyboard nor a dock: held then, not
                    // tapped. (Back in: quick panel > Touch mode.)
                    DockButton { width: dock.cell; icon: "󰌢"; label: TouchMode.folded ? "Hold: laptop" : "Laptop"; hold: TouchMode.folded; onActivated: root.act("laptop") }
                    DockButton { width: dock.cell; icon: "󰅖"; label: "Hold: close"; hold: true; onActivated: root.act("close") }
                }
            }
        }
    }
}

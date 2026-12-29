// The picture of one window, for the overview (Quickshell's ScreencopyView on
// Hyprland's window capture). Only exists while the overview is open. A new
// picture every second, not a film: with ten windows that would be a lot of work.
import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland

ScreencopyView {
    id: view
    property string address: ""              // "0x55d0..." as hyprctl prints it
    // Quickshell's own window object for that address (it has the capture handle).
    readonly property var toplevel: Hyprland.toplevels.values.find(t => "0x" + t.address === address) ?? null

    captureSource: toplevel ? toplevel.wayland : null
    live: false
    Timer { interval: 1000; repeat: true; running: view.captureSource !== null; onTriggered: view.captureFrame() }
}

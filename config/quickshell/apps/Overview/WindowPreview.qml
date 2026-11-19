// The live picture of one window, for the overview (Quickshell's
// ScreencopyView on Hyprland's window capture). Loaded only while the
// overview is open and `previews` is on (Overview.qml), so it costs nothing
// otherwise.
// NOT TESTED where this was written: screen capture hangs that VM's virtual
// GPU. Test on real hardware first (docs/real-machine-tests.md).
import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland

ScreencopyView {
    property string address: ""              // "0x55d0..." as hyprctl prints it
    // Quickshell's own window object for that address (it has the capture handle).
    readonly property var toplevel: Hyprland.toplevels.values.find(t => "0x" + t.address === address) ?? null

    captureSource: toplevel ? toplevel.wayland : null
    live: true
}

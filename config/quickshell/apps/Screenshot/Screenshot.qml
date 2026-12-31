// Area screenshot (F12 key, PRINT): the frozen screen with a
// frame, like KDE Spectacle. Drag = new frame; its eight dots resize it, inside
// it moves. Enter / double click copy, Ctrl+S save, E annotate, Esc cancel.
//
// This app only chooses the area. modules/screenshot/screenshot takes the
// picture before (`region`) and cuts, copies or saves it after (`crop`).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: root

    property bool open: false
    property string file: ""
    property string monitor: ""
    property int shot: 0                          // a new number = load the file again

    IpcHandler {
        target: "screenshot"
        // The script asks this first; no answer = it opens satty instead.
        function pick(file: string, monitor: string): string {
            root.file = file; root.monitor = monitor; root.shot++
            root.open = true
            return "ok"
        }
        function isOpen(): bool { return root.open }
        function cancel(): void { root.open = false }
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === root.monitor) ?? Quickshell.screens[0]
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "screenshot-area"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            AreaPicker {
                anchors.fill: parent
                focus: true
                source: "file://" + root.file + "?" + root.shot
                onCancelled: root.open = false
                onDone: (what, x, y, w, h) => {
                    root.open = false
                    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/screenshot", "crop", what, x, y, w, h])
                }
            }
        }
    }
}

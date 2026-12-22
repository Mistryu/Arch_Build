// CoverStage: the full-screen window around a CoverFlow, shared by the
// wallpaper picker and the theme menu so both look and move the same:
// the desktop dims and the cards fade in; closing is quicker.
// Children go into the stage (the fading area); key presses arrive as `key`.
//     CoverStage { shown: app.open; layerName: "quickshell-..."; onDismissed: app.hide()
//                  onKey: event => ...;  CoverFlow { ... } }
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

PanelWindow {
    id: win

    property bool shown: false
    property string layerName: "quickshell-coverflow"   // layer namespace (for hyprctl layers, layer rules)
    default property alias content: stage.data
    signal dismissed()                  // click outside the cards
    signal key(var event)               // a key press; set event.accepted

    // Stay mapped until the fade-out has finished.
    visible: shown || stage.opacity > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: TouchMode.panelExclusion
    WlrLayershell.layer: TouchMode.panelLayer
    WlrLayershell.namespace: win.layerName
    // Take the keyboard only while open, not during the fade-out.
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onShownChanged: if (shown) stage.forceActiveFocus()

    Item {
        id: stage
        anchors.fill: parent
        focus: true
        opacity: win.shown ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: win.shown ? 200 : 110
                              easing.type: win.shown ? Easing.OutCubic : Easing.InCubic }
        }
        Keys.onPressed: event => win.key(event)

        // Dim the desktop so the cards stand out (55 % black).
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55; z: -2 }
        MouseArea { anchors.fill: parent; z: -1; onClicked: win.dismissed() }
    }
}

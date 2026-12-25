// The tray (nm-applet, blueman, apps that sit in the background), hidden in a
// drawer like Waybar's group/tray-drawer: the arrow shows, hovering it slides
// the icons out; they slide back a moment after the mouse leaves.
// Icons: left click = the app's main action (or its menu, for apps that only
// have a menu), middle = its second action, right = its menu, wheel = scroll.
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs

Item {
    id: tray

    required property var window                 // the bar window (menus open from it)
    property bool below: true
    readonly property bool open: hover.hovered || stay.running || pinned
    property bool pinned: false                  // tapped open (a finger can't hover)

    implicitWidth: arrow.implicitWidth + drawer.width
    implicitHeight: parent ? parent.height : 30

    HoverHandler { id: hover; onHoveredChanged: if (!hovered) stay.restart() }
    Timer { id: stay; interval: 500 }

    Chip {
        id: arrow
        text: "\uf053"                            // arrow (Nerd Font), like Waybar's custom/tray-arrow
        height: parent.height
        onLeftClicked: if (TouchMode.on) tray.pinned = !tray.pinned
    }
    Connections { target: TouchMode; function onOnChanged() { tray.pinned = false } }

    Item {
        id: drawer
        anchors.left: arrow.right
        height: parent.height
        width: tray.open ? icons.implicitWidth : 0
        clip: true
        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }   // Waybar: 300 ms

        Row {
            id: icons
            height: parent.height
            spacing: 10                           // Waybar: "spacing": 10
            leftPadding: 4; rightPadding: 8
            Repeater {
                model: SystemTray.items
                Item {
                    id: slot
                    required property var modelData
                    width: 14; height: icons.height              // Waybar: "icon-size": 14
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 14
                        source: slot.modelData.icon
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: e => {
                            const it = slot.modelData
                            if (e.button === Qt.MiddleButton) it.secondaryActivate()
                            else if (e.button === Qt.RightButton || it.onlyMenu) slot.menu()
                            else it.activate()
                        }
                        onWheel: w => slot.modelData.scroll(w.angleDelta.y / 120, false)
                    }
                    function menu() {
                        if (!modelData.hasMenu) return
                        const p = slot.mapToItem(null, 0, tray.below ? slot.height : 0)
                        modelData.display(tray.window, p.x, p.y)
                    }
                }
            }
        }
    }
}

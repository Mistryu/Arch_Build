// One window in a workspace miniature: a box of the window's real place and
// size (scaled), with the app's icon and, when there is room, its title.
// Click: go to the window. Drag: move it to the workspace it is dropped on.
// With `overview.previews` a picture of the window covers the box, and the
// icon moves into its corner.
import QtQuick
import Quickshell
import qs

Rectangle {
    id: box

    required property var overview
    required property var win                // one entry of `hyprctl -j clients`
    required property real ratio
    property bool chosen: false

    // The window's monitor: positions are relative to it.
    readonly property var mon: overview.monitors.find(m => m.id === win.monitor) ?? overview.monitor
    readonly property bool isFocused: win.address === overview.focused
    // Icon: the app's desktop entry (found by window class), else a generic one.
    readonly property string icon: {
        const entry = DesktopEntries.heuristicLookup(win.class)
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : win.class.toLowerCase(), "application-x-executable")
    }

    x: Math.round((win.at[0] - mon.x) * ratio)
    y: Math.round((win.at[1] - mon.y) * ratio)
    width: Math.max(8, Math.round(win.size[0] * ratio))
    height: Math.max(8, Math.round(win.size[1] * ratio))
    z: (win.floating ? 10 : 0) + (chosen ? 1 : 0)
    opacity: overview.drag !== null && overview.drag.win.address === win.address ? 0.4 : 1
    color: Theme.background
    border.width: chosen ? 2 : 1
    border.color: chosen ? Theme.accent : (isFocused ? Theme.accent2 : Theme.border)

    Text {
        id: title
        visible: !box.pictured && box.height >= 64 && box.width >= 70
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 5 }
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText           // titles come from apps / web pages: never rich text
        text: box.win.title || box.win.class
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 10
    }

    // Only exists while the overview is open, so nothing is captured when it is closed.
    readonly property bool pictured: picture.item !== null && picture.item.hasContent
    Loader {
        id: picture
        anchors.fill: parent
        anchors.margins: box.border.width
        active: box.overview.open && box.overview.previews
        source: "WindowPreview.qml"
        onLoaded: item.address = Qt.binding(() => box.win.address)
    }
    Rectangle {                              // so the icon can be seen on any picture
        visible: box.pictured
        anchors { fill: iconImage; margins: -4 }
        color: Theme.background; opacity: 0.85
    }
    Image {
        id: iconImage
        readonly property real side: box.pictured ? Math.min(22, box.width * 0.3, box.height * 0.3)
                                                  : Math.max(10, Math.min(48, box.width * 0.5, box.height * 0.5))
        x: box.pictured ? 8 : (box.width - side) / 2
        y: box.pictured ? box.height - side - 8 : (box.height - side) / 2 - (title.visible ? 8 : 0)
        width: side; height: side
        sourceSize: Qt.size(96, 96)
        source: box.icon
        asynchronous: true
    }

    MouseArea {
        anchors.fill: parent
        property real pressX: 0
        property real pressY: 0
        property bool dragging: false
        cursorShape: dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        onPressed: mouse => { pressX = mouse.x; pressY = mouse.y; dragging = false }
        onPositionChanged: mouse => {
            // A drag starts after 10 px, so a shaky click is still a click.
            if (!dragging && Math.abs(mouse.x - pressX) + Math.abs(mouse.y - pressY) < 10) return
            dragging = true
            const p = mapToItem(null, mouse.x, mouse.y)
            box.overview.dragTo(box.win, p.x, p.y)
        }
        onReleased: {
            if (dragging) box.overview.drop(); else box.overview.goWindow(box.win)
            dragging = false
        }
        onCanceled: { dragging = false; box.overview.drag = null }
    }
}

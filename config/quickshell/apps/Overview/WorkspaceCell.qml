// One workspace of the overview: its number and windows by name, and below a
// small copy of the screen with the windows in their real places. An empty one
// is only its number (`small`). Click: go there. A window dragged onto it moves here.
import QtQuick
import Quickshell
import qs

Item {
    id: cell

    required property var overview          // Overview.qml
    required property var ws                // { key, label, special, windows }
    required property int cellIndex
    property bool small: false
    property real head: 28

    readonly property bool current: overview.cur === cellIndex
    readonly property bool onScreen: overview.activeKey === ws.key
    readonly property bool dropHere: overview.drag !== null && overview.dropCell === cellIndex
    readonly property real ratio: width / overview.monitor.width      // screen px -> miniature px
    readonly property var chosen: current ? overview.selected : null

    // "class x y w h" of every window box, in screen coordinates (for `overview layout`).
    function boxes() {
        const out = []
        for (let i = 0; i < area.children.length; i++) {
            const b = area.children[i]
            if (b.win === undefined) continue
            const p = b.mapToItem(null, 0, 0)
            out.push(b.win.class + " " + Math.round(p.x) + " " + Math.round(p.y) + " " + Math.round(b.width) + " " + Math.round(b.height))
        }
        return out
    }

    // ---- Its number; the title of the chosen window, else how many there are ----
    Text {
        id: label
        visible: !cell.small
        textFormat: Text.PlainText
        text: cell.ws.label
        color: cell.current || cell.onScreen ? Theme.accent : Theme.foreground
        font.family: Theme.font; font.pixelSize: 15; font.bold: true
    }
    Text {
        visible: !cell.small
        anchors { left: label.right; leftMargin: 12; right: parent.right; rightMargin: cell.onScreen ? here.implicitWidth + 12 : 0; baseline: label.baseline }
        elide: Text.ElideRight
        textFormat: Text.PlainText           // titles come from apps / web pages: never rich text
        text: cell.chosen ? cell.chosen.title || cell.chosen.class
            : cell.ws.windows.length === 0 ? "empty" : cell.ws.windows.length + (cell.ws.windows.length === 1 ? " window" : " windows")
        color: cell.chosen ? Theme.foreground : Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }
    Text {
        id: here
        visible: !cell.small && cell.onScreen
        anchors { right: parent.right; baseline: label.baseline }
        text: "now"
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }

    // ---- The screen ----
    Rectangle {
        y: cell.head
        width: parent.width; height: parent.height - cell.head
        color: cell.dropHere ? Theme.selection : cell.small && over.hovered ? Theme.lighterBackground : Theme.darkerBackground
        clip: true

        Image {                              // the wallpaper, a little darker than the windows
            anchors.fill: parent
            visible: !cell.small && !cell.dropHere
            source: cell.overview.open && !cell.small ? "file://" + Quickshell.env("HOME") + "/.local/state/wallpaper/current" : ""
            sourceSize.width: 900
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false                     // the same path is another picture after a change
            opacity: 0.6
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cell.overview.goWorkspace(cell.ws) }
        Item {
            id: area
            anchors.fill: parent
            clip: true                       // windows partly off screen (scrolling layout) are cut
            Repeater {
                model: cell.small ? [] : cell.ws.windows.filter(w => !w.hidden)      // hidden = behind another tab of its group
                WindowBox {
                    required property var modelData
                    overview: cell.overview
                    win: modelData
                    ratio: cell.ratio
                    chosen: cell.chosen !== null && cell.chosen.address === modelData.address
                }
            }
        }
        Text {
            visible: cell.small
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: cell.ws.label
            color: cell.current || cell.dropHere ? Theme.foreground : Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 15
        }
        Rectangle {                          // the frame, above the windows
            anchors.fill: parent
            color: "transparent"
            border.width: cell.current || cell.dropHere ? 2 : 1
            border.color: cell.current || cell.dropHere ? Theme.accent : Theme.border
        }
        HoverHandler { id: over }
    }
}

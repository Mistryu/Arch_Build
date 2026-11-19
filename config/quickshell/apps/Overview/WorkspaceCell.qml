// One workspace of the overview: a small copy of the screen with its windows
// in their real places. Click: go there. A window dragged onto it moves here.
import QtQuick
import qs

Rectangle {
    id: cell

    required property var overview          // Overview.qml
    required property var ws                // { key, label, special, windows }
    required property int cellIndex

    readonly property bool current: overview.cur === cellIndex
    readonly property bool onScreen: overview.activeKey === ws.key
    readonly property bool dropHere: overview.drag !== null && overview.dropCell === cellIndex
    readonly property real ratio: width / overview.monitor.width      // screen px -> miniature px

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

    color: dropHere ? Theme.selection : Theme.darkerBackground
    border.width: current || dropHere ? 2 : 1
    border.color: current || dropHere ? Theme.accent : (onScreen ? Theme.accent2 : Theme.border)

    MouseArea { anchors.fill: parent; onClicked: cell.overview.goWorkspace(cell.ws) }

    Item {
        id: area
        anchors.fill: parent
        anchors.margins: 2
        clip: true                           // windows partly off screen (scrolling layout) are cut
        Repeater {
            model: cell.ws.windows.filter(w => !w.hidden)      // hidden = behind another tab of its group
            WindowBox {
                required property var modelData
                overview: cell.overview
                win: modelData
                ratio: cell.ratio
                chosen: cell.current && cell.overview.selected !== null && cell.overview.selected.address === modelData.address
            }
        }
    }

    // Number / name, top left; the workspace on screen is marked.
    Rectangle {
        x: 2; y: 2
        width: label.implicitWidth + 12; height: 20
        color: cell.onScreen ? Theme.accent2 : Theme.lighterBackground
        opacity: 0.92
        Text {
            id: label
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: cell.ws.label
            color: cell.onScreen ? Theme.background : Theme.foreground
            font.family: Theme.font; font.pixelSize: 12; font.bold: true
        }
    }
}

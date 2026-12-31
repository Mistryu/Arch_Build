// The picture, the frame with its dots, the buttons and the keys (Screenshot.qml).
import QtQuick
import qs

Item {
    id: root

    property alias source: picture.source
    signal cancelled()
    signal done(string what, int x, int y, int w, int h)      // copy | save | edit, in picture pixels

    property rect sel: Qt.rect(0, 0, 0, 0)                    // the frame, in screen units
    readonly property bool has: sel.width >= 1 && sel.height >= 1
    readonly property real ratio: picture.implicitWidth > 0 ? picture.implicitWidth / width : 1
    // The same frame in whole picture pixels.
    readonly property var px: {
        const x = Math.round(sel.x * ratio), y = Math.round(sel.y * ratio)
        return { x: x, y: y, w: Math.round((sel.x + sel.width) * ratio) - x, h: Math.round((sel.y + sel.height) * ratio) - y }
    }

    function finish(what) {
        if (picture.status !== Image.Ready) return
        if (has && px.w > 0 && px.h > 0) done(what, px.x, px.y, px.w, px.h)
        else done(what, 0, 0, picture.implicitWidth, picture.implicitHeight)
    }
    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }
    // Two opposite corners in any order -> the frame, kept on the screen.
    function corners(x1, y1, x2, y2) {
        x1 = clamp(x1, 0, width); x2 = clamp(x2, 0, width); y1 = clamp(y1, 0, height); y2 = clamp(y2, 0, height)
        sel = Qt.rect(Math.min(x1, x2), Math.min(y1, y2), Math.abs(x2 - x1), Math.abs(y2 - y1))
    }
    function move(dx, dy) {
        sel = Qt.rect(clamp(sel.x + dx, 0, width - sel.width), clamp(sel.y + dy, 0, height - sel.height), sel.width, sel.height)
    }
    function grow(dx, dy) {
        const one = 1 / ratio
        sel = Qt.rect(sel.x, sel.y, clamp(sel.width + dx, one, width - sel.x), clamp(sel.height + dy, one, height - sel.y))
    }

    Keys.onPressed: e => {
        const ctrl = e.modifiers & Qt.ControlModifier
        const by = (e.modifiers & Qt.ShiftModifier ? 1 : 10 * ratio) / ratio
        const go = (dx, dy) => { if (has) (e.modifiers & Qt.AltModifier ? grow : move)(dx * by, dy * by) }
        e.accepted = true
        switch (e.key) {
        case Qt.Key_Escape: case Qt.Key_Q: cancelled(); break
        case Qt.Key_Return: case Qt.Key_Enter: finish("copy"); break
        case Qt.Key_C: if (ctrl) finish("copy"); break
        case Qt.Key_S: if (ctrl) finish("save"); break
        case Qt.Key_E: finish("edit"); break
        case Qt.Key_A: if (ctrl) sel = Qt.rect(0, 0, width, height); break
        case Qt.Key_Left: case Qt.Key_H: go(-1, 0); break
        case Qt.Key_Right: case Qt.Key_L: go(1, 0); break
        case Qt.Key_Up: case Qt.Key_K: go(0, -1); break
        case Qt.Key_Down: case Qt.Key_J: go(0, 1); break
        default: e.accepted = false
        }
    }

    Image {
        id: picture
        anchors.fill: parent
        cache: false
        smooth: false
        onStatusChanged: if (status === Image.Error) root.cancelled()     // never a stuck, empty screen
    }

    // Darker around the frame: four strips.
    component Shade: Rectangle { color: "#000000"; opacity: 0.5 }
    Shade { width: root.width; height: root.has ? root.sel.y : root.height }
    Shade { visible: root.has; y: root.sel.y + root.sel.height; width: root.width; height: root.height - y }
    Shade { visible: root.has; y: root.sel.y; width: root.sel.x; height: root.sel.height }
    Shade { visible: root.has; x: root.sel.x + root.sel.width; y: root.sel.y; width: root.width - x; height: root.sel.height }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        property string part: ""                  // what is dragged: "new", "move", or sides like "l", "tr"
        property real fromX; property real fromY; property rect was
        readonly property real reach: 14          // how near a dot or side counts (touch too)

        function at(x, y) {
            const s = root.sel, r = reach
            if (!root.has || x < s.x - r || x > s.x + s.width + r || y < s.y - r || y > s.y + s.height + r) return "new"
            // The nearer side, so a very small frame can still be made bigger; a small
            // one keeps its middle for moving.
            const inX = Math.min(r, s.width / 4), inY = Math.min(r, s.height / 4)
            const v = y < s.y + inY ? "t" : y > s.y + s.height - inY ? "b" : ""
            const h = x < s.x + inX ? "l" : x > s.x + s.width - inX ? "r" : ""
            return v + h || "move"
        }
        cursorShape: {
            switch (pressed ? part : at(mouseX, mouseY)) {
            case "tl": case "br": return Qt.SizeFDiagCursor
            case "tr": case "bl": return Qt.SizeBDiagCursor
            case "l": case "r": return Qt.SizeHorCursor
            case "t": case "b": return Qt.SizeVerCursor
            case "move": return pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            }
            return Qt.CrossCursor
        }
        onPressed: e => { part = at(e.x, e.y); fromX = e.x; fromY = e.y; was = root.sel }
        onPositionChanged: e => {
            if (!pressed) return
            const dx = e.x - fromX, dy = e.y - fromY
            if (part === "new") { if (Math.abs(dx) > 3 || Math.abs(dy) > 3) root.corners(fromX, fromY, e.x, e.y); return }
            if (part === "move") { root.sel = was; root.move(dx, dy); return }
            const L = part.includes("l"), R = part.includes("r"), T = part.includes("t"), B = part.includes("b")
            root.corners(was.x + (L ? dx : 0), was.y + (T ? dy : 0), was.x + was.width + (R ? dx : 0), was.y + was.height + (B ? dy : 0))
        }
        onDoubleClicked: e => { if (at(e.x, e.y) === "move") root.finish("copy") }
    }

    Rectangle {                                   // the frame
        visible: root.has
        x: root.sel.x - 1; y: root.sel.y - 1; width: root.sel.width + 2; height: root.sel.height + 2
        color: "transparent"; border { width: 1.5; color: Theme.accent }
        Repeater {                                // its eight dots
            model: [[0, 0], [.5, 0], [1, 0], [0, .5], [1, .5], [0, 1], [.5, 1], [1, 1]]
            Rectangle {
                required property var modelData
                width: 12; height: 12; radius: 6
                x: modelData[0] * parent.width - 6; y: modelData[1] * parent.height - 6
                color: Theme.accent; border { width: 1.5; color: Theme.background }
            }
        }
    }

    component Label: Rectangle {
        property alias text: t.text
        width: t.width + 20; height: t.height + 10; radius: 8
        color: Theme.background; border { width: 1; color: Theme.border }
        Text { id: t; anchors.centerIn: parent; color: Theme.foreground; font { family: Theme.font; pixelSize: 13 } }
    }

    Label {                                       // before the first drag
        visible: !root.has && !mouse.pressed
        anchors { bottom: parent.bottom; bottomMargin: 28; horizontalCenter: parent.horizontalCenter }
        text: "Drag an area   ·   Enter: whole screen   ·   Esc: cancel"
    }
    Label {                                       // the size in pixels
        visible: root.has
        text: root.px.w + " × " + root.px.h
        x: root.clamp(root.sel.x, 4, root.width - width - 4)
        y: root.sel.y > height + 14 ? root.sel.y - height - 10 : root.sel.y + 12
    }

    Row {                                         // under the frame, above it, or inside when it fills the screen
        id: tools
        visible: root.has && !mouse.pressed
        spacing: 6
        x: root.clamp(root.sel.x + root.sel.width - width, 4, root.width - width - 4)
        y: {
            const below = root.sel.y + root.sel.height + 14, above = root.sel.y - height - 14
            return below + height < root.height ? below : above > 4 ? above : root.sel.y + root.sel.height - height - 18
        }
        Repeater {
            model: [["copy", "󰆏  Copy"], ["save", "󰆓  Save"], ["edit", "󰏫  Edit"], ["", "󰅖"]]
            Rectangle {
                id: b
                required property var modelData
                width: bt.width + 24; height: 38; radius: 10
                color: ma.containsMouse ? Theme.selection : Theme.background
                border { width: 1; color: ma.containsMouse ? Theme.accent : Theme.border }
                Text { id: bt; anchors.centerIn: parent; text: b.modelData[1]; color: Theme.foreground; font { family: Theme.font; pixelSize: 14 } }
                MouseArea {
                    id: ma
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: b.modelData[0] ? root.finish(b.modelData[0]) : root.cancelled()
                }
            }
        }
    }
}

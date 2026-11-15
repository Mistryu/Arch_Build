// One of many options (time zones, screen modes, fonts...): a drop-down box.
// Closed it shows the current option. Enter / click opens the list right
// under the box (above it when there is no room), over the rows below:
//   j / k (↓ ↑) move, Enter choose, Esc or h close; a long list also has a
//   filter: press / and type.
// options: plain strings or [{ value, text, detail }].
import QtQuick
import qs

RowBase {
    id: row
    property var options: []
    property var current: val
    property bool open: false
    property string filter: ""
    property int sel: 0
    property string placeholder: "Choose…"
    property string fallbackText: ""         // shown when `current` is not one of the options
    property int boxWidth: 300               // the closed box; the list is at least as wide
    signal chosen(var value)

    readonly property var opts: options.map(o => (typeof o === "object" && o !== null) ? o : ({ value: o, text: String(o) }))
    readonly property bool longList: opts.length > 10           // worth a filter
    readonly property var shown: {
        const q = filter.toLowerCase()
        return q === "" ? opts : opts.filter(o => (o.text + " " + (o.detail || "") + " " + o.value).toLowerCase().includes(q))
    }
    readonly property string currentText: {
        const o = opts.find(o => o.value === current)
        return o ? o.text : (current === undefined || current === null || current === "" ? placeholder : (fallbackText || String(current)))
    }

    function openList() {
        if (!opts.length) return
        filter = ""
        filterInput.text = ""
        if (page) page.ensureVisible(row)
        pop.place()
        open = true
        sel = Math.max(0, shown.findIndex(o => o.value === current))
        list.positionViewAtIndex(sel, ListView.Center)
    }
    function close() { open = false; filterInput.focus = false; Nav.keysBack() }
    function choose(v) {
        close()
        if (skey !== "") put(v)
        chosen(v)
    }
    function step(d) {
        sel = Math.max(0, Math.min(shown.length - 1, sel + d))
        list.positionViewAtIndex(sel, ListView.Contain)
    }
    onActivated: open ? close() : openList()
    onFilterChanged: sel = 0
    onKbChanged: if (!kb && open) open = false

    // While the list is open it takes the keys.
    keyHandler: (key, mods, text) => {
        if (!open) return false
        switch (key) {
        case Qt.Key_J: case Qt.Key_Down: case Qt.Key_Tab: step(1); return true
        case Qt.Key_K: case Qt.Key_Up: case Qt.Key_Backtab: step(-1); return true
        case Qt.Key_PageDown: step(8); return true
        case Qt.Key_PageUp: step(-8); return true
        case Qt.Key_G: step(mods & Qt.ShiftModifier ? 100000 : -100000); return true
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: case Qt.Key_L: case Qt.Key_Right:
            if (shown.length) choose(shown[sel].value); return true
        case Qt.Key_Escape: case Qt.Key_H: case Qt.Key_Left: case Qt.Key_Q: close(); return true
        case Qt.Key_Slash: if (longList) filterInput.forceActiveFocus(); return true
        }
        return true          // swallow the rest: nothing else moves while a list is open
    }

    // ---- The closed box: current value + arrow ----
    Rectangle {
        id: box
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: Math.min(parent.width, row.boxWidth); height: 30
        color: boxHover.hovered || row.open ? Theme.selection : Theme.lighterBackground
        border.width: 1; border.color: row.open ? Theme.accent : Theme.border
        Text {
            anchors { left: parent.left; leftMargin: 10; right: arrow.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
            text: row.currentText
            elide: Text.ElideRight
            color: row.opts.length ? Theme.foreground : Theme.muted
            font.family: Theme.font; font.pixelSize: 12
        }
        Text {
            id: arrow
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: row.open ? "󰅃" : "󰅀"
            color: row.open ? Theme.accent : Theme.muted
            font.family: Theme.font; font.pixelSize: 14
        }
        HoverHandler { id: boxHover }
        MouseArea { anchors.fill: parent; onClicked: { Nav.current = row; row.activate() } }
    }

    // ---- The open list: lives in the page (over the other rows) ----
    // A click anywhere else closes it.
    MouseArea {
        parent: row.page ? row.page.contentItem : row
        visible: row.open
        z: 49
        width: parent ? parent.width : 0
        height: parent ? Math.max(parent.height, row.page ? row.page.height : 0) : 0
        acceptedButtons: Qt.AllButtons
        onClicked: row.close()
        onWheel: w => w.accepted = true
    }
    Rectangle {
        id: pop
        parent: row.page ? row.page.contentItem : row
        visible: row.open
        z: 50
        readonly property int rowHeight: 28
        readonly property int longest: row.opts.reduce((n, o) => Math.max(n, (o.text + (o.detail ? "   " + o.detail : "")).length), 0)
        width: Math.max(box.width, Math.min(row.slotItem.width, longest * 7.4 + 56))
        height: (filterBox.visible ? filterBox.height : 0) + list.height + 2
        color: Theme.darkerBackground
        border.width: 1; border.color: Theme.accent

        // Right edges in line with the box; under it, or above when the
        // window ends first.
        function place() {
            if (!row.page) return
            const p = box.mapToItem(parent, 0, 0)
            const full = (row.longList ? 30 : 0) + Math.min(8, row.opts.length) * rowHeight + 2
            x = p.x + box.width - width
            const below = p.y + box.height + 2
            y = (below + full > row.page.contentY + row.page.height && p.y - full - 2 >= row.page.contentY)
                ? p.y - full - 2 : below
        }

        Rectangle {
            id: filterBox
            visible: row.longList
            x: 1; y: 1; width: parent.width - 2; height: 30
            color: Theme.lighterBackground
            Text {
                id: glass
                x: 10; anchors.verticalCenter: parent.verticalCenter
                text: "󰍉"; color: filterInput.activeFocus ? Theme.accent : Theme.muted
                font.family: Theme.font; font.pixelSize: 13
            }
            Text {
                anchors { left: glass.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
                visible: filterInput.text === ""
                text: "/  to filter " + row.opts.length
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 11
            }
            TextInput {
                id: filterInput
                anchors { left: glass.right; leftMargin: 8; right: parent.right; rightMargin: 10; top: parent.top; bottom: parent.bottom }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 12
                clip: true
                onTextChanged: row.filter = text
                Keys.onPressed: e => {
                    switch (e.key) {
                    case Qt.Key_Down: case Qt.Key_Tab: row.step(1); break
                    case Qt.Key_Up: case Qt.Key_Backtab: row.step(-1); break
                    case Qt.Key_Return: case Qt.Key_Enter: if (row.shown.length) row.choose(row.shown[row.sel].value); break
                    case Qt.Key_Escape: text = ""; focus = false; Nav.keysBack(); break
                    default: return
                    }
                    e.accepted = true
                }
            }
            MouseArea { anchors.fill: parent; onClicked: filterInput.forceActiveFocus() }
        }
        ListView {
            id: list
            x: 1; y: (filterBox.visible ? filterBox.height : 0) + 1
            width: parent.width - 2
            height: Math.min(8, Math.max(1, row.shown.length)) * pop.rowHeight
            clip: true
            model: row.open ? row.shown : []
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool on: modelData.value === row.current
                width: list.width; height: pop.rowHeight
                color: index === row.sel ? Theme.selection : (dh.hovered ? Theme.lighterBackground : "transparent")
                Rectangle { width: 3; height: parent.height; color: parent.on ? Theme.accent : "transparent" }
                Text {
                    anchors { left: parent.left; leftMargin: 12; right: det.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: modelData.text
                    elide: Text.ElideRight
                    color: parent.on ? Theme.accent : Theme.foreground
                    font.family: Theme.font; font.pixelSize: 12; font.bold: parent.on
                }
                Text {
                    id: det
                    anchors { right: parent.right; rightMargin: list.contentHeight > list.height ? 14 : 10; verticalCenter: parent.verticalCenter }
                    text: modelData.detail || ""
                    color: Theme.muted
                    font.family: Theme.font; font.pixelSize: 11
                }
                HoverHandler { id: dh }
                MouseArea { anchors.fill: parent; onClicked: row.choose(modelData.value) }
            }
            // Scroll bar for a list longer than eight rows.
            Rectangle {
                visible: list.contentHeight > list.height
                anchors.right: parent.right
                width: 4
                y: list.height * (list.contentY - list.originY) / list.contentHeight
                height: list.height * list.height / list.contentHeight
                color: Theme.border
            }
            Text {
                anchors.centerIn: parent
                visible: row.open && row.shown.length === 0
                text: "Nothing matches"
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 11
            }
        }
    }
}

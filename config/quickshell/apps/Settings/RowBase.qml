// Base of every settings row: name on the left (with an optional hint line),
// the control on the right. Rows register with Nav for j / k.
//
//   skey      settingsctl key, e.g. "hypr.input.repeat_rate" ("" = none): the
//             row shows that key's value and stages changes with put()
//   pkey      id of the row's staged change (defaults to skey). A row of a
//             setting another script owns names it "kind:name", shows
//             page.view(pkey, applied) and calls page.stage(pkey, value,
//             applied); the page's commit() applies it
//   sid       search id (defaults to skey); Catalog.qml's index points at it
//   pending   a change waits for Apply: yellow bar on the left; the arrow
//             (or `u`) cancels it
//   changed   the applied value differs from the repo default: a dot shows;
//             click it (or press u) to stage "back to the default"
import QtQuick
import qs

Rectangle {
    id: row

    property string label: ""
    property string hint: ""
    property string skey: ""
    property string pkey: skey
    property string sid: skey
    property bool focusable: true
    property bool adjustable: false          // h / l change the value
    property var keyHandler: null            // function(key, mods, text) -> true when it used the key
    property real controlWidth: 0.5          // share of the row the control gets
    default property alias content: slot.data

    readonly property var page: Nav.page
    property bool pendingExtra: false         // rows that stage in their own way: set this and handle onResetRequested
    readonly property bool pending: pendingExtra || (page !== null && pkey !== "" && page.pend[pkey] !== undefined)
    readonly property bool toDefault: page !== null && pkey !== "" && page.pend[pkey] === page.resetMark
    // What the row shows: the staged value, else the one in effect.
    readonly property var val: {
        if (skey === "" || !page) return undefined
        const p = page.pend[skey]
        if (p === undefined) return page.vals[skey]
        if (p !== page.resetMark) return p
        const s = page.spec(skey)
        return s.default !== undefined ? s.default : page.vals[skey]
    }
    property bool changedExtra: false         // rows without a skey: set this and handle onResetRequested
    readonly property bool changed: changedExtra || (skey !== "" && page ? page.changedKeys.indexOf(skey) >= 0 : false)
    readonly property bool kb: Nav.current === row
    readonly property alias slotItem: slot
    readonly property alias hovered: hover.hovered

    signal activated()
    signal adjusted(int d)
    function activate() { activated() }
    function adjust(d) { adjusted(d) }
    function put(v) { if (page && skey !== "") page.put(skey, v) }
    signal resetRequested()
    // `u`: cancel this row's staged change; without one, go back to the default.
    function resetValue() {
        if (pendingExtra) resetRequested()
        else if (pending) page.unstage(pkey)
        else if (changedExtra) resetRequested()
        else if (changed) page.reset(skey)
    }

    width: parent ? parent.width : 0
    height: Math.max(46, texts.height + 18, slot.childrenRect.height + 14)
    color: hover.hovered ? Theme.lighterBackground : "transparent"
    border.width: kb ? 2 : 0
    border.color: Theme.foreground

    Component.onCompleted: Nav.register(row)
    Component.onDestruction: Nav.unregister(row)

    HoverHandler { id: hover }
    // Below the control: a click on the row's free space focuses and activates it.
    MouseArea { anchors.fill: parent; onClicked: { Nav.current = row; row.activate() } }

    // Waiting for Apply.
    Rectangle { visible: row.pending; x: 2; y: 2; width: 3; height: parent.height - 4; color: Theme.yellow }

    Column {
        id: texts
        x: 14
        y: Math.max(9, (Math.min(row.height, 46) - height) / 2)
        width: parent.width * (1 - row.controlWidth) - 28
        spacing: 2
        Text {
            width: parent.width
            text: row.label
            elide: Text.ElideRight
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 13
        }
        Text {
            width: parent.width
            visible: row.hint !== ""
            text: row.hint
            wrapMode: Text.WordWrap
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 11
        }
    }
    // Left of the control: cancel a staged change (arrow), or go back to the
    // repo default (dot). Both also on `u`.
    Text {
        visible: row.pending || row.changed
        anchors { right: slot.left; rightMargin: 8; top: parent.top; topMargin: row.pending ? 13 : 15 }
        text: row.pending ? (row.toDefault ? "󰕌 default" : "󰕌") : "●"
        color: markHover.hovered ? Theme.red : (row.pending ? Theme.yellow : Theme.accent)
        font.family: Theme.font; font.pixelSize: row.pending ? 13 : 10
        HoverHandler { id: markHover }
        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: row.resetValue() }
    }
    Item {
        id: slot
        anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 7 }
        width: parent.width * row.controlWidth - 14
        height: Math.max(32, childrenRect.height)
    }
}

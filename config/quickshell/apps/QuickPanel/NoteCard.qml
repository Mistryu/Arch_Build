// One notification in the quick panel: app · time, summary, two lines of body.
// Click / Enter = `activated` (NotesSection: go to the app that sent it);
// × (or Delete / x on the keyboard) = `dismissed` (dismiss it in swaync too).
import QtQuick
import qs

Rectangle {
    id: n

    property var note: ({})
    property string when: ""
    signal activated()
    signal dismissed()

    readonly property bool kb: PanelFocus.current === n
    readonly property bool adjustable: false
    readonly property bool dismissable: true
    function activate() { activated() }

    height: col.height + 16
    color: hover.hovered ? Theme.selection : Theme.background
    border.width: kb ? 2 : 1
    border.color: kb ? Theme.foreground : Theme.border

    Component.onCompleted: PanelFocus.register(n)
    Component.onDestruction: PanelFocus.unregister(n)

    Rectangle {                      // accent mark on the left
        width: 3; height: parent.height
        color: Theme.accent
    }

    HoverHandler { id: hover }
    MouseArea { anchors.fill: parent; onClicked: { PanelFocus.current = n; n.activated() } }

    Column {
        id: col
        x: 12; y: 8
        width: parent.width - 12 - 30
        spacing: 2
        Text {
            width: parent.width
            text: ((n.note && n.note.app) || "Notification") + "  ·  " + n.when
            textFormat: Text.PlainText        // app names are text, never markup
            elide: Text.ElideRight
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 10
        }
        Text {
            width: parent.width
            text: (n.note && n.note.summary) || ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 12; font.bold: true
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: (n.note && n.note.body) || ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 11
        }
    }

    Text {                           // ×: dismiss
        anchors { right: parent.right; top: parent.top; rightMargin: 8; topMargin: 6 }
        visible: hover.hovered || n.kb
        text: "󰅖"
        color: xHover.hovered ? Theme.red : Theme.muted
        font.family: Theme.font; font.pixelSize: 14
        HoverHandler { id: xHover }
        MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: n.dismissed() }
    }
}

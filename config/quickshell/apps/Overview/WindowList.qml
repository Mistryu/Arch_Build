// The overview's side list: the windows of the selected workspace by name
// (the boxes in the miniatures are often too small for their titles).
// Tab / Shift+Tab move through it; click = go to the window.
import QtQuick
import qs
import qs.common

Rectangle {
    id: side

    required property var overview
    readonly property var ws: overview.cell

    color: Theme.darkerBackground
    border.width: 1; border.color: Theme.border

    Text {
        id: head
        x: 14; y: 12
        textFormat: Text.PlainText
        text: side.ws ? (side.ws.special ? side.ws.label : "Workspace " + side.ws.label) : ""
        color: Theme.accent
        font.family: Theme.font; font.pixelSize: 15; font.bold: true
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 14
        anchors.baseline: head.baseline
        text: side.ws ? side.ws.windows.length + (side.ws.windows.length === 1 ? " window" : " windows") : ""
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 12
    }
    Text {
        visible: side.ws !== null && side.ws.windows.length === 0
        x: 14; y: 44
        text: "Empty.   Enter  go there"
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 12
    }

    ListView {
        id: list
        anchors { top: head.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom
                  leftMargin: 2; rightMargin: 2; bottomMargin: 2 }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: side.ws ? side.ws.windows : []
        currentIndex: side.overview.win
        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool chosen: index === side.overview.win
            width: list.width; height: 42
            color: chosen ? Theme.lighterBackground : "transparent"
            Rectangle { width: 3; height: parent.height; color: Theme.accent; visible: chosen }
            Text {
                x: 12; y: 5
                width: parent.width - 20
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: modelData.title || modelData.class
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 13
            }
            Text {
                x: 12; y: 23
                width: parent.width - 20
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: modelData.class + (modelData.floating ? "  ·  floating" : "")
                      + (modelData.address === side.overview.focused ? "  ·  focused" : "")
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 11
            }
            MouseArea { anchors.fill: parent; onClicked: side.overview.goWindow(modelData) }
        }
    }
    ScrollFade { target: list; color: Theme.darkerBackground }
}

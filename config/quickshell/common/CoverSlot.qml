// CoverSlot: one card of a CoverFlow (its delegate). Children are placed
// inside the slanted frame and stay upright:
//     delegate: CoverSlot { Image { anchors.fill: parent; source: ... } }
// The content area is wider than the card (`contentW`), because the slanted
// frame cuts a triangle off two corners: fill it all, keep what matters
// `cornerCut` pixels away from the left and right ends.
import QtQuick
import qs

Item {
    id: slot

    required property int index
    readonly property ListView flow: ListView.view
    default property alias content: inner.data

    // Distance to the middle of the view, in slots (0 = the chosen card).
    readonly property real offset: (x + width / 2 - (flow.contentX + flow.width / 2)) / flow.slotW
    readonly property real away: Math.abs(offset)
    readonly property bool centred: away < 0.5

    readonly property int frame: 3   // border width of the middle card
    readonly property real contentW: flow.cardW + flow.cardH * Math.abs(flow.slant)
    readonly property real cornerCut: flow.cardH * Math.abs(flow.slant) / 2

    width: flow.slotW
    height: flow.height
    z: 100 - away * 10                                   // nearer the middle = on top
    opacity: Math.max(0, Math.min(1, 1.9 - 0.55 * away)) // far cards fade away

    Item {
        id: card
        anchors.centerIn: parent
        width: slot.flow.cardW
        height: slot.flow.cardH
        scale: slot.flow.scaleAt(slot.away)
        // The slant: shift every row sideways, in proportion to its distance
        // from the vertical middle (so the card stays centred).
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(1, slot.flow.slant, 0, -slot.flow.slant * card.height / 2,
                                 0, 1, 0, 0,   0, 0, 1, 0,   0, 0, 0, 1)
        }

        Rectangle { anchors.fill: parent; color: Theme.darkerBackground }

        // The content, slanted back so pictures and text are upright.
        Item {
            id: hole
            anchors.fill: parent
            anchors.margins: slot.frame
            clip: true
            Item {
                id: inner
                anchors.centerIn: parent
                width: slot.contentW
                height: hole.height
                transform: Matrix4x4 {
                    matrix: Qt.matrix4x4(1, -slot.flow.slant, 0, slot.flow.slant * inner.height / 2,
                                         0, 1, 0, 0,   0, 0, 1, 0,   0, 0, 0, 1)
                }
            }
        }
        // Side cards are dimmed; the middle one gets the accent frame.
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: Math.min(0.5, slot.away * 0.5) }
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: slot.centred ? slot.frame : 1
            border.color: slot.centred ? Theme.accent : Theme.border
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: slot.centred ? slot.flow.activated(slot.index) : (slot.flow.currentIndex = slot.index)
        }
    }
}

// ScrollFade: a list that fades out at its top / bottom edge instead of being
// cut off in a hard line, so you can see that there is more to scroll to.
// The fade only shows on a side that has hidden content, and grows over the
// first pixels of scrolling. Idea from pocket-dots (own code).
//
// Put it next to (or inside the parent of) any Flickable / ListView:
//     ListView { id: list; clip: true; ... }
//     ScrollFade { target: list; color: Theme.background }
// `color` must be the colour BEHIND the list: the fade is two gradients from
// that colour to transparent drawn over the list's edges. That is much
// cheaper than a real opacity mask (no off-screen buffer, no shader), which
// matters with software rendering; it needs a plain background, which every
// card of this shell has.
import QtQuick
import qs

Item {
    id: fade

    required property Flickable target
    property color color: Theme.background
    property real size: 28            // height of the fade, px

    anchors.fill: target
    z: target.z + 1

    // Pixels of content hidden above / below what is shown.
    readonly property real above: target.contentY - target.originY
    readonly property real below: target.contentHeight - target.height - above
    readonly property color clear: Qt.rgba(color.r, color.g, color.b, 0)

    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: fade.size
        opacity: Math.max(0, Math.min(1, fade.above / fade.size))
        gradient: Gradient {
            GradientStop { position: 0; color: fade.color }
            GradientStop { position: 1; color: fade.clear }
        }
    }
    Rectangle {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        height: fade.size
        opacity: Math.max(0, Math.min(1, fade.below / fade.size))
        gradient: Gradient {
            GradientStop { position: 0; color: fade.clear }
            GradientStop { position: 1; color: fade.color }
        }
    }
}

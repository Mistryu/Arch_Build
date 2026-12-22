// One item of the bar: a text (Nerd Font icons are text too) that lights up
// under the mouse. Clicks and the wheel are signals; BarWindow.qml connects
// them to the same commands Waybar's config runs.
//
// Hover: either a small tooltip (`tip`, plain text, after half a second) or,
// with `peekApp` set, another app's card (PeekLink.qml).
import QtQuick
import Quickshell
import qs

Item {
    id: chip

    property string text: ""
    property color color: Theme.foreground
    property int pad: 8                          // side padding (Waybar: 0 8px)
    property int fontSize: 13
    property string tip: ""
    property bool below: true                    // the tooltip opens under the bar (top bar)
    property var peekApp: null
    property string peekPage: ""                // which of its pages (System)
    property var screen: null
    property bool peekBlocked: false
    readonly property bool hovered: mouse.containsMouse

    signal leftClicked()
    signal rightClicked()
    signal middleClicked()
    signal scrolled(int steps)                   // + = wheel up
    signal tipWanted()                           // about to show the tooltip (fetch details now)

    visible: text !== ""
    implicitWidth: label.implicitWidth + 2 * pad
    implicitHeight: parent ? parent.height : 30

    Rectangle {                                  // hover: lighter background, like Waybar's :hover
        anchors.fill: parent
        color: Theme.lighterBackground
        visible: mouse.containsMouse
    }
    Text {
        id: label
        anchors.centerIn: parent
        text: chip.text
        textFormat: Text.PlainText
        color: chip.color
        font.family: Theme.font
        font.pixelSize: chip.fontSize
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: e => {
            chip.tipOpen = false
            if (e.button === Qt.RightButton) chip.rightClicked()
            else if (e.button === Qt.MiddleButton) chip.middleClicked()
            else chip.leftClicked()
        }
        // Touchpads send many small steps: count whole notches (120 = one).
        property int wheel: 0
        onWheel: w => {
            wheel += w.angleDelta.y
            while (Math.abs(wheel) >= 120) {
                chip.scrolled(wheel > 0 ? 1 : -1)
                wheel -= wheel > 0 ? 120 : -120
            }
        }
        onContainsMouseChanged: if (!containsMouse) wheel = 0
    }

    // ---- Hover card (another app) -------------------------------------------
    PeekLink {
        app: chip.peekApp
        page: chip.peekPage
        hovered: chip.hovered && chip.peekApp !== null
        screen: chip.screen
        blocked: chip.peekBlocked
    }

    // ---- Tooltip ---------------------------------------------------------------
    property bool tipOpen: false
    Timer {
        id: tipWait
        interval: 500
        running: chip.hovered && !chip.peekApp
        onTriggered: { chip.tipWanted(); chip.tipOpen = true }
    }
    onHoveredChanged: if (!hovered) tipOpen = false

    LazyLoader {
        active: chip.tipOpen && chip.tip !== ""
        PopupWindow {
            visible: true
            anchor.item: chip
            anchor.edges: chip.below ? Edges.Bottom : Edges.Top
            anchor.gravity: chip.below ? Edges.Bottom : Edges.Top
            anchor.margins.top: chip.below ? 4 : 0
            anchor.margins.bottom: chip.below ? 0 : 4
            implicitWidth: tipText.implicitWidth + 20
            implicitHeight: tipText.implicitHeight + 14
            color: "transparent"
            Rectangle {
                anchors.fill: parent
                color: Theme.darkerBackground
                border.width: 1
                border.color: Theme.border
                Text {
                    id: tipText
                    x: 10; y: 7
                    // Long lists (the updates) are cut: the full list is in the terminal.
                    text: {
                        const lines = chip.tip.split("\n")
                        return lines.length > 30 ? lines.slice(0, 30).join("\n") + "\n… " + (lines.length - 30) + " more" : chip.tip
                    }
                    textFormat: Text.PlainText
                    color: Theme.foreground
                    font.family: Theme.font
                    font.pixelSize: 13
                }
            }
        }
    }
}

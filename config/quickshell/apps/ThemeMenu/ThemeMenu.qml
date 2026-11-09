// Theme menu: a carousel of the themes, each shown as a live mini desktop
// (MiniDesktop.qml) in its own colours over the current wallpaper.
// Open / close: `qs ipc call themes toggle` (SUPER+CTRL+SHIFT+SPACE).
// Keys: Left / Right (or h / l, mouse wheel) choose, Enter applies, Esc closes;
// click the middle card to apply, a side card to move to it.
// Data: `themectl menu-data` (modules/theme). Applying: `themectl set <id>`
// or `themectl wallpaper`. Fallback without Quickshell: `themectl set <name>`.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: menu

    property bool open: false
    property var themes: []
    property string current: ""
    property string wallpaper: ""
    readonly property string themectl: Quickshell.env("HOME") + "/.local/bin/themectl"

    function show() { loader.running = true }      // load fresh data, then open
    function hide() { open = false }
    function apply(id) {
        applier.command = id === "wallpaper" ? [themectl, "wallpaper"] : [themectl, "set", id]
        applier.running = true
        current = id
        hide()
    }

    IpcHandler {
        target: "themes"
        function toggle(): void { if (menu.open) menu.hide(); else menu.show() }
        function open(): void { menu.show() }
        function close(): void { menu.hide() }
    }

    Process {
        id: loader
        command: [menu.themectl, "menu-data"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    menu.themes = d.themes
                    menu.current = d.current
                    menu.wallpaper = d.wallpaper
                    const i = d.themes.findIndex(t => t.id === d.current)
                    list.currentIndex = i < 0 ? 0 : i
                    list.positionViewAtIndex(list.currentIndex, ListView.Center)
                    menu.open = true
                } catch (e) {
                    console.warn("ThemeMenu: bad data from themectl menu-data:", e)
                }
            }
        }
    }

    Process { id: applier }

    PanelWindow {
        id: win
        visible: menu.open
        color: "#bb000000"   // dims the desktop behind the menu (75 % black)
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-themes"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        readonly property int cardW: Math.min(960, width * 0.55)
        readonly property int cardH: cardW * 9 / 16
        readonly property int sliceW: 110

        // A click outside the cards closes.
        MouseArea { anchors.fill: parent; onClicked: menu.hide() }

        Item {
            id: content
            anchors.centerIn: parent
            width: parent.width
            height: win.cardH + 120
            focus: true

            Keys.onPressed: event => {
                switch (event.key) {
                case Qt.Key_Left: case Qt.Key_H:  list.decrementCurrentIndex(); break
                case Qt.Key_Right: case Qt.Key_L: list.incrementCurrentIndex(); break
                case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                    if (menu.themes.length) menu.apply(menu.themes[list.currentIndex].id); break
                case Qt.Key_Escape: menu.hide(); break
                default: return
                }
                event.accepted = true
            }

            ListView {
                id: list
                width: parent.width
                height: win.cardH
                orientation: ListView.Horizontal
                spacing: 14
                model: menu.themes
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: (width - win.cardW) / 2
                preferredHighlightEnd: (width + win.cardW) / 2
                highlightMoveDuration: 220
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool selected: ListView.isCurrentItem

                    width: selected ? win.cardW : win.sliceW
                    height: list.height
                    clip: true
                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                    MiniDesktop {
                        width: win.cardW
                        height: win.cardH
                        anchors.horizontalCenter: parent.horizontalCenter
                        c: card.modelData.colors
                        wallpaper: menu.wallpaper
                        themeName: card.modelData.name
                    }
                    // Dim the side cards a little.
                    Rectangle { anchors.fill: parent; color: "#000000"; opacity: card.selected ? 0 : 0.45 }
                    // Frame: accent for the chosen card.
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        border.width: card.selected ? 3 : 1
                        border.color: card.selected ? Theme.accent : Theme.border
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: card.selected ? menu.apply(card.modelData.id) : (list.currentIndex = card.index)
                    }
                }

                // Mouse wheel moves one theme per notch.
                WheelHandler {
                    onWheel: event => {
                        if (event.angleDelta.y < 0 || event.angleDelta.x < 0) list.incrementCurrentIndex()
                        else list.decrementCurrentIndex()
                    }
                }
            }

            // Name, mode, current marker, key hints.
            Column {
                anchors.top: list.bottom
                anchors.topMargin: 18
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                readonly property var t: menu.themes[list.currentIndex] ?? ({})

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: (parent.t.id === "wallpaper" ? "  " : "") + (parent.t.name ?? "")
                          + (parent.t.id === menu.current ? "   ✓ current" : "")
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 22; font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "← → choose     Enter apply     Esc close"
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 14
                }
            }
        }

        onVisibleChanged: if (visible) content.forceActiveFocus()
    }
}

// One toggle in the quick panel's grid: icon, name, a short state line.
// Filled with the accent colour while on. Left click / Enter toggles;
// right click runs `onRightClicked` (open the full app, show a list...).
//
// Two ways to get the state:
//   - bind `on` directly (Quickshell services: Wi-Fi, Bluetooth, mic), or
//   - give `stateCommand` (+ `parse`) and `toggleCommand`: the tile runs them
//     (scripts: night-light, modectl, stay-awake, swaync-client).
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Rectangle {
    id: tile

    property string icon: ""
    property string label: ""
    property string sub: ""
    property bool on: false
    property bool available: true
    property var stateCommand: []
    property var toggleCommand: []
    property var parse: t => t.trim() === "true"
    signal toggled()
    signal rightClicked()

    readonly property bool kb: PanelFocus.current === tile
    readonly property bool adjustable: false

    function refresh() { if (stateCommand.length) stateProc.running = true }
    function activate() {
        if (!available) return
        if (toggleCommand.length) toggleProc.running = true
        else toggled()
    }

    height: 68
    color: on ? Theme.accent : (hover.hovered ? Theme.selection : Theme.lighterBackground)
    border.width: kb ? 2 : 1
    border.color: kb ? Theme.foreground : (on ? Theme.accent : Theme.border)
    opacity: available ? 1 : 0.45

    Component.onCompleted: { PanelFocus.register(tile); refresh() }
    Component.onDestruction: PanelFocus.unregister(tile)

    Process {
        id: stateProc
        command: tile.stateCommand
        stdout: StdioCollector { onStreamFinished: tile.on = tile.parse(text) }
    }
    Process {
        id: toggleProc
        command: tile.toggleCommand
        onExited: tile.refresh()
    }

    Column {
        anchors.left: parent.left; anchors.leftMargin: 12
        anchors.right: parent.right; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Text {
            text: tile.icon
            color: tile.on ? Theme.background : Theme.foreground
            font.family: Theme.font; font.pixelSize: 22
        }
        Text {
            width: parent.width
            text: tile.label
            elide: Text.ElideRight
            color: tile.on ? Theme.background : Theme.foreground
            font.family: Theme.font; font.pixelSize: 12; font.bold: true
        }
        Text {
            width: parent.width
            visible: tile.sub !== ""
            text: tile.sub
            elide: Text.ElideRight
            color: tile.on ? Theme.background : Theme.muted
            font.family: Theme.font; font.pixelSize: 11
        }
    }

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => { PanelFocus.current = tile; m.button === Qt.RightButton ? tile.rightClicked() : tile.activate() }
    }
}

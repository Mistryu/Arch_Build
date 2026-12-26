// The popups: bottom right (Settings > Notifications), a stack that grows away
// from the corner, so a new one never moves those that are there. Time stands
// still while the mouse is on one of them. Click: its main action (without one:
// dismiss it); ×, a right click or pulling it to the side: dismiss.
//
// Over a fullscreen window only urgent ones are shown (Notes.quiet).
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

Scope {
    id: root

    // A screen came or went: the window may have gone with it. Make it again.
    property bool rebuilding: false
    Connections {
        target: Quickshell
        function onScreensChanged() { root.rebuilding = true; again.restart() }
    }
    Timer { id: again; interval: 300; onTriggered: { root.rebuilding = false; Notes.room = 5 } }     // another height: measure again

    // The popups, and for a moment those that are on their way out.
    property var shown: []
    readonly property var wanted: Notes.popups
    onWantedChanged: { shown = shown.concat(wanted.filter(i => !shown.includes(i))); leave.restart() }
    Component.onCompleted: shown = wanted
    Timer { id: leave; interval: 140; onTriggered: root.shown = root.shown.filter(i => i && root.wanted.includes(i)) }

    LazyLoader {
        active: root.shown.length > 0 && !root.rebuilding
        PanelWindow {                            // no screen named = the focused one
            id: win
            color: "transparent"
            anchors { top: true; bottom: true; left: Notes.sideX === "left"; right: Notes.sideX === "right" }
            implicitWidth: Math.min(Notes.popupWidth, (screen ? screen.width : 1000) - 16) + 16
            exclusionMode: ExclusionMode.Normal      // clear of the bar, the dock and the on-screen keyboard
            // Over a fullscreen window only what may show there is in the list.
            WlrLayershell.layer: Notes.fullscreen ? WlrLayer.Overlay : WlrLayer.Top
            WlrLayershell.namespace: "quickshell-notifications"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region { x: 8; y: Math.round(list.y + (list.up ? list.height - list.taken : 0)); width: win.width - 16; height: Math.round(list.taken) }

            SystemClock { id: clock; precision: SystemClock.Minutes }
            // The volume popup is in the middle of the right edge: the stack stays
            // clear of it, in its half of the screen. It is measured, not guessed: too
            // high = one less, until the stack has emptied again. Never less than two.
            readonly property real most: Notes.sideX === "right" && Notes.sideY !== "center" ? height / 2 - 132 : height - 16
            function fit() {
                if (height < 100) return
                const n = Notes.popups.length
                if (n < 2) Notes.room = 5
                else if (list.all > most && root.shown.length === n) Notes.room = Math.max(2, n - 1)
            }
            onHeightChanged: { Notes.room = 5; Qt.callLater(fit) }
            Connections { target: root; function onShownChanged() { Qt.callLater(win.fit) } }

            HoverHandler { id: over }                // the window takes the mouse only over the cards (mask)

            Item {
                id: list
                readonly property bool up: Notes.sideY === "bottom"
                // Heights by key; the place of each is counted from them (the
                // neighbour's item can't be asked: while several come and go at
                // once, Repeater's order lags behind).
                property var heights: ({})
                function measure(key, h) { const o = Object.assign({}, heights); if (h > 0) o[key] = h; else delete o[key]; heights = o }
                function offsetOf(item) {
                    let sum = 0
                    for (const i of root.shown) { if (i === item) break; sum += (heights[i.key] ?? -8) + 8 }
                    return sum
                }
                readonly property real all: Math.max(0, offsetOf(null) - 8)
                onAllChanged: Qt.callLater(win.fit)
                readonly property real taken: Math.min(height, all)
                x: 8
                width: parent.width - 16
                height: Notes.sideY === "center" ? Math.min(all, parent.height - 16) : parent.height - 16
                y: Notes.sideY === "center" ? (parent.height - height) / 2 : 8

                Repeater {
                    id: cards
                    model: ScriptModel { values: root.shown; objectProp: "key" }
                    delegate: Item {
                        id: slot
                        required property var modelData
                        // The older ones are nearer to the corner; each lies on the one before.
                        readonly property real offset: list.offsetOf(modelData)
                        readonly property bool leaving: !modelData.popup || !Notes.popups.includes(modelData)
                        property bool placed: false
                        width: list.width; height: note.height
                        y: list.up ? list.height - offset - height : offset
                        Behavior on y { enabled: slot.placed; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        opacity: placed && !leaving ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 130 } }
                        onHeightChanged: list.measure(modelData.key, height)
                        Component.onCompleted: { list.measure(modelData.key, height); Qt.callLater(() => placed = true) }
                        Component.onDestruction: list.measure(modelData.key, 0)
                        Timer {
                            id: life
                            interval: Math.max(1, Notes.lifetime(slot.modelData))
                            running: !slot.leaving && Notes.lifetime(slot.modelData) > 0 && !over.hovered && !pull.active
                            onTriggered: Notes.hide([slot.modelData])
                        }
                        Connections { target: slot.modelData; function onStampChanged() { if (life.running) life.restart() } }
                        Note {
                            id: note
                            width: parent.width
                            it: slot.modelData
                            now: new Date(Math.max(clock.date, slot.modelData.time))
                            onOpened: if (it.main) Notes.open(it); else Notes.close(it)
                            onDismissed: Notes.close(it)
                            onRightClicked: Notes.close(it)
                            onPressed: b => { if (!Notes.press(it, b)) Notes.hide([it]) }
                            Slide { id: pull; way: Notes.sideX === "left" ? -1 : Notes.sideX === "right" ? 1 : 0; onAway: Notes.close(note.it) }
                        }
                    }
                }
            }
        }
    }
}

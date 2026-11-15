// Wallpaper picker: the pictures of ~/Pictures/Wallpapers as a carousel of
// slanted cards (common/CoverFlow.qml), the first card being "Select
// picture..." (a file dialog; the chosen picture is copied into the folder).
// Open / close: `qs ipc call wallpaper toggle` (SUPER+CTRL+SPACE).
// Keys: Left / Right (h / l, j / k, mouse wheel) choose, g / G first / last,
// Enter applies, Esc / q close; click the middle card to apply, a side card
// to move to it, outside to close.
//
// This app only shows and asks: the list (with thumbnails from ~/.cache), the
// copying and the setting are all done by modules/wallpaper/wallpaper. The
// change itself is animated by WallpaperFx.qml. Fallback without Quickshell:
// `wallpaper menu` (rofi). Design after pocket-dots' picker (see the module README).
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.common

Scope {
    id: picker

    property bool open: false
    property var entries: []        // [{ choose: true }, { file, name, thumb }, ...]
    property string current: ""     // path of the wallpaper in use
    readonly property string script: Quickshell.env("HOME") + "/.local/bin/wallpaper"

    function show() { loader.running = true }      // load a fresh list, then open
    function hide() { open = false }
    // Close first, then act: the file dialog needs the keyboard, and the
    // transition should be seen.
    function activate(i) {
        const e = entries[i]
        if (!e) return
        hide()
        Quickshell.execDetached(e.choose ? [script, "choose"] : [script, "set", e.file])
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { if (picker.open) picker.hide(); else picker.show() }
        function open(): void { picker.show() }
        function close(): void { picker.hide() }
        // For checking without looking: what is shown / selected.
        function status(): string {
            const e = picker.entries[flow.currentIndex]
            return (picker.open ? "open" : "closed") + " | " + (picker.entries.length - 1) + " pictures | selected: "
                 + (e ? (e.choose ? "Select picture" : e.name) : "-")
        }
        // A key, as if typed (for checking): h l j k g G enter esc.
        function press(key: string): void { picker.handle(key) }
    }

    // `wallpaper list` also makes missing thumbnails (slow only the first time).
    Process {
        id: loader
        command: [picker.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    picker.current = d.current
                    picker.entries = [{ choose: true }].concat(d.images)
                    // Start on the wallpaper in use (or the first picture).
                    const i = picker.entries.findIndex(e => e.file === d.current)
                    flow.startAt(i < 0 ? Math.min(1, picker.entries.length - 1) : i)
                    picker.open = true
                } catch (e) {
                    console.warn("Wallpaper: bad data from `wallpaper list`:", e)
                }
            }
        }
    }
    // Make the thumbnails once at start, so the first opening is fast too.
    Process { running: true; command: [picker.script, "thumbs"] }

    // One place for keys: real key presses and the `press` IPC call.
    function handle(key) {
        switch (key) {
        case "h": case "k": flow.step(-1); break
        case "l": case "j": flow.step(1); break
        case "g": flow.first(); break
        case "G": flow.last(); break
        case "enter": picker.activate(flow.currentIndex); break
        case "esc": picker.hide(); break
        default: return false
        }
        return true
    }
    function keyName(event) {
        switch (event.key) {
        case Qt.Key_Left: case Qt.Key_Up: return "h"
        case Qt.Key_Right: case Qt.Key_Down: return "l"
        case Qt.Key_Home: return "g"
        case Qt.Key_End: return "G"
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: return "enter"
        case Qt.Key_Escape: case Qt.Key_Q: return "esc"
        case Qt.Key_G: return (event.modifiers & Qt.ShiftModifier) ? "G" : "g"
        }
        return event.text
    }

    CoverStage {
        id: win
        shown: picker.open
        layerName: "quickshell-wallpaper"
        onDismissed: picker.hide()
        onKey: event => event.accepted = picker.handle(picker.keyName(event))

        CoverFlow {
            id: flow
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: -30 }
            // The big card: 3/8 of the screen width, 16:9, at most 720 px wide.
            cardW: Math.min(720, win.width * 0.375)
            cardH: Math.round(cardW * 9 / 16)
            model: picker.entries
            onActivated: index => picker.activate(index)

            delegate: CoverSlot {
                id: slot
                required property var modelData

                // A picture: its thumbnail, filling the card.
                Image {
                    anchors.fill: parent
                    visible: !slot.modelData.choose
                    source: slot.modelData.thumb ? "file://" + slot.modelData.thumb : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    mipmap: true      // smooth when drawn small (side cards)
                }
                // The picture in use.
                Rectangle {
                    visible: slot.modelData.file !== undefined && slot.modelData.file === picker.current
                    x: slot.cornerCut * 2 + 12; y: 12
                    width: mark.implicitWidth + 16; height: mark.implicitHeight + 8
                    color: Theme.darkerBackground
                    border.width: 1; border.color: Theme.accent
                    Text { id: mark; anchors.centerIn: parent; text: "✓ current"; color: Theme.foreground
                           font.family: Theme.font; font.pixelSize: 13 }
                }
                // The "Select picture..." card.
                Rectangle {
                    anchors.fill: parent
                    visible: slot.modelData.choose === true
                    color: Theme.background
                    Column {
                        anchors.centerIn: parent
                        spacing: 14
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "󰋩"   // nf-md-image
                               color: Theme.accent; font.family: Theme.font; font.pixelSize: 84 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Select picture…"
                               color: Theme.foreground; font.family: Theme.font; font.pixelSize: 22; font.bold: true }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "copied into ~/Pictures/Wallpapers"
                               color: Theme.darkForeground; font.family: Theme.font; font.pixelSize: 13 }
                    }
                }
            }
        }

        // Name, position, key hints.
        Column {
            anchors.top: flow.bottom
            anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            readonly property var e: picker.entries[flow.currentIndex] ?? ({})

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, win.width * 0.6)
                elide: Text.ElideMiddle
                text: parent.e.choose ? "Select picture…" : (parent.e.name ?? "")
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 22; font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.e.choose ? "your own picture, from any folder"
                    : flow.currentIndex + " / " + (picker.entries.length - 1)
                      + (parent.e.file === picker.current ? "   ✓ current" : "")
                color: Theme.accent
                font.family: Theme.font; font.pixelSize: 14
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: picker.entries.length > 1 ? "← → choose     Enter apply     Esc close"
                                                : "No pictures in ~/Pictures/Wallpapers yet: add your own, or press Enter"
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 14
            }
        }
    }
}

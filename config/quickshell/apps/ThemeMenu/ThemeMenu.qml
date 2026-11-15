// Theme menu: a carousel of slanted cards (common/CoverFlow.qml, the same
// look as the wallpaper picker), each a live mini desktop (MiniDesktop.qml)
// in one theme's colours over the current wallpaper.
// Open / close: `qs ipc call themes toggle` (SUPER+CTRL+SHIFT+SPACE).
// Keys: Left / Right (h / l, j / k, mouse wheel) choose, g / G first / last,
// Enter applies, Esc / q close; click the middle card to apply, a side card
// to move to it, outside to close.
// Data: `themectl menu-data` (modules/theme). Applying: `themectl set <id>`
// or `themectl wallpaper`. Fallback without Quickshell: `themectl set <name>`.
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.common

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
        // For checking without looking: what is shown / selected.
        function status(): string {
            const t = menu.themes[flow.currentIndex]
            return (menu.open ? "open" : "closed") + " | " + menu.themes.length + " themes | selected: "
                 + (t ? t.id : "-") + " | current: " + menu.current
        }
        // A key, as if typed (for checking): h l j k g G enter esc.
        function press(key: string): void { menu.handle(key) }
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
                    flow.startAt(i < 0 ? 0 : i)
                    menu.open = true
                } catch (e) {
                    console.warn("ThemeMenu: bad data from themectl menu-data:", e)
                }
            }
        }
    }

    Process { id: applier }

    // One place for keys: real key presses and the `press` IPC call.
    function handle(key) {
        switch (key) {
        case "h": case "k": flow.step(-1); break
        case "l": case "j": flow.step(1); break
        case "g": flow.first(); break
        case "G": flow.last(); break
        case "enter": if (menu.themes.length) menu.apply(menu.themes[flow.currentIndex].id); break
        case "esc": menu.hide(); break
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
        shown: menu.open
        layerName: "quickshell-themes"
        onDismissed: menu.hide()
        onKey: event => event.accepted = menu.handle(menu.keyName(event))

        CoverFlow {
            id: flow
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: -30 }
            // Bigger cards than the wallpaper picker and a gentler slant, so
            // the mini desktop stays readable. The card is narrower than 16:9
            // by exactly the slant, so the upright 16:9 desktop fills it.
            slant: -0.16
            cardH: Math.round(Math.min(500, win.width * 0.26))
            cardW: Math.round(cardH * (16 / 9 + slant))
            model: menu.themes
            onActivated: index => menu.apply(menu.themes[index].id)

            delegate: CoverSlot {
                id: slot
                required property var modelData

                MiniDesktop {
                    anchors.fill: parent
                    c: slot.modelData.colors
                    wallpaper: menu.wallpaper
                    themeName: slot.modelData.name
                    // The slanted frame cuts the top left and bottom right
                    // corners: keep the bar's ends and the notification clear.
                    cornerCut: slot.cornerCut * 2 * 1920 / width
                }
            }
        }

        // Name, mode, current marker, key hints.
        Column {
            anchors.top: flow.bottom
            anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            readonly property var t: menu.themes[flow.currentIndex] ?? ({})

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (parent.t.id === "wallpaper" ? "  " : "") + (parent.t.name ?? "")
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 22; font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (parent.t.id === "wallpaper" ? "colours made from the wallpaper" : (parent.t.mode ?? "") + " theme")
                      + (parent.t.id === menu.current ? "   ✓ current" : "")
                color: Theme.accent
                font.family: Theme.font; font.pixelSize: 14
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "← → choose     Enter apply     Esc close"
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 14
            }
        }
    }
}

// The card of one notification, in the popups and in the centre: icon or
// picture, app and time, title, text, progress, buttons. All texts are plain
// text, whatever the sender wrote.
import QtQuick
import Quickshell
import qs
import "text.js" as T

Rectangle {
    id: card

    required property var it
    property date now: new Date()
    property bool showApp: true
    property bool selected: false
    property bool numbers: false                 // the buttons say their key (1-9)
    property int lines: 4                        // of text
    property bool dismissable: true              // a × is there
    readonly property bool cut: words.truncated || title.truncated
    readonly property var buttons: Notes.buttons(it)
    readonly property color tone: it.critical ? Theme.red : it.site ? it.site.color : Theme.accent
    signal opened()
    signal dismissed()
    signal pressed(var button)
    signal rightClicked()

    height: Math.max(column.height, art.visible ? art.height : 0) + 22
    readonly property color plain: selected ? Theme.selection : hover.hovered ? Theme.lighterBackground : Theme.background
    color: it.site ? Qt.tint(plain, Qt.alpha(tone, 0.10)) : plain
    border.width: 1
    border.color: it.critical ? Theme.red : it.site ? Qt.alpha(tone, 0.55) : Theme.border

    HoverHandler { id: hover }
    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0
        acceptedButtons: Qt.LeftButton
        onTapped: card.opened()
    }
    TapHandler {
        acceptedButtons: Qt.RightButton | Qt.MiddleButton
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onTapped: card.rightClicked()
    }

    Rectangle { width: 3; height: parent.height; color: card.tone; visible: card.it.critical || card.it.site || card.selected || !card.numbers }

    Item {
        id: art
        x: 16; y: 12
        readonly property bool photo: picture.status === Image.Ready
        // The icon: its own (name or file), the app's, or one by name in image-path.
        readonly property string themed: {
            const e = card.it.webapp ?? (card.it.entry ? DesktopEntries.byId(card.it.entry) : null)
            // A web app's launcher entry names its logo as a file (Brave made it).
            if (card.it.site && e && e.icon.startsWith("/")) return "file://" + e.icon
            for (const n of [card.it.icon, card.it.rawName, e ? e.icon : "", card.it.app.toLowerCase()]) {
                const p = /^[A-Za-z0-9][A-Za-z0-9._+-]{0,150}$/.test(n) ? Quickshell.iconPath(n, true) : ""
                if (p) return p
            }
            return ""
        }
        width: photo ? Math.min(84, Math.max(40, Math.round(48 * picture.implicitWidth / Math.max(1, picture.implicitHeight)))) : 32
        height: photo ? 48 : 32
        Image {
            id: picture
            anchors.fill: parent
            asynchronous: true
            cache: false
            source: card.it.file ? "file://" + card.it.file : ""
            sourceSize.height: 144
            fillMode: Image.PreserveAspectCrop
            visible: art.photo
        }
        Image {
            id: icon
            anchors.fill: parent
            visible: !art.photo && status === Image.Ready
            source: card.it.iconFile && !card.it.site ? "file://" + card.it.iconFile : art.themed
            sourceSize: Qt.size(64, 64)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
        Text {
            anchors.centerIn: parent
            visible: !art.photo && icon.source.toString() === ""
            text: card.it.critical ? "󰀦" : "󰂚"
            color: card.tone
            font.family: Theme.font; font.pixelSize: 22
        }
        Image {                                  // the logo on the sender's picture
            anchors { right: parent.right; bottom: parent.bottom; margins: -5 }
            width: 20; height: 20
            visible: card.it.site !== null && art.photo
            source: visible ? art.themed : ""
            sourceSize: Qt.size(40, 40)
            asynchronous: true
        }
    }

    Column {
        id: column
        anchors { left: art.right; leftMargin: 14; right: parent.right; rightMargin: 16 }
        y: 11
        spacing: 3
        Item {
            width: parent.width; height: 15
            Text {
                anchors { left: parent.left; right: parent.right; rightMargin: 24 }
                elide: Text.ElideRight
                text: (card.showApp && card.it.app ? card.it.app + "  ·  " : "") + T.ago(card.it.time, card.now)
                textFormat: Text.PlainText
                color: card.it.site ? card.tone : Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 11
            }
        }
        Text {
            id: title
            width: parent.width
            visible: text !== ""
            text: card.it.summary
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: card.lines > 20 ? 20 : 2
            elide: Text.ElideRight
            color: Theme.foreground
            font.family: Theme.font; font.pixelSize: 13; font.bold: true
        }
        Text {
            id: words
            width: parent.width
            visible: text !== ""
            text: card.it.body
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: card.lines
            elide: Text.ElideRight
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 12
        }
        Item {
            width: parent.width; height: 14
            visible: card.it.progress >= 0
            Rectangle {
                id: track
                anchors { left: parent.left; right: percent.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                height: 4; color: Theme.border
                Rectangle {
                    width: parent.width * Math.max(0, card.it.progress) / 100; height: parent.height
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: 120 } }
                }
            }
            Text {
                id: percent
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 36; horizontalAlignment: Text.AlignRight
                text: card.it.progress + " %"
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 11
            }
        }
        Item { width: 1; height: 3; visible: card.buttons.length > 0 }
        Flow {
            width: parent.width
            visible: card.buttons.length > 0
            spacing: 8
            Repeater {
                model: card.buttons
                Rectangle {
                    id: button
                    required property var modelData
                    required property int index
                    width: Math.min(label.implicitWidth + 24, parent.width); height: TouchMode.on ? 38 : 28
                    color: over.hovered ? Theme.selection : Theme.lighterBackground
                    border.width: 1; border.color: over.hovered || card.selected ? Theme.accent : Theme.border
                    Text {
                        id: label
                        anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: (card.numbers && card.selected ? (button.index + 1) + "  " : "") + button.modelData.text
                        textFormat: Text.PlainText
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: card.pressed(button.modelData) }
                }
            }
        }
    }

    Item {                                       // ×
        anchors { right: parent.right; top: parent.top }
        width: TouchMode.on ? 48 : 34; height: TouchMode.on ? 44 : 34
        visible: card.dismissable && (hover.hovered || card.selected || TouchMode.on)
        Text {
            anchors.centerIn: parent
            text: "󰅖"
            color: xHover.hovered ? Theme.red : Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 15
        }
        HoverHandler { id: xHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: card.dismissed() }
    }
}

// The chosen entry in full: a picture, a colour, or the text with its own
// lines (the first 6000 characters, see clipboard-data).
import QtQuick
import qs
import qs.common
import "kinds.js" as Kinds

Item {
    id: preview
    required property var app
    readonly property var entry: app.current
    readonly property var detail: app.detail
    readonly property string kind: entry ? entry.kind : ""
    readonly property string file: entry ? app.files[entry.key] ?? "" : ""
    readonly property bool hidden: kind === "secret" && !app.shown
    clip: true

    Text {
        id: title
        x: 18; y: 12
        width: parent.width - 36; elide: Text.ElideRight
        text: {
            const e = preview.entry, d = preview.detail
            if (!e) return ""
            const parts = [(e.pinned ? "󰐃  " : "") + e.label]
            if (e.image) parts.push(e.sub)
            else if (d) {
                if (d.lines > 1) parts.push(d.lines + " lines")
                parts.push(Kinds.size(d.bytes))
            }
            return parts.join("  ·  ")
        }
        textFormat: Text.PlainText
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 11
    }
    Item {
        id: place
        anchors { fill: parent; leftMargin: 18; rightMargin: 18; topMargin: 38; bottomMargin: 14 }
        Image {
            id: picture
            anchors.fill: parent
            visible: preview.kind === "image"
            source: visible && preview.file ? "file://" + preview.file : ""
            sourceSize: Qt.size(Math.max(1, width * 2), Math.max(1, height * 2))
            // Small ones stay small instead of blurred.
            fillMode: preview.entry && preview.entry.image && preview.entry.image.w <= width && preview.entry.image.h <= height ? Image.Pad : Image.PreserveAspectFit
            asynchronous: true
            cache: false
        }
        Text {
            anchors.centerIn: parent
            width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
            visible: text !== ""
            text: preview.kind === "binary" || (preview.detail && preview.detail.text === undefined) ? "Data that is neither text nor a picture"
                : preview.kind !== "image" ? ""
                : preview.entry.image.big ? "Too large for a preview"
                : picture.status === Image.Error || (preview.app.files[preview.entry.key] === "") ? "No preview" : ""
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 12
        }
        Text {
            anchors.centerIn: parent
            width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
            visible: preview.hidden
            text: "󰌾\n\nLooks like a password\n" + (TouchMode.keysOff ? "Tap" : "Alt+S or click") + " to show it"
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 12
        }
        MouseArea { anchors.fill: parent; visible: preview.hidden; cursorShape: Qt.PointingHandCursor; onClicked: preview.app.handle("show") }
        Swatch {
            id: swatch
            visible: preview.kind === "colour"
            width: parent.width; height: Math.min(110, parent.height - 40)
            value: preview.entry ? preview.entry.colour : null
        }
        Flickable {
            id: scroller
            anchors { fill: parent; topMargin: swatch.visible ? swatch.height + 12 : 0 }
            visible: !!preview.entry && !preview.hidden && preview.kind !== "image" && preview.kind !== "binary"
            contentHeight: words.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Text {
                id: words
                width: parent.width
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                // Until it has been read: the start, from the list.
                text: preview.hidden ? "" : preview.detail ? (preview.detail.text ?? "") + (preview.detail.cut ? "\n…" : "") : preview.entry ? preview.entry.text : ""
                textFormat: Text.PlainText
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 12
            }
            Connections {
                target: preview.app
                function onCurrentKeyChanged() { scroller.contentY = 0 }
                function onScrolled(by) { scroller.contentY = Math.max(0, Math.min(scroller.contentHeight - scroller.height, scroller.contentY + by * 60)) }
            }
        }
        ScrollFade { target: scroller; visible: scroller.visible; color: Theme.background }
    }
}

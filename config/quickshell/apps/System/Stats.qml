// A row of small facts: a muted label with its value below, equally wide.
// `items`: [{ label, value, color? }]; entries without a value are left out.
import QtQuick
import qs

Row {
    id: stats
    property var items: []
    readonly property var shown: items.filter(i => i && i.value !== undefined && i.value !== null && i.value !== "")
    width: parent ? parent.width : 300
    height: 36

    Repeater {
        model: stats.shown.length
        Column {
            id: cell
            required property int index
            readonly property var item: stats.shown[index] ?? ({})
            width: stats.width / Math.max(1, stats.shown.length)
            spacing: 3
            Text {
                width: parent.width - 8
                elide: Text.ElideRight
                text: cell.item.label ?? ""
                color: Qt.alpha(Theme.darkForeground, 0.75)
                font.family: Theme.font; font.pixelSize: 11
            }
            Text {
                width: parent.width - 8
                elide: Text.ElideRight
                text: cell.item.value ?? ""
                textFormat: Text.PlainText
                color: cell.item.color ?? Theme.foreground
                font.family: Theme.font; font.pixelSize: 13
            }
        }
    }
}

// A copied colour. Half of it on black, half on white when it is see-through.
import QtQuick
import qs

Item {
    id: swatch
    property var value: null                             // { r, g, b, a } or null
    readonly property color shade: value ? Qt.rgba(value.r, value.g, value.b, value.a) : "transparent"
    Row {
        visible: !!swatch.value && swatch.value.a < 1
        Rectangle { width: swatch.width / 2; height: swatch.height; color: "black" }
        Rectangle { width: swatch.width / 2; height: swatch.height; color: "white" }
    }
    Rectangle { anchors.fill: parent; color: swatch.shade; border.width: 1; border.color: Theme.border }
}

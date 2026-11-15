// A quick-panel section: a slightly darker box with a thin border. Children go
// into a column inside it (12 px padding); set `spacing` like on a Column.
import QtQuick
import qs

Rectangle {
    default property alias items: col.data
    property alias spacing: col.spacing

    width: parent ? parent.width : 0
    height: col.height + 24
    color: Theme.darkerBackground
    border.width: 1
    border.color: Theme.border

    Column { id: col; x: 12; y: 12; width: parent.width - 24; spacing: 6 }
}

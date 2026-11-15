// The wallpaper row of the Appearance page: a preview of the current
// picture, its name, and "Choose…" (Enter), which opens the wallpaper
// picker. The picker sets the wallpaper itself, at once (modules/wallpaper).
import QtQuick
import qs

RowBase {
    id: row
    property string file: ""                 // the current wallpaper (full path)
    property string button: "Choose…"
    readonly property string fileName: file.split("/").pop()

    height: 104

    Rectangle {
        id: frame
        anchors { right: btn.left; rightMargin: 14 }
        width: 152; height: 86
        y: 2
        color: Theme.lighterBackground
        border.width: 1; border.color: Theme.border
        Image {
            anchors.fill: parent; anchors.margins: 1
            visible: row.file !== ""
            source: row.file !== "" ? "file://" + row.file : ""
            sourceSize.width: 320                // decoded small: a preview, not the picture
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false                         // the same path may hold a new picture
        }
        Text {
            anchors.centerIn: parent
            visible: row.file === ""
            text: "none"
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 11
        }
        MouseArea { anchors.fill: parent; onClicked: { Nav.current = row; row.activate() } }
    }
    Text {
        anchors { right: frame.left; rightMargin: 14; left: parent.left }
        y: 2 + (86 - height) / 2
        horizontalAlignment: Text.AlignRight
        text: row.fileName
        elide: Text.ElideMiddle
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }
    Btn {
        id: btn
        anchors.right: parent.right
        y: 30
        text: row.button
        onClicked: { Nav.current = row; row.activate() }
    }
}

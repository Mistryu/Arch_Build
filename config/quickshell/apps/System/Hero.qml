// The top of every page: the one big number, with two lines beside it.
import QtQuick
import qs

Item {
    id: hero
    property string value: ""
    property string unit: ""
    property string line1: ""
    property string line2: ""
    property color line1Color: Theme.foreground
    width: parent ? parent.width : 300
    height: 46

    Text {
        id: big
        anchors.verticalCenter: parent.verticalCenter
        text: hero.value
        color: Theme.foreground
        font.family: Theme.font; font.pixelSize: 40; font.bold: true
    }
    Text {
        id: small
        anchors { left: big.right; leftMargin: 6; baseline: big.baseline }
        text: hero.unit
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 16
    }
    Column {
        anchors { left: small.right; leftMargin: 20; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 4
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: hero.line1
            textFormat: Text.PlainText
            color: hero.line1Color
            font.family: Theme.font; font.pixelSize: 13
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: hero.line2
            textFormat: Text.PlainText
            color: Qt.alpha(Theme.darkForeground, 0.75)
            font.family: Theme.font; font.pixelSize: 12
        }
    }
}

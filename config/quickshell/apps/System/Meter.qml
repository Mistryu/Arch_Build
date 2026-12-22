// One line of the system panel: a label, a bar from 0 to 100 % and a value
// text. The bar turns yellow from `warn` % and red from `bad` %.
import QtQuick
import qs

Item {
    id: meter
    property string label: ""
    property string value: ""            // text at the right end ("3.1 / 16 GiB")
    property real share: 0               // 0..100; negative = no bar (value only)
    property real warn: 75
    property real bad: 90
    property int labelWidth: 86
    property int valueWidth: 150         // room for the value text, right-aligned

    width: parent ? parent.width : 300
    height: 20

    Text {
        id: name
        width: meter.labelWidth
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: meter.label
        color: Theme.darkForeground
        font.family: Theme.font; font.pixelSize: 12
    }
    Rectangle {
        visible: meter.share >= 0
        anchors { left: name.right; right: num.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        height: 8
        color: Theme.lighterBackground
        Rectangle {
            height: parent.height
            width: parent.width * Math.max(0, Math.min(1, meter.share / 100))
            color: meter.share >= meter.bad ? Theme.red : (meter.share >= meter.warn ? Theme.yellow : Theme.accent)
            Behavior on width { NumberAnimation { duration: 250 } }
        }
    }
    Text {
        id: num
        width: meter.share >= 0 ? meter.valueWidth : meter.width - meter.labelWidth
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideLeft
        text: meter.value
        color: Theme.foreground
        font.family: Theme.font; font.pixelSize: 12
    }
}

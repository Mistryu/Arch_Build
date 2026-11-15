// A slider row: icon (click / Enter = mute), bar, percentage.
// Drag or click the bar, scroll on it, or h / l (← →) when focused: 5 % steps.
import QtQuick
import qs

Item {
    id: s

    property string icon: ""
    property string label: ""
    property real value: 0           // 0 .. max
    property real max: 1.0
    property bool muted: false
    signal moved(real v)
    signal iconClicked()

    readonly property bool kb: PanelFocus.current === s
    readonly property bool adjustable: true
    function activate() { iconClicked() }
    function adjust(d) { moved(Math.max(0, Math.min(max, value + d * 0.05))) }

    height: label !== "" ? 44 : 30
    Component.onCompleted: PanelFocus.register(s)
    Component.onDestruction: PanelFocus.unregister(s)

    Rectangle {           // keyboard focus mark
        anchors.fill: parent; anchors.margins: -4
        color: "transparent"
        border.width: s.kb ? 2 : 0; border.color: Theme.foreground
    }

    Text {
        id: lbl
        visible: s.label !== ""
        text: s.label
        width: parent.width
        elide: Text.ElideRight
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 11
    }

    Item {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 30

        Rectangle {           // icon = mute button
            id: ic
            width: 30; height: 30
            anchors.verticalCenter: parent.verticalCenter
            color: s.muted ? Theme.red : (icHover.hovered ? Theme.selection : Theme.lighterBackground)
            Text {
                anchors.centerIn: parent
                text: s.icon
                color: s.muted ? Theme.background : Theme.foreground
                font.family: Theme.font; font.pixelSize: 16
            }
            HoverHandler { id: icHover }
            MouseArea { anchors.fill: parent; onClicked: { PanelFocus.current = s; s.iconClicked() } }
        }
        Rectangle {
            id: track
            anchors { left: ic.right; leftMargin: 12; right: pct.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            height: 6
            color: Theme.lighterBackground
            Rectangle {
                id: fill
                height: parent.height
                width: parent.width * Math.min(1, s.value / s.max)
                color: s.muted ? Theme.muted : Theme.accent
            }
            Rectangle {       // handle
                width: 12; height: 16
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, fill.width - width / 2))
                color: s.muted ? Theme.muted : Theme.foreground
            }
            MouseArea {
                anchors.fill: parent; anchors.margins: -10
                function set(x) { s.moved(Math.max(0, Math.min(1, (x - 10) / track.width)) * s.max) }
                onPressed: m => { PanelFocus.current = s; set(m.x) }
                onPositionChanged: m => { if (pressed) set(m.x) }
                onWheel: w => s.adjust(w.angleDelta.y > 0 ? 1 : -1)
            }
        }
        Text {
            id: pct
            width: 38
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            horizontalAlignment: Text.AlignRight
            text: Math.round(s.value * 100) + "%"
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 12
        }
    }
}

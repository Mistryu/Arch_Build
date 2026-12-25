// The quick panel's "Playing" box: cover, title, artist, previous / play /
// next for one MPRIS player. Hidden when no player is running.
import QtQuick
import qs
import qs.common

Block {
    id: sec

    property var player: null            // a Quickshell MprisPlayer
    property bool active: true           // the panel is open: covers are loaded

    visible: player !== null
    Heading { text: "Playing" + (sec.player ? " · " + sec.player.identity : "") }
    Item {
        width: parent.width; height: 64
        Cover {
            id: art
            width: 64; height: 64
            url: sec.player ? sec.player.trackArtUrl : ""
            title: sec.player ? sec.player.trackTitle : ""
            old: Players.artIsOld(sec.player)
            active: sec.active
        }
        Column {
            anchors { left: art.right; leftMargin: 12; right: parent.right; top: parent.top }
            spacing: 2
            Text {
                width: parent.width
                text: sec.player ? (sec.player.trackTitle || "Unknown") : ""
                textFormat: Text.PlainText   // set by web pages / apps: never as HTML
                elide: Text.ElideRight
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 13; font.bold: true
            }
            Text {
                width: parent.width
                text: sec.player ? sec.player.trackArtist : ""
                textFormat: Text.PlainText   // set by web pages / apps: never as HTML
                elide: Text.ElideRight
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 12
            }
        }
        Row {
            anchors { left: art.right; leftMargin: 12; bottom: parent.bottom }
            spacing: 6
            IconButton { size: 30; icon: "󰒮"; tip: "Previous"; enabled: !!(sec.player && sec.player.canGoPrevious); onActivated: sec.player.previous() }
            IconButton {
                size: 30; tip: "Play / pause"
                icon: sec.player && sec.player.isPlaying ? "󰏤" : "󰐊"
                highlighted: true
                enabled: !!(sec.player && sec.player.canTogglePlaying)
                onActivated: sec.player.togglePlaying()
            }
            IconButton { size: 30; icon: "󰒭"; tip: "Next"; enabled: !!(sec.player && sec.player.canGoNext); onActivated: sec.player.next() }
        }
    }
}

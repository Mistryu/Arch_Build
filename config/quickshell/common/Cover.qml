// The picture of a song or video. The address comes from a web page or an app:
// media-data first makes a checked local copy (https or a local file, a real
// picture, not huge), only that is shown. Works only while `active`, so a
// closed card loads nothing.
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Rectangle {
    id: cover

    property string url: ""
    property string title: ""                   // of the song: apps write a new picture into the same file
    property bool old: false                    // the picture belongs to the video before (Players.artIsOld)
    property bool active: true
    property int iconSize: Math.round(height * 0.4)
    property string path: ""                    // the local copy, "" = none
    readonly property bool shown: picture.status === Image.Ready

    color: Theme.lighterBackground
    clip: true

    property string got: ""                     // what media-data gave last: named after the content
    property string before: ""                  // ... and for the song before
    readonly property bool local: url.startsWith("file:")
    onUrlChanged: load()
    onActiveChanged: load()
    onOldChanged: judge()
    onTitleChanged: { before = got; if (local) { load(); again.restart() } }
    Component.onCompleted: load()
    function load() {
        if (url === "") { got = path = ""; return }
        if (!active) return
        if (reader.running) { reader.more = true; return }
        if (!local && url === reader.asked && got !== "") return
        reader.asked = url; reader.more = false
        reader.command = [Quickshell.env("HOME") + "/.config/quickshell/apps/Media/media-data", "art", url]
        reader.running = true
    }
    // An old address with new content is a new picture after all.
    function judge() { path = old && (before === "" || got === before) ? "" : got }
    // The file may be written a moment after the title was sent.
    Timer { id: again; interval: 1500; onTriggered: if (cover.local) cover.load() }
    Process {
        id: reader
        property string asked: ""
        property bool more: false
        stdout: StdioCollector { onStreamFinished: if (reader.asked === cover.url) { cover.got = text.trim(); cover.judge() } }
        onExited: if (more || asked !== cover.url) cover.load()          // the next song already
    }

    Text {
        anchors.centerIn: parent
        visible: !cover.shown
        text: "󰎆"; color: Theme.muted
        font.family: Theme.font; font.pixelSize: cover.iconSize
    }
    Image {
        id: picture
        anchors.fill: parent
        source: cover.path ? "file://" + cover.path : ""
        sourceSize: Qt.size(Math.max(1, cover.width * 2), 0)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: cover.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }
}

// The lists of the media card for Spotify: playlists (search, start one,
// look inside), the queue, the devices. Without a login: how to connect.
import QtQuick
import Quickshell
import qs
import qs.common
import "../System"

Item {
    id: panel

    required property var spotify               // Spotify.qml
    property color accent: Theme.accent
    property int listHeight: 264
    property real fill: 0                       // beside the player: the height to fill, 0 = below it
    property int index: -1                      // the row chosen with the keys, -1 = none yet: Enter alone starts nothing
    property bool confirm: false                // "a page will open": read before the browser comes
    signal typing()                             // the search field needs the keyboard
    signal typed()                              // ... and gives it back
    signal leave()                              // to the browser: the card must not cover it

    property bool asking: false                 // connected, but once more for a new permission
    readonly property string mode: !spotify.ready || asking ? "connect" : spotify.view === "playlists" && spotify.songs ? "songs" : spotify.view
    readonly property var views: [
        { id: "playlists", icon: "󰲸", name: "Playlists" },
        { id: "queue", icon: "󰲹", name: "Queue" },
        { id: "devices", icon: "󰓃", name: "Devices" }]

    implicitHeight: body.height

    // ---- The rows of the shown list ----
    function fold(s) { return String(s).normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/ł/g, "l") }
    readonly property string filter: field.text
    // Not a playlist for Spotify's API; media-data knows the word "liked".
    readonly property var likedSongs: ({ id: "liked", uri: "liked", name: "Liked Songs", owner: "", count: null, image: "" })
    // The most played first; those never played stay in Spotify's order.
    readonly property var playlists: spotify.playlists ? [likedSongs].concat(spotify.playlists)
        .map((p, i) => ({ p: p, i: i, n: spotify.played[p.uri] ?? 0 })).sort((a, b) => b.n - a.n || a.i - b.i).map(x => x.p) : null
    readonly property var source: mode === "playlists" ? playlists : mode === "queue" ? spotify.queue
                                : mode === "devices" ? spotify.devices : mode === "songs" ? spotify.songs.songs : []
    readonly property var rows: {
        const words = (mode === "playlists" || mode === "songs") ? fold(filter).split(/\s+/).filter(w => w) : []
        return (source ?? []).filter(r => { const t = fold((r.name || r.title) + " " + (r.artist || "")); return words.every(w => t.includes(w)) })
    }
    readonly property bool searching: filter.trim() !== ""
    onRowsChanged: index = Math.min(searching ? Math.max(0, index) : index, rows.length - 1)
    onModeChanged: { index = -1; confirm = false }
    onFilterChanged: index = searching && rows.length ? 0 : -1        // the best match: Enter plays it
    readonly property var openList: mode === "songs" ? [likedSongs].concat(spotify.playlists ?? []).find(p => p.id === spotify.songs.id) ?? null : null

    function sub(r) {
        if (r.uri === "liked") return "newest first"
        if (mode === "playlists") return [r.count === null || r.count === undefined ? "" : r.count + (r.count === 1 ? " song" : " songs"), r.owner].filter(x => x).join("  ·  ")
        if (mode === "devices") return (r.here ? "this computer" : r.type) + (r.restricted ? "  ·  can't be controlled" : "")
        return r.artist || ""
    }
    function rowIcon(r) {
        if (r.uri === "liked") return "󰋑"
        if (mode !== "devices") return "󰎆"
        return { computer: "󰌢", smartphone: "󰄜", tablet: "󰓶", tv: "󰔂", speaker: "󰓃" }[r.type] ?? "󰓃"
    }
    function isOn(r) {
        const p = spotify.player
        return mode === "playlists" ? !!p && p.context === r.uri
             : mode === "songs" ? !!r.uri && r.uri === spotify.track
             : mode === "devices" ? r.active : false
    }
    function use(i) {
        const r = rows[i]
        if (!r) return
        index = i
        if (mode === "playlists") spotify.play(r.uri)
        else if (mode === "songs") spotify.play(contextOf(spotify.songs.id), r.uri, source.map(s => s.uri))
        // The place in the playlist when there is one, else these songs in this order.
        else if (mode === "queue") spotify.play(spotify.player && spotify.player.context !== "liked" ? spotify.player.context : "", r.uri, rows.slice(i).map(s => s.uri))
        else if (mode === "devices" && !r.restricted && !r.active) spotify.transfer(r.id)
    }
    function contextOf(id) { return id === "liked" ? "liked" : "spotify:playlist:" + id }
    function start() { if (mode === "songs") spotify.play(contextOf(spotify.songs.id), "", (source ?? []).map(s => s.uri)) }
    function look(i) { if (mode === "playlists" && rows[i]) { field.text = ""; spotify.open(rows[i]) } }
    function back() {                            // true = there was something to go back from
        if (asking && !spotify.loggingIn) { asking = false; return true }
        if (confirm) { confirm = false; return true }
        if (mode === "songs") { spotify.songs = null; field.text = ""; return true }
        return false
    }
    function search() { if (field.visible) { panel.typing(); field.forceActiveFocus() } }
    function connect() {
        if (spotify.loggingIn || spotify.login === "noid" || spotify.login === "") return
        if (confirm) { confirm = false; spotify.startLogin() }
        else confirm = true
    }

    function askMore() { if (spotify.ready && !spotify.counts) { asking = true; confirm = true } }
    Connections { target: panel.spotify; function onConnected() { panel.asking = false } }

    function handle(key) {
        if (mode === "connect") {
            if (key === "c") connect()
            else if (key === "enter" && confirm) connect()
            else if (key === "enter" && spotify.loggingIn) panel.leave()
            else return key === "back" && back()
            return true
        }
        switch (key) {
        case "j": move(1); break
        case "k": move(-1); break
        case "g": index = 0; list.positionViewAtBeginning(); break
        case "G": index = Math.max(0, rows.length - 1); list.positionViewAtEnd(); break
        case "enter": use(index); break
        case "P": start(); break
        case "i": look(index); break
        case "back": return back()
        case "1": case "2": case "3": show(views[key - 1].id); break
        case "/": if (mode !== "playlists" && mode !== "songs") show("playlists"); search(); break
        case "c": askMore(); break
        case "u": spotify.refresh(); break
        default: return false
        }
        return true
    }
    function move(by) { index = Math.min(rows.length - 1, Math.max(0, index + by)); list.positionViewAtIndex(index, ListView.Contain) }
    function show(view) { spotify.view = view; if (view === "playlists") spotify.songs = null }

    Column {
        id: body
        width: parent.width
        spacing: 8

        Rectangle { width: parent.width; height: 1; color: Theme.border; visible: panel.fill === 0 }

        // ---- Not connected ----
        Column {
            width: parent.width
            visible: panel.mode === "connect" && panel.spotify.login !== ""
            spacing: 10
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: panel.spotify.login === "noid"
                    ? "For playlists, the queue and liked songs this card needs your own Spotify app ID (free). How: config/quickshell/README.md, \"Media\"."
                    : panel.spotify.loggingIn ? "Spotify's page is open in your browser: allow the access there. This waits up to 3 minutes."
                    : panel.confirm ? "Spotify's page opens in your browser. It asks for: your playlists, what plays and where, control of the playback, your liked songs (read and change), what you played lately (for the order of the playlists). The login stays on this computer."
                    : panel.spotify.login === "again" ? "The login to Spotify has ended (it lasts 6 months). Connect again for playlists, the queue and liked songs."
                    : "Connect Spotify to choose playlists here, see the queue, like songs and pick the device that plays."
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 12; lineHeight: 1.2
            }
            Row {
                spacing: 8
                visible: panel.spotify.login !== "noid"
                ListButton {
                    text: panel.spotify.loggingIn ? "Go to the browser" : panel.confirm ? "Open Spotify's page"
                        : "󰓇  " + (panel.spotify.login === "again" ? "Connect Spotify again" : "Connect Spotify")
                    onUsed: panel.spotify.loggingIn ? panel.leave() : panel.connect()
                }
                ListButton {
                    visible: panel.confirm || panel.spotify.loggingIn
                    text: "Cancel"
                    onUsed: { panel.confirm = false; panel.asking = false; panel.spotify.stopLogin() }
                }
            }
        }

        // ---- Which list, search ----
        Item {
            id: head
            width: parent.width; height: TouchMode.on ? 44 : 30
            visible: panel.mode !== "connect"
            Row {
                id: tabs
                height: parent.height
                Repeater {
                    model: panel.views
                    Item {
                        id: tab
                        required property var modelData
                        readonly property bool on: panel.spotify.view === modelData.id
                        width: name.implicitWidth + (TouchMode.on ? 24 : 16); height: tabs.height
                        Rectangle { anchors.fill: parent; color: Theme.lighterBackground; visible: tabOver.hovered && !tab.on }
                        Text {
                            id: name
                            anchors.centerIn: parent
                            text: tab.modelData.icon + " " + tab.modelData.name
                            color: tab.on ? Theme.foreground : Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 12; font.bold: tab.on
                        }
                        Rectangle { visible: tab.on; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: panel.accent }
                        HoverHandler { id: tabOver; cursorShape: Qt.PointingHandCursor }
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: panel.show(tab.modelData.id) }
                    }
                }
            }
            Rectangle {
                anchors { left: tabs.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
                height: parent.height - 2
                visible: panel.mode === "playlists" || panel.mode === "songs"
                color: Theme.lighterBackground
                border.width: 1; border.color: field.activeFocus ? panel.accent : Theme.border
                TextInput {
                    id: field
                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    maximumLength: 100
                    color: Theme.foreground
                    selectionColor: Theme.selection; selectedTextColor: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 12
                    inputMethodHints: Qt.ImhNoPredictiveText
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: "/  search"; color: Theme.darkForeground; font: field.font
                    }
                    onActiveFocusChanged: if (activeFocus) panel.typing()
                    Keys.onPressed: e => {
                        const ctrl = e.modifiers & Qt.ControlModifier
                        e.accepted = true
                        if (e.key === Qt.Key_Escape || e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) panel.typed()
                        else if (e.key === Qt.Key_Down || ctrl && e.key === Qt.Key_J) panel.move(1)
                        else if (e.key === Qt.Key_Up || ctrl && e.key === Qt.Key_K) panel.move(-1)
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { panel.typed(); panel.use(panel.index) }
                        else e.accepted = false
                    }
                }
            }
        }
        // Inside one playlist: its name, and the way back.
        Row {
            id: inside
            visible: panel.mode === "songs"
            width: parent.width; spacing: 8
            ListButton { id: backButton; text: "󰁍"; onUsed: panel.back() }
            Text {
                width: parent.width - backButton.width - startButton.width - 16
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText; elide: Text.ElideRight
                text: (panel.openList ? panel.openList.name : "") + (panel.mode === "songs" && panel.spotify.songs.total ? "  ·  " + (panel.spotify.songs.more ? panel.source.length + " of " : "") + panel.spotify.songs.total + ", newest first" : "")
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 12; font.bold: true
            }
            ListButton { id: startButton; text: "󰐊  Start"; onUsed: panel.start() }
        }

        // ---- The list ----
        Item {
            width: parent.width
            visible: panel.mode !== "connect"
            height: Math.max(60, (panel.fill ? panel.fill - head.height - foot.height - 16 - (said.visible ? said.height + 8 : 0) - (more.visible ? more.height + 8 : 0) : panel.listHeight)
                                 - (inside.visible ? inside.height + 8 : 0))
            ListView {
                id: list
                anchors.fill: parent
                clip: true
                model: ScriptModel { values: panel.rows }      // more songs arrive below: the place in the list stays
                boundsBehavior: Flickable.StopAtBounds
                delegate: SpotifyRow {
                    required property var modelData
                    required property int index
                    width: list.width
                    title: modelData.name || modelData.title
                    sub: panel.sub(modelData)
                    icon: panel.rowIcon(modelData)
                    picture: panel.spotify.covers[modelData.image] ?? ""
                    on: panel.isOn(modelData)
                    chosen: index === panel.index
                    more: panel.mode === "playlists" ? "󰅂" : ""
                    accent: panel.accent
                    opacity: modelData.restricted ? 0.5 : 1
                    onUsed: panel.use(index)
                    onMoreUsed: panel.look(index)
                    Component.onCompleted: panel.spotify.wantCover(modelData.image)
                    readonly property int round: panel.spotify.round
                    onRoundChanged: panel.spotify.wantCover(modelData.image)
                }
            }
            ScrollFade { target: list; color: Theme.background }
            Text {
                anchors.centerIn: parent
                width: parent.width - 40
                visible: panel.rows.length === 0
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                text: panel.source === null || panel.source === undefined ? "Reading ..."
                    : panel.mode === "songs" && panel.spotify.songs.problem ? panel.spotify.songs.problem
                    : panel.source.length && panel.filter ? "Nothing with these letters"
                    : { playlists: "No playlists", queue: "The queue is empty", devices: "No device: open Spotify somewhere", songs: "No songs to show" }[panel.mode] ?? ""
                color: Theme.darkForeground
                font.family: Theme.font; font.pixelSize: 12
            }
        }
        Text {
            id: said
            width: parent.width
            visible: panel.spotify.note !== ""
            text: panel.spotify.note; textFormat: Text.PlainText; wrapMode: Text.Wrap
            color: Theme.yellow
            font.family: Theme.font; font.pixelSize: 11
        }
        ListButton {
            id: more
            visible: panel.mode === "playlists" && !panel.spotify.counts
            text: "c  Order by what you play: allow it once"
            onUsed: panel.askMore()
        }
        Text {
            id: foot
            width: parent.width; elide: Text.ElideRight
            text: panel.mode === "songs" ? "Enter play  P whole list  / search  Backspace back"
                : panel.mode === "playlists" ? "Enter play  i songs  / search  Backspace close"
                : panel.mode === "connect" ? "c connect  Backspace close" : "Enter choose  1 2 3 lists  Backspace close"
            color: Theme.darkForeground
            font.family: Theme.font; font.pixelSize: 11
        }
    }
}

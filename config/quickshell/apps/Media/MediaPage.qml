// The media tab of the card under the clock (apps/Clock/ClockCard.qml): what
// plays, in any app that speaks MPRIS (Spotify, a browser, mpv ...), and for
// Spotify its playlists, queue and devices (SpotifyPanel.qml): beside the player,
// only after its button or e / 1 / 2 / 3; below it on a screen too narrow for that.
// Exists only while the card is open. What a player can't do is dimmed.
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs
import qs.common
import "../System"
import "colors.js" as Colors

Item {
    id: page

    required property var host                  // ClockCard: hide(), pin(), takeKeys()
    required property var spotify               // Spotify.qml, lives longer than this page
    property real room: 700                     // the height the screen has for this page
    property Item sideSlot: null                // the place beside the player; null = no room for one

    // The lists are asked for: every opening starts with the player alone.
    property bool asksLists: spotify.loggingIn
    readonly property bool lists: asksLists && about
    function showLists(on) {
        if (lists === on || on && !about) return
        if (!on) host.takeKeys()                 // maybe the search field had them
        else host.pin()                          // from a hover preview: stays open now
        asksLists = on
    }

    // "Spotify" can be chosen while its app is closed: its lists still work.
    property bool library: false
    readonly property var player: library ? null : Players.current
    readonly property bool isSpotify: Players.isSpotify(player)
    readonly property bool about: isSpotify || player === null
    readonly property bool spotifyRuns: Players.list.some(p => Players.isSpotify(p))
    readonly property bool extraChip: Players.list.length > 0 && !spotifyRuns && ["ready", "none", "again"].includes(spotify.login)
    readonly property bool busy: seek.dragging || loudness.dragging      // no closing now
    // Spotify was opened while its lists were shown: now it is a player like the others.
    onSpotifyRunsChanged: if (library && spotifyRuns) choose(Players.list.find(p => Players.isSpotify(p)))
    readonly property string keys: (player ? "Space play  n p song  h l seek  " + (about ? "" : "- + volume  ") : "") + (about ? "e lists" : "") + "  o window  Tab calendar"
    Binding { target: page.spotify; property: "wanted"; value: page.about }

    Binding { target: page.spotify; property: "shuffle"; value: page.isSpotify && page.canShuffle ? page.player.shuffle : null }

    implicitHeight: body.height

    // ---- Colours: from the cover, always readable on the theme ----
    ColorQuantizer { id: quant; source: cover.path ? "file://" + cover.path : ""; depth: 3; rescaleSize: 64 }
    readonly property var lively: cover.path && quant.colors.length ? Colors.lively(quant.colors) : null
    property color accent: lively ? Colors.accent(lively, Theme.background, 4.5) : Theme.accent
    property color tint: lively ? Colors.tint(lively, Theme.background, [[Theme.foreground, 7], [Theme.darkForeground, 4.5]], 0.4) : Theme.background
    Behavior on accent { ColorAnimation { duration: 250 } }
    Behavior on tint { ColorAnimation { duration: 250 } }

    // ---- Time: MPRIS does not send the position, it is read once a second ----
    readonly property real length: player && player.lengthSupported ? player.length : 0
    readonly property bool endless: length <= 0 || length > 360000          // a live stream
    readonly property bool canSeek: !!player && player.canSeek && player.positionSupported && !endless
    property real asked: -1                     // just sought: shown until the player answers
    readonly property real position: asked >= 0 ? asked : player ? Math.max(0, player.position) : 0
    Timer { interval: 1000; repeat: true; running: !!page.player && page.player.isPlaying; triggeredOnStart: true; onTriggered: page.player.positionChanged() }
    Timer { id: answered; interval: 600; onTriggered: { page.asked = -1; if (page.player) page.player.positionChanged() } }
    // Another song or player: a place asked for, or being dragged to, was in the old one.
    function forget() { asked = -1; seek.cancel() }
    onPlayerChanged: forget()
    Connections { target: page.player; function onPostTrackChanged() { page.forget() } function onTrackTitleChanged() { page.forget() } }
    function seekTo(s) {
        if (!canSeek) return
        asked = Math.max(0, Math.min(length - 0.5, s))
        player.position = asked
        answered.restart()
    }
    function clock(s) {
        s = Math.max(0, Math.floor(s))
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), two = n => String(n).padStart(2, "0")
        return (h ? h + ":" + two(m) : m) + ":" + two(s % 60)
    }

    // ---- Actions (buttons and keys) ----
    readonly property bool canPlay: !!player && (player.canTogglePlaying || player.canPlay || player.canPause)
    readonly property bool canShuffle: !!player && player.canControl && player.shuffleSupported
    readonly property bool canLoop: !!player && player.canControl && player.loopSupported
    readonly property bool canLike: isSpotify && spotify.ready && spotify.track !== "" && spotify.liked !== null
    function toggle() { if (canPlay) player.togglePlaying() }
    function previous() { if (player && player.canGoPrevious) player.previous() }
    function next() { if (player && player.canGoNext) player.next() }
    function shuffle() { if (canShuffle) player.shuffle = !player.shuffle }
    function loop() {                            // off -> all -> one -> off
        if (!canLoop) return
        player.loopState = player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                         : player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
    }
    function like() { if (canLike) spotify.like(!spotify.liked) }
    function choose(p) { library = p === null; if (p) Players.pick(p) }
    function another() {
        const all = Players.list.concat(extraChip ? [null] : [])
        if (all.length > 1) choose(all[(all.indexOf(player) + 1) % all.length])
    }
    function showWindow() {
        const p = player
        if (Players.canShow(p)) { host.hide(); Qt.callLater(() => Players.showWindow(p)) }
    }
    function openSpotify() {
        host.hide()
        Players.spotifyWindow("open")
    }
    readonly property bool hasSpotifyApp: DesktopEntries.applications.values.some(e => e.id === "spotify-launcher")

    Volume {
        id: sound
        player: page.player
        device: page.isSpotify ? page.spotify.remote : null
        onDeviceVolume: (id, percent) => page.spotify.setVolume(id, percent)
    }
    Connections {
        target: page.spotify
        // Spotify's Web API wants Premium for this: the app opens it itself.
        function onRefused(uri) {
            Quickshell.execDetached(["uwsm", "app", "--", "spotify-launcher.desktop", uri])
        }
    }

    readonly property string openerText: (spotify.ready || spotify.login === "" ? "󰲸  Playlists  " : "󰓇  Connect  ") + (lists ? "󰅁" : "󰅂")
    function wheel(steps) { sound.step(steps) }
    function handle(key) {
        if (about) {
            // These open the lists, and then mean the same as with open ones.
            if (!lists && ["1", "2", "3", "/", "c"].includes(key) && (key === "c") === (lower.mode === "connect")) showLists(true)
            if (key === "e") { showLists(!lists); return true }
            if (lists && lower.handle(key)) return true
            if (lists && key === "back") { showLists(false); return true }
        }
        switch (key) {
        case " ": toggle(); break
        case "n": next(); break
        case "p": previous(); break
        case ",": case "h": seekTo(position - 5); break
        case ".": case "l": seekTo(position + 5); break
        case "-": sound.step(-1); break
        case "+": case "=": sound.step(1); break
        case "m": sound.toggleMute(); break
        case "s": shuffle(); break
        case "r": loop(); break
        case "f": like(); break
        case "a": another(); break
        case "o": showWindow(); break
        default: return false
        }
        return true
    }
    function status() {
        const p = player
        return { player: p ? p.dbusName : "", players: Players.list.map(q => q.dbusName), title: p ? p.trackTitle : "",
            playing: !!p && p.isPlaying, position: Math.round(position), length: Math.round(length), canSeek: canSeek,
            volume: sound.can ? Math.round(sound.value * 100) : -1, muted: sound.muted, volumeAll: sound.group, coverPath: cover.path, volumeBy: sound.byDevice ? "device" : sound.byPlayer ? "mpris" : sound.can ? "stream" : "none",
            shuffle: canShuffle ? p.shuffle : null, loop: canLoop ? MprisLoopState.toString(p.loopState) : null,
            cover: cover.shown, accent: String(accent), tint: String(tint), login: spotify.login, lists: lists, view: lower.mode, rows: lower.rows.length,
            index: lower.index, note: spotify.note, problem: spotify.songs ? spotify.songs.problem ?? "" : "", songsOf: spotify.songs ? spotify.songs.id : "", reading: lower.source === null || lower.source === undefined, active: spotify.player ? spotify.player.context : "", liked: spotify.liked, window: Players.canShow(p) }
    }

    Column {
        id: body
        width: parent.width
        spacing: 12

        // ---- Which player: only with several ----
        Flow {
            width: parent.width
            spacing: 6
            visible: Players.list.length > 1 || page.extraChip
            Repeater {
                model: page.extraChip ? Players.list.concat([null]) : Players.list
                Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool on: modelData === page.player
                    readonly property string picture: modelData ? Players.icon(modelData) : ""
                    width: chipRow.implicitWidth + 20; height: TouchMode.on ? 40 : 28
                    color: on || chipOver.hovered ? Qt.alpha(Theme.foreground, on ? 0.12 : 0.06) : "transparent"
                    border.width: 1; border.color: on ? page.accent : Theme.muted
                    Row {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: 6
                        Image { visible: chip.picture !== ""; width: 16; height: 16; source: chip.picture; sourceSize: Qt.size(32, 32); anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (chip.picture ? "" : chip.modelData ? "󰎆 " : "󰓇 ") + (chip.modelData ? Players.name(chip.modelData).slice(0, 24) : "Spotify")
                            textFormat: Text.PlainText
                            color: chip.on ? Theme.foreground : Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 12
                        }
                        Text { visible: !!chip.modelData && chip.modelData.isPlaying; text: "󰐊"; color: page.accent; font.family: Theme.font; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                    }
                    HoverHandler { id: chipOver; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: page.choose(chip.modelData) }
                }
            }
        }

        // ---- What plays ----
        Item {
            width: parent.width; height: 136
            visible: page.player !== null
            Cover {
                id: cover
                width: 136; height: 136
                url: page.player ? page.player.trackArtUrl : ""
                title: page.player ? page.player.trackTitle : ""
                old: Players.artIsOld(page.player)
            }
            // The app: a click shows its window.
            Row {
                id: app
                anchors { left: cover.right; leftMargin: 16; right: parent.right }
                height: 20; spacing: 6
                readonly property bool can: Players.canShow(page.player)
                readonly property string picture: Players.icon(page.player)
                Image { visible: app.picture !== ""; width: 16; height: 16; source: app.picture; sourceSize: Qt.size(32, 32); anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, app.width - 24)
                    elide: Text.ElideRight
                    text: Players.name(page.player) + (page.isSpotify && page.spotify.remote ? "  on " + page.spotify.remote.name : "") + (app.can ? "  󰏌" : "")
                    textFormat: Text.PlainText
                    color: appOver.hovered && app.can ? Theme.foreground : Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 12
                }
                HoverHandler { id: appOver; cursorShape: app.can ? Qt.PointingHandCursor : Qt.ArrowCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: page.showWindow() }
            }
            Column {
                anchors { left: app.left; right: parent.right; top: app.bottom; topMargin: 8 }
                spacing: 4
                Text {
                    width: parent.width
                    text: page.player ? page.player.trackTitle || "Nothing chosen" : ""
                    textFormat: Text.PlainText       // from web pages and apps: never as HTML
                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 16; font.bold: true
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: page.player ? page.player.trackArtist : ""
                    textFormat: Text.PlainText; elide: Text.ElideRight; maximumLineCount: 1
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 13
                }
                Text {
                    width: parent.width - (heart.visible ? heart.width : 0)
                    visible: text !== "" && page.player.trackAlbum !== page.player.trackTitle
                    text: page.player ? page.player.trackAlbum : ""
                    textFormat: Text.PlainText; elide: Text.ElideRight; maximumLineCount: 1
                    color: Theme.darkForeground
                    font.family: Theme.font; font.pixelSize: 12
                }
            }
            MediaButton {
                id: heart
                anchors { right: parent.right; bottom: parent.bottom }
                visible: page.canLike
                icon: page.spotify.liked ? "󰋑" : "󰋕"
                on: page.spotify.liked === true
                accent: page.accent
                onUsed: page.like()
            }
        }

        // ---- Where in the song ----
        Column {
            width: parent.width
            visible: page.player !== null
            Slider {
                id: seek
                width: parent.width
                can: page.canSeek
                accent: page.accent
                value: page.endless ? 0 : page.position / page.length
                onMoved: v => page.seekTo(v * page.length)
                onWheeled: steps => page.seekTo(page.position + 5 * steps)
            }
            Item {
                width: parent.width; height: 14
                Text {
                    text: page.clock(seek.dragging ? seek.at * page.length : page.position)
                    color: Theme.darkForeground; font.family: Theme.font; font.pixelSize: 11
                }
                Text {
                    anchors.right: parent.right
                    text: !page.endless ? page.clock(page.length) : page.length > 0 ? "live" : ""
                    color: Theme.darkForeground; font.family: Theme.font; font.pixelSize: 11
                }
            }
        }

        // ---- Buttons ----
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: page.player !== null
            spacing: TouchMode.on ? 16 : 12
            MediaButton { anchors.verticalCenter: parent.verticalCenter; icon: "󰒟"; can: page.canShuffle; on: can && page.player.shuffle; accent: page.accent; onUsed: page.shuffle() }
            MediaButton { anchors.verticalCenter: parent.verticalCenter; icon: "󰒮"; can: !!page.player && page.player.canGoPrevious; onUsed: page.previous() }
            MediaButton { icon: page.player && page.player.isPlaying ? "󰏤" : "󰐊"; size: TouchMode.on ? 60 : 46; primary: true; can: page.canPlay; accent: page.accent; onUsed: page.toggle() }
            MediaButton { anchors.verticalCenter: parent.verticalCenter; icon: "󰒭"; can: !!page.player && page.player.canGoNext; onUsed: page.next() }
            MediaButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: page.canLoop && page.player.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
                can: page.canLoop; on: can && page.player.loopState !== MprisLoopState.None
                accent: page.accent; onUsed: page.loop()
            }
        }

        // ---- Volume of this app, not of the computer ----
        Item {
            width: parent.width; height: mute.height
            visible: page.player !== null
            MediaButton { id: mute; size: TouchMode.on ? 44 : 28; icon: sound.muted ? "󰝟" : sound.value < 0.5 ? "󰖀" : "󰕾"; can: sound.can; onUsed: sound.toggleMute() }
            Slider {
                id: loudness
                anchors { left: mute.right; leftMargin: 8; right: percent.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                can: sound.can; live: true
                accent: sound.muted ? Theme.muted : page.accent
                value: sound.value
                onMoved: v => sound.set(v)
                onWheeled: steps => sound.step(steps)
            }
            Text {
                id: percent
                anchors { right: page.about ? opener.left : parent.right; rightMargin: page.about ? 14 : 0; verticalCenter: parent.verticalCenter }
                width: 36; horizontalAlignment: Text.AlignRight
                text: sound.can ? Math.round(sound.value * 100) + "%" : ""
                color: Theme.darkForeground; font.family: Theme.font; font.pixelSize: 11
            }
            ListButton {
                id: opener
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                visible: page.about
                text: page.openerText
                onUsed: page.showLists(!page.lists)
            }
        }
        // What Spotify said, when the lists (which show it too) are closed.
        Text {
            width: parent.width
            visible: page.about && !page.lists && text !== ""
            text: page.spotify.note
            textFormat: Text.PlainText; wrapMode: Text.Wrap
            color: Theme.yellow; font.family: Theme.font; font.pixelSize: 11
        }

        Text {
            width: parent.width
            visible: page.player !== null && sound.group
            text: "This changes all sound of " + Players.name(page.player) + ": its tabs can't be told apart"
            textFormat: Text.PlainText; wrapMode: Text.Wrap
            color: Theme.darkForeground; font.family: Theme.font; font.pixelSize: 11
        }

        // ---- No player ----
        Column {
            width: parent.width
            visible: page.player === null
            spacing: 10
            topPadding: 8
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: page.library ? "󰓇" : "󰝛"; color: Theme.muted; font.family: Theme.font; font.pixelSize: 40 }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                text: page.library ? "Spotify is not open on this computer" : "Nothing is playing"
                color: Theme.foreground; font.family: Theme.font; font.pixelSize: 14; font.bold: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                visible: !page.library
                text: "Music and videos from Spotify, the browser and most players show up here."
                color: Theme.darkForeground; font.family: Theme.font; font.pixelSize: 12
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                ListButton { visible: page.hasSpotifyApp; text: "󰓇  Open Spotify"; onUsed: page.openSpotify() }
                ListButton { text: page.openerText; onUsed: page.showLists(!page.lists) }
            }
        }
        Item { id: below; width: parent.width; height: lower.implicitHeight; visible: page.lists && !page.sideSlot }

        SpotifyPanel {
            id: lower
            parent: page.sideSlot ?? below
            x: page.sideSlot ? 20 : 0; y: page.sideSlot ? 10 : 0
            width: parent.width - 2 * x
            visible: page.lists
            fill: page.sideSlot ? page.sideSlot.height - 2 * y : 0
            spotify: page.spotify
            accent: page.accent
            // What is left of the screen, at least a few rows (then the page scrolls).
            listHeight: Math.max(140, Math.min(TouchMode.on ? 336 : 264, page.room - below.y - 60))
            onTyping: page.host.pin()
            onTyped: page.host.takeKeys()
            onLeave: {
                page.host.hide()
                Qt.callLater(() => {
                    const b = Players.browserWindow()
                    if (b) b.activate()
                })
            }
        }
    }
}

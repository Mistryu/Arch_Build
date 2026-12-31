pragma Singleton

// Media players (MPRIS) for every app here: Players.list, Players.current.
// Used by the media card (apps/Media) and the quick panel's "Playing" box, so
// both always show the same player. The media keys and earbud buttons
// (`media play-pause`, modules/media-keys) use Players.latest.
//
// Which one is current: one that plays, the last started first; else the one
// that played last (its app's name is kept over a restart). While the media
// card or the quick panel is open the player shown is held: pausing it must not
// bring another one under the next press of Space, and another app that starts
// must not take its place. Opened with nothing playing, the first one that
// starts is shown (and then held). A player picked by hand is held as well.
// Only listens to signals, nothing is polled.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland

Singleton {
    id: root

    // playerctld repeats the player used last: never list it.
    readonly property var list: Mpris.players.values.filter(p => p.dbusName !== mirror)
    // The last one that started or stopped comes first. Names on the bus, not objects: a player can go away.
    property var recent: []
    function byName(name) { return list.find(p => p.dbusName === name) }
    // What plays; when nothing does, what played last.
    readonly property var latest: {
        const known = recent.map(byName).filter(p => p)
        return known.find(p => p.isPlaying) ?? list.find(p => p.isPlaying)
            ?? known[0] ?? list.find(p => shortName(p) === remembered) ?? list[0] ?? null
    }
    readonly property var current: byName(held) ?? latest

    // ---- Media keys and earbud buttons: always what plays, whatever a card shows ----
    IpcHandler {
        target: "player"
        function press(key: string): string {
            const p = root.latest
            if (!p) return "none"
            if (key === "play-pause") p.togglePlaying()
            else if (key === "next") p.next()
            else if (key === "previous") p.previous()
            else return "unknown key"
            return "ok"
        }
    }

    // ---- Held while a card shows it ----
    property string held: ""
    property var holders: []                     // the open cards, by name
    function pick(p) { held = p ? p.dbusName : ""; if (!p) grab() }
    function hold(who) { if (!holders.includes(who)) holders = holders.concat(who); grab() }
    function release(who) { holders = holders.filter(w => w !== who); if (!holders.length) held = "" }
    function grab() { if (holders.length && !held && current && current.isPlaying) held = current.dbusName }
    onListChanged: if (held && !list.some(p => p.dbusName === held)) { held = ""; grab() }

    Instantiator {
        model: Mpris.players                    // not `list`: that would make every entry anew
        QtObject {
            required property var modelData
            readonly property string name: modelData ? modelData.dbusName : ""
            readonly property bool playing: modelData ? modelData.isPlaying : false
            onPlayingChanged: if (name && name !== root.mirror) {
                root.recent = [name].concat(root.recent.filter(n => n !== name)).slice(0, 10)
                if (!playing) return
                root.remember(modelData)
                root.grab()
            }

            // Browsers send the new title first and the picture later, or never:
            // until then the address is still that of the video before.
            readonly property string title: modelData ? modelData.trackTitle : ""
            readonly property string art: modelData ? modelData.trackArtUrl : ""
            property string artTitle: ""
            property string lastArt: ""
            property real artAt: 0
            onTitleChanged: Qt.callLater(look)
            onArtChanged: Qt.callLater(look)
            function look() {
                if (art !== lastArt) { lastArt = art; artTitle = title; artAt = Date.now() }
                else if (artTitle === "" || Date.now() - artAt < 700) artTitle = title     // the picture came first
                const old = title !== artTitle && root.isBrowser(modelData)
                if (old === root.staleArt.includes(name)) return
                root.staleArt = old ? root.staleArt.concat(name) : root.staleArt.filter(n => n !== name)
            }
        }
    }
    property var staleArt: []
    property var quieted: []                     // streams the media card muted (apps/Media/Volume.qml)
    function artIsOld(p) { return !!p && staleArt.includes(p.dbusName) }
    readonly property string mirror: "org.mpris.MediaPlayer2.playerctld"

    // ---- The app that played last, for the next start: only its name, "spotify" ----
    property string remembered: ""
    function remember(p) {
        const n = shortName(p)
        if (!n || n === remembered) return
        remembered = n
        Quickshell.execDetached(["sh", "-c", 'umask 077; mkdir -p "$1" && printf "%s\\n" "$2" > "$1/last-player.tmp" && mv -f "$1/last-player.tmp" "$1/last-player"', "sh", state, n])
    }
    readonly property string state: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/arch-build/media"
    FileView {
        path: root.state + "/last-player"
        printErrors: false                       // none yet
        onLoaded: if (!root.remembered) root.remembered = text().trim().slice(0, 60)
    }

    function isSpotify(p) { return !!p && /^org\.mpris\.MediaPlayer2\.spotify(\.|$)/.test(p.dbusName) }
    // Browsers accept a volume and ignore it (measured with Brave).
    function isBrowser(p) { return !!p && /\.(brave|chromium|chrome|vivaldi|opera|msedge|edge|firefox|librewolf|zen)(\.|$)/i.test(p.dbusName) }

    // "brave" of org.mpris.MediaPlayer2.brave.instance123
    function shortName(p) { return p ? p.dbusName.split(".")[3] ?? "" : "" }
    function name(p) { return p ? p.identity || shortName(p) || "Player" : "" }
    // Its .desktop file. By name first: Brave says it is "chromium-browser".
    // byId with "-browser": Brave's file is called brave-browser.
    function entry(p) {
        // The list of apps arrives a moment after the start: asking for its length looks again then.
        if (!p || !DesktopEntries.applications.values.length) return null
        for (const n of [p.identity, shortName(p), p.desktopEntry]) {
            const e = n ? DesktopEntries.byId(n.toLowerCase() + "-browser") ?? DesktopEntries.heuristicLookup(n) : null
            if (e) return e
        }
        return null
    }
    function icon(p) {
        const e = entry(p)
        for (const n of [e ? e.icon : "", p ? p.desktopEntry : "", shortName(p)]) {
            const path = n ? Quickshell.iconPath(n, true) : ""
            if (path) return path
        }
        return ""
    }

    // The app's window; with several (a browser), the one whose title has the song.
    function windowOf(p) {
        if (!p) return null
        const e = entry(p)
        const names = [e ? e.startupClass : "", e ? e.id : "", p.identity, shortName(p), p.desktopEntry]
            .filter(n => n).map(n => n.toLowerCase())
        const mine = ToplevelManager.toplevels.values.filter(w => {
            const id = (w.appId || "").toLowerCase()
            return id && names.some(n => id === n || id.split(/[-.]/).includes(n))
        })
        return mine.find(w => p.trackTitle && (w.title || "").includes(p.trackTitle)) ?? mine[0] ?? null
    }
    function browserWindow() {
        return ToplevelManager.toplevels.values.find(w => /brave|firefox|chrom|vivaldi|librewolf/i.test(w.appId || "")) ?? null
    }
    function canShow(p) { return !!p && (windowOf(p) !== null || p.canRaise) }
    // Spotify may play without a window to be seen (modules/spotify): there and away again.
    function spotifyWindow(what) { Quickshell.execDetached(["uwsm", "app", "--", Quickshell.env("HOME") + "/.local/bin/spotify-window", what]) }
    function showWindow(p) {
        if (isSpotify(p)) { spotifyWindow("toggle"); return }
        const w = windowOf(p)
        if (w) w.activate()
        else if (p && p.canRaise) p.raise()
    }
}

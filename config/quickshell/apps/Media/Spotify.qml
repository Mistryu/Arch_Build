// Spotify's Web API for the media card: what MPRIS can't do (playlists, queue,
// liked songs, devices). ./media-data does the work and runs only while
// `active`; this keeps the answers. Nothing is asked again without a reason:
// the card opened, the song changed, or something was done here.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: sp

    property bool active: false                 // the media page is shown
    property bool wanted: false                 // ... and it is about Spotify
    property string track: ""                   // the URI of the song playing in the Spotify app
    property string view: "playlists"           // playlists | queue | devices

    // none (not connected) | noid (no client ID) | again (login ended) | ready
    property string login: ""
    readonly property bool ready: login === "ready"
    property var playlists: null                // null = not read yet
    property var queue: null
    property var devices: null
    property var songs: null                    // { id, songs, total, more } of one playlist, the newest first
    property var played: ({})                   // playlist -> songs played of it: the order of the list
    property bool counts: true                  // the login may read what was played
    property var shuffle: null                  // the player's; null = not known
    property var player: null                   // { device, playing, context, uri }
    property var liked: null                    // true / false; null = not known
    property string note: ""                    // a problem to show
    property string noteCode: ""
    property var covers: ({})                   // address -> local file
    signal refused(string uri)                  // Premium only: let the app itself open it
    signal connected()

    readonly property var remote: player && player.device && !player.device.here ? player.device : null
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/apps/Media/media-data"

    // ---- The helper ----
    // Each command has a number and waits in `pending` until the helper has
    // confirmed it. What was sent just as the helper ended goes to the next one.
    property var pending: []
    property int count: 0
    property bool up: false
    function send(c) {
        if (!active && !up) return
        const all = Object.assign({ n: ++count }, c)
        pending.push(all)
        if (up) feed.write(JSON.stringify(all) + "\n")
        else feed.running = true
    }
    onActiveChanged: {
        if (active) {
            note = ""; noteCode = ""
            if (up) send({ do: "login" }); else feed.running = true
            return
        }
        flushVolume()
        // Not killed: it first finishes what was chosen (a playlist, a like); the
        // rest it drops, so nothing of that may count as read or asked.
        if (up) send({ do: "quit" })
        asked = ({}); covers = ({}); next = []
        if (songs && !songs.songs) songs = null
    }
    Process {
        id: feed
        command: [sp.script, "live"]
        stdinEnabled: true
        onStarted: {
            sp.up = true
            for (const c of sp.pending) write(JSON.stringify(c) + "\n")
            if (!sp.active) sp.send({ do: "quit" })             // only here to finish something
        }
        onExited: code => {
            sp.up = false
            const left = sp.pending.filter(c => c.do !== "quit" && (sp.active || ["play", "like", "transfer", "volume"].includes(c.do)))
            sp.pending = code === 0 ? left : []
            // An error is not tried over and over.
            if (code === 0) { if (sp.active || left.length) running = true }
            else if (sp.active) { sp.note = "The Spotify helper stopped (media-data)"; sp.noteCode = "error" }
        }
        stdout: SplitParser {
            onRead: line => { let d; try { d = JSON.parse(line) } catch (e) { return } sp.take(d) }
        }
    }
    function take(d) {
        if (d.got !== undefined) pending = pending.filter(c => c.n > d.got)
        else if (d.login !== undefined) {
            const more = d.counts === true && !counts
            counts = d.counts !== false
            if (more && d.login === login) load()
            if (d.login === login) return
            login = d.login                          // "ready" reads the lists (onOnChanged)
            if (!ready) { playlists = queue = devices = songs = player = null; liked = null }
        }
        else if (d.played) played = d.played
        else if (d.playlists) playlists = d.playlists
        else if (d.queue) queue = d.queue
        else if (d.devices) devices = d.devices
        else if (d.songs) {
            if (!songs || songs.id !== d.id) return
            songs = d.from ? Object.assign({}, d, { songs: (songs.songs ?? []).concat(d.songs) }) : d
        }      // not when gone back or on to another
        else if (d.player) { player = d.player; readAt = Date.now() }
        else if (d.liked !== undefined) { if (d.uri === track) liked = d.liked }
        else if (d.art !== undefined) { const c = Object.assign({}, covers); c[d.art] = d.path; covers = c; if (!d.path) delete asked[d.art] }
        else if (d.done) { note = ""; noteCode = ""; soon.restart() }
        else if (d.problem) problem(d)
    }
    function problem(d) {
        if (d.problem === "none" || d.problem === "again") return     // the login state says it
        if (d.for === "play" && d.problem === "premium" && d.uri) { refused(d.uri); return }
        if (d.for === "like") send({ do: "liked", uri: track })      // show what is true
        if (d.for === "songs") {                     // said in the list itself, and only there
            if (songs && songs.id === d.id && !(songs.songs ?? []).length) songs = { id: d.id, songs: [], total: 0, problem: d.text }
            else if (songs && songs.id === d.id) { songs = Object.assign({}, songs, { more: false }); note = d.text; noteCode = d.problem }
            return
        }
        if (d.for === "queue" && !queue) queue = []
        if (d.for === "devices" && !devices) devices = []
        if (d.for === "playlists" && !playlists) playlists = []
        note = d.text; noteCode = d.problem
    }

    // ---- When to read what ----
    property real readAt: 0                          // when the answer came, 0 = none yet
    property string readFor: ""
    readonly property bool on: active && wanted && ready
    function load() {
        if (!on) return
        send({ do: "playlists" })                    // from its cache when that is new
        loadView()
        if (track === readFor && (!track || liked !== null) && Date.now() - readAt < 20000) return     // hovered twice
        now()
    }
    onOnChanged: load()
    onViewChanged: loadView()
    function loadView() {
        if (!on) return
        if (view === "queue") send({ do: "queue" })
        if (view === "devices") send({ do: "devices" })
    }
    function now() {
        readFor = track; readAt = 0
        send({ do: "player" })
        if (track) send({ do: "liked", uri: track })
    }
    onTrackChanged: {
        liked = null
        if (on) soon.restart()
        // Spotify's history holds 50 songs: read it in time, also with the card closed.
        if (track && ++heard >= 25) { heard = 0; counter.running = true }
    }
    property int heard: 0
    Process { id: counter; command: [sp.script, "count"] }
    Timer {                                          // Spotify's servers know a new song a moment later
        id: soon
        interval: 900
        onTriggered: if (sp.on) { sp.now(); sp.loadView() }
    }
    function refresh() {
        note = ""; noteCode = ""
        send({ do: "playlists", force: true }); now(); loadView()
        if (songs) open(songs)
        asked = ({}); round++                        // covers that did not come
    }

    // ---- What the user can do ----
    function open(playlist) { songs = { id: playlist.id, songs: null, total: 0 }; send({ do: "songs", id: playlist.id }) }
    function play(context, at, uris) {
        note = ""
        if (player && context) player = Object.assign({}, player, { context: context })     // shown at once
        send({ do: "play", context: context, at: at || "", uris: uris || [], shuffle: shuffle })
    }
    function like(yes) {
        if (!track || !ready) return
        liked = yes
        send({ do: "like", uri: track, on: yes })
    }
    function transfer(id) { note = ""; send({ do: "transfer", id: id }) }
    // One request after the slider rests, not one per pixel; the last one also
    // when the card closes at once. The device is named: the music may move.
    property var volumeNext: null
    function setVolume(id, percent) { volumeNext = { do: "volume", id: id, to: percent }; volumeWait.restart() }
    function flushVolume() {
        volumeWait.stop()
        if (volumeNext) { send(volumeNext); volumeNext = null; soon.restart() }
    }
    Timer { id: volumeWait; interval: 250; onTriggered: sp.flushVolume() }

    // Covers of the rows on screen, asked for together.
    property var asked: ({})
    property var next: []
    property int round: 0                       // + 1 = rows ask for their cover again
    function wantCover(url) {
        if (!url || asked[url]) return
        asked[url] = true; next.push(url); gather.restart()
    }
    Timer { id: gather; interval: 40; onTriggered: if (sp.next.length) { sp.send({ do: "art", urls: sp.next }); sp.next = [] } }

    // ---- Login: only after a click on "Open Spotify's page" ----
    readonly property alias loggingIn: loginRun.running
    readonly property alias running: feed.running
    function startLogin() { note = ""; if (!loginRun.running) loginRun.running = true }
    function stopLogin() { loginRun.running = false }
    Process {
        id: loginRun
        command: [sp.script, "login"]
        stderr: StdioCollector { id: loginError }
        onExited: code => {
            const text = code === 0 ? "Spotify is connected" : loginError.text.trim().split("\n").pop()
            if (code !== 0) { sp.note = text; sp.noteCode = "login" }     // empty when cancelled here
            if (sp.active) sp.send({ do: "login" })
            else if (text) Quickshell.execDetached(["notify-send", "-a", "Spotify", "Media", text])
            if (code === 0) sp.connected()
        }
    }
}

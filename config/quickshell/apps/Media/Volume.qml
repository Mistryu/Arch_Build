// The volume of one player, wherever it can be changed:
//   Spotify playing on another device: Spotify's Web API;
//   an app that obeys MPRIS (Spotify, mpv): MPRIS;
//   else (browsers ignore MPRIS volumes): its sound stream in Pipewire, which
//   exists only while it makes sound. A browser has one per tab: the one whose
//   name has the title, or the only one while the video plays. If that is not
//   clear (a call in another tab!) all of them change together, keeping their
//   differences, and the card says so (`group`).
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.common

Scope {
    id: vol

    property var player: null
    property var device: null                   // Spotify's device, when it is not this computer
    property bool active: true
    signal deviceVolume(string id, int percent)

    readonly property bool byDevice: device !== null
    readonly property bool byPlayer: !byDevice && !!player && player.volumeSupported && player.canControl && !Players.isBrowser(player)
    readonly property var all: {                // every sound stream of this app
        if (!active || byDevice || byPlayer || !player) return []
        const names = [Players.shortName(player), player.identity].map(n => (n || "").toLowerCase())
        return Pipewire.nodes.values.filter(n => n.isStream && n.type === PwNodeType.AudioOutStream && n.audio
            && [n.name, (n.properties || {})["application.name"], (n.properties || {})["application.process.binary"]]
               .some(x => x && names.includes(String(x).toLowerCase())))
    }
    readonly property var own: {                // the stream of this video, when that is clear
        const title = player ? player.trackTitle : ""
        const named = title.length < 3 ? [] : all.filter(n => String((n.properties || {})["media.name"] ?? "").includes(title))
        return named.length === 1 ? named[0] : all.length === 1 && player.isPlaying ? all[0] : null
    }
    readonly property bool group: own === null && all.length > 0
    readonly property var streams: own ? [own] : all
    readonly property real loudest: streams.reduce((m, s) => Math.max(m, s.audio.volume), 0)
    PwObjectTracker { objects: vol.active ? Pipewire.nodes.values.filter(n => n.isStream && n.type === PwNodeType.AudioOutStream) : [] }

    readonly property bool can: byDevice ? device.can_volume : byPlayer || streams.length > 0
    readonly property real value: byDevice ? (wanted >= 0 ? wanted : (device.volume ?? 0) / 100)
                                : byPlayer ? player.volume : loudest
    readonly property bool muted: can && (streams.length ? streams.every(s => s.audio.muted) : value < 0.005)
    property real before: 0.5                   // for "sound on again"

    function set(v) {
        if (!can || !isFinite(v)) return
        v = Math.max(0, Math.min(1, v))
        if (byDevice) { wanted = v; deviceVolume(device.id, Math.round(v * 100)) }
        else if (byPlayer) player.volume = v
        else {
            if (muted) unmute()
            // Together: 1 % at least, at zero their differences would be lost. Silence = mute.
            const part = group && loudest > 0 ? Math.max(0.01, v) / loudest : 0
            for (const s of streams.slice()) s.audio.volume = part ? Math.min(1, s.audio.volume * part) : v
        }
    }
    function step(by) { set(Math.round((value + by * 0.05) * 20) / 20) }
    function toggleMute() {
        if (!can) return
        if (streams.length && muted) unmute()
        else if (streams.length) {
            const loud = streams.filter(s => !s.audio.muted)
            Players.quieted = loud.map(s => s.id)
            for (const s of loud) s.audio.muted = true
        }
        else if (value >= 0.005) { before = value; set(0) }
        else set(before)
    }
    // Only what was muted here: another tab may be silent on purpose.
    function unmute() {
        const mine = streams.filter(s => Players.quieted.includes(s.id))
        for (const s of mine.length ? mine : streams.slice()) s.audio.muted = false
        Players.quieted = []
    }

    // What was asked of a device is shown until the device itself answers. Only
    // another device ends that at once: each answer of Spotify is a new object.
    property real wanted: -1
    readonly property string deviceId: device ? device.id : ""
    onDeviceIdChanged: wanted = -1
    onWantedChanged: if (wanted >= 0) forget.restart()
    Timer { id: forget; interval: 5000; onTriggered: vol.wanted = -1 }
}

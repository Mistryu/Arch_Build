// Sound: output and input device, volumes, volume per app, apps using the
// microphone / camera / screen, sound card profiles. Everything pavucontrol
// did, so the bar and the quick panel open this page instead (pavucontrol
// stays only as the fallback when Quickshell isn't running).
// Live from Quickshell's Pipewire service (the same data the quick panel and
// the bar show); WirePlumber remembers volumes and devices by itself.
// Profiles come from `pactl` (pipewire-pulse), the camera from `privacy apps`.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs
import qs.apps.Settings

Page {
    id: page

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
    // Apps playing into the current output.
    PwNodeLinkTracker { id: sinkLinks; node: page.sink }
    readonly property var streams: {
        const out = []
        const groups = sinkLinks.linkGroups
        for (let i = 0; i < groups.length; i++) {
            const n = groups[i].source
            if (n && n.audio && !out.includes(n)) out.push(n)
        }
        return out
    }
    // Apps recording: Pipewire streams that read audio (Stream/Input/Audio)
    // or video (Stream/Input/Video: screen sharing, Pipewire cameras). Volume
    // meters (pavucontrol's level bars) mark themselves stream.monitor: skipped.
    readonly property var inStreams: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink)
    function streamsOf(cls) {
        return inStreams.filter(n => n.properties && n.properties["media.class"] === cls
                                     && n.properties["stream.monitor"] !== "true")
    }
    readonly property var recording: streamsOf("Stream/Input/Audio")
    readonly property var screenUsers: streamsOf("Stream/Input/Video")
    // Volumes (and properties) are only readable / writable for tracked nodes.
    PwObjectTracker { objects: [page.sink, page.source].concat(page.outputs).concat(page.inputs).concat(page.streams).concat(page.inStreams) }

    // Camera opened directly (/dev/video*): `privacy apps`, every 3 s while open.
    property string cameraUsers: ""
    Process {
        id: camRead
        command: [Quickshell.env("HOME") + "/.local/bin/privacy", "apps"]
        stdout: StdioCollector { onStreamFinished: page.cameraUsers = text.trim().split("\n").filter(x => x).join(", ") }
    }
    Timer { interval: 3000; repeat: true; running: page.visible; triggeredOnStart: true; onTriggered: camRead.running = true }

    // Sound cards and their profiles (HDMI or analog, headset modes...).
    property var cards: []
    Process {
        id: cardsRead
        command: ["pactl", "-f", "json", "list", "cards"]
        stdout: StdioCollector {
            onStreamFinished: { try { page.cards = JSON.parse(text) } catch (e) { page.cards = [] } }
        }
    }
    Process { id: setProfile; onExited: cardsRead.running = true }
    Component.onCompleted: cardsRead.running = true

    function nodeName(n) {
        if (!n) return ""
        const p = n.properties || {}
        return p["application.name"] || n.description || n.nickname || n.name
    }
    function percent(v) { return Math.round(v * 100) + " %" }

    Section {
        title: "Output"
        live: true
        SliderRow {
            sid: "out-volume"
            readonly property var a: page.sink ? page.sink.audio : null
            label: "Volume"
            hint: page.sink ? page.sink.description : "no output device"
            from: 0; to: 1.5; step: 0.05; format: page.percent
            value: a ? a.volume : 0
            onMoved: v => { if (a) { a.volume = v; a.muted = false } }
        }
        SwitchRow {
            label: "Mute"
            checked: page.sink !== null && page.sink.audio !== null && page.sink.audio.muted
            onToggled: on => { if (page.sink && page.sink.audio) page.sink.audio.muted = on }
        }
        Repeater {
            model: page.outputs
            ActionRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "outputs" : ""
                label: modelData.description || modelData.name
                hint: modelData === page.sink ? "in use" : ""
                button: modelData === page.sink ? "󰄬 Current" : "Use"
                onActivated: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
    }

    Section {
        title: "Input"
        live: true
        SliderRow {
            sid: "in-volume"
            readonly property var a: page.source ? page.source.audio : null
            label: "Microphone volume"
            hint: page.source ? page.source.description : "no microphone"
            from: 0; to: 1.5; step: 0.05; format: page.percent
            value: a ? a.volume : 0
            onMoved: v => { if (a) { a.volume = v; a.muted = false } }
        }
        SwitchRow {
            label: "Mute the microphone"
            checked: page.source !== null && page.source.audio !== null && page.source.audio.muted
            onToggled: on => { if (page.source && page.source.audio) page.source.audio.muted = on }
        }
        Repeater {
            model: page.inputs
            ActionRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "inputs" : ""
                label: modelData.description || modelData.name
                hint: modelData === page.source ? "in use" : ""
                button: modelData === page.source ? "󰄬 Current" : "Use"
                onActivated: Pipewire.preferredDefaultAudioSource = modelData
            }
        }
    }

    Section {
        title: "Apps playing sound"
        live: true
        InfoRow { sid: "streams"; visible: page.streams.length === 0; label: "Nothing is playing"; value: "An app shows up here while it plays" }
        Repeater {
            model: page.streams
            SliderRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "streams" : ""
                label: page.nodeName(modelData)
                hint: modelData.audio.muted ? "muted" : ""
                from: 0; to: 1.5; step: 0.05; format: page.percent
                value: modelData.audio.volume
                onMoved: v => { modelData.audio.volume = v; modelData.audio.muted = false }
            }
        }
    }

    Section {
        title: "Apps using the microphone"
        live: true
        InfoRow { sid: "recording"; visible: page.recording.length === 0; label: "No app is recording"; value: "An app shows up here while it uses a microphone" }
        Repeater {
            model: page.recording
            SliderRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "recording" : ""
                label: "󰍬  " + page.nodeName(modelData)
                hint: modelData.audio && modelData.audio.muted ? "muted (the app hears silence)" : "recording"
                from: 0; to: 1.5; step: 0.05; format: page.percent
                value: modelData.audio ? modelData.audio.volume : 0
                onMoved: v => { if (modelData.audio) { modelData.audio.volume = v; modelData.audio.muted = false } }
            }
        }
        Repeater {
            model: page.recording
            SwitchRow {
                required property var modelData
                label: "Mute " + page.nodeName(modelData)
                checked: !!(modelData.audio && modelData.audio.muted)
                onToggled: on => { if (modelData.audio) modelData.audio.muted = on }
            }
        }
    }

    Section {
        title: "Camera and screen"
        live: true
        note: "Also shown in red in the bar and the quick panel while in use."
        InfoRow { sid: "camera"; label: "󰄀  Camera"; value: page.cameraUsers !== "" ? page.cameraUsers : "not in use" }
        InfoRow {
            label: "󰹑  Screen shared with"
            value: page.screenUsers.length ? page.screenUsers.map(n => page.nodeName(n)).join(", ") : "nobody"
        }
    }

    Section {
        title: "Sound cards"
        live: true
        note: "Profile = how a card is used: e.g. HDMI or analog output, a headset's high-quality playback vs. its microphone mode."
        InfoRow { visible: page.cards.length === 0; label: "No sound card found"; value: "" }
        Repeater {
            model: page.cards
            PickRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "profiles" : ""
                label: (modelData.properties && modelData.properties["device.description"]) || modelData.name
                hint: "Profile"
                boxWidth: 340
                // only profiles that can be used right now (e.g. not HDMI with no screen plugged in)
                options: Object.keys(modelData.profiles || {})
                    .filter(k => modelData.profiles[k].available !== false)
                    .map(k => ({ value: k, text: modelData.profiles[k].description || k }))
                current: modelData.active_profile
                onChosen: v => { setProfile.command = ["pactl", "set-card-profile", modelData.name, v]; setProfile.running = true }
            }
        }
    }

    Section {
        title: "More"
        InfoRow { label: "Keys"; value: "Volume keys ±5 % (up to 150 %)  ·  SHIFT+Mute = next output" }
        InfoRow { label: "Without Quickshell"; value: "the bar's speaker / mic open pavucontrol instead" }
    }
}

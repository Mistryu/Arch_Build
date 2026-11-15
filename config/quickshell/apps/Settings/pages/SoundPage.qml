// Sound: output and input device, volumes, volume per app. Live from
// Quickshell's Pipewire service (the same data the quick panel and the bar
// show); WirePlumber remembers volumes and the chosen devices by itself.
import QtQuick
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
    // Volumes are only readable / writable for nodes that are tracked.
    PwObjectTracker { objects: [page.sink, page.source].concat(page.outputs).concat(page.inputs).concat(page.streams) }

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
        title: "More"
        ActionRow { label: "Mixer"; hint: "pavucontrol: profiles (HDMI, headset modes), recording apps, levels"; button: "Open"; onActivated: Ctl.app(["pavucontrol"]) }
        InfoRow { label: "Keys"; value: "Volume keys ±5 % (up to 150 %)  ·  SHIFT+Mute = next output" }
    }
}

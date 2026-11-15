// WallpaperFx: the effect shown while the wallpaper changes.
//
// hyprpaper stays the wallpaper; it can only switch images at once. So for
// the length of a change this draws on a layer just ABOVE hyprpaper and below
// every window (layer "bottom"):
//   1. load the old and the new image (state "loading");
//   2. fade in showing the OLD image: nothing seems to happen (130 ms);
//   3. the screen is covered (state "covered"): `wallpaper set` now switches
//      hyprpaper underneath, unseen, and calls `swapped`;
//   4. meanwhile the shader (transition.frag) lets the new image spread over
//      the old one; it ends showing the NEW image, like hyprpaper below;
//   5. fade out and free the images.
// If the shader is missing (no qsb) the same steps run with a plain
// cross-fade. If an image doesn't load in 2.5 s it gives up, and `wallpaper
// set` switches without an effect: the wallpaper must change either way.
//
// Called only by modules/wallpaper/wallpaper (`wallpaper set`):
//   qs ipc call wallpaperfx play <old image> <new image>   -> "ok"
//   qs ipc call wallpaperfx state      idle | loading | covered | leaving
//   qs ipc call wallpaperfx swapped    hyprpaper shows the new image now
// The idea comes from pocket-dots (see modules/wallpaper/README.md).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: fx

    // ---- Tuning ----
    readonly property int spreadMs: 1800   // the spreading itself
    readonly property int fadeMs: 130      // fading the layer in and out
    readonly property real cellPx: 4       // size of the square cells
    readonly property real glow: 0.9       // strength of the accent light

    // ---- One change ----
    property string oldPath: ""
    property string newPath: ""
    // idle -> loading -> running -> (waiting: animation done, hyprpaper not yet) -> leaving -> idle
    property string phase: "idle"
    property real clock: 0          // 0 = old image, 1 = new image (the shader's t)
    property real cover: 0          // opacity of the layer
    property bool swapped: false    // hyprpaper already shows the new image
    property real seed: 0
    property color ember: Theme.accent   // captured at start: must not change halfway
    property int loadedScreens: 0
    property string lastRun: ""     // what the last change did, for `status`

    // The compiled shader ("" until known, or when it can't be compiled).
    property string shaderFile: ""
    property bool shaderBroken: false
    readonly property bool useShader: shaderFile !== "" && !shaderBroken

    function play(oldImg, newImg) {
        reset()
        oldPath = oldImg; newPath = newImg
        loadedScreens = 0; swapped = false
        phase = "loading"
        watchdog.restart()
    }
    // A screen has both images decoded; start when every screen has.
    function screenLoaded() {
        if (phase !== "loading") return
        loadedScreens++
        if (loadedScreens < Quickshell.screens.length) return
        watchdog.stop()
        ember = Theme.accent
        seed = Math.random() * 100
        phase = "running"
        fadeIn.restart()
        spread.restart()
    }
    // Leave only when the animation is over AND hyprpaper shows the new image.
    function maybeLeave() {
        if (spread.running || phase === "idle" || phase === "loading") return
        if (!swapped) { phase = "waiting"; watchdog.restart(); return }
        watchdog.stop()
        phase = "leaving"
        fadeOut.restart()
    }
    function reset() {
        fadeIn.stop(); spread.stop(); fadeOut.stop(); watchdog.stop(); settle.stop()
        phase = "idle"; cover = 0; clock = 0
        oldPath = ""; newPath = ""
    }

    NumberAnimation { id: fadeIn; target: fx; property: "cover"; from: 0; to: 1
                      duration: fx.fadeMs; easing.type: Easing.OutQuad }
    // Linear: the shader does its own easing.
    NumberAnimation { id: spread; target: fx; property: "clock"; from: 0; to: 1
                      duration: fx.spreadMs
                      onFinished: { fx.lastRun = (fx.useShader ? "shader" : "cross-fade") + ", " + frames.count + " frames"; fx.maybeLeave() } }
    NumberAnimation { id: fadeOut; target: fx; property: "cover"; from: 1; to: 0
                      duration: fx.fadeMs; easing.type: Easing.OutQuad
                      onFinished: fx.reset() }
    // Counts the frames really drawn, to check the effect without looking.
    FrameAnimation {
        id: frames
        property int count: 0
        running: spread.running
        onRunningChanged: if (running) count = 0
        onTriggered: count++
    }

    // hyprpaper said "done"; give it a moment to really draw before uncovering.
    Timer { id: settle; interval: 120; onTriggered: { fx.swapped = true; fx.maybeLeave() } }
    // Never stay stuck on top: images that don't load, a `swapped` that never comes.
    Timer { id: watchdog; interval: 2500; onTriggered: fx.reset() }

    // Ask the wallpaper script for the compiled shader (it compiles when needed).
    Process {
        id: shaderProc
        running: true
        command: [Quickshell.env("HOME") + "/.local/bin/wallpaper", "shader"]
        stdout: StdioCollector { onStreamFinished: fx.shaderFile = text.trim() }
    }

    IpcHandler {
        target: "wallpaperfx"
        function play(oldImage: string, newImage: string): string { fx.play(oldImage, newImage); return "ok" }
        function state(): string {
            if (fx.phase === "running") return fx.cover >= 1 ? "covered" : "loading"
            if (fx.phase === "waiting") return "covered"
            return fx.phase
        }
        function swapped(): void { if (fx.phase !== "idle") settle.restart() }
        function stop(): void { fx.reset() }
        function status(): string {
            return "phase: " + fx.phase + " | shader: " + (fx.useShader ? fx.shaderFile : "none (cross-fade)")
                 + " | last: " + (fx.lastRun || "-")
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: fx.phase !== "idle"
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}                      // clicks go through to the desktop
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "quickshell-wallpaperfx"

            readonly property bool loaded: oldImg.status === Image.Ready && newImg.status === Image.Ready
            onLoadedChanged: if (loaded) fx.screenLoaded()
            // An image that can't be read: give up now, `wallpaper set` switches plainly.
            readonly property bool failed: oldImg.status === Image.Error || newImg.status === Image.Error
            onFailedChanged: if (failed) fx.reset()

            // Decoded at screen size, not at file size (an 8K image would
            // take a lot of memory for nothing). Not shown themselves: the
            // shader (or the cross-fade below) draws them.
            Image {
                id: oldImg
                visible: false; asynchronous: true; cache: false
                source: fx.oldPath ? "file://" + fx.oldPath : ""
                sourceSize: Qt.size(win.width, win.height)
                fillMode: Image.PreserveAspectCrop
            }
            Image {
                id: newImg
                visible: false; asynchronous: true; cache: false
                source: fx.newPath ? "file://" + fx.newPath : ""
                sourceSize: Qt.size(win.width, win.height)
                fillMode: Image.PreserveAspectCrop
            }

            // hyprpaper's "cover": the image fills the screen, centred, the
            // overflow is cut. Returns that cut as x, y, width, height (0..1).
            function coverCrop(img) {
                const iw = Math.max(img.implicitWidth, 1), ih = Math.max(img.implicitHeight, 1)
                const s = Math.max(win.width / iw, win.height / ih)
                const w = win.width / (iw * s), h = win.height / (ih * s)
                return Qt.vector4d((1 - w) / 2, (1 - h) / 2, w, h)
            }

            ShaderEffect {
                id: shader
                anchors.fill: parent
                visible: fx.useShader && win.loaded
                opacity: fx.cover
                // Names match the uniforms in transition.frag.
                property var oldImage: oldImg
                property var newImage: newImg
                property real t: fx.clock
                property real seed: fx.seed
                property real cell: fx.cellPx
                property real glow: fx.glow
                property size screenSize: Qt.size(win.width, win.height)
                property vector4d oldCrop: win.coverCrop(oldImg)
                property vector4d newCrop: win.coverCrop(newImg)
                property color ember: fx.ember
                fragmentShader: fx.shaderFile ? "file://" + fx.shaderFile : ""
                onStatusChanged: if (status === ShaderEffect.Error) {
                    console.warn("WallpaperFx: shader unusable, using a cross-fade:", log)
                    fx.shaderBroken = true
                }
            }

            // Without the shader: the old image, the new one fading in over it.
            Loader {
                anchors.fill: parent
                active: !fx.useShader && win.loaded
                opacity: fx.cover
                sourceComponent: Item {
                    Image { anchors.fill: parent; source: oldImg.source; sourceSize: oldImg.sourceSize
                            fillMode: Image.PreserveAspectCrop; cache: false }
                    Image { anchors.fill: parent; source: newImg.source; sourceSize: newImg.sourceSize
                            fillMode: Image.PreserveAspectCrop; cache: false
                            opacity: fx.clock * fx.clock * (3 - 2 * fx.clock) }
                }
            }
        }
    }
}

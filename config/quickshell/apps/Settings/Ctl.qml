pragma Singleton

// Runs commands for the settings app:
//   exec(cmd, cb)        run any command, then cb(stdout, exitCode, stderr).
//                        The callback is dropped when the page that asked has
//                        been closed meanwhile (its rows no longer exist).
//   change(changes, cb)  the Apply button: `settingsctl change '{key: value}'`
//                        (null = back to the repo's default), all keys at once
//   keep() / revert()    answer to "keep these settings?" (confirmLeft > 0):
//                        settingsctl tried a risky change and goes back by
//                        itself unless `keep` comes in time
//   leave(cmd)           close the window (asking about unapplied changes
//                        first), then start something
// settingsctl (modules/settings) is the only thing that saves settings; the
// app never writes a config file itself.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: ctl

    readonly property string home: Quickshell.env("HOME")
    readonly property string bin: home + "/.local/bin/"
    readonly property string settingsctl: bin + "settingsctl"

    // One line for the window's status bar (errors from settingsctl, "saved"...).
    property string message: ""
    property bool failed: false
    function say(text, isError) { message = text; failed = !!isError; clear.restart() }
    Timer { id: clear; interval: 6000; onTriggered: ctl.message = "" }

    // ---- exec: a Process made on demand, removed when it has finished ----
    Component {
        id: runner
        Process {
            id: p
            property var cb: null
            property int parts: 0            // exit + both output streams must be in
            property int code: 0
            function part() { if (++parts === 3) { if (cb) cb(so.text, code, se.text); p.destroy() } }
            stdout: StdioCollector { id: so; onStreamFinished: p.part() }
            stderr: StdioCollector { id: se; onStreamFinished: p.part() }
            onExited: c => { code = c; part() }
        }
    }
    function exec(cmd, cb, always) {
        const owner = Nav.page
        const guarded = !cb ? null : (always ? cb : (out, code, err) => { if (Nav.page === owner) cb(out, code, err) })
        const p = runner.createObject(ctl, { command: cmd, cb: guarded })
        p.running = true
    }
    // A command that opens a window of its own (polkit's password prompt, a
    // preview): this app is a layer above all windows and would cover it, so
    // it steps aside (Settings.qml hides while `hidden`) until the command ends.
    property bool hidden: false
    function prompt(cmd, cb) {
        hidden = true
        const owner = Nav.page
        exec(cmd, (out, code, err) => {
            hidden = false
            if (code !== 0) say(err.trim().split("\n").pop() || "Cancelled", true)
            if (cb && Nav.page === owner) cb(code === 0, out)
        }, true)
    }
    // Start something and forget it (apps, terminals).
    function launch(cmd) { Quickshell.execDetached(cmd) }
    function app(cmd) { Quickshell.execDetached(["uwsm", "app", "--"].concat(cmd)) }
    // A command the user should watch (sudo prompts, long output): in kitty.
    function terminal(cmd, hold) {
        Quickshell.execDetached(["uwsm", "app", "--", "kitty"].concat(hold ? ["--hold"] : []).concat(["-e"]).concat(cmd))
    }
    function edit(file) { terminal(["nvim", file]) }

    // ---- settingsctl calls that change the store: one at a time, in order ----
    property var queue: []
    property bool busy: false

    function call(args, cb) {
        queue.push({ cmd: [settingsctl].concat(args), cb: cb || null, owner: Nav.page })
        next()
    }
    // Apply several keys at once. cb(ok). Risky keys start the countdown.
    function change(changes, cb) {
        call(["change", JSON.stringify(changes)], (ok, out) => {
            if (ok) {
                let r = {}
                try { r = JSON.parse(out) } catch (e) {}
                if (r.confirm > 0) startConfirm(r.confirm, r.keys || [])
            }
            if (cb) cb(ok)
        })
    }

    // ---- "Keep these settings?" ----
    property int confirmLeft: 0          // seconds until settingsctl's timer goes back
    property var confirmKeys: []         // the keys on trial
    signal settled(bool kept)            // answered or timed out: pages re-read their values
    function startConfirm(seconds, keys) { confirmKeys = keys; confirmLeft = seconds }
    function keep() {
        if (confirmLeft <= 0) return
        confirmLeft = 0
        exec([settingsctl, "keep"], (out, code, err) => {
            say(code === 0 ? "Settings kept" : (err.trim().split("\n").pop() || "Could not save"), code !== 0)
            settled(code === 0)
        }, true)
    }
    function revert() {
        if (confirmLeft <= 0) return
        confirmLeft = 0
        exec([settingsctl, "revert"], () => { say("Back to the previous settings"); settled(false) }, true)
    }
    // The window was (re)opened: is a trial still running?
    function checkPending() {
        exec([settingsctl, "pending"], out => {
            try {
                const p = JSON.parse(out)
                if (p.left > 0 && confirmLeft === 0) startConfirm(p.left, p.keys)
            } catch (e) {}
        }, true)
    }
    Timer {
        interval: 1000; repeat: true
        running: ctl.confirmLeft > 0
        onTriggered: {
            if (--ctl.confirmLeft > 0) return
            // settingsctl's own timer goes back now; give its reload a moment.
            ctl.say("Not confirmed: back to the previous settings")
            late.restart()
        }
    }
    Timer { id: late; interval: 1500; onTriggered: ctl.settled(false) }

    // Close the settings window, then run `cmd` (a picker, another app).
    signal leaveRequested(var cmd)
    function leave(cmd) { leaveRequested(cmd) }

    function next() {
        if (busy || !queue.length) return
        busy = true
        const job = queue.shift()
        exec(job.cmd, (out, code, err) => {
            busy = false
            if (code !== 0) say(err.trim().split("\n").pop() || "settingsctl failed", true)
            if (job.cb && Nav.page === job.owner) job.cb(code === 0, out)
            next()
        }, true)
    }
}

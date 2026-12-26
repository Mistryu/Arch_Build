// A calculation answered by qalc (libqalculate): for the launcher's "=" and
// the calculator. ask(text) while typing; the answer comes a moment later:
//     Qalc { id: qalc }    onTextChanged: qalc.ask(text)    text: qalc.result
// A newer question stops the older one; stop() when the window closes.
// Two barriers, because qalc can also run programs and read files: only known
// functions pass (read and safe in qalc.js), and qalc runs in a closed box
// without files and network, for 2 seconds at most (box in qalc.js).
// Nothing is downloaded: the exchange rates are the ones on this computer.
import QtQuick
import Quickshell
import Quickshell.Io
import "qalc.js" as Sum

Scope {
    id: q

    property int digits: 10

    property string asked: ""
    property string answered: ""                  // the text that all of the below is about
    property string result: ""                    // "" = none
    property string problem: ""
    property string note: ""
    property string reading: ""                   // how qalc read it
    property bool about: false                    // rounded
    property bool incomplete: false               // still being typed
    property string again: ""                     // what to go on with: the number, or the sum in brackets
    readonly property bool waiting: asked !== answered

    property var sum: ({})
    property bool dirty: false                    // asked again while qalc was busy

    function ask(text) {
        if (text === asked) return
        asked = text
        sum = Sum.read(text)
        dirty = true
        halt()
        if (sum.expr) { soon.restart(); return }
        soon.stop()
        dirty = false
        answer({ problem: sum.problem ?? "", incomplete: !!sum.incomplete })
    }
    function stop() { soon.stop(); dirty = false; halt(); asked = ""; sum = {}; answer({ incomplete: true }) }
    function halt() { for (const r of [brief, full, one]) r.running = false }
    function answer(a) {
        result = a.result ?? ""; problem = a.problem ?? ""; note = a.note ?? ""; reading = a.reading ?? ""
        about = !!a.about; again = a.again ?? ""; incomplete = !!a.incomplete
        answered = asked
    }

    Timer { id: soon; interval: 60; onTriggered: q.start() }
    function start() {
        if (!dirty || soon.running || [brief, full, one].some(r => r.busy)) return     // the last one to end calls again
        if ([brief, full, one].some(r => r.running)) { soon.restart(); return }
        dirty = false
        brief.ask(["-t", "--", sum.expr])
        full.ask(["--", sum.expr])
        if (sum.unit) one.ask(["-t", "--", "1 " + sum.unit + " to -" + sum.unit])
    }
    function ended() {
        if (dirty) { start(); return }
        if (!waiting || [brief, full, one].some(r => r.busy)) return
        const r = Sum.result(brief.out)
        const a = Sum.explain(full.out)
        if (brief.code === 127 || brief.code === 126) a.problem = "Not without bubblewrap: the package is missing"
        else if (brief.code > 1) a.problem = "Takes too long to work out"
        else if (brief.out === "") a.problem = "qalc or its closed box (bubblewrap) does not start"
        else if (!a.problem && (brief.code !== 0 || !Sum.solved(r))) a.problem = "No number comes out of this"
        if (a.problem) { answer({ problem: a.problem }); return }
        a.result = r
        a.again = Sum.again(sum, r, a.about)
        a.note = sum.note || a.note
        if (sum.unit && !Sum.inUnit(r, Sum.result(one.out))) a.note = "The units do not fit: not turned into " + sum.asked
        if (Sum.same(a.reading, asked)) a.reading = ""
        answer(a)
    }

    // --defaults: the same answers whatever ~/.config/qalculate says. limimpl:
    // an unknown word is an error, not a product of one-letter units.
    component Run: Process {
        id: run
        property string out: ""
        property int code: 0
        property bool busy: false                 // until both its end and its text are here
        property bool read: false
        property bool gone: false
        function ask(args) {
            out = ""; code = 0; read = false; gone = false; busy = true
            command = Sum.box(Quickshell.env("HOME"), Quickshell.env("XDG_DATA_HOME")).concat(["--defaults", "-s", "limimpl on", "-s", "upxrates 0", "-s", "curconv off", "-s", "precision " + q.digits, "-s", "exp " + (q.digits > 10 ? q.digits : -1)], args)
            running = true
        }
        function check() { if (read && gone) { busy = false; q.ended() } }
        stdout: StdioCollector { onStreamFinished: { run.out = text; run.read = true; run.check() } }
        onExited: code => { run.code = code; run.gone = true; run.check() }
    }
    Run { id: brief }
    Run { id: full }
    Run { id: one }
    Component.onDestruction: halt()
}

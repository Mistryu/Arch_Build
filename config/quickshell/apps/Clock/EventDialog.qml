// "New event": a small form over the calendar app. Tab / Shift+Tab (↓ ↑)
// move between the fields, Enter saves, Esc cancels. Leave "From" empty for
// an all-day event. The event becomes one .ics file in
// ~/.local/share/calendars/local/ (written by calendar-data, never by QML).
import QtQuick
import qs

Rectangle {
    id: dialog

    property bool shown: false
    property var store: null
    property string problem: ""
    signal closed()

    readonly property var fields: [titleIn, dayIn, startIn, endIn, placeIn]

    function openFor(dayKey) {
        titleIn.text = ""; startIn.text = ""; endIn.text = ""; placeIn.text = ""
        dayIn.text = dayKey
        problem = ""
        shown = true
        titleIn.grab()
    }
    function cancel() { shown = false; closed() }
    function focusNext(d) {
        let i = fields.findIndex(f => f.editing)
        i = (i + d + fields.length) % fields.length
        fields[i].grab()
    }
    // "9" -> "09:00", "930" / "9:30" -> "09:30"; "" stays ""; anything else -> null
    function clock(t) {
        t = t.trim()
        if (t === "") return ""
        const m = t.match(/^(\d{1,2})(?:[:.]?(\d{2}))?$/)
        if (!m || +m[1] > 23 || +(m[2] || 0) > 59) return null
        return (m[1].length < 2 ? "0" : "") + m[1] + ":" + (m[2] || "00")
    }
    function submit() {
        const start = clock(startIn.text), end = clock(endIn.text)
        if (titleIn.text.trim() === "") { problem = "Give the event a title"; return }
        if (!/^\d{4}-\d{2}-\d{2}$/.test(dayIn.text.trim())) { problem = "Day: YYYY-MM-DD, e.g. 2026-11-15"; return }
        if (start === null || end === null) { problem = "Time: HH:MM, e.g. 9:30 or 14"; return }
        if (start === "" && end !== "") { problem = "An end needs a start (or leave both empty: all day)"; return }
        problem = ""
        store.add(dayIn.text.trim(), start, end, titleIn.text.trim(), placeIn.text.trim())
    }
    // calendar-data answers through the store: close on success, show its error otherwise.
    Connections {
        target: dialog.store
        enabled: dialog.shown
        function onSaved() { dialog.shown = false; dialog.closed() }
        function onErrorChanged() { if (dialog.store.error !== "") dialog.problem = dialog.store.error }
    }

    visible: shown
    anchors.fill: parent
    color: "#aa000000"
    MouseArea { anchors.fill: parent; onClicked: dialog.cancel() }

    // One labelled input line.
    component Field: Item {
        property alias text: input.text
        property alias input: input
        readonly property bool editing: input.activeFocus
        property string label: ""
        property string hint: ""
        function grab() { input.forceActiveFocus() }
        width: parent.width; height: 34
        Text {
            width: 70
            anchors.verticalCenter: parent.verticalCenter
            text: parent.label
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 13
        }
        Rectangle {
            x: 78; width: parent.width - 78; height: parent.height
            color: Theme.lighterBackground
            border.width: input.activeFocus ? 2 : 1
            border.color: input.activeFocus ? Theme.accent : Theme.border
            Text {
                anchors { fill: parent; leftMargin: 10 }
                verticalAlignment: Text.AlignVCenter
                visible: input.text === ""
                text: parent.parent.hint
                color: Theme.muted
                font.family: Theme.font; font.pixelSize: 13
            }
            TextInput {
                id: input
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                maximumLength: 200
                color: Theme.foreground
                selectionColor: Theme.selection
                font.family: Theme.font; font.pixelSize: 13
                Keys.onReturnPressed: dialog.submit()
                Keys.onEnterPressed: dialog.submit()
                Keys.onEscapePressed: dialog.cancel()
                Keys.onTabPressed: dialog.focusNext(1)
                Keys.onBacktabPressed: dialog.focusNext(-1)
                Keys.onDownPressed: dialog.focusNext(1)
                Keys.onUpPressed: dialog.focusNext(-1)
            }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 460; height: form.height + 40
        color: Theme.background
        border.width: 2; border.color: Theme.accent
        MouseArea { anchors.fill: parent }           // clicks inside don't cancel

        Column {
            id: form
            x: 20; y: 20
            width: parent.width - 40
            spacing: 10
            Text {
                text: "New event"
                color: Theme.foreground
                font.family: Theme.font; font.pixelSize: 18; font.bold: true
            }
            Field { id: titleIn; label: "Title" }
            Field { id: dayIn; label: "Day"; hint: "YYYY-MM-DD" }
            Field { id: startIn; label: "From"; hint: "HH:MM   (empty = all day)" }
            Field { id: endIn; label: "To"; hint: "HH:MM   (empty = one hour)" }
            Field { id: placeIn; label: "Place"; hint: "optional" }
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: dialog.problem !== "" ? dialog.problem
                    : "Tab  next field     Enter  save     Esc  cancel\nSaved in calendars/local/ (one .ics file per event)"
                color: dialog.problem !== "" ? Theme.red : Theme.muted
                font.family: Theme.font; font.pixelSize: 12
            }
        }
    }
}

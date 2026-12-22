// Settings: every adjustable setting of the desktop in one window (the "main
// menu"; KDE's System Settings is the model). Left: search + categories;
// right: the chosen page (pages/<Name>Page.qml, listed in Catalog.qml).
//
// Open / close: SUPER+CTRL+S, the gear in the quick panel, "Settings" in the
// launcher, or `qs ipc call settings toggle` (`... page <id>` opens one page,
// e.g. `qs ipc call settings page display`).
//
// Keys: j / k (↓ ↑, Tab) move; l / Enter go into the page; h (←) goes back to
// the categories; on a row h / l change the value, Enter / Space switch or
// open it; / search; g / G first / last; r reload the page; Esc / q close.
//
// Changes wait for Apply, like in KDE's System Settings: a changed row gets
// a yellow bar, the buttons at the bottom right apply or cancel them.
//   a  or CTRL+S   Apply            c  or CTRL+Z   Cancel all changes
//   u              cancel the change of this row; on an unchanged row:
//                  back to the repo's default (U: the whole page)
// Leaving a page or closing with unapplied changes asks first. Changes that
// can lock you out (screens, keyboard layout, pointer) are tried: "Keep?"
// with a countdown, going back by itself (Ctl.qml, settingsctl).
//
// Nothing is saved here: Apply goes through `settingsctl` (modules/settings),
// which keeps the choices outside the repo and applies them live. Fallback
// without Quickshell: `settingsctl` in a terminal, the config files, the
// existing scripts and keys (modules/settings/README.md).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: app

    property bool open: false
    property int pageIdx: 0
    property string zone: "side"            // "side" (categories) | "page" | "search"
    property string query: ""
    property int hit: 0                      // selected search result
    property string wantSid: ""              // row to focus once the page has loaded
    readonly property var pageInfo: Catalog.pages[pageIdx]
    readonly property var hits: Catalog.search(query)

    readonly property var page: loader.item
    readonly property bool dirty: page !== null && page.dirty

    function show() { if (!open) { open = true; Ctl.checkPending() } }
    function hide() { guard(reallyHide) }
    function reallyHide() {
        open = false
        zone = "side"
        query = ""
        Nav.current = null
    }
    function selectPage(i) {
        if (i < 0 || i >= Catalog.pages.length || i === pageIdx) return
        guard(() => {
            Nav.current = null
            pageIdx = i
            side.positionViewAtIndex(i, ListView.Contain)
        })
    }

    // ---- Unapplied changes: ask before leaving the page ----
    property var afterGuard: null            // what to do once the question is answered
    property var afterConfirm: null          // ... and once "keep?" is answered too
    function guard(fn) {
        if (Ctl.confirmLeft > 0) return                  // "keep?" is open: answer that first
        if (!dirty) { fn(); return }
        afterGuard = fn
        unsaved.visible = true
    }
    function answerGuard(id) {
        unsaved.visible = false
        const fn = afterGuard
        afterGuard = null
        if (id === "discard") { page.discard(); if (fn) fn() }
        else if (id === "apply") applyPage(fn)
    }
    // Apply; `then` runs when everything is settled (after "keep?" if one comes up).
    function applyPage(then) {
        if (!page) return
        page.apply(ok => {
            if (!ok) return                              // the error is in the status bar; stay here
            if (Ctl.confirmLeft > 0) afterConfirm = then || null
            else if (then) then()
        })
    }
    function cancelChanges() { if (page && !page.busy) page.discard() }
    Connections {
        target: Ctl
        function onSettled() {
            const fn = app.afterConfirm
            app.afterConfirm = null
            if (fn) fn()
        }
        function onLeaveRequested(cmd) { app.guard(() => { app.reallyHide(); Ctl.launch(cmd) }) }
    }
    // Names for the keys on trial, for the "keep?" question.
    function confirmText() {
        const names = []
        const add = n => { if (names.indexOf(n) < 0) names.push(n) }
        for (const k of Ctl.confirmKeys) {
            if (k.startsWith("monitor.")) add("screen layout")
            else if (k.startsWith("hypr.input.kb_")) add("keyboard layouts")
            else add("pointer")
        }
        return "Changed: " + names.join(", ") + ".\nIf something is wrong (no picture, wrong letters, a pointer you can't use), "
             + "do nothing: the previous settings come back by themselves."
    }
    // Go into the page: the first row (or the one a search result named).
    function enterPage() {
        zone = "page"
        if (!Nav.current) Nav.first()
    }
    function openPage(id, sid) {
        const i = Catalog.pageIndex(id)
        if (i < 0) return false
        show()
        const go = () => {
            query = ""
            searchInput.text = ""
            wantSid = sid || ""
            if (i !== pageIdx) { Nav.current = null; pageIdx = i; side.positionViewAtIndex(i, ListView.Contain) }
            zone = "page"
            card.forceActiveFocus()
            jump.restart()
        }
        if (i === pageIdx) go(); else guard(go)        // the same page: nothing is left behind
        return true
    }
    // The page (and rows made from its data) may still be loading: try a few times.
    Timer {
        id: jump
        interval: 120
        property int tries: 0
        onRunningChanged: if (running && tries === 0) tries = 12
        onTriggered: {
            const ready = loader.item && loader.item.loaded
            if (ready && (app.wantSid === "" ? Nav.first() : Nav.find(app.wantSid))) { tries = 0; app.wantSid = ""; return }
            if (--tries > 0) restart()
            else { app.wantSid = ""; if (ready) Nav.first() }
        }
    }
    function startSearch() {
        zone = "search"
        hit = 0
        searchInput.forceActiveFocus()
        searchInput.selectAll()
    }
    function endSearch() {
        query = ""
        searchInput.text = ""
        zone = "side"
        card.forceActiveFocus()
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { if (app.open) app.hide(); else app.show() }
        function open(): void { app.show() }
        function close(): void { app.hide() }
        // Open one page: `qs ipc call settings page display` (ids: Catalog.qml).
        function page(name: string): string { return app.openPage(name, "") ? "ok" : "no such page: " + name }
        // Open the page of the first search result and focus its row.
        function find(text: string): string {
            const h = Catalog.search(text)
            if (!h.length) return "nothing found"
            app.openPage(h[0].page, h[0].sid)
            return h[0].pageTitle + " > " + h[0].name
        }
        // For checking without a screen: what is shown and focused.
        function status(): string {
            return JSON.stringify({ open: app.open, page: app.pageInfo.id, zone: app.zone,
                                    rows: Nav.ordered().length,
                                    focus: Nav.current ? (Nav.current.label || Nav.current.sid || "") : "",
                                    pending: app.page ? Object.keys(app.page.pend).length + app.page.ownCount : 0,
                                    asking: unsaved.visible ? "unsaved" : Ctl.confirmLeft > 0 ? "keep" : "",
                                    confirmLeft: Ctl.confirmLeft,
                                    message: Ctl.message })
        }
        // Press a key as if typed (testing): j k h l g G u U a c y r enter space esc slash, C-s, C-z.
        function press(key: string): void { app.pressNamed(key) }
        // The staged changes of the open page (testing): {"id": value}.
        function pending(): string { return app.page ? JSON.stringify(app.page.pend) : "{}" }
        // The rows of the open page, top to bottom (testing): "y  height  label".
        function rows(): string {
            return Nav.ordered().map(r => Math.round(r.mapToItem(app.page.contentItem, 0, 0).y) + "  " + r.height + "  "
                                          + (r.pending ? "* " : "") + (r.label || r.sid)).join("\n")
        }
    }
    function pressNamed(name) {
        const named = { enter: Qt.Key_Return, space: Qt.Key_Space, esc: Qt.Key_Escape, slash: Qt.Key_Slash,
                        tab: Qt.Key_Tab, up: Qt.Key_Up, down: Qt.Key_Down, left: Qt.Key_Left, right: Qt.Key_Right }
        let key = named[name], mods = 0
        if (name.startsWith("C-") && name.length === 3) { mods = Qt.ControlModifier; name = name[2] }
        if (key === undefined && name.length === 1) {
            key = Qt.Key_A + name.toLowerCase().charCodeAt(0) - 97
            if (name !== name.toLowerCase()) mods = Qt.ShiftModifier
        }
        if (key !== undefined) handleKey(key, mods, name)
    }

    // ---- Keys (when no text field is being typed in) --------------------------------
    function handleKey(key, mods, text) {
        // A question is open: it gets every key.
        if (Ctl.confirmLeft > 0) return keepAsk.key(key, text)
        if (unsaved.visible) return unsaved.key(key, text)
        const row = Nav.current
        if (zone === "page" && row && row.keyHandler && row.keyHandler(key, mods, text)) return true
        const shift = mods & Qt.ShiftModifier
        if (mods & Qt.ControlModifier) {
            if (key === Qt.Key_S) { applyPage(null); return true }
            if (key === Qt.Key_Z) { cancelChanges(); return true }
            return false
        }
        switch (key) {
        case Qt.Key_Escape: case Qt.Key_Q: hide(); return true
        case Qt.Key_Slash: startSearch(); return true
        case Qt.Key_A: applyPage(null); return true
        case Qt.Key_C: cancelChanges(); return true
        }
        if (zone !== "page") {
            switch (key) {
            case Qt.Key_J: case Qt.Key_Down: case Qt.Key_Tab: selectPage(pageIdx + 1); return true
            case Qt.Key_K: case Qt.Key_Up: case Qt.Key_Backtab: selectPage(pageIdx - 1); return true
            case Qt.Key_G: selectPage(shift ? Catalog.pages.length - 1 : 0); return true
            case Qt.Key_L: case Qt.Key_Right: case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                enterPage(); return true
            }
            return false
        }
        const page = loader.item
        switch (key) {
        case Qt.Key_J: case Qt.Key_Down: case Qt.Key_Tab: Nav.move(1); return true
        case Qt.Key_K: case Qt.Key_Up: case Qt.Key_Backtab: Nav.move(-1); return true
        case Qt.Key_H: case Qt.Key_Left:
            if (row && row.adjustable) row.adjust(-1); else { zone = "side"; Nav.current = null }
            return true
        case Qt.Key_L: case Qt.Key_Right:
            if (row && row.adjustable) row.adjust(1)
            return true
        case Qt.Key_Backspace: zone = "side"; Nav.current = null; return true
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: if (row) row.activate(); return true
        case Qt.Key_U: if (shift) { if (page) page.resetAll() } else if (row) row.resetValue(); return true
        case Qt.Key_G: if (shift) Nav.last(); else Nav.first(); return true
        case Qt.Key_R: if (page) page.reload(); return true
        case Qt.Key_PageDown: if (page) page.scrollBy(page.height * 0.8); return true
        case Qt.Key_PageUp: if (page) page.scrollBy(-page.height * 0.8); return true
        }
        return false
    }

    Connections {
        target: Nav
        // A text field finished: keys go back to the window.
        function onWantKeys() { card.forceActiveFocus() }
        // A row was clicked: the page now has the keyboard.
        function onCurrentChanged() { if (Nav.current && app.zone === "side") app.zone = "page" }
    }

    // ---- Window ---------------------------------------------------------------------
    PanelWindow {
        id: win
        visible: app.open && !Ctl.hidden      // hidden while a password prompt / preview is up
        color: "#99000000"   // dims the desktop behind
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: TouchMode.panelExclusion
        WlrLayershell.layer: TouchMode.panelLayer
        WlrLayershell.namespace: "quickshell-settings"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        MouseArea { anchors.fill: parent; onClicked: app.hide() }   // click outside closes

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.88, 1500)
            height: Math.min(parent.height * 0.88, 980)
            color: Theme.background
            border.width: 1
            border.color: Theme.border
            focus: true

            MouseArea { anchors.fill: parent }       // clicks inside don't close

            Keys.onPressed: e => { if (app.handleKey(e.key, e.modifiers, e.text)) e.accepted = true }

            Rectangle {                              // accent line on top
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 3
                color: Theme.accent
            }

            // ---- Left: search + categories ----
            Rectangle {
                id: sidebar
                anchors { left: parent.left; top: parent.top; bottom: status.top; topMargin: 3; leftMargin: 1 }
                width: 286
                color: Theme.darkerBackground

                Rectangle {
                    id: searchBox
                    x: 12; y: 14; width: parent.width - 24; height: 34
                    color: Theme.lighterBackground
                    border.width: searchInput.activeFocus ? 2 : 1
                    border.color: searchInput.activeFocus ? Theme.accent : Theme.border
                    Text {
                        id: glass
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        text: "󰍉"; color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 15
                    }
                    Text {
                        anchors { left: glass.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
                        visible: searchInput.text === ""
                        text: "Search settings  ( / )"
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    TextInput {
                        id: searchInput
                        anchors { left: glass.right; leftMargin: 8; right: parent.right; rightMargin: 8; top: parent.top; bottom: parent.bottom }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.foreground
                        font.family: Theme.font; font.pixelSize: 13
                        clip: true
                        onTextChanged: { app.query = text; app.hit = 0 }
                        onActiveFocusChanged: if (activeFocus) app.zone = "search"
                        Keys.onPressed: e => {
                            const ctrl = e.modifiers & Qt.ControlModifier
                            if (e.key === Qt.Key_Escape) app.endSearch()
                            else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab || (ctrl && (e.key === Qt.Key_J || e.key === Qt.Key_N)))
                                app.hit = Math.min(app.hits.length - 1, app.hit + 1)
                            else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (ctrl && (e.key === Qt.Key_K || e.key === Qt.Key_P)))
                                app.hit = Math.max(0, app.hit - 1)
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                                const h = app.hits[app.hit]
                                if (h) app.openPage(h.page, h.sid)
                            } else return
                            e.accepted = true
                        }
                    }
                }

                // Categories (or, while searching, the results).
                ListView {
                    id: side
                    anchors { left: parent.left; right: parent.right; top: searchBox.bottom; topMargin: 12; bottom: parent.bottom; bottomMargin: 8 }
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: app.query !== "" ? app.hits : Catalog.pages
                    currentIndex: app.query !== "" ? app.hit : app.pageIdx
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                    delegate: Rectangle {
                        id: entry
                        required property var modelData
                        required property int index
                        readonly property bool result: app.query !== ""
                        readonly property bool on: index === side.currentIndex
                        width: side.width
                        height: result ? 46 : 38
                        color: on ? (app.zone === "page" && !result ? Theme.lighterBackground : Theme.selection)
                                  : (eh.hovered ? Theme.lighterBackground : "transparent")
                        Rectangle { width: 3; height: parent.height; color: entry.on ? Theme.accent : "transparent" }
                        Text {
                            id: ic
                            x: 16; width: 26
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.modelData.icon
                            color: entry.on ? Theme.accent : Theme.darkForeground
                            font.family: Theme.font; font.pixelSize: 16
                        }
                        Column {
                            anchors { left: ic.right; leftMargin: 6; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            Text {
                                width: parent.width
                                text: entry.result ? entry.modelData.name : entry.modelData.title
                                elide: Text.ElideRight
                                color: entry.on ? Theme.foreground : Theme.darkForeground
                                font.family: Theme.font; font.pixelSize: 13; font.bold: entry.on
                            }
                            Text {
                                width: parent.width
                                visible: entry.result
                                text: entry.result ? entry.modelData.pageTitle : ""
                                elide: Text.ElideRight
                                color: Theme.muted
                                font.family: Theme.font; font.pixelSize: 11
                            }
                        }
                        HoverHandler { id: eh }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (entry.result) app.openPage(entry.modelData.page, entry.modelData.sid)
                                else { app.zone = "side"; app.selectPage(entry.index); card.forceActiveFocus() }
                            }
                        }
                    }
                    Text {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 20 }
                        visible: app.query !== "" && app.hits.length === 0
                        text: "Nothing found"
                        color: Theme.muted
                        font.family: Theme.font; font.pixelSize: 12
                    }
                }
            }

            // ---- Right: title + page ----
            Item {
                id: main
                anchors { left: sidebar.right; right: parent.right; top: parent.top; bottom: buttons.top
                          leftMargin: 26; rightMargin: 14; topMargin: 20 }
                Text {
                    id: title
                    text: app.pageInfo.title
                    color: Theme.foreground
                    font.family: Theme.font; font.pixelSize: 22; font.bold: true
                }
                Text {
                    anchors { left: title.right; leftMargin: 16; baseline: title.baseline; right: parent.right }
                    text: app.pageInfo.about
                    elide: Text.ElideRight
                    color: Theme.muted
                    font.family: Theme.font; font.pixelSize: 12
                }
                Loader {
                    id: loader
                    anchors { left: parent.left; right: parent.right; top: title.bottom; topMargin: 16; bottom: parent.bottom; bottomMargin: 8 }
                    // Loaded only while the window is open: a closed app runs nothing.
                    active: app.open
                    source: "pages/" + app.pageInfo.file
                    onLoaded: Nav.page = item
                    onActiveChanged: if (!active) Nav.page = null
                }
                Text {
                    anchors.centerIn: loader
                    visible: loader.status === Loader.Error || (loader.item !== null && !loader.item.loaded)
                    text: loader.status === Loader.Error ? "This page failed to load (see: qs log)" : "Loading…"
                    color: Theme.muted
                    font.family: Theme.font; font.pixelSize: 13
                }
            }

            // ---- Bottom right: Apply / Cancel, as in KDE's System Settings ----
            Item {
                id: buttons
                anchors { left: sidebar.right; right: parent.right; bottom: status.top; leftMargin: 26; rightMargin: 14 }
                height: 50
                readonly property int count: app.page ? app.page.pendCount : 0
                readonly property bool can: app.dirty && !app.page.busy
                Rectangle { width: parent.width; height: 1; color: Theme.border }
                Text {
                    anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 }
                    text: app.page && app.page.busy ? "Applying…"
                        : buttons.count === 0 ? "No changes to apply"
                        : buttons.count + (buttons.count === 1 ? " change" : " changes") + " not applied yet"
                    color: buttons.count ? Theme.yellow : Theme.muted
                    font.family: Theme.font; font.pixelSize: 12
                }
                Row {
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 }
                    spacing: 10
                    Btn {
                        text: "Defaults"
                        visible: app.page !== null && app.page.changedKeys.length > 0
                        enabled: app.page !== null && !app.page.busy
                        onClicked: { app.page.resetAll(); card.forceActiveFocus() }
                    }
                    Btn { text: "Cancel"; enabled: buttons.can; onClicked: { app.cancelChanges(); card.forceActiveFocus() } }
                    Btn { text: "Apply"; primary: true; enabled: buttons.can; onClicked: { app.applyPage(null); card.forceActiveFocus() } }
                }
            }

            // ---- Bottom: key hints, messages ----
            Rectangle {
                id: status
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                height: 30
                color: Theme.darkerBackground
                Rectangle { width: parent.width; height: 1; color: Theme.border }
                Text {
                    x: 14; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 28; elide: Text.ElideRight
                    visible: !Ctl.message || implicitWidth < parent.width - 28
                    text: app.zone === "search" ? "type to search    ↓ ↑  result    Enter  go    Esc  back"
                        : app.zone === "side" ? "j k  category    l / Enter  open    /  search    Esc q  close"
                        : "j k  move    h l  change / back    Enter  switch / open    a  apply    c  cancel    u  undo / default    /  search    Esc q  close"
                    color: Theme.muted
                    font.family: Theme.font; font.pixelSize: 11
                }
                Text {
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    text: Ctl.message
                    color: Ctl.failed ? Theme.red : Theme.green
                    font.family: Theme.font; font.pixelSize: 11
                }
            }

            // ---- Questions (over everything in the window) ----
            Prompt {
                id: unsaved
                visible: false
                title: "Apply the changes on this page?"
                text: app.page ? app.page.pendCount + (app.page.pendCount === 1 ? " change has" : " changes have")
                                 + " not been applied yet." : ""
                buttons: [{ id: "cancel", text: "Cancel", key: "c" }, { id: "discard", text: "Discard", key: "d", danger: true },
                          { id: "apply", text: "Apply", key: "a", primary: true }]
                escapeId: "cancel"
                startId: "apply"                                 // Enter applies
                onPicked: id => app.answerGuard(id)
            }
            Prompt {
                id: keepAsk
                visible: Ctl.confirmLeft > 0
                title: "Keep these settings?   Going back in " + Ctl.confirmLeft + " s"
                text: app.confirmText()
                buttons: [{ id: "revert", text: "Go back", key: "n" }, { id: "keep", text: "Keep", key: "y", primary: true }]
                escapeId: "revert"                                 // Esc, and Enter unless Keep was chosen
                onPicked: id => { if (id === "keep") Ctl.keep(); else Ctl.revert() }
            }
        }

        onVisibleChanged: if (visible) card.forceActiveFocus()
    }
}

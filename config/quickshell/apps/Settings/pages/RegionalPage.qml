// Regional: time zone, automatic time, language, formats. These are system
// settings: timedatectl / localectl change them and polkit asks for your
// password (this window steps aside for the prompt).
import QtQuick
import Quickshell
import qs
import qs.apps.Settings

Page {
    id: page
    name: "regional"

    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property var loc: d.locale || ({})
    readonly property string lang: loc.LANG || ""
    // "Formats" = the LC_* variables that decide dates, numbers, money, paper.
    readonly property var formatVars: ["LC_TIME", "LC_NUMERIC", "LC_MONETARY", "LC_MEASUREMENT", "LC_PAPER", "LC_ADDRESS", "LC_TELEPHONE"]
    readonly property string formats: loc.LC_TIME || lang
    // Staged as "own:timezone", "own:ntp", "own:lang", "own:formats"; on Apply
    // timedatectl / localectl run and polkit asks for the password.
    // localectl replaces the whole set, so language and formats go together
    // (one call, even when both were changed).
    property bool localeSent: false
    function commit(id, value, done) {
        if (id === "own:timezone") runPrompt(["timedatectl", "set-timezone", value], done)
        else if (id === "own:ntp") runPrompt(["timedatectl", "set-ntp", value ? "true" : "false"], done)
        else if (id === "own:lang" || id === "own:formats") {
            if (localeSent) { done(true); return }
            const newLang = view("own:lang", lang), newFormats = view("own:formats", formats)
            const cmd = ["localectl", "set-locale", "LANG=" + newLang]
            if (newFormats && newFormats !== newLang) for (const v of formatVars) cmd.push(v + "=" + newFormats)
            localeSent = true
            runPrompt(cmd, ok => { if (!ok) localeSent = false; done(ok) })
        } else done(false)
    }
    onDataLoaded: localeSent = false
    function nice(l) { return l.replace(/\.utf-?8$/i, "") }

    Section {
        title: "Date and time"
        InfoRow { label: "Now"; value: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy   HH:mm:ss") }
        PickRow {
            sid: "timezone"
            pkey: "own:timezone"
            label: "Time zone"
            hint: "Enter, then / to filter (\"berlin\", \"new_york\")"
            current: page.view(pkey, page.d.timezone)
            options: page.d.timezones || []
            onChosen: v => page.stage(pkey, v, page.d.timezone)
        }
        SwitchRow {
            sid: "ntp"
            pkey: "own:ntp"
            label: "Set the time automatically"
            hint: "From the network (systemd-timesyncd)" + (page.d.synced ? "  ·  in sync" : "  ·  not in sync yet")
            checked: page.view(pkey, page.d.ntp === true)
            onToggled: on => page.stage(pkey, on, page.d.ntp === true)
        }
        InfoRow {
            visible: page.d.localRtc === true
            label: "Hardware clock"
            value: "Kept in local time (dual boot with Windows?). UTC is recommended: timedatectl set-local-rtc 0"
            valueColor: Theme.yellow
        }
    }

    Section {
        title: "Language and formats"
        note: "Count from the next login. Only languages generated on this system are listed; to add one, uncomment it in /etc/locale.gen and run `sudo locale-gen`."
        PickRow {
            sid: "lang"
            pkey: "own:lang"
            label: "Language"
            hint: "Menus and messages of apps that are translated"
            current: page.view(pkey, page.lang)
            options: (page.d.locales || []).map(l => ({ value: l, text: page.nice(l) }))
            onChosen: v => page.stage(pkey, v, page.lang)
        }
        PickRow {
            sid: "formats"
            pkey: "own:formats"
            label: "Formats"
            hint: "Dates, numbers, currency, paper size (may differ from the language: English texts with Polish dates)"
            current: page.view(pkey, page.formats)
            options: (page.d.locales || []).map(l => ({ value: l, text: page.nice(l) }))
            onChosen: v => page.stage(pkey, v, page.formats)
        }
        InfoRow {
            label: "Examples in the format now active"
            value: Qt.formatDate(clock.date, Qt.locale().dateFormat(Locale.LongFormat)) + "   ·   " + Number(1234567.89).toLocaleString(Qt.locale())
        }
        InfoRow { label: "Keyboard layouts"; value: "On the Input page" }
    }
}

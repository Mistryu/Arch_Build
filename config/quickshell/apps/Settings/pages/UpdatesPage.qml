// Updates: what is waiting, check now, run the update (sysup, in a
// terminal), how often to check, snapshots. `sysup` (modules/updates) does
// the work; this page only shows its results and starts it.
import QtQuick
import qs
import qs.apps.Settings

Page {
    id: page
    name: "updates"

    property bool checking: false
    readonly property var st: d.status || ({})
    readonly property int count: parseInt(st.text) || 0
    function ago(unix) {
        if (!unix) return "never"
        const m = Math.floor((Date.now() / 1000 - unix) / 60)
        return m < 1 ? "just now" : m < 60 ? m + " min ago" : m < 1440 ? Math.floor(m / 60) + " h ago" : Math.floor(m / 1440) + " days ago"
    }

    Section {
        title: "Status"
        InfoRow {
            label: page.count ? page.count + (page.count === 1 ? " update is waiting" : " updates are waiting") : "The system is up to date"
            hint: "Checked " + page.ago(page.d.checked) + (page.st.class === "security" ? "  ·  includes security fixes" : "")
            value: (page.st.tooltip || "").split("\n").slice(2).filter(l => l).slice(0, 14).join("\n")
                   + ((page.st.tooltip || "").split("\n").length > 17 ? "\n…" : "")
            valueColor: page.st.class === "security" ? Theme.red : Theme.darkForeground
        }
        ActionRow {
            sid: "update-now"
            label: "Update the system"
            hint: "Runs sysup in a terminal: Arch news, what changes, snapshot, pacman, AUR, Flatpak, Neovim, checks. It asks before changing anything"
            button: "Update"
            onActivated: { Ctl.terminal([Ctl.bin + "sysup"], true); Ctl.launch(["qs", "ipc", "call", "settings", "close"]) }
        }
        ActionRow {
            sid: "check-now"
            label: "Check now"
            hint: "Counts waiting updates (no root, changes nothing)"
            button: "Check"
            busy: page.checking
            onActivated: {
                if (page.checking) return
                page.checking = true
                Ctl.exec([Ctl.bin + "sysup", "check"], () => { page.checking = false; page.reload() })
            }
        }
        SliderRow { skey: "updates.interval"; label: "Check every"; hint: "The timer also checks 5 minutes after login"; from: 1; to: 24; step: 1; unit: " h" }
        ActionRow { sid: "news"; label: "Arch news"; hint: "The latest headlines (manual steps are announced there)"; button: "Read"; onActivated: Ctl.terminal([Ctl.bin + "sysup", "news"], true) }
    }

    Section {
        title: "History and snapshots"
        InfoRow { label: "Last full upgrade"; value: page.d.lastUpgrade || "not found in pacman's log" }
        InfoRow { label: "Packages installed"; value: String(page.d.packages || "") }
        InfoRow {
            sid: "snapshots"
            label: "Snapshots"
            value: page.d.rootFs !== "btrfs" ? "The root filesystem is " + (page.d.rootFs || "unknown") + ": no snapshots"
                 : page.d.snapperConfig ? "snapper is set up: a snapshot before and after every pacman run (kept: 10 updates, 5 hourly, 7 daily)"
                 : page.d.snapper ? "snapper is installed but not set up on this machine (modules/updates/setup skips it in a VM)"
                 : "snapper is not installed"
        }
        ActionRow { label: "Browse and restore snapshots"; hint: "btrfs-assistant (asks for your password)"; button: "Open"; visible: page.d.snapper === true; onActivated: Ctl.app(["btrfs-assistant-launcher"]) }
        ActionRow { label: "AUR helper"; hint: "modules/updates/paru/paru.conf: BottomUp, SudoLoop, PKGBUILD review in yazi"; button: "Edit file"
                    onActivated: Ctl.edit(page.d.files.paru) }
    }
}

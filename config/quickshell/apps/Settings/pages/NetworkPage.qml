// Network & Bluetooth: Wi-Fi on / off, networks, wired state, Bluetooth
// devices. Live from Quickshell's Networking (NetworkManager) and Bluetooth
// (BlueZ) services, like the quick panel; NetworkManager and BlueZ save
// networks and paired devices themselves. The full editors are one row away.
import QtQuick
import Quickshell.Networking
import Quickshell.Bluetooth
import qs
import qs.apps.Settings

Page {
    id: page

    function pct(v) { return v > 1 ? v / 100 : v }
    readonly property var wifiDev: {
        for (const dev of Networking.devices.values) if (dev.type === DeviceType.Wifi) return dev
        return null
    }
    readonly property var wiredDevs: Networking.devices.values.filter(dev => dev.type === DeviceType.Wired)
    readonly property var networks: wifiDev
        ? wifiDev.networks.values.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known)
                                                         || (b.signalStrength - a.signalStrength))
        : []
    property string failed: ""               // the network that could not connect
    property var pwFor: null                 // network waiting for its password

    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btDevices: bt
        ? bt.devices.values.filter(dev => dev.paired || (bt.discovering && dev.name))
                           .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired))
        : []

    // Scan for networks only while this page is shown.
    Binding {
        when: page.wifiDev !== null
        target: page.wifiDev
        property: "scannerEnabled"
        value: Networking.wifiEnabled
    }
    Component.onDestruction: { if (bt && bt.discovering) bt.discovering = false }

    // Wired details come from nmcli (name, state, address).
    property var wired: []
    function readWired() {
        Ctl.exec(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"], out => {
            page.wired = out.trim().split("\n").map(l => l.split(":")).filter(f => f[1] === "ethernet")
                            .map(f => ({ dev: f[0], state: f[2], conn: f[3] || "" }))
        })
    }
    Component.onCompleted: readWired()

    Section {
        title: "Wi-Fi"
        live: true
        SwitchRow {
            sid: "wifi"
            label: "Wi-Fi"
            hint: !page.wifiDev ? "No Wi-Fi adapter found" : !Networking.wifiEnabled ? "off"
                : (page.networks.find(n => n.connected) ? "Connected to " + page.networks.find(n => n.connected).name : "not connected")
            enabled: page.wifiDev !== null
            opacity: enabled ? 1 : 0.5
            checked: Networking.wifiEnabled && page.wifiDev !== null
            onToggled: on => Networking.wifiEnabled = on
        }
        Repeater {
            model: Networking.wifiEnabled ? page.networks : []
            ActionRow {
                required property var modelData
                required property int index
                readonly property real sig: page.pct(modelData.signalStrength)
                readonly property bool secure: modelData.security !== WifiSecurityType.Open
                sid: index === 0 ? "wifi-list" : ""
                label: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][Math.min(4, Math.floor(sig * 5))] + "  " + modelData.name + (secure ? "  󰌾" : "")
                hint: modelData.connected ? "connected" : page.failed === modelData.name ? "could not connect (wrong password?)" : modelData.known ? "saved" : ""
                busy: modelData.stateChanging
                button: modelData.connected ? "Disconnect" : "Connect"
                Connections { target: modelData; function onConnectionFailed() { page.failed = modelData.name } }
                onActivated: {
                    page.failed = ""
                    if (modelData.connected) modelData.disconnect()
                    else if (modelData.known || !secure) modelData.connect()
                    else { page.pwFor = modelData; Qt.callLater(() => { Nav.find("wifi-password"); pw.startEditing() }) }
                }
            }
        }
        TextRow {
            id: pw
            sid: "wifi-password"
            visible: page.pwFor !== null
            label: "Password for " + (page.pwFor ? page.pwFor.name : "")
            hint: "Enter connects, Esc cancels. NetworkManager keeps it (in the keyring)"
            password: true
            onCommitted: t => { if (page.pwFor && t !== "") page.pwFor.connectWithPsk(t); page.pwFor = null }
        }
    }

    Section {
        title: "Wired"
        InfoRow { sid: "wired"; visible: page.wired.length === 0; label: "Wired network"; value: "No wired adapter found" }
        Repeater {
            model: page.wired
            InfoRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "wired" : ""
                label: modelData.dev
                value: modelData.state + (modelData.conn ? "  ·  " + modelData.conn : "")
                valueColor: modelData.state === "connected" ? Theme.green : Theme.darkForeground
            }
        }
    }

    Section {
        title: "Bluetooth"
        live: true
        SwitchRow {
            sid: "bluetooth"
            label: "Bluetooth"
            hint: !page.bt ? "No Bluetooth adapter found" : page.bt.enabled ? "on" : "off"
            enabled: page.bt !== null
            opacity: enabled ? 1 : 0.5
            checked: page.bt !== null && page.bt.enabled
            onToggled: on => page.bt.enabled = on
        }
        SwitchRow {
            visible: page.bt !== null && page.bt.enabled
            label: "Search for new devices"
            hint: "Put the device into pairing mode; it appears below"
            checked: page.bt !== null && page.bt.discovering
            onToggled: on => page.bt.discovering = on
        }
        Repeater {
            model: page.bt && page.bt.enabled ? page.btDevices : []
            ActionRow {
                required property var modelData
                required property int index
                sid: index === 0 ? "bt-list" : ""
                label: (modelData.connected ? "󰂱  " : "󰂯  ") + modelData.name
                hint: (modelData.batteryAvailable ? "battery " + Math.round(page.pct(modelData.battery) * 100) + " %  ·  " : "")
                      + (modelData.connected ? "connected" : modelData.paired ? "paired" : "new")
                busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                      || modelData.state === BluetoothDeviceState.Disconnecting
                button: modelData.connected ? "Disconnect" : modelData.paired ? "Connect" : "Pair"
                onActivated: {
                    if (modelData.connected) modelData.disconnect()
                    else if (modelData.paired) modelData.connect()
                    else modelData.pair()
                }
            }
        }
    }

    Section {
        title: "Advanced"
        ActionRow { sid: "net-advanced"; label: "Network connections"; hint: "nm-connection-editor: saved networks, static addresses, DNS, VPN, 802.1X, forget a network"; button: "Open"; onActivated: Ctl.app(["nm-connection-editor"]) }
        ActionRow { label: "Bluetooth manager"; hint: "blueman: trust, remove a device, send files, audio profiles"; button: "Open"; onActivated: Ctl.app(["blueman-manager"]) }
    }
}

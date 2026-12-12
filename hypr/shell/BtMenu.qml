import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

// Bluetooth dropdown: paired devices with battery level, click to connect / disconnect;
// Scan finds new devices to pair; forget a paired device on hover.
MenuPanel {
    id: bm
    readonly property var adapter: Bluetooth.defaultAdapter
    icon: Theme.icon.bt
    title: "Bluetooth"
    subtitle: !adapter ? "No adapter" : !adapter.enabled ? "Off" : adapter.discovering ? "Searching for devices…" : (connected.length ? connected.length + " connected" : "No devices connected")
    actionIcon: adapter?.enabled ? "\u{f1276}" : ""
    actionBusy: adapter?.discovering ?? false
    settingsPage: "bluetooth"
    onAction: adapter.discovering = !adapter.discovering
    onVisibleChanged: if (!visible && adapter?.discovering) adapter.discovering = false

    readonly property var devices: Bluetooth.devices.values
    readonly property var connected: devices.filter(d => d.connected)
    readonly property var paired: devices.filter(d => d.paired || d.bonded).sort((a, b) => b.connected - a.connected)
    readonly property var found: devices.filter(d => !d.paired && !d.bonded && d.name)

    function iconFor(d) {
        const i = d.icon || ""
        return i.includes("headset") || i.includes("headphone") || i.includes("audio") ? "\u{f02cb}"
            : i.includes("phone") ? "\u{f011c}" : i.includes("keyboard") ? "\u{f030c}" : i.includes("mouse") ? "\u{f037d}"
            : i.includes("computer") ? "\u{f0322}" : i.includes("game") ? "\u{f0297}" : i.includes("watch") ? "\u{f0589}" : "\u{f00af}"
    }
    function stateText(d) {
        if (d.pairing) return "Pairing…"
        if (d.state === BluetoothDeviceState.Connecting) return "Connecting…"
        if (d.state === BluetoothDeviceState.Disconnecting) return "Disconnecting…"
        return d.connected ? "Connected" : "Not connected"
    }

    MenuItem {
        visible: bm.adapter !== null && !bm.adapter.enabled
        icon: Theme.icon.btOff; title: "Bluetooth is off"; subtitle: "Turn it on to see devices"
        onClicked: bm.adapter.enabled = true
    }

    Repeater {
        model: bm.adapter?.enabled ? bm.paired : []
        MenuItem {
            id: row
            required property var modelData
            icon: bm.iconFor(modelData)
            title: modelData.name || modelData.address
            subtitle: bm.stateText(modelData)
            trailing: modelData.batteryAvailable ? "\u{f0079} " + Math.round(modelData.battery * 100) + "%" : ""
            checked: modelData.connected
            tint: Theme.sapphire
            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
            Rectangle {
                visible: row.hovered && !modelData.connected
                width: Theme.fs(28); height: width; radius: width / 2
                color: fgMa.containsMouse ? Theme.alpha(Theme.red, 0.2) : "transparent"
                Ico { anchors.centerIn: parent; text: "\u{f09e7}"; color: fgMa.containsMouse ? Theme.red : Theme.muted; font.pixelSize: Theme.fs(15) }
                MouseArea { id: fgMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onEntered: row.tailHover = true; onExited: row.tailHover = false; onClicked: modelData.forget() }
            }
        }
    }

    Label {
        visible: bm.adapter?.enabled && bm.found.length > 0
        text: "Available"; color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.leftMargin: 10; Layout.topMargin: 4
    }
    Repeater {
        model: bm.adapter?.enabled ? bm.found : []
        MenuItem {
            required property var modelData
            icon: bm.iconFor(modelData)
            title: modelData.name
            subtitle: modelData.pairing ? "Pairing…" : "Click to pair"
            onClicked: modelData.pair()
        }
    }

    MenuItem {
        visible: bm.adapter?.enabled && bm.paired.length === 0 && !bm.adapter.discovering
        icon: "\u{f1276}"; title: "Search for devices"
        onClicked: bm.adapter.discovering = true
    }
}

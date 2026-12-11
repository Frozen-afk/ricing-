import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Quick settings: toggles, GPU mode, sliders, power row with a reboot menu.
Card {
    id: card
    implicitHeight: col.implicitHeight + Theme.pad * 2

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btDev: Bluetooth.devices.values.find(d => d.connected) ?? null
    property real brightness: 0

    // GPU mode (envycontrol, same tool as the GPU Profile Selector extension)
    property string gpuMode: ""
    property string gpuPending: ""      // mode switched to, waiting for reboot
    property bool gpuBusy: false

    // reboot targets from the UEFI boot menu (efibootmgr), like the Custom Reboot extension
    property var bootTargets: []
    property bool rebootMenu: false

    PwObjectTracker { objects: [card.sink] }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    Process {
        command: ["brightnessctl", "-m"]
        running: card.visible
        stdout: StdioCollector { onStreamFinished: card.brightness = (parseInt(text.split(",")[3]) || 0) / 100 }
    }
    Process {
        command: ["sh", "-c", "command -v envycontrol >/dev/null && envycontrol --query"]
        running: card.visible && !card.gpuBusy
        stdout: StdioCollector { onStreamFinished: card.gpuMode = text.trim() }
    }
    Process {
        id: gpuSwitch
        property string mode
        command: ["pkexec", "envycontrol", "-s", mode]
        onExited: code => { card.gpuBusy = false; if (code === 0) card.gpuPending = mode }
    }
    Process {
        command: ["efibootmgr"]
        running: card.visible
        stdout: StdioCollector {
            onStreamFinished: {
                const cur = (text.match(/BootCurrent:\s*(\w+)/) || [])[1]
                const curName = (text.match(new RegExp("^Boot" + cur + "\\*\\s+([^\\t]+)", "m")) || [])[1]
                const seen = { [curName]: true }      // hide entries that boot the OS we are in
                card.bootTargets = text.split("\n")
                    .map(l => l.match(/^Boot([0-9A-Fa-f]{4})\*\s+([^\t]+)/))
                    .filter(m => m && m[1] !== cur && !/^EFI (USB|DVD|Network)|^UEFI/.test(m[2]))
                    .filter(m => !seen[m[2]] && (seen[m[2]] = true))
                    .map(m => ({ id: m[1], name: m[2].trim() }))
            }
        }
    }

    ColumnLayout {
        id: col
        anchors { fill: parent; margins: Theme.pad }
        spacing: 12

        GridLayout {
            Layout.fillWidth: true
            columns: 2; rowSpacing: 8; columnSpacing: 8

            Toggle {
                Layout.fillWidth: true
                icon: Sys.s.wifi ? Theme.icon.wifi : Theme.icon.wifiOff
                title: "Wi-Fi"
                sub: Sys.s.wifi ? (Sys.s.ssid || "Not connected") : "Off"
                on: Sys.s.wifi
                onClicked: card.run("nmcli radio wifi " + (Sys.s.wifi ? "off" : "on"))
            }
            Toggle {
                Layout.fillWidth: true
                usable: card.adapter !== null
                icon: card.adapter?.enabled ? Theme.icon.bt : Theme.icon.btOff
                title: "Bluetooth"
                sub: !card.adapter ? "No adapter" : !card.adapter.enabled ? "Off" : card.btDev ? card.btDev.name : "On"
                on: card.adapter?.enabled ?? false
                onClicked: card.adapter.enabled = !card.adapter.enabled
            }
            Toggle {
                Layout.fillWidth: true
                icon: Notifs.dnd ? Theme.icon.dnd : Theme.icon.bell
                title: "Do Not Disturb"
                sub: Notifs.dnd ? "Toasts hidden" : "Off"
                on: Notifs.dnd
                onClicked: Notifs.dnd = !Notifs.dnd
            }
            Toggle {
                Layout.fillWidth: true
                icon: Theme.icon.coffee
                title: "Caffeine"
                sub: Sys.caffeine ? "Staying awake" : "Off"
                on: Sys.caffeine
                onClicked: Sys.caffeine = !Sys.caffeine
            }
            Toggle {
                Layout.fillWidth: true
                icon: Theme.icon.darkMode
                title: "Dark Style"
                sub: Theme.dark ? "On" : "Off"
                on: Theme.dark
                onClicked: Theme.setDark(!Theme.dark)
            }
            Toggle {
                Layout.fillWidth: true
                usable: PowerProfiles.hasPerformanceProfile
                icon: Theme.icon.perf
                title: "Performance"
                sub: PowerProfiles.profile === PowerProfile.Performance ? "On" : PowerProfiles.profile === PowerProfile.PowerSaver ? "Power saver" : "Balanced"
                on: PowerProfiles.profile === PowerProfile.Performance
                onClicked: PowerProfiles.profile = on ? PowerProfile.Balanced : PowerProfile.Performance
            }
        }

        // ---------------- GPU mode
        ColumnLayout {
            visible: card.gpuMode !== ""
            Layout.fillWidth: true
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Ico { text: Theme.icon.gpuSwitch; color: Theme.muted }
                Label { text: "GPU mode"; color: Theme.muted; Layout.fillWidth: true }
                Label {
                    visible: card.gpuBusy || card.gpuPending !== ""
                    text: card.gpuBusy ? "Switching…" : "Reboot to apply"
                    color: Theme.yellow; font.pixelSize: Theme.fs(12)
                    MouseArea { anchors.fill: parent; enabled: !card.gpuBusy; cursorShape: Qt.PointingHandCursor; onClicked: card.run("systemctl reboot") }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [{ m: "integrated", t: "Integrated" }, { m: "hybrid", t: "Hybrid" }, { m: "nvidia", t: "NVIDIA" }]
                    Rectangle {
                        required property var modelData
                        readonly property bool current: (card.gpuPending || card.gpuMode) === modelData.m
                        Layout.fillWidth: true
                        height: 34; radius: 17
                        color: current ? "transparent" : Theme.subtle
                        border.width: current ? 0 : 1; border.color: Theme.border
                        gradient: current ? accentG : null
                        Gradient { id: accentG; orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                        Label { anchors.centerIn: parent; text: modelData.t; color: current ? Theme.base : Theme.text; font.weight: current ? Font.DemiBold : Font.Normal }
                        MouseArea {
                            anchors.fill: parent; enabled: !current && !card.gpuBusy; cursorShape: Qt.PointingHandCursor
                            onClicked: { card.gpuBusy = true; gpuSwitch.mode = modelData.m; gpuSwitch.running = true }
                        }
                    }
                }
            }
        }

        Slide {
            Layout.fillWidth: true
            icon: Theme.icon.bright
            value: card.brightness
            onMoved: v => { card.brightness = Math.max(0.05, v); card.run("brightnessctl -q set " + Math.round(card.brightness * 100) + "%") }
        }
        Slide {
            Layout.fillWidth: true
            icon: card.sink?.audio?.muted ? Theme.icon.volOff : Theme.icon.vol
            value: card.sink?.audio?.volume ?? 0
            onMoved: v => { if (card.sink?.audio) card.sink.audio.volume = v }
        }

        // ---------------- power row
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: [
                    { i: Theme.icon.lock,   c: Theme.text,     cmd: "pidof hyprlock || hyprlock -c ~/.config/hypr/hyprlock.conf" },
                    { i: Theme.icon.logout, c: Theme.text,     cmd: "hyprctl dispatch 'hl.dsp.exit()'" },
                    { i: Theme.icon.sleep,  c: Theme.sapphire, cmd: "systemctl suspend" },
                    { i: Theme.icon.reboot, c: Theme.yellow,   cmd: "" },     // opens the reboot menu
                    { i: Theme.icon.power,  c: Theme.red,      cmd: "systemctl poweroff" }
                ]
                Rectangle {
                    required property var modelData
                    readonly property bool menu: modelData.cmd === ""
                    Layout.fillWidth: true
                    height: 40; radius: 20
                    color: ma.containsMouse || (menu && card.rebootMenu) ? Theme.hover : Theme.subtle
                    border.width: 1; border.color: menu && card.rebootMenu ? Theme.yellow : Theme.border
                    Ico { anchors.centerIn: parent; text: modelData.i; color: modelData.c; font.pixelSize: Theme.fs(18) }
                    MouseArea {
                        id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (menu) { card.rebootMenu = !card.rebootMenu; return }
                            Sys.panel = ""
                            card.run(modelData.cmd)
                        }
                    }
                }
            }
        }

        // ---------------- reboot menu
        ColumnLayout {
            visible: card.rebootMenu
            Layout.fillWidth: true
            spacing: 4

            component RebootItem: Rectangle {
                property string icon
                property string text
                property string cmd
                Layout.fillWidth: true
                height: 36; radius: Theme.radiusCard
                color: rma.containsMouse ? Theme.hover : "transparent"
                Row {
                    anchors.verticalCenter: parent.verticalCenter; x: 12; spacing: 10
                    Ico { text: parent.parent.icon; color: Theme.yellow }
                    Label { text: parent.parent.text }
                }
                MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Sys.panel = ""; card.run(parent.cmd) } }
            }

            RebootItem { icon: Theme.icon.reboot; text: "Reboot"; cmd: "systemctl reboot" }
            Repeater {
                model: card.bootTargets
                RebootItem {
                    required property var modelData
                    icon: /windows/i.test(modelData.name) ? Theme.icon.windows : Theme.icon.reboot
                    text: "Reboot to " + modelData.name
                    cmd: "pkexec efibootmgr -q -n " + modelData.id + " && systemctl reboot"
                }
            }
            RebootItem { icon: Theme.icon.firmware; text: "Reboot to firmware setup"; cmd: "systemctl reboot --firmware-setup" }
        }
    }
}

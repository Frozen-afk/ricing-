import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Quick settings: toggles, brightness/volume sliders, power row.
Card {
    id: card
    implicitHeight: col.implicitHeight + Theme.pad * 2

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btDev: Bluetooth.devices.values.find(d => d.connected) ?? null
    property real brightness: 0

    PwObjectTracker { objects: [card.sink] }

    Process {
        id: brightRead
        command: ["brightnessctl", "-m"]
        running: card.visible
        stdout: StdioCollector { onStreamFinished: card.brightness = (parseInt(text.split(",")[3]) || 0) / 100 }
    }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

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
                usable: PowerProfiles.hasPerformanceProfile
                icon: Theme.icon.perf
                title: "Performance"
                sub: PowerProfiles.profile === PowerProfile.Performance ? "On" : PowerProfiles.profile === PowerProfile.PowerSaver ? "Power saver" : "Balanced"
                on: PowerProfiles.profile === PowerProfile.Performance
                onClicked: PowerProfiles.profile = on ? PowerProfile.Balanced : PowerProfile.Performance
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

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: [
                    { i: Theme.icon.lock,   c: Theme.text,     cmd: "hyprlock -c ~/.config/hypr/hyprlock.conf", tip: "Lock" },
                    { i: Theme.icon.logout, c: Theme.text,     cmd: "hyprctl dispatch 'hl.dsp.exit()'",           tip: "Log out" },
                    { i: Theme.icon.sleep,  c: Theme.sapphire, cmd: "systemctl suspend",                           tip: "Suspend" },
                    { i: Theme.icon.reboot, c: Theme.yellow,   cmd: "systemctl reboot",                            tip: "Reboot" },
                    { i: Theme.icon.power,  c: Theme.red,      cmd: "systemctl poweroff",                          tip: "Shut down" }
                ]
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    height: 40; radius: 20
                    color: ma.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.04)
                    border.width: 1; border.color: Theme.border
                    Ico { anchors.centerIn: parent; text: modelData.i; color: modelData.c; font.pixelSize: 18 }
                    MouseArea {
                        id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { Sys.dashOpen = false; card.run(modelData.cmd) }
                    }
                }
            }
        }
    }
}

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

    // full name from the account (GECOS), falls back to the login name
    property string userName: Quickshell.env("USER")
    Process {
        command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        running: true
        stdout: StdioCollector { onStreamFinished: if (text.trim()) card.userName = text.trim() }
    }

    component RoundBtn: Rectangle {
        property string glyph
        property color tint: Theme.text
        property bool active: false
        signal clicked()
        implicitWidth: Theme.fs(38); implicitHeight: implicitWidth
        radius: width / 2
        color: active ? Theme.alpha(tint, 0.18) : rbMa.containsMouse ? Theme.hover : Theme.subtle
        border.width: 1; border.color: active ? tint : Theme.border
        Ico { anchors.centerIn: parent; text: parent.glyph; color: parent.tint; font.pixelSize: Theme.fs(17) }
        MouseArea { id: rbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }

    ColumnLayout {
        id: col
        anchors { fill: parent; margins: Theme.pad }
        spacing: 12

        // ---------------- header
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.fs(10)
            Rectangle {
                implicitWidth: Theme.fs(42); implicitHeight: implicitWidth; radius: width / 2
                gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                Rectangle {
                    anchors.fill: parent; anchors.margins: 2; radius: width / 2; color: Theme.surface; clip: true
                    Image { anchors.fill: parent; source: "file:///var/lib/AccountsService/icons/" + Quickshell.env("USER")
                            fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96); layer.enabled: true }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { text: card.userName; font.pixelSize: Theme.fs(15); font.weight: Font.DemiBold; Layout.fillWidth: true }
                Label { text: "Up " + Sys.uptimeText(); color: Theme.muted; font.pixelSize: Theme.fs(12) }
            }
            RoundBtn { glyph: Theme.icon.lock; onClicked: { Sys.panel = ""; card.run("pidof hyprlock || hyprlock -c ~/.config/hypr/hyprlock.conf") } }
            RoundBtn { glyph: Theme.icon.power; tint: Theme.red; active: card.rebootMenu; onClicked: card.rebootMenu = !card.rebootMenu }
        }

        // ---------------- power dropdown
        Rectangle {
            id: powerMenu
            visible: card.rebootMenu
            Layout.fillWidth: true
            implicitHeight: pmCol.implicitHeight + 12
            radius: Theme.radiusCard
            color: Theme.alpha(Theme.base, 0.6)
            border.width: 1; border.color: Theme.border

            component MenuRow: Rectangle {
                property string glyph
                property string text
                property string sub: ""
                property color tint: Theme.text
                property string cmd
                Layout.fillWidth: true
                implicitHeight: Theme.fs(sub ? 48 : 40)
                radius: Theme.radiusCard - 2
                color: mrMa.containsMouse ? Theme.alpha(tint, 0.14) : "transparent"
                RowLayout {
                    anchors { fill: parent; leftMargin: 8; rightMargin: 12 }
                    spacing: Theme.fs(10)
                    Rectangle {
                        implicitWidth: Theme.fs(30); implicitHeight: implicitWidth; radius: Theme.radiusCard - 2
                        color: Theme.alpha(parent.parent.tint, 0.16)
                        Ico { anchors.centerIn: parent; text: parent.parent.parent.glyph; color: parent.parent.parent.tint; font.pixelSize: Theme.fs(16) }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 0
                        Label { text: parent.parent.parent.text; font.weight: Font.Medium; Layout.fillWidth: true }
                        Label { visible: text !== ""; text: parent.parent.parent.sub; color: Theme.faint; font.pixelSize: Theme.fs(11) }
                    }
                    Ico { text: "\u{f0142}"; color: Theme.faint; font.pixelSize: Theme.fs(14); opacity: mrMa.containsMouse ? 1 : 0 }
                }
                MouseArea { id: mrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Sys.panel = ""; card.rebootMenu = false; card.run(parent.cmd) } }
            }

            ColumnLayout {
                id: pmCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                spacing: 2
                MenuRow { glyph: Theme.icon.sleep;  text: "Suspend";  tint: Theme.sapphire; cmd: "systemctl suspend" }
                MenuRow { glyph: Theme.icon.reboot; text: "Restart";  tint: Theme.yellow;   cmd: "systemctl reboot" }
                Repeater {
                    model: card.bootTargets
                    MenuRow {
                        required property var modelData
                        glyph: /windows/i.test(modelData.name) ? Theme.icon.windows : Theme.icon.reboot
                        text: "Restart to " + modelData.name
                        sub: "Boots it once, then back to Fedora"
                        tint: Theme.sapphire
                        cmd: "pkexec efibootmgr -q -n " + modelData.id + " && systemctl reboot"
                    }
                }
                MenuRow { glyph: Theme.icon.firmware; text: "Restart to firmware setup"; sub: "UEFI / BIOS settings"; tint: Theme.peach; cmd: "systemctl reboot --firmware-setup" }
                Rectangle { Layout.fillWidth: true; Layout.margins: 4; height: 1; color: Theme.border }
                MenuRow { glyph: Theme.icon.logout; text: "Log out";   tint: Theme.text; cmd: "hyprctl dispatch 'hl.dsp.exit()'" }
                MenuRow { glyph: Theme.icon.power;  text: "Shut down"; tint: Theme.red;  cmd: "systemctl poweroff" }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3; rowSpacing: 8; columnSpacing: 8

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

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: sliders.implicitHeight
            radius: Theme.radiusCard
            color: "transparent"
            ColumnLayout {
                id: sliders
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 8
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
            }
        }

    }
}

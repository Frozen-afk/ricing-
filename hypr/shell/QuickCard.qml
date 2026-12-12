import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Quick settings, control-centre style: hero header (greeting, battery ring around the avatar),
// glowing split-pill toggles beside tall brightness / volume sliders, dropdowns (Wi-Fi, Bluetooth,
// power mode, sound) with links to GNOME Settings, a now-playing strip and an animated GPU selector.
Item {
    id: card
    implicitHeight: col.implicitHeight

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btDev: Bluetooth.devices.values.find(d => d.connected) ?? null
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBat: bat?.isLaptopBattery ?? false
    readonly property bool charging: bat?.state === UPowerDeviceState.Charging || bat?.state === UPowerDeviceState.FullyCharged
    property real brightness: 0

    // GPU mode (envycontrol, same tool as the GPU Profile Selector extension)
    property string gpuMode: ""
    property string gpuPending: ""      // mode switched to, waiting for reboot
    property bool gpuBusy: false

    property bool rebootMenu: false
    property string menu: ""          // open dropdown: wifi | bt | power | sound
    onVisibleChanged: if (!visible) { menu = ""; rebootMenu = false }
    function openMenu(m) { menu = menu === m ? "" : m }

    // local media player (not browsers), like the media card
    readonly property var player: Mpris.players.values.filter(p =>
        !/brave|chrom|firefox|edge|opera|vivaldi|zen|librewolf|epiphany|playerctld/i.test((p.desktopEntry || "") + " " + (p.identity || "") + " " + (p.dbusName || "")))
        .sort((a, b) => b.isPlaying - a.isPlaying)[0] ?? null

    PwObjectTracker { objects: [card.sink] }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    function batText() {
        if (!hasBat) return ""
        const secs = charging ? (bat.timeToFull ?? 0) : (bat.timeToEmpty ?? 0)
        const t = secs > 0 ? " · " + Math.floor(secs / 3600) + "h " + Math.floor(secs % 3600 / 60) + "m " + (charging ? "to full" : "left") : ""
        return Math.round(bat.percentage * 100) + "%" + (charging ? " charging" : "") + t
    }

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
        color: active ? Theme.alpha(tint, 0.25) : rbMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07)
        border.width: 1; border.color: active ? tint : Qt.rgba(1, 1, 1, 0.12)
        Ico { anchors.centerIn: parent; text: parent.glyph; color: parent.tint; font.pixelSize: Theme.fs(17) }
        MouseArea { id: rbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: Theme.fs(12)

        // ---------------- hero header
        ClippingRectangle {
            Layout.fillWidth: true
            implicitHeight: hero.implicitHeight + Theme.fs(36)
            radius: Theme.fs(22)
            color: Theme.alpha(Theme.surface, 0.5)
            border.width: 1; border.color: Theme.border
            // soft colour blobs behind the glass
            Rectangle { x: -width * 0.25; y: -height * 0.6; width: parent.width * 0.7; height: width; radius: width / 2; color: Theme.mauve; opacity: 0.35
                        layer.enabled: true; layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 64 } }
            Rectangle { x: parent.width * 0.55; y: parent.height * 0.1; width: parent.width * 0.6; height: width; radius: width / 2; color: Theme.sapphire; opacity: 0.28
                        layer.enabled: true; layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 64 } }

            RowLayout {
                id: hero
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.fs(18) }
                spacing: Theme.fs(14)
                // avatar inside a battery ring
                Item {
                    implicitWidth: Theme.fs(68); implicitHeight: implicitWidth
                    Ring { anchors.fill: parent; thickness: Theme.fs(4); value: card.hasBat ? card.bat.percentage * 100 : 100
                           from: card.hasBat && card.bat.percentage < 0.2 && !card.charging ? Theme.red : Theme.mauve
                           to: card.hasBat && card.bat.percentage < 0.2 && !card.charging ? Theme.peach : Theme.sapphire }
                    ClippingRectangle {
                        anchors.fill: parent; anchors.margins: Theme.fs(8); radius: width / 2; color: Theme.surface
                        Image { anchors.fill: parent; source: "file:///var/lib/AccountsService/icons/" + Quickshell.env("USER")
                                fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(128, 128) }
                    }
                    Rectangle {
                        visible: card.charging
                        anchors { right: parent.right; bottom: parent.bottom }
                        width: Theme.fs(22); height: width; radius: width / 2; color: Theme.green
                        border.width: 2; border.color: Theme.base
                        Ico { anchors.centerIn: parent; text: Theme.icon.charging; color: Theme.base; font.pixelSize: Theme.fs(12) }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Label {
                        readonly property int h: clock.date.getHours()
                        text: (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening") + ","
                        color: Theme.muted; font.pixelSize: Theme.fs(12)
                    }
                    Label { text: card.userName; font.pixelSize: Theme.fs(20); font.weight: Font.Bold; Layout.fillWidth: true }
                    Label {
                        text: [card.batText(), "up " + Sys.uptimeText()].filter(s => s).join("  ·  ")
                        color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.fillWidth: true
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Sys.openSettings("power") }
                    }
                }
                GridLayout {
                    columns: 2; rowSpacing: 6; columnSpacing: 6
                    RoundBtn { glyph: "\u{f0d5d}"; onClicked: { Sys.panel = ""; shotDelay.start() } }
                    RoundBtn { glyph: "\u{f08bb}"; onClicked: Sys.openSettings("") }
                    RoundBtn { glyph: Theme.icon.lock; onClicked: { Sys.panel = ""; card.run("pidof hyprlock || hyprlock -c ~/.config/hypr/hyprlock.conf") } }
                    RoundBtn { glyph: Theme.icon.power; tint: Theme.red; active: card.rebootMenu; onClicked: { card.rebootMenu = !card.rebootMenu; card.menu = "" } }
                }
                Timer { id: shotDelay; interval: 250; onTriggered: Shot.open() }
            }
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
                property string action
                property var target: null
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
                            onClicked: { card.rebootMenu = false; Power.show(parent.action, parent.target) } }
            }

            ColumnLayout {
                id: pmCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                spacing: 2
                MenuRow { glyph: Theme.icon.sleep;  text: "Suspend";  tint: Theme.sapphire; action: "suspend" }
                MenuRow { glyph: Theme.icon.reboot; text: "Restart";  tint: Theme.yellow;   action: "reboot" }
                Repeater {
                    model: Power.bootTargets
                    MenuRow {
                        required property var modelData
                        glyph: /windows/i.test(modelData.name) ? Theme.icon.windows : Theme.icon.reboot
                        text: "Restart to " + modelData.name
                        sub: "Boots it once, then back to Fedora"
                        tint: Theme.sapphire
                        action: "boot"; target: modelData
                    }
                }
                MenuRow { glyph: Theme.icon.firmware; text: "Restart to firmware setup"; sub: "UEFI / BIOS settings"; tint: Theme.peach; action: "firmware" }
                Rectangle { Layout.fillWidth: true; Layout.margins: 4; height: 1; color: Theme.border }
                MenuRow { glyph: Theme.icon.logout; text: "Log out";   tint: Theme.text; action: "logout" }
                MenuRow { glyph: Theme.icon.power;  text: "Shut down"; tint: Theme.red;  action: "poweroff" }
            }
        }

        // ---------------- toggles + tall sliders
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.fs(12)

            GridLayout {
                id: grid
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                columns: 2; rowSpacing: Theme.fs(10); columnSpacing: Theme.fs(10)

                Toggle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    icon: Sys.s.wifi ? Theme.icon.wifi : Theme.icon.wifiOff
                    title: "Wi-Fi"
                    sub: Sys.s.wifi ? (Sys.s.ssid || "Not connected") : "Off"
                    on: Sys.s.wifi
                    menu: true; menuOpen: card.menu === "wifi"; onMenuClicked: card.openMenu("wifi")
                    onClicked: card.run("nmcli radio wifi " + (Sys.s.wifi ? "off" : "on"))
                }
                Toggle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    usable: card.adapter !== null
                    icon: card.adapter?.enabled ? Theme.icon.bt : Theme.icon.btOff
                    title: "Bluetooth"
                    sub: !card.adapter ? "No adapter" : !card.adapter.enabled ? "Off" : card.btDev ? card.btDev.name : "On"
                    on: card.adapter?.enabled ?? false
                    menu: true; menuOpen: card.menu === "bt"; onMenuClicked: card.openMenu("bt")
                    onClicked: card.adapter.enabled = !card.adapter.enabled
                }
                Toggle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    usable: PowerProfiles.hasPerformanceProfile
                    icon: PowerProfiles.profile === PowerProfile.Performance ? "\u{f14de}" : PowerProfiles.profile === PowerProfile.PowerSaver ? "\u{f032a}" : "\u{f05d1}"
                    title: "Power Mode"
                    sub: PowerProfiles.profile === PowerProfile.Performance ? "Performance" : PowerProfiles.profile === PowerProfile.PowerSaver ? "Power saver" : "Balanced"
                    on: PowerProfiles.profile !== PowerProfile.Balanced
                    menu: true; menuOpen: card.menu === "power"; onMenuClicked: card.openMenu("power")
                    onClicked: card.openMenu("power")
                }
                Toggle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    icon: Notifs.dnd ? Theme.icon.dnd : Theme.icon.bell
                    title: "Do Not Disturb"
                    sub: Notifs.dnd ? "Silenced" : "Off"
                    on: Notifs.dnd
                    onClicked: Notifs.dnd = !Notifs.dnd
                }
                Toggle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    icon: Theme.icon.coffee
                    title: "Caffeine"
                    sub: Sys.caffeine ? "Staying awake" : "Off"
                    on: Sys.caffeine
                    onClicked: Sys.caffeine = !Sys.caffeine
                }
                Toggle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    icon: Theme.icon.darkMode
                    title: "Dark Style"
                    sub: Theme.dark ? "On" : "Off"
                    on: Theme.dark
                    onClicked: Theme.setDark(!Theme.dark)
                }
            }

            // brightness + volume, side by side, as tall as the toggle grid
            ColumnLayout {
                Layout.preferredHeight: grid.implicitHeight
                Layout.preferredWidth: Theme.fs(64) * 2 + Theme.fs(10)
                Layout.fillWidth: false
                Layout.alignment: Qt.AlignTop
                spacing: Theme.fs(8)
                RowLayout {
                    Layout.fillHeight: true
                    spacing: Theme.fs(10)
                    VSlide {
                        Layout.fillHeight: true
                        icon: Theme.icon.bright
                        value: card.brightness
                        onMoved: v => { card.brightness = Math.max(0.05, v); card.run("brightnessctl -q set " + Math.round(card.brightness * 100) + "%") }
                    }
                    VSlide {
                        Layout.fillHeight: true
                        icon: card.sink?.audio?.muted ? Theme.icon.volOff : Theme.icon.vol
                        value: card.sink?.audio?.muted ? 0 : (card.sink?.audio?.volume ?? 0)
                        onMoved: v => { if (card.sink?.audio) { card.sink.audio.muted = false; card.sink.audio.volume = v } }
                        onIconClicked: if (card.sink?.audio) card.sink.audio.muted = !card.sink.audio.muted
                    }
                }
                // sound devices dropdown
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.fs(30); radius: height / 2
                    color: card.menu === "sound" ? Theme.alpha(Theme.mauve, 0.22) : sndMa.containsMouse ? Theme.hover : Theme.alpha(Theme.surface, 0.6)
                    border.width: 1; border.color: card.menu === "sound" ? Theme.alpha(Theme.mauve, 0.6) : Theme.border
                    Row {
                        anchors.centerIn: parent; spacing: 4
                        Label { text: "Sound"; font.pixelSize: Theme.fs(11); color: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
                        Ico { text: "\u{f0140}"; rotation: card.menu === "sound" ? 180 : 0; color: Theme.muted; font.pixelSize: Theme.fs(14); anchors.verticalCenter: parent.verticalCenter
                              Behavior on rotation { NumberAnimation { duration: 150 } } }
                    }
                    MouseArea { id: sndMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.openMenu("sound") }
                }
            }
        }

        // ---------------- dropdowns (one at a time, like GNOME)
        WifiMenu { visible: card.menu === "wifi" }
        BtMenu { visible: card.menu === "bt" }
        MenuPanel {
            visible: card.menu === "power"
            icon: Theme.icon.perf; title: "Power Mode"
            subtitle: "Balance performance and battery life"
            settingsPage: "power"
            settingsLabel: "Power Settings"
            Repeater {
                model: [{ p: PowerProfile.Performance, t: "Performance", s: "Fastest, uses more battery", i: "\u{f14de}", c: Theme.red },
                        { p: PowerProfile.Balanced, t: "Balanced", s: "Standard performance and power use", i: "\u{f05d1}", c: Theme.mauve },
                        { p: PowerProfile.PowerSaver, t: "Power Saver", s: "Lower performance, longer battery", i: "\u{f032a}", c: Theme.green }]
                MenuItem {
                    required property var modelData
                    visible: modelData.p !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                    icon: modelData.i; title: modelData.t; subtitle: modelData.s; tint: modelData.c
                    checked: PowerProfiles.profile === modelData.p
                    onClicked: PowerProfiles.profile = modelData.p
                }
            }
        }

        // ---------------- GPU mode
        SoundMenu { visible: card.menu === "sound" }

        // ---------------- now playing (local players only)
        Rectangle {
            visible: card.player !== null && card.menu === ""
            Layout.fillWidth: true
            implicitHeight: Theme.fs(64)
            radius: Theme.fs(20)
            color: Theme.alpha(Theme.surface, 0.6)
            border.width: 1; border.color: Theme.border
            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 12 }
                spacing: Theme.fs(12)
                ClippingRectangle {
                    implicitWidth: Theme.fs(44); implicitHeight: implicitWidth; radius: Theme.fs(12)
                    color: "transparent"
                    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } } }
                    Ico { anchors.centerIn: parent; text: Theme.icon.music; color: Theme.base; font.pixelSize: Theme.fs(20); visible: npArt.status !== Image.Ready }
                    Image { id: npArt; anchors.fill: parent; source: card.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96) }
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Label { text: card.player?.trackTitle || "Unknown title"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Label { text: card.player?.trackArtist || card.player?.identity || ""; color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.fillWidth: true }
                }
                Repeater {
                    model: [["prev", Theme.icon.prev], ["play", card.player?.isPlaying ? Theme.icon.pause : Theme.icon.play], ["next", Theme.icon.next]]
                    Rectangle {
                        required property var modelData
                        readonly property bool main: modelData[0] === "play"
                        implicitWidth: Theme.fs(main ? 38 : 30); implicitHeight: implicitWidth; radius: width / 2
                        color: main ? "transparent" : npMa.containsMouse ? Theme.hover : "transparent"
                        gradient: main ? npG : null
                        Gradient { id: npG; orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                        Ico { anchors.centerIn: parent; text: modelData[1]; color: main ? Theme.base : Theme.text; font.pixelSize: Theme.fs(main ? 18 : 16) }
                        MouseArea { id: npMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: modelData[0] === "prev" ? card.player.previous() : modelData[0] === "next" ? card.player.next() : card.player.togglePlaying() }
                    }
                }
            }
        }

        // ---------------- GPU mode: segmented selector with a sliding highlight
        ColumnLayout {
            visible: card.gpuMode !== "" && card.menu === ""
            Layout.fillWidth: true
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 6; Layout.rightMargin: 6
                Ico { text: Theme.icon.gpuSwitch; color: Theme.muted; font.pixelSize: Theme.fs(14) }
                Label { text: "Graphics"; color: Theme.muted; font.pixelSize: Theme.fs(12); Layout.fillWidth: true }
                Label {
                    visible: card.gpuBusy || card.gpuPending !== ""
                    text: card.gpuBusy ? "Switching…" : "Restart to apply"
                    color: Theme.yellow; font.pixelSize: Theme.fs(12)
                    MouseArea { anchors.fill: parent; enabled: !card.gpuBusy; cursorShape: Qt.PointingHandCursor; onClicked: Power.show("reboot") }
                }
            }
            Rectangle {
                id: seg
                Layout.fillWidth: true
                implicitHeight: Theme.fs(40); radius: height / 2
                color: Theme.alpha(Theme.surface, 0.6)
                border.width: 1; border.color: Theme.border
                readonly property var modes: [{ m: "integrated", t: "Integrated" }, { m: "hybrid", t: "Hybrid" }, { m: "nvidia", t: "NVIDIA" }]
                readonly property int idx: Math.max(0, modes.findIndex(o => o.m === (card.gpuPending || card.gpuMode)))
                Rectangle {
                    y: 3; height: parent.height - 6; radius: height / 2
                    width: (seg.width - 6) / 3
                    x: 3 + width * seg.idx
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                }
                Row {
                    anchors.fill: parent; anchors.margins: 3
                    Repeater {
                        model: seg.modes
                        Item {
                            required property var modelData
                            required property int index
                            width: parent.width / 3; height: parent.height
                            Label { anchors.centerIn: parent; text: modelData.t; font.pixelSize: Theme.fs(12)
                                    color: index === seg.idx ? Theme.base : Theme.text; font.weight: index === seg.idx ? Font.DemiBold : Font.Normal }
                            MouseArea {
                                anchors.fill: parent; enabled: index !== seg.idx && !card.gpuBusy; cursorShape: Qt.PointingHandCursor
                                onClicked: { card.gpuBusy = true; gpuSwitch.mode = modelData.m; gpuSwitch.running = true }
                            }
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Bluetooth

// Floating top bar: workspaces + title | clock | stats, tray, bell, avatar.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    margins { top: 10; left: 16; right: 16 }
    implicitHeight: Math.max(44, Theme.fs(38))   // grows with GNOME text size
    exclusiveZone: implicitHeight - 4      // 12px gap to windows below (Hyprland adds gaps_out)
    color: "transparent"
    WlrLayershell.namespace: "rice-bar"

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property var bat: UPower.displayDevice
    readonly property real batPct: bat && bat.isPresent ? (bat.percentage > 1 ? bat.percentage / 100 : bat.percentage) : -1
    readonly property var btDev: Bluetooth.devices.values.find(d => d.connected) ?? null

    PwObjectTracker { objects: [bar.sink] }

    component Pill: Rectangle {
        height: bar.implicitHeight
        radius: height / 2
        color: Theme.panel
        border.width: 1
        border.color: Theme.border
    }

    // ---------------- left: logo + workspaces, window title
    Row {
        id: leftRow
        anchors.left: parent.left
        spacing: 8

        Pill {
            id: wsPill
            width: wsRow.width + 16
            Row {
                id: wsRow
                anchors.verticalCenter: parent.verticalCenter
                x: 8; spacing: 6

                Rectangle {
                    width: 30; height: 30; radius: 15
                    color: logoMa.containsMouse ? Theme.hover : "transparent"
                    Ico { anchors.centerIn: parent; text: Theme.icon.fedora; font.pixelSize: Theme.fs(18); color: Theme.sapphire }
                    MouseArea { id: logoMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Sys.toggle("system") }
                }

                Repeater {
                    model: 6
                    Rectangle {
                        id: ws
                        required property int index
                        readonly property int wsId: index + 1
                        readonly property var w: Hyprland.workspaces.values.find(x => x.id === wsId) ?? null
                        readonly property bool active: Hyprland.focusedWorkspace?.id === wsId
                        // one icon per app on this workspace (two kitty windows = one kitty icon), max 4
                        readonly property var apps: {
                            const ids = []
                            for (const t of (w ? w.toplevels.values : [])) {
                                const id = t.wayland?.appId ?? ""
                                if (id && !ids.includes(id)) ids.push(id)
                            }
                            return ids.slice(0, 4)
                        }
                        readonly property bool hasApps: apps.length > 0

                        anchors.verticalCenter: parent.verticalCenter
                        height: Theme.fs(24); radius: height / 2
                        width: hasApps ? appRow.width + Theme.fs(14) : active ? Theme.fs(40) : height
                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        color: active ? "transparent" : wsMa.containsMouse ? Theme.hover : hasApps ? Theme.subtle : "transparent"
                        gradient: active ? accent : null
                        Gradient { id: accent; orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }

                        Row {
                            id: appRow
                            visible: ws.hasApps
                            anchors.centerIn: parent; spacing: Theme.fs(5)
                            Repeater {
                                model: ws.apps
                                IconImage {
                                    required property string modelData
                                    implicitSize: Theme.fs(16)
                                    opacity: ws.active ? 1 : 0.7
                                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData)?.icon ?? modelData, "application-x-executable")
                                }
                            }
                        }
                        Label {   // empty workspace: just its number
                            visible: !ws.hasApps
                            anchors.centerIn: parent
                            text: ws.wsId
                            font.pixelSize: Theme.fs(12); font.weight: ws.active ? Font.Bold : Font.Normal
                            color: ws.active ? Theme.base : Theme.faint
                        }
                        MouseArea {
                            id: wsMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws.wsId + " })")
                        }
                    }
                }
            }
        }

        Pill {
            visible: title.text !== ""
            width: Math.max(0, Math.min(title.implicitWidth + 32, clockPill.x - wsPill.width - leftRow.spacing - Theme.gap))
            Label {
                id: title
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                color: Theme.muted
                text: {
                    const t = Hyprland.activeToplevel
                    if (!t || !Hyprland.focusedWorkspace || t.workspace !== Hyprland.focusedWorkspace) return ""
                    const app = t.wayland?.appId ?? ""
                    return (app ? app + ": " : "") + t.title
                }
            }
        }
    }

    // ---------------- center: clock, date, weather
    Pill {
        id: clockPill
        anchors.horizontalCenter: parent.horizontalCenter
        width: clockRow.width + 36
        border.color: clockMa.containsMouse ? Theme.mauve : Theme.border
        SystemClock { id: clock; precision: SystemClock.Minutes }
        Row {
            id: clockRow
            anchors.centerIn: parent; spacing: 10
            Label { text: Qt.formatDateTime(clock.date, "h:mm AP"); font.pixelSize: Theme.fs(15); font.weight: Font.DemiBold }
            Label { text: "·"; color: Theme.faint }
            Label { text: Qt.formatDateTime(clock.date, "ddd, MMM d"); color: Theme.muted }
            Label { text: "·"; color: Theme.faint; visible: Sys.weatherText !== "" }
            Ico { text: Sys.weatherIcon; color: Theme.yellow; visible: Sys.weatherText !== ""; anchors.verticalCenter: parent.verticalCenter }
            Label { text: Sys.weatherText; color: Theme.muted; visible: text !== "" }
        }
        MouseArea { id: clockMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Sys.toggle("calendar") }
    }

    // ---------------- right: glance stats, tray, bell, avatar
    Pill {
        anchors.right: parent.right
        width: rightRow.width + 24
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Sys.toggle("quick") }
        Row {
            id: rightRow
            anchors.verticalCenter: parent.verticalCenter
            x: 14; spacing: 14

            Row {
                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                Ico { text: Theme.icon.cpu; color: Theme.level(Sys.s.cpu); font.pixelSize: Theme.fs(15) }
                Label { text: Sys.s.cpu + "%" }
            }
            Row {
                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                Ico { text: Theme.icon.ram; color: Theme.level(Sys.memPct); font.pixelSize: Theme.fs(15) }
                Label { text: Sys.gib(Sys.s.memUsed) + "/" + Math.round(Sys.s.memTotal / 1073741824) + " GB" }
            }

            Rectangle { width: 1; height: 18; color: Theme.border; anchors.verticalCenter: parent.verticalCenter }

            // battery ring
            Row {
                visible: bar.batPct >= 0
                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                Item {
                    width: 20; height: 20
                    Canvas {
                        id: ring
                        anchors.fill: parent
                        property real p: bar.batPct
                        onPChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d"); c.reset(); c.lineWidth = 3; c.lineCap = "round"
                            c.strokeStyle = Theme.hover; c.beginPath(); c.arc(10, 10, 8, 0, 2 * Math.PI); c.stroke()
                            c.strokeStyle = p < 0.15 ? Theme.red : p < 0.3 ? Theme.yellow : Theme.green
                            c.beginPath(); c.arc(10, 10, 8, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * p); c.stroke()
                        }
                    }
                    Ico {
                        anchors.centerIn: parent; font.pixelSize: Theme.fs(10); color: Theme.yellow
                        text: Theme.icon.charging
                        visible: bar.bat && bar.bat.state === UPowerDeviceState.Charging
                    }
                }
                Label { text: Math.round(bar.batPct * 100) + "%" }
            }

            Ico {
                text: Sys.s.wifi ? Theme.icon.wifi : Theme.icon.wifiOff
                color: Sys.s.ssid ? Theme.text : Theme.faint
                anchors.verticalCenter: parent.verticalCenter
            }
            Ico {
                text: Bluetooth.defaultAdapter?.enabled ? Theme.icon.bt : Theme.icon.btOff
                color: bar.btDev ? Theme.sapphire : Bluetooth.defaultAdapter?.enabled ? Theme.text : Theme.faint
                anchors.verticalCenter: parent.verticalCenter
            }
            Item {
                implicitWidth: volRow.width; implicitHeight: volRow.height
                anchors.verticalCenter: parent.verticalCenter
                Row {
                    id: volRow; spacing: 5
                    Ico { text: bar.sink?.audio?.muted ? Theme.icon.volOff : Theme.icon.vol }
                    Label { text: Math.round((bar.sink?.audio?.volume ?? 0) * 100) + "%" }
                }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -7
                    onClicked: if (bar.sink?.audio) bar.sink.audio.muted = !bar.sink.audio.muted
                    onWheel: w => { if (bar.sink?.audio) bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))) }
                }
            }

            Ico {
                visible: Sys.caffeine
                text: Theme.icon.coffee; color: Theme.peach
                anchors.verticalCenter: parent.verticalCenter
            }

            // bell + badge
            Item {
                width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter
                Ico { anchors.centerIn: parent; text: Notifs.dnd ? Theme.icon.dnd : Theme.icon.bell }
                Rectangle {
                    visible: Notifs.count > 0
                    x: 10; y: -5; height: 15; width: Math.max(15, badge.implicitWidth + 8); radius: 8
                    color: Theme.red
                    Label { id: badge; anchors.centerIn: parent; text: Notifs.count; color: Theme.base; font.pixelSize: Theme.fs(10); font.weight: Font.Bold }
                }
                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Sys.toggle("notifs") }
            }

            ClippingRectangle {
                width: 30; height: 30; radius: 15
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.surface
                border.width: 1; border.color: Theme.mauve
                Image { anchors.fill: parent; source: "file:///var/lib/AccountsService/icons/" + Quickshell.env("USER"); fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(60, 60) }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Sys.toggle("quick") }
            }
        }
    }

    // ---------------- media playback progress line along the bottom of the bar
    Rectangle {
        visible: bar.player !== null && bar.player.length > 0
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 22 }
        height: 2; radius: 1
        width: (parent.width - 44) * (bar.player ? Math.min(1, bar.player.position / Math.max(1, bar.player.length)) : 0)
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
    }
    Timer {   // Mpris position is not pushed; poll it while playing
        running: bar.player?.isPlaying ?? false
        interval: 1000; repeat: true
        onTriggered: bar.player.positionChanged()
    }

    // Caffeine: block idle lock/suspend while on
    IdleInhibitor { window: bar; enabled: Sys.caffeine }

    // ---------------- popups
    Popup {
        bar: bar; name: "system"; side: "left"
        SystemCard { Layout.preferredWidth: Theme.fs(440) }
        MediaCard { Layout.preferredWidth: Theme.fs(440); Layout.preferredHeight: Theme.fs(290) }
    }
    Popup {
        bar: bar; name: "calendar"; side: "center"
        CalendarCard { Layout.preferredWidth: Theme.fs(290); Layout.preferredHeight: Theme.fs(270 + upcoming.length * 24) }
    }
    Popup {
        bar: bar; name: "notifs"; side: "right"
        NotifCard { Layout.preferredWidth: Theme.fs(340) }
    }
    Popup {
        bar: bar; name: "quick"; side: "right"
        QuickCard { Layout.preferredWidth: Theme.fs(380) }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets

// Sound dropdown: output device, per-app volume (every app playing sound), microphone level and input device.
MenuPanel {
    id: sm
    icon: Theme.icon.vol
    title: "Sound"
    subtitle: desc(Pipewire.defaultAudioSink)
    settingsPage: "sound"

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream && !(n.name || "").endsWith(".monitor"))
    readonly property var mic: Pipewire.defaultAudioSource
    // playback streams (apps making sound); tracked so their properties and volume are live
    readonly property var apps: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
    PwObjectTracker { objects: [sm.mic, ...sm.apps] }
    function appName(n) { const p = n.properties || {}; return p["application.name"] || n.description || n.name || "App" }
    function appIcon(n) { const p = n.properties || {}; return Sys.appIcon(p["application.icon-name"] || p["application.process.binary"] || appName(n)) }

    function desc(n) { return n ? (n.description || n.nickname || n.name) : "" }
    function outIcon(n) { const d = desc(n).toLowerCase(); return /head|bluez|buds|airpods/.test(d + (n?.name || "")) ? "\u{f02cb}" : /hdmi|displayport/.test(d) ? "\u{f0379}" : "\u{f04c3}" }

    Label { text: "Output"; color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.leftMargin: 10 }
    Repeater {
        model: sm.sinks
        MenuItem {
            required property var modelData
            icon: sm.outIcon(modelData)
            title: sm.desc(modelData)
            checked: Pipewire.defaultAudioSink === modelData
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
        }
    }

    Label { visible: sm.apps.length > 0; text: "Applications"; color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.leftMargin: 10; Layout.topMargin: 6 }
    Repeater {
        model: sm.apps
        RowLayout {
            id: app
            required property var modelData
            Layout.fillWidth: true
            Layout.leftMargin: 8; Layout.rightMargin: 4
            spacing: Theme.fs(8)
            // app icon: click to mute just this app
            Rectangle {
                implicitWidth: Theme.fs(30); implicitHeight: implicitWidth; radius: Theme.fs(9)
                color: muteMa.containsMouse ? Theme.hover : "transparent"
                IconImage { anchors.centerIn: parent; implicitSize: Theme.fs(20); source: sm.appIcon(app.modelData); opacity: app.modelData.audio.muted ? 0.35 : 1 }
                Ico { visible: app.modelData.audio.muted; anchors { right: parent.right; bottom: parent.bottom } text: Theme.icon.volOff; color: Theme.red; font.pixelSize: Theme.fs(12) }
                MouseArea { id: muteMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.modelData.audio.muted = !app.modelData.audio.muted }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 0
                Label { text: sm.appName(app.modelData); font.pixelSize: Theme.fs(11); elide: Text.ElideRight; Layout.fillWidth: true; color: Theme.muted }
                Slide {
                    Layout.fillWidth: true; Layout.preferredHeight: Theme.fs(26)
                    icon: app.modelData.audio.muted ? Theme.icon.volOff : Theme.icon.vol
                    value: app.modelData.audio.volume
                    onMoved: v => app.modelData.audio.volume = v
                }
            }
        }
    }

    Label { text: "Microphone"; color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.leftMargin: 10; Layout.topMargin: 6 }
    Slide {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        Layout.preferredHeight: Theme.fs(32)
        visible: sm.mic !== null
        icon: sm.mic?.audio?.muted ? "\u{f036d}" : "\u{f036c}"
        value: sm.mic?.audio?.volume ?? 0
        onMoved: v => { if (sm.mic?.audio) sm.mic.audio.volume = v }
    }
    Repeater {
        model: sm.sources.length > 1 ? sm.sources : []
        MenuItem {
            required property var modelData
            icon: "\u{f036c}"
            title: sm.desc(modelData)
            checked: Pipewire.defaultAudioSource === modelData
            onClicked: Pipewire.preferredDefaultAudioSource = modelData
        }
    }
}

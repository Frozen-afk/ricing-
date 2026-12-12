import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

// Sound dropdown: output device, microphone level and input device.
MenuPanel {
    id: sm
    icon: Theme.icon.vol
    title: "Sound"
    subtitle: desc(Pipewire.defaultAudioSink)
    settingsPage: "sound"

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream && !(n.name || "").endsWith(".monitor"))
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [sm.mic] }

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

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// On-screen display state: volume, mic mute, brightness, Caps Lock and Num Lock.
// Changes from anywhere (keys, apps, sliders) show the OSD for 1.5 s, like GNOME and its lock-keys extension.
Singleton {
    id: osd
    property bool shown: false
    property string icon
    property string label
    property real value: -1          // 0..1 for a bar, -1 for none
    property bool armed: false       // ignore the initial values at shell start

    function show(i, l, v) {
        if (!armed) return
        icon = i; label = l; value = v; shown = true; hide.restart()
    }
    Timer { id: hide; interval: 1500; onTriggered: osd.shown = false }
    Timer { interval: 2000; running: true; onTriggered: osd.armed = true }

    // ---- audio
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [osd.sink, osd.source] }
    function showVol() {
        const a = sink?.audio
        if (!a) return
        show(a.muted || a.volume === 0 ? Theme.icon.volOff : Theme.icon.vol, a.muted ? "Muted" : "Volume", a.muted ? 0 : a.volume)
    }
    Connections { target: osd.sink?.audio ?? null; function onVolumesChanged() { osd.showVol() } function onMutedChanged() { osd.showVol() } }
    Connections {
        target: osd.source?.audio ?? null
        function onMutedChanged() { osd.show(osd.source.audio.muted ? "\u{f036d}" : "\u{f036c}", osd.source.audio.muted ? "Microphone off" : "Microphone on", -1) }
    }

    // ---- brightness and lock keys: tiny sysfs files, polled (sysfs sends no change events)
    property string capsPath
    property string numPath
    property string blPath
    property real blMax: 1
    Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/leds/*::capslock/brightness | head -1; ls /sys/class/leds/*::numlock/brightness | head -1; b=$(ls -d /sys/class/backlight/* | head -1); echo $b; cat $b/max_brightness"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")
                osd.capsPath = l[0] || ""; osd.numPath = l[1] || ""
                osd.blPath = l[2] ? l[2] + "/brightness" : ""; osd.blMax = parseInt(l[3]) || 1
            }
        }
    }
    property int caps: -1
    property int num: -1
    property int bright: -1
    FileView { id: capsF; path: osd.capsPath; blockLoading: true }
    FileView { id: numF; path: osd.numPath; blockLoading: true }
    FileView { id: blF; path: osd.blPath; blockLoading: true }
    Timer {
        interval: 200; repeat: true; running: osd.capsPath !== "" || osd.blPath !== ""
        onTriggered: {
            capsF.reload(); numF.reload(); blF.reload()
            const c = parseInt(capsF.text()), n = parseInt(numF.text()), b = parseInt(blF.text())
            if (!isNaN(c) && c !== osd.caps) { if (osd.caps >= 0) osd.show("\u{f0632}", c ? "Caps Lock on" : "Caps Lock off", -1); osd.caps = c }
            if (!isNaN(n) && n !== osd.num) { if (osd.num >= 0) osd.show("\u{f03a0}", n ? "Num Lock on" : "Num Lock off", -1); osd.num = n }
            if (!isNaN(b) && b !== osd.bright) { if (osd.bright >= 0) osd.show(Theme.icon.bright, "Brightness", b / osd.blMax); osd.bright = b }
        }
    }
}

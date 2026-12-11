pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Catppuccin Mocha tokens from plan.md, section 2.
Singleton {
    readonly property color base: "#1e1e2e"
    readonly property color mantle: "#181825"
    readonly property color surface: "#313244"
    readonly property color overlay: "#45475a"
    readonly property color text: "#cdd6f4"
    readonly property color muted: "#a6adc8"
    readonly property color faint: "#6c7086"
    readonly property color mauve: "#cba6f7"
    readonly property color sapphire: "#74c7ec"
    readonly property color green: "#a6e3a1"
    readonly property color yellow: "#f9e2af"
    readonly property color red: "#f38ba8"
    readonly property color peach: "#fab387"

    readonly property color panel: Qt.rgba(0.118, 0.118, 0.180, 0.72)   // base 72%
    readonly property color card: Qt.rgba(0.192, 0.196, 0.267, 0.55)    // surface 55%
    readonly property color border: Qt.rgba(0.796, 0.651, 0.969, 0.25)  // mauve 25%

    readonly property int radiusWin: 14
    readonly property int radiusCard: 10
    readonly property int gap: 12
    readonly property int pad: 14

    // UI font and text size follow GNOME (font-name, Accessibility > Large Text), read at start.
    property string ui: "Inter"
    property int uiWeight: Font.Medium
    property real textScale: 1
    readonly property string mono: "JetBrainsMono Nerd Font"     // icons need the Nerd Font glyphs
    function fs(px) { return Math.round(px * textScale) }

    Process {
        running: true
        command: ["sh", "-c", "gsettings get org.gnome.desktop.interface font-name; gsettings get org.gnome.desktop.interface text-scaling-factor"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [font, scale] = text.trim().split("\n").map(l => l.replace(/'/g, ""))
                const f = font.split(" @")[0].replace(/\s+[\d.]+$/, "")       // drop axes and size
                const weights = { Thin: Font.Thin, ExtraLight: Font.ExtraLight, Light: Font.Light, Regular: Font.Normal,
                                  Medium: Font.Medium, SemiBold: Font.DemiBold, Bold: Font.Bold, ExtraBold: Font.ExtraBold, Black: Font.Black }
                const m = f.match(/^(.*?)\s+(Thin|ExtraLight|Light|Regular|Medium|SemiBold|Bold|ExtraBold|Black)$/)
                if (f) ui = m ? m[1] : f
                if (m) uiWeight = weights[m[2]]
                textScale = parseFloat(scale) || 1
            }
        }
    }

    // status color for a 0-100 load value
    function level(v) { return v >= 85 ? red : v >= 60 ? yellow : green }

    // Nerd Font icons (Material Design set)
    readonly property var icon: ({
        fedora: "", wifi: "\u{f05a9}", wifiOff: "\u{f05aa}", bt: "\u{f00af}", btOff: "\u{f00b2}",
        vol: "\u{f057e}", volOff: "\u{f0581}", bell: "\u{f009a}", bellOff: "\u{f009b}", dnd: "\u{f00a0}",
        cpu: "\u{f061a}", ram: "\u{f035b}", gpu: "\u{f08ae}", disk: "\u{f02ca}", temp: "\u{f050f}",
        timer: "\u{f051b}", music: "\u{f075a}", play: "\u{f040a}", pause: "\u{f03e4}",
        next: "\u{f04ad}", prev: "\u{f04ae}", shuffle: "\u{f049f}", repeat: "\u{f0456}",
        lock: "\u{f033e}", logout: "\u{f0343}", sleep: "\u{f0904}", reboot: "\u{f0709}", power: "\u{f0425}",
        bright: "\u{f00df}", perf: "\u{f04c5}", down: "\u{f01da}", up: "\u{f0552}", close: "\u{f0156}",
        calendar: "\u{f00ed}", charging: "\u{f140b}", coffee: "\u{f0176}", gpuSwitch: "\u{f0fb2}",
        windows: "\u{f05b3}", chip: "\u{f061a}", firmware: "\u{f0493}", fedora2: "\uf30a", clipboard: "\u{f014d}",
        sunny: "\u{f0599}", night: "\u{f0594}", partly: "\u{f0595}", cloudy: "\u{f0590}",
        rain: "\u{f0597}", snow: "\u{f0598}", fog: "\u{f0591}", storm: "\u{f0593}"
    })
}

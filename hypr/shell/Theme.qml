pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Catppuccin: Mocha when GNOME's Dark Style is on, Latte when it is off.
Singleton {
    id: th
    property bool dark: true
    function pick(d, l) { return dark ? d : l }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property color base:     pick("#1e1e2e", "#eff1f5")
    readonly property color mantle:   pick("#181825", "#e6e9ef")
    readonly property color surface:  pick("#313244", "#ccd0da")
    readonly property color overlay:  pick("#45475a", "#bcc0cc")
    readonly property color text:     pick("#cdd6f4", "#4c4f69")
    readonly property color muted:    pick("#a6adc8", "#6c6f85")
    readonly property color faint:    pick("#6c7086", "#9ca0b0")
    readonly property color mauve:    pick("#cba6f7", "#8839ef")
    readonly property color sapphire: pick("#74c7ec", "#209fb5")
    readonly property color green:    pick("#a6e3a1", "#40a02b")
    readonly property color pink:     pick("#f5c2e7", "#ea76cb")
    readonly property color teal:     pick("#94e2d5", "#179299")
    readonly property color yellow:   pick("#f9e2af", "#df8e1d")
    readonly property color red:      pick("#f38ba8", "#d20f39")
    readonly property color peach:    pick("#fab387", "#fe640b")

    readonly property color panel:  alpha(base, pick(0.72, 0.78))
    readonly property color card:   alpha(surface, 0.55)
    readonly property color border: alpha(mauve, 0.25)
    readonly property color hover:  dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.07)   // hover fills, slider tracks
    readonly property color subtle: dark ? Qt.rgba(1, 1, 1, 0.04) : Qt.rgba(0, 0, 0, 0.04)

    // follow GNOME's color-scheme live (the Dark Style toggle here writes the same setting)
    Process {
        running: true
        command: ["sh", "-c", "gsettings get org.gnome.desktop.interface color-scheme; exec gsettings monitor org.gnome.desktop.interface color-scheme"]
        stdout: SplitParser { onRead: line => th.dark = line.includes("prefer-dark") }
    }
    function setDark(on) {
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", on ? "prefer-dark" : "default"])
    }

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
        calendar: "\u{f00ed}", charging: "\u{f140b}", coffee: "\u{f0176}", darkMode: "\u{f050e}", gpuSwitch: "\u{f0fb2}",
        windows: "\u{f05b3}", chip: "\u{f061a}", firmware: "\u{f0493}", fedora2: "\uf30a", clipboard: "\u{f014d}",
        sunny: "\u{f0599}", night: "\u{f0594}", partly: "\u{f0595}", cloudy: "\u{f0590}",
        rain: "\u{f0597}", snow: "\u{f0598}", fog: "\u{f0591}", storm: "\u{f0593}"
    })
}

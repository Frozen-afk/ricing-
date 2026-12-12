pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Dark colours come from the chosen scheme (themes/<name>.colors, picked with Super+T / scripts/theme.sh);
// light mode (GNOME Dark Style off) is Catppuccin Latte for every scheme.
// "mauve" and "sapphire" are the scheme's two accent colours (the names stay for the existing code).
Singleton {
    id: th
    property bool dark: true
    function pick(d, l) { return dark ? d : l }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    // every scheme: [{ name, label, wallpaper, pal: { key: "#hex" } }], read once from themes/
    property var themes: []
    property string current: "catppuccin"
    readonly property var scheme: themes.find(t => t.name === current) ?? themes.find(t => t.name === "catppuccin") ?? { pal: {}, wallpaper: "night.png" }
    readonly property string wallpaper: Quickshell.shellDir + "/../wallpapers/" + (scheme.wallpaper || "night.png")
    function c(key, light) { return dark ? (scheme.pal[key] ?? "#888888") : light }
    function apply(name) { Quickshell.execDetached([Quickshell.shellDir + "/../scripts/theme.sh", name]) }

    Process {
        running: true
        command: ["sh", "-c", "cd \"$0\" && for f in *.colors; do echo \"@@${f%.colors}\"; cat \"$f\"; done", Quickshell.shellDir + "/../themes"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const line of text.split("\n")) {
                    if (line.startsWith("@@")) { out.push({ name: line.slice(2), label: line.slice(2), wallpaper: "", pal: {} }); continue }
                    const m = line.match(/^\s*(\w+)\s*=\s*(.+?)\s*$/)
                    if (!m || !out.length) continue
                    const t = out[out.length - 1]
                    if (m[1] === "label" || m[1] === "wallpaper") t[m[1]] = m[2]; else t.pal[m[1]] = m[2]
                }
                const order = ["catppuccin", "rosepine", "tokyonight", "kanagawa", "everforest"]
                out.sort((a, b) => (order.indexOf(a.name) + 1 || 99) - (order.indexOf(b.name) + 1 || 99))
                th.themes = out
            }
        }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/rice/theme"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: th.current = text().trim() || "catppuccin"
    }

    readonly property color base:     c("base", "#eff1f5")
    readonly property color mantle:   c("mantle", "#e6e9ef")
    readonly property color surface:  c("surface", "#ccd0da")
    readonly property color overlay:  c("overlay", "#bcc0cc")
    readonly property color text:     c("text", "#4c4f69")
    readonly property color muted:    c("muted", "#6c6f85")
    readonly property color faint:    c("faint", "#9ca0b0")
    readonly property color mauve:    c("accent", "#8839ef")
    readonly property color sapphire: c("accent2", "#209fb5")
    readonly property color green:    c("green", "#40a02b")
    readonly property color pink:     c("pink", "#ea76cb")
    readonly property color teal:     c("teal", "#179299")
    readonly property color yellow:   c("yellow", "#df8e1d")
    readonly property color red:      c("red", "#d20f39")
    readonly property color peach:    c("peach", "#fe640b")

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

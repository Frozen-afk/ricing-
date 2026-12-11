pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// System stats (from scripts/stats.sh), short history for sparklines, weather, and dashboard state.
Singleton {
    id: root

    // Which bar popup is open: "", "system", "calendar", "notifs" or "quick".
    property string panel: ""
    property bool caffeine: false
    property string panelMonitor: ""      // monitor the popup opens on (the focused one when toggled)
    function toggle(name) {
        panelMonitor = Hyprland.focusedMonitor?.name ?? ""
        panel = panel === name ? "" : name
    }

    property var s: ({ cpu: 0, memUsed: 0, memTotal: 1, gpu: 0, disk: 0, cpuTemp: 0, sysTemp: 0, down: 0, up: 0, uptime: 0, ssid: "", wifi: false })
    readonly property int memPct: Math.round(100 * s.memUsed / s.memTotal)

    readonly property int histLen: 30   // 30 samples x 2 s = 60 s
    property var cpuHist: []
    property var memHist: []
    property var gpuHist: []
    property var downHist: []
    property var upHist: []

    property string weatherText: ""
    property string weatherIcon: Theme.icon.partly

    function push(arr, v) { const a = arr.slice(-(histLen - 1)); a.push(v); return a }

    function gib(n) { return (n / 1073741824).toFixed(1) }
    function rate(n) {
        if (n >= 1048576) return (n / 1048576).toFixed(1) + " MB/s"
        if (n >= 1024) return Math.round(n / 1024) + " KB/s"
        return n + " B/s"
    }
    function uptimeText() {
        const h = Math.floor(s.uptime / 3600), m = Math.floor(s.uptime % 3600 / 60)
        return h > 0 ? h + "h " + m + "m" : m + "m"
    }

    Process {
        running: true
        command: [Quickshell.shellDir + "/scripts/stats.sh"]
        onExited: running = true
        stdout: SplitParser {
            onRead: data => {
                let j
                try { j = JSON.parse(data) } catch (e) { return }
                root.s = j
                root.cpuHist = root.push(root.cpuHist, j.cpu)
                root.memHist = root.push(root.memHist, Math.round(100 * j.memUsed / j.memTotal))
                root.gpuHist = root.push(root.gpuHist, j.gpu)
                root.downHist = root.push(root.downHist, j.down)
                root.upHist = root.push(root.upHist, j.up)
            }
        }
    }

    // Weather from wttr.in (location guessed from your IP), every 30 minutes.
    Process {
        id: weather
        running: true
        command: ["curl", "-sf", "--max-time", "10", "https://wttr.in/?format=%C|%t"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("|")
                if (parts.length !== 2) return
                root.weatherText = parts[1].replace("+", "")
                const c = parts[0].toLowerCase()
                const night = new Date().getHours() >= 19 || new Date().getHours() < 6
                root.weatherIcon = c.includes("thunder") ? Theme.icon.storm
                    : c.includes("snow") || c.includes("sleet") ? Theme.icon.snow
                    : c.includes("rain") || c.includes("drizzle") || c.includes("shower") ? Theme.icon.rain
                    : c.includes("fog") || c.includes("mist") || c.includes("haze") ? Theme.icon.fog
                    : c.includes("overcast") || c.includes("cloudy") && !c.includes("partly") ? Theme.icon.cloudy
                    : c.includes("partly") ? Theme.icon.partly
                    : night ? Theme.icon.night : Theme.icon.sunny
            }
        }
    }
    Timer { interval: 30 * 60 * 1000; repeat: true; running: true; onTriggered: weather.running = true }

    IpcHandler {
        target: "panel"
        function toggle(name: string): void { root.toggle(name) }
        function close(): void { root.panel = "" }
    }
}

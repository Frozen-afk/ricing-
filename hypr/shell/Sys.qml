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
    // open a GNOME Settings page (gnome-control-center only runs when it believes it is in GNOME)
    function openSettings(page) {
        panel = ""
        Quickshell.execDetached(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center"].concat(page ? [page] : []))
    }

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

    // Icon for a window's app id. Tries the desktop entry, then the id itself, then its last part
    // ("com.microsoft.VSCode" -> "vscode"), so apps whose id and icon name differ still get an icon.
    // fallback=false returns "" when nothing matches (caller draws its own placeholder).
    // Also matches by command name, so process names like "papers" find org.gnome.Papers.
    function appIcon(id, fallback = true) {
        const generic = () => fallback ? "file:///usr/share/icons/Adwaita/scalable/mimetypes/application-x-executable.svg" : ""
        if (!id) return generic()
        const last = id.split(".").pop()
        const entry = DesktopEntries.heuristicLookup(id) ?? DesktopEntries.heuristicLookup(last)
            ?? DesktopEntries.applications.values.find(e => {
                const cmd = (e.command?.[0] ?? (e.execString || "").split(" ")[0]).split("/").pop()
                return cmd === id || cmd === id.toLowerCase()
            })
        for (const name of [entry?.icon, id, id.toLowerCase(), last, last.toLowerCase()]) {
            if (!name) continue
            const path = Quickshell.iconPath(name, true)
            if (path) return path
        }
        return generic()
    }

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
    // weather = { temp, feels, humidity, wind, desc, area, days: [{ date, max, min, desc, icon }] }
    property var weather: null
    function weatherIconFor(desc, night) {
        const c = (desc || "").toLowerCase()
        return c.includes("thunder") ? Theme.icon.storm
            : c.includes("snow") || c.includes("sleet") || c.includes("ice") ? Theme.icon.snow
            : c.includes("rain") || c.includes("drizzle") || c.includes("shower") ? Theme.icon.rain
            : c.includes("fog") || c.includes("mist") || c.includes("haze") || c.includes("smok") ? Theme.icon.fog
            : c.includes("overcast") || (c.includes("cloud") && !c.includes("partly")) ? Theme.icon.cloudy
            : c.includes("partly") ? Theme.icon.partly
            : night ? Theme.icon.night : Theme.icon.sunny
    }
    Process {
        id: weatherProc
        running: true
        command: ["curl", "-sf", "--max-time", "15", "https://wttr.in/?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d
                try { d = JSON.parse(text) } catch (e) { return }
                const c = d.current_condition?.[0]
                if (!c) return
                const h = new Date().getHours()
                const desc = c.weatherDesc?.[0]?.value ?? ""
                root.weather = {
                    temp: c.temp_C, feels: c.FeelsLikeC, humidity: c.humidity, wind: c.windspeedKmph, desc: desc,
                    area: d.nearest_area?.[0]?.areaName?.[0]?.value ?? "",
                    days: (d.weather || []).map(w => {
                        const wd = w.hourly?.[4]?.weatherDesc?.[0]?.value ?? ""
                        return { date: w.date, max: w.maxtempC, min: w.mintempC, desc: wd, icon: root.weatherIconFor(wd, false) }
                    })
                }
                root.weatherText = c.temp_C + "°C"
                root.weatherIcon = root.weatherIconFor(desc, h >= 19 || h < 6)
            }
        }
    }
    Timer { interval: 30 * 60 * 1000; repeat: true; running: true; onTriggered: weatherProc.running = true }

    IpcHandler {
        target: "panel"
        function toggle(name: string): void { root.toggle(name) }
        function close(): void { root.panel = "" }
    }
}

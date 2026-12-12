pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Screenshot UI state (GNOME style): freezes the focused monitor, then ShotUI lets you pick an area,
// the whole screen or a window. Nothing is captured until you press the capture button or Enter.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/rice-shot"
    readonly property string script: Quickshell.shellDir + "/../scripts/screenshot.sh"
    property string mode: "selection"         // selection | screen | window
    property bool pointer: false              // include the mouse pointer
    property var mon: null                    // { name, w, h, scale }
    property var wins: []                     // [{ x, y, w, h, title, cls }], newest focus first
    property int stamp: 0                     // changes per freeze, so the image reloads
    property rect sel: Qt.rect(0, 0, 0, 0)    // last selection, kept between uses like GNOME

    function open() {
        if (Sys.panel === "screenshot" || freezer.running) return
        freezer.running = true
    }
    Process {
        id: freezer
        command: [root.script, "freeze", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                let d
                try { d = JSON.parse(text) } catch (e) { return }
                root.mon = d.mon; root.wins = d.wins; root.stamp++
                if (root.sel.width < 8 || root.sel.x + root.sel.width > d.mon.w / d.mon.scale || root.sel.y + root.sel.height > d.mon.h / d.mon.scale) {
                    const w = d.mon.w / d.mon.scale, h = d.mon.h / d.mon.scale
                    root.sel = Qt.rect(Math.round(w / 4), Math.round(h / 4), Math.round(w / 2), Math.round(h / 2))
                }
                Sys.panelMonitor = d.mon.name
                Sys.panel = "screenshot"
            }
        }
    }

    // r in logical pixels of the monitor; null = whole screen
    // text = true: read the text in the area and copy it instead of saving an image
    function capture(r, text) {
        const src = dir + (pointer && !text ? "/cursor.png" : "/plain.png")
        const s = mon.scale
        const args = [script, text ? "ocr" : "save", src]
        if (r) args.push([r.x, r.y, r.width, r.height].map(v => Math.round(v * s)).join(","))
        Sys.panel = ""
        Quickshell.execDetached(args)
    }

    IpcHandler {
        target: "shot"
        function open(): void { root.open() }
    }
}

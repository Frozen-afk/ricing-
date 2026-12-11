pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Clipboard history (cliphist), like GNOME's Clipboard Indicator: text and images, pins, search,
// private mode. The wl-paste watcher runs here, so private mode simply stops it.
Singleton {
    id: root

    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/rice-clip"
    readonly property string script: Quickshell.shellDir + "/scripts/clip.sh"
    property bool available: true
    property bool privateMode: false
    // [{ id, text, image (file url or ""), info ("PNG · 1920×1080 · 120 KiB") }]
    property var items: []
    // [{ text } or { image: path }], newest first, kept in ~/.local/share/rice-clip/pins.json
    property var pins: []

    // ---- watcher: stores every copy (text and images); cliphist keeps the newest 200
    Process {
        id: watcher
        running: root.available && !root.privateMode
        // a watcher left over from a crashed or restarted shell is stopped first, so copies are not stored twice
        command: ["sh", "-c", "pkill -f '^(/usr/bin/)?wl-paste --watch cliphist'; exec wl-paste --watch cliphist -max-items 200 store"]
        onExited: code => { if (code === 127) root.available = false }
    }
    Process {
        id: check
        running: true
        command: ["sh", "-c", "command -v cliphist && command -v wl-paste"]
        onExited: code => root.available = code === 0
    }

    // ---- history
    function refresh() { lister.running = true }
    Process {
        id: lister
        command: [root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const re = /^\[\[ binary data (.+?) (png|jpeg|jpg|bmp|webp|gif) (\d+x\d+) \]\]$/
                root.items = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const tab = l.indexOf("\t"), id = l.slice(0, tab), body = l.slice(tab + 1)
                    const m = body.match(re)
                    return m ? { id, text: "", ext: m[2], image: "file://" + root.cacheDir + "/" + id + "." + m[2],
                                 info: m[2].toUpperCase() + " · " + m[3].replace("x", "×") + " · " + m[1] }
                             : { id, text: body, image: "", info: "" }
                })
            }
        }
    }

    // ---- actions (sh -c with "$1" so no text ever becomes shell code)
    function run(script, ...args) {
        const p = runner.createObject(root, { command: ["sh", "-c", script, "sh", ...args] })
        p.exited.connect(() => { p.destroy(); root.refresh() })
        p.running = true
    }
    Component { id: runner; Process {} }

    function copy(item) {
        if (item.id !== undefined) run('cliphist decode "$1" | wl-copy', item.id)
        else if (item.image) run('wl-copy < "$1"', item.image)
        else run('printf %s "$1" | wl-copy', item.text)
    }
    // copy, close the popup, then press Ctrl+V in the window underneath
    function paste(item) {
        copy(item)
        Sys.panel = ""
        pasteTimer.restart()
    }
    Timer { id: pasteTimer; interval: 180; onTriggered: Hyprland.dispatch('hl.dsp.send_shortcut({ mods = "CTRL", key = "V" })') }

    function remove(item) { run('cliphist list | awk -F "\t" -v id="$1" \'$1 == id\' | cliphist delete', item.id) }
    function clear() { run("cliphist wipe") }

    // ---- pins
    FileView {
        id: pinFile
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/rice-clip/pins.json"
        onLoaded: { try { root.pins = JSON.parse(text()) } catch (e) { root.pins = [] } }
    }
    function savePins(list) { pins = list; pinFile.setText(JSON.stringify(list)) }
    function isPinned(item) { return !item.image && pins.some(p => p.text === item.text) }
    Process {
        id: pinner
        stdout: StdioCollector {
            onStreamFinished: { const path = text.trim(); if (path) root.savePins([{ image: path }, ...root.pins]) }
        }
    }
    function pin(item) {
        if (item.image) { pinner.command = [script, "pin-image", item.id, item.ext]; pinner.running = true }
        else if (!isPinned(item)) savePins([{ text: item.text }, ...pins])
    }
    function unpin(index) {
        const p = pins[index]
        if (p.image) run('rm -f "$1"', p.image)
        savePins(pins.filter((_, i) => i !== index))
    }

    Component.onCompleted: refresh()
}

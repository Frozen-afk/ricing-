pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Session actions (lock, suspend, log out, restart, restart to another OS, firmware setup, shut down).
// Anything that closes your apps goes through a confirmation screen first (SessionMenu.qml).
Singleton {
    id: root

    // UEFI boot entries other than this OS, like the Custom Reboot extension: [{ id, name }]
    property var bootTargets: []
    // action waiting for confirmation: { key, target } or null
    property var pending: null

    function info(key, target) {
        const apps = openApps().length
        const closes = apps ? apps + (apps === 1 ? " open app" : " open apps") + " will be closed. Save your work first." : "No apps are open."
        switch (key) {
        case "lock":     return { title: "Lock", icon: Theme.icon.lock, tint: Theme.mauve, confirm: false, key: "L" }
        case "suspend":  return { title: "Suspend", icon: Theme.icon.sleep, tint: Theme.sapphire, confirm: false, key: "S" }
        case "logout":   return { title: "Log out", icon: Theme.icon.logout, tint: Theme.green, confirm: true, key: "O",
                                  ask: "Log out?", desc: "You'll return to the login screen. " + closes }
        case "reboot":   return { title: "Restart", icon: Theme.icon.reboot, tint: Theme.yellow, confirm: true, key: "R",
                                  ask: "Restart?", desc: "Fedora will restart. " + closes }
        case "poweroff": return { title: "Shut down", icon: Theme.icon.power, tint: Theme.red, confirm: true, key: "P",
                                  ask: "Shut down?", desc: "The computer will turn off. " + closes }
        case "boot":     return { title: target.name, icon: /windows/i.test(target.name) ? Theme.icon.windows : Theme.icon.reboot,
                                  tint: Theme.sapphire, confirm: true, ask: "Restart to " + target.name + "?",
                                  desc: "Boots it once; the next restart goes back to Fedora. " + closes }
        case "firmware": return { title: "Firmware setup", icon: Theme.icon.firmware, tint: Theme.peach, confirm: true,
                                  ask: "Restart to firmware setup?", desc: "Opens the UEFI / BIOS settings. " + closes }
        }
        return null
    }

    // distinct app ids of open windows
    function openApps() {
        const ids = Hyprland.toplevels.values.map(t => t.wayland?.appId ?? "").filter(id => id)
        return [...new Set(ids)]
    }

    // open the session screen; with a key, go straight to that action's confirmation
    function show(key, target) {
        pending = key ? { key, target: target ?? null } : null
        if (key && !info(key, target).confirm) return perform(key, target)
        Sys.panelMonitor = Hyprland.focusedMonitor?.name ?? ""
        Sys.panel = "session"
    }
    function toggle() { if (Sys.panel === "session") Sys.panel = ""; else show() }

    function perform(key, target) {
        pending = null
        Sys.panel = ""
        const cmd = {
            lock: "pidof hyprlock || hyprlock -c ~/.config/hypr/hyprlock.conf",
            suspend: "systemctl suspend",
            logout: "hyprctl dispatch 'hl.dsp.exit()'",
            reboot: "systemctl reboot",
            poweroff: "systemctl poweroff",
            firmware: "systemctl reboot --firmware-setup",
            boot: target ? "pkexec efibootmgr -q -n " + target.id + " && systemctl reboot" : ""
        }[key]
        // short delay so the overlay is gone before the lock screen or polkit prompt appears
        if (cmd) Quickshell.execDetached(["sh", "-c", "sleep 0.25; " + cmd])
    }

    // qs ipc call power ask reboot   (or lock, suspend, logout, poweroff, firmware; "" for the menu)
    IpcHandler {
        target: "power"
        function ask(key: string): void { root.show(key) }
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v efibootmgr >/dev/null && efibootmgr"]
        stdout: StdioCollector {
            onStreamFinished: {
                const cur = (text.match(/BootCurrent:\s*(\w+)/) || [])[1]
                const curName = (text.match(new RegExp("^Boot" + cur + "\\*\\s+([^\\t]+)", "m")) || [])[1]
                const seen = { [curName]: true }      // hide entries that boot the OS we are in
                root.bootTargets = text.split("\n")
                    .map(l => l.match(/^Boot([0-9A-Fa-f]{4})\*\s+([^\t]+)/))
                    .filter(m => m && m[1] !== cur && !/^EFI (USB|DVD|Network)|^UEFI/.test(m[2]))
                    .filter(m => !seen[m[2]] && (seen[m[2]] = true))
                    .map(m => ({ id: m[1], name: m[2].trim() }))
            }
        }
    }
}

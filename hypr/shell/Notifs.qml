pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification daemon for this session: keeps history for the bell, pops toasts unless DND is on.
Singleton {
    id: root

    property bool dnd: false
    property var popups: []
    readonly property var list: server.trackedNotifications.values
    readonly property int count: list.length

    // image hint, then app icon (a theme name or a file path), then a generic icon
    function iconFor(n) {
        if (n.image) return n.image
        const i = n.appIcon || n.desktopEntry
        if (i && i.startsWith("/")) return "file://" + i
        return Quickshell.iconPath(i, "dialog-information")
    }
    function drop(n) { popups = popups.filter(x => x !== n) }
    function clearAll() { for (const n of list.slice()) n.dismiss() }

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            n.tracked = true
            n.closed.connect(() => root.drop(n))
            if (!root.dnd) root.popups = [...root.popups, n]
        }
    }
}

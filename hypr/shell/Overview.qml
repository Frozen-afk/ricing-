import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

// Workspace overview (Super+Tab, or swipe up with 3 fingers): every workspace as a frosted tile with
// live window previews. Click a window to focus it, click a tile to go there, drag a window onto
// another tile to move it, type 1-9 to jump, Esc / click outside to close.
PanelWindow {
    id: ov
    required property var modelData
    screen: modelData
    readonly property var hmon: Hyprland.monitors.values.find(m => m.name === modelData.name) ?? null
    readonly property bool open: Sys.panel === "overview" && Hyprland.focusedMonitor?.name === modelData.name
    visible: false
    onOpenChanged: {
        if (open) { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces(); Hyprland.refreshMonitors(); visible = true }
        else hideLater.restart()
    }
    Timer { id: hideLater; interval: 200; onTriggered: if (!ov.open) ov.visible = false }

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-overview"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function close() { Sys.panel = "" }
    function run(d) { Hyprland.dispatch(d) }
    function addr(t) { const a = String(t.address); return a.startsWith("0x") ? a : "0x" + a }

    // monitor geometry (logical px) to scale window positions into the tiles
    readonly property var mon: hmon?.lastIpcObject ?? ({ x: 0, y: 0, width: screen.width, height: screen.height, scale: 1 })
    readonly property real monW: (mon.transform % 2 ? mon.height : mon.width) / (mon.scale || 1)
    readonly property real monH: (mon.transform % 2 ? mon.width : mon.height) / (mon.scale || 1)

    readonly property var wins: Hyprland.toplevels.values.filter(t => {
        const o = t.lastIpcObject
        return o && o.workspace && o.workspace.id > 0 && o.mapped !== false && (!o.monitor || !hmon || o.monitor === hmon.id)
    })
    readonly property int count: Math.min(9, Math.max(6, Hyprland.focusedWorkspace?.id ?? 1,
        ...wins.map(t => t.lastIpcObject.workspace.id)))
    readonly property int activeWs: hmon?.activeWorkspace?.id ?? Hyprland.focusedWorkspace?.id ?? 1

    // backdrop (blurred by the qs-blur layer rule)
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.base, 0.55)
        opacity: ov.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        MouseArea { anchors.fill: parent; onClicked: ov.close() }
    }

    Item {
        anchors.fill: parent
        focus: ov.open
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape || e.key === Qt.Key_Tab) { ov.close(); e.accepted = true }
            else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { ov.run("hl.dsp.focus({ workspace = " + (e.key - Qt.Key_0) + " })"); ov.close() }
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Left) {
                const n = ((ov.activeWs - 1 + (e.key === Qt.Key_Right ? 1 : -1) + ov.count) % ov.count) + 1
                ov.run("hl.dsp.focus({ workspace = " + n + " })")
            }
            else if (e.key === Qt.Key_Return) ov.close()
        }
    }

    ColumnLayout {
        id: content
        anchors.centerIn: parent
        spacing: Theme.fs(14)
        scale: ov.open ? 1 : 0.94
        opacity: ov.open ? 1 : 0
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180 } }

        RowLayout {
            Layout.fillWidth: true
            Ico { text: "\u{f0570}"; color: Theme.mauve; font.pixelSize: Theme.fs(20) }
            Label { text: "Workspaces"; font.pixelSize: Theme.fs(18); font.weight: Font.Bold; Layout.fillWidth: true }
            Label { text: "click to focus · drag to move · 1–9 to jump · Esc to close"; color: Theme.faint; font.pixelSize: Theme.fs(12) }
        }

        Grid {
            id: grid
            columns: 3
            spacing: Theme.fs(14)
            readonly property real cellW: Math.min(ov.width * 0.27, (ov.height * 0.78 / Math.ceil(ov.count / 3) - Theme.fs(14)) * ov.monW / ov.monH)
            readonly property real cellH: cellW * ov.monH / ov.monW

            Repeater {
                id: cells
                model: ov.count
                Rectangle {
                    id: cell
                    required property int index
                    readonly property int ws: index + 1
                    readonly property bool current: ws === ov.activeWs
                    readonly property var mine: ov.wins.filter(t => t.lastIpcObject.workspace.id === cell.ws)
                    width: grid.cellW; height: grid.cellH
                    radius: Theme.fs(16)
                    color: Theme.alpha(Theme.surface, 0.45)
                    border.width: current ? 2 : 1
                    border.color: current ? Theme.mauve : dropHover ? Theme.sapphire : Theme.border
                    property bool dropHover: false
                    property bool dragging: false
                    z: dragging ? 10 : 0                 // a dragged window stays above the other tiles

                    // the scheme's wallpaper, faint, so tiles read as little desktops
                    ClippingRectangle {
                        anchors.fill: parent; anchors.margins: 1; radius: parent.radius; color: "transparent"; opacity: 0.35
                        Image { anchors.fill: parent; source: Theme.wallpaper; sourceSize.width: 480; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { ov.run("hl.dsp.focus({ workspace = " + cell.ws + " })"); ov.close() }
                    }
                    Label {
                        anchors { left: parent.left; bottom: parent.bottom; margins: Theme.fs(10) }
                        text: cell.ws; font.pixelSize: Theme.fs(22); font.weight: Font.Bold
                        color: cell.current ? Theme.mauve : Theme.faint; opacity: 0.9
                    }
                    Label {
                        visible: cell.mine.length === 0
                        anchors.centerIn: parent; text: "Empty"; color: Theme.faint; font.pixelSize: Theme.fs(12)
                    }

                    Repeater {
                        model: cell.mine
                        Item {
                            id: win
                            required property var modelData
                            readonly property var o: modelData.lastIpcObject
                            readonly property real sx: cell.width / ov.monW
                            readonly property real sy: cell.height / ov.monH
                            // home position, restored after a drag
                            function home() {
                                x = Qt.binding(() => (o.at[0] - ov.mon.x) * sx)
                                y = Qt.binding(() => (o.at[1] - ov.mon.y) * sy)
                            }
                            Component.onCompleted: home()
                            width: Math.max(Theme.fs(40), o.size[0] * sx)
                            height: Math.max(Theme.fs(30), o.size[1] * sy)
                            z: hov.drag.active ? 100 : o.floating ? 2 : 1

                            Rectangle {
                                id: frame
                                anchors.fill: parent
                                radius: Theme.fs(8)
                                color: Theme.alpha(Theme.base, 0.85)
                                border.width: hov.containsMouse ? 2 : 1
                                border.color: hov.containsMouse ? Theme.sapphire : Theme.alpha(Theme.text, 0.15)
                                clip: true
                                ScreencopyView {
                                    id: shot
                                    anchors.fill: parent; anchors.margins: 1
                                    captureSource: ov.visible ? win.modelData.wayland : null
                                    live: ov.open
                                    paintCursor: false
                                }
                                // icon (centre) when there is no preview, small corner badge when there is
                                IconImage {
                                    implicitSize: shot.hasContent ? Theme.fs(20) : Math.min(Theme.fs(36), parent.height * 0.5)
                                    anchors.centerIn: shot.hasContent ? undefined : parent
                                    anchors.left: shot.hasContent ? parent.left : undefined
                                    anchors.bottom: shot.hasContent ? parent.bottom : undefined
                                    anchors.margins: Theme.fs(5)
                                    source: Sys.appIcon(win.o.class)
                                }
                            }
                            MouseArea {
                                id: hov
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                drag.target: win
                                drag.threshold: 8
                                property var drop: null
                                drag.onActiveChanged: cell.dragging = drag.active
                                onPositionChanged: if (drag.active) {
                                    const p = win.mapToItem(grid, win.width / 2, win.height / 2)
                                    const target = grid.childAt(p.x, p.y)
                                    if (drop && drop !== target) drop.dropHover = false
                                    drop = target && target !== cell && target.ws ? target : null
                                    if (drop) drop.dropHover = true
                                }
                                onReleased: {
                                    if (drag.active || drop) {
                                        if (drop) {
                                            ov.run("hl.dsp.window.move({ workspace = " + drop.ws + ", follow = false, window = \"address:" + ov.addr(win.modelData) + "\" })")
                                            drop.dropHover = false; drop = null
                                            Qt.callLater(Hyprland.refreshToplevels)
                                        }
                                        win.home()
                                    }
                                }
                                onClicked: { ov.run("hl.dsp.focus({ window = \"address:" + ov.addr(win.modelData) + "\" })"); ov.close() }
                            }
                            // title on hover
                            Rectangle {
                                visible: hov.containsMouse && !hov.drag.active
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.fs(6) }
                                width: Math.min(parent.width - Theme.fs(8), t.implicitWidth + Theme.fs(16)); height: t.implicitHeight + Theme.fs(6)
                                radius: height / 2; color: Theme.alpha(Theme.base, 0.9)
                                Label { id: t; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - Theme.fs(12)); elide: Text.ElideRight
                                        text: win.o.title || win.o.class; font.pixelSize: Theme.fs(11) }
                            }
                        }
                    }
                }
            }
        }
    }
}

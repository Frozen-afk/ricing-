import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// A frosted popup under the bar. Opens when Sys.panel === name; click outside or Esc closes.
PanelWindow {
    id: pop
    required property var bar
    property string name
    property string side: "right"          // left | center | right
    property bool grabKeys: false          // take the keyboard while open (for popups you type into)
    default property alias content: col.data

    screen: bar.screen
    readonly property bool open: Sys.panel === name && Sys.panelMonitor === bar.modelData.name
    visible: false
    onOpenChanged: visible = open       // set, not bound: mapping the window re-reads screen info

    anchors { top: true; left: side === "left"; right: side === "right" }
    margins { top: 16; left: 16; right: 16 }
    implicitWidth: col.implicitWidth + 2 * Theme.gap
    implicitHeight: col.implicitHeight + 2 * Theme.gap
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "rice-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: grabKeys && open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    // the bar stays part of the grab, so its buttons can switch or close popups
    HyprlandFocusGrab {
        active: pop.open
        windows: [pop, pop.bar]
        onCleared: Qt.callLater(() => { if (Sys.panel === pop.name) Sys.panel = "" })
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusWin
        color: Theme.panel
        border.width: 1
        border.color: Theme.border
        focus: pop.open
        Keys.onEscapePressed: Sys.panel = ""

        ColumnLayout {
            id: col
            anchors { fill: parent; margins: Theme.gap }
            spacing: Theme.gap
        }
    }
}

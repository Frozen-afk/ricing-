import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// The OSD pill: bottom centre of the focused screen, click-through, fades and slides in.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property bool here: Hyprland.focusedMonitor?.name === modelData.name
    visible: pill.opacity > 0
    anchors.bottom: true
    margins.bottom: 72
    implicitWidth: Theme.fs(340); implicitHeight: Theme.fs(64) + 20
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}                                     // clicks go through
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-osd"

    Rectangle {
        id: pill
        width: Theme.fs(340); height: Theme.fs(64)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Osd.shown && win.here ? 0 : 16
        opacity: Osd.shown && win.here ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        radius: height / 2
        color: Theme.panel
        border.width: 1; border.color: Theme.border

        RowLayout {
            anchors { fill: parent; leftMargin: Theme.fs(14); rightMargin: Theme.fs(20) }
            spacing: Theme.fs(14)
            Rectangle {
                implicitWidth: Theme.fs(40); implicitHeight: implicitWidth; radius: width / 2
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                Ico { anchors.centerIn: parent; text: Osd.icon; color: Theme.base; font.pixelSize: Theme.fs(20) }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.fs(6)
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: Osd.label; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Label { visible: Osd.value >= 0; text: Math.round(Osd.value * 100) + "%"; color: Theme.muted; font.pixelSize: Theme.fs(12) }
                }
                Rectangle {
                    visible: Osd.value >= 0
                    Layout.fillWidth: true; height: Theme.fs(6); radius: height / 2; color: Theme.hover
                    Rectangle {
                        height: parent.height; radius: parent.radius
                        width: parent.width * Math.min(1, Math.max(0, Osd.value))
                        Behavior on width { NumberAnimation { duration: 120 } }
                        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Notification toasts, top right under the bar. Each shows for 6 s with a countdown line.
PanelWindow {
    required property var modelData
    screen: modelData
    visible: Notifs.popups.length > 0 && !Sys.dashOpen && Hyprland.monitorFor(screen) === Hyprland.focusedMonitor

    anchors { top: true; right: true }
    margins { top: 16; right: 16 }
    implicitWidth: 380
    implicitHeight: list.implicitHeight
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "rice-toast"
    WlrLayershell.layer: WlrLayer.Overlay

    ColumnLayout {
        id: list
        width: parent.width
        spacing: 8

        Repeater {
            model: Notifs.popups
            Rectangle {
                id: toast
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: body.implicitHeight + 28
                radius: Theme.radiusCard
                color: Theme.panel
                border.width: 1; border.color: Theme.border
                clip: true

                RowLayout {
                    id: body
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    spacing: 12
                    IconImage {
                        Layout.alignment: Qt.AlignTop
                        implicitSize: 36
                        source: toast.modelData.image || Quickshell.iconPath(toast.modelData.appIcon || toast.modelData.desktopEntry, "dialog-information")
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label { Layout.fillWidth: true; text: toast.modelData.summary; font.weight: Font.DemiBold; font.pixelSize: 14 }
                        Label { Layout.fillWidth: true; text: toast.modelData.body; color: Theme.muted; visible: text !== ""
                                wrapMode: Text.Wrap; maximumLineCount: 3; textFormat: Text.PlainText }
                        Row {
                            spacing: 6; topPadding: 6
                            visible: toast.modelData.actions.length > 0
                            Repeater {
                                model: toast.modelData.actions
                                Rectangle {
                                    required property var modelData
                                    height: 26; width: aLabel.implicitWidth + 24; radius: 13
                                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                                    Label { id: aLabel; anchors.centerIn: parent; text: modelData.text; color: Theme.base; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: modelData.invoke() }
                                }
                            }
                        }
                    }
                }

                // countdown line
                Rectangle {
                    id: countdown
                    anchors { left: parent.left; bottom: parent.bottom; leftMargin: 1; bottomMargin: 1 }
                    height: 2; radius: 1
                    width: parent.width - 2
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    NumberAnimation on width {
                        id: anim
                        to: 0; duration: 6000
                        paused: hover.containsMouse
                        onFinished: Notifs.drop(toast.modelData)
                    }
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent; z: -1
                    hoverEnabled: true
                    onClicked: Notifs.drop(toast.modelData)
                }
            }
        }
    }
}

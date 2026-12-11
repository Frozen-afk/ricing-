import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Right-side bento dashboard. SUPER+D, the clock, the bell or the avatar toggle it; Esc closes.
PanelWindow {
    id: dash
    required property var modelData
    screen: modelData

    visible: Sys.dashOpen && Hyprland.monitorFor(screen) === Hyprland.focusedMonitor

    anchors { top: true; right: true; bottom: true }
    margins { top: 16; right: 16; bottom: 16 }
    implicitWidth: 580
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "rice-dash"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Theme.radiusWin
        color: Theme.panel
        border.width: 1
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: Sys.dashOpen = false

        Flickable {
            anchors { fill: parent; margins: Theme.gap }
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: col
                width: parent.width
                spacing: Theme.gap

                SystemCard { Layout.fillWidth: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.gap
                    MediaCard { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 330 }
                    CalendarCard { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 330 }
                }

                QuickCard { Layout.fillWidth: true }

                // notification history
                Card {
                    Layout.fillWidth: true
                    implicitHeight: nCol.implicitHeight + Theme.pad * 2
                    ColumnLayout {
                        id: nCol
                        anchors { fill: parent; margins: Theme.pad }
                        spacing: 8
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Notifications"; font.pixelSize: 14; font.weight: Font.DemiBold; Layout.fillWidth: true }
                            Label {
                                visible: Notifs.count > 0
                                text: "Clear all"; color: Theme.mauve
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
                            }
                        }
                        Label { visible: Notifs.count === 0; text: "You're all caught up"; color: Theme.faint; font.pixelSize: 12 }
                        Repeater {
                            model: Notifs.list.slice().reverse().slice(0, 5)
                            RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 10
                                IconImage {
                                    implicitSize: 24
                                    source: modelData.image || Quickshell.iconPath(modelData.appIcon || modelData.desktopEntry, "dialog-information")
                                }
                                Column {
                                    Layout.fillWidth: true
                                    Label { width: parent.width; text: modelData.summary; font.weight: Font.DemiBold }
                                    Label { width: parent.width; text: modelData.body; color: Theme.muted; font.pixelSize: 12; visible: text !== ""; textFormat: Text.PlainText }
                                }
                                Ico {
                                    text: Theme.icon.close; color: Theme.faint; font.pixelSize: 14
                                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: modelData.dismiss() }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

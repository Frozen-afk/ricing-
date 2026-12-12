import QtQuick
import QtQuick.Layouts
import Quickshell

// Dropdown panel under the quick settings tiles: header (icon, title, subtitle, optional action),
// content, and a "<name> Settings" link to the matching GNOME Settings page at the bottom.
Rectangle {
    id: mp
    property string icon
    property string title
    property string subtitle
    property string actionIcon: ""          // e.g. refresh; empty hides it
    property bool actionBusy: false
    property string settingsPage: ""        // gnome-control-center panel name
    property string settingsLabel: title + " Settings"
    default property alias content: body.data
    signal action()
    signal closed()

    Layout.fillWidth: true
    implicitHeight: mcol.implicitHeight + Theme.fs(20)
    radius: Theme.radiusCard + 4
    color: Theme.alpha(Theme.base, 0.55)
    border.width: 1; border.color: Theme.border

    ColumnLayout {
        id: mcol
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.fs(10) }
        spacing: Theme.fs(8)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.fs(10)
            Rectangle {
                implicitWidth: Theme.fs(36); implicitHeight: implicitWidth; radius: width / 2
                gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                Ico { anchors.centerIn: parent; text: mp.icon; color: Theme.base; font.pixelSize: Theme.fs(18) }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 0
                Label { text: mp.title; font.pixelSize: Theme.fs(15); font.weight: Font.DemiBold; Layout.fillWidth: true }
                Label { text: mp.subtitle; visible: text !== ""; color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.fillWidth: true }
            }
            Rectangle {
                visible: mp.actionIcon !== ""
                implicitWidth: Theme.fs(32); implicitHeight: implicitWidth; radius: width / 2
                color: acMa.containsMouse ? Theme.hover : "transparent"
                border.width: 1; border.color: Theme.border
                Ico {
                    id: acIco
                    anchors.centerIn: parent; text: mp.actionIcon; color: mp.actionBusy ? Theme.mauve : Theme.muted; font.pixelSize: Theme.fs(16)
                    RotationAnimation on rotation { running: mp.actionBusy; from: 0; to: 360; duration: 900; loops: Animation.Infinite
                                                    onStopped: acIco.rotation = 0 }
                }
                MouseArea { id: acMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mp.action() }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

        ColumnLayout { id: body; Layout.fillWidth: true; spacing: 2 }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border; visible: mp.settingsPage !== "" }

        // link to GNOME Settings
        Rectangle {
            visible: mp.settingsPage !== ""
            Layout.fillWidth: true
            implicitHeight: Theme.fs(36); radius: Theme.radiusCard
            color: stMa.containsMouse ? Theme.hover : "transparent"
            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                Ico { text: "\u{f0493}"; color: Theme.muted; font.pixelSize: Theme.fs(15) }
                Label { text: mp.settingsLabel; Layout.fillWidth: true }
                Ico { text: "\u{f0142}"; color: Theme.faint; font.pixelSize: Theme.fs(14) }
            }
            MouseArea { id: stMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Sys.openSettings(mp.settingsPage) }
        }
    }
}

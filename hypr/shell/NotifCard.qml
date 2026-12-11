import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

// Notification history with per-item dismiss and Clear all.
Card {
    implicitHeight: nCol.implicitHeight + Theme.pad * 2
    ColumnLayout {
        id: nCol
        anchors { fill: parent; margins: Theme.pad }
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            Label { text: "Notifications"; font.pixelSize: Theme.fs(14); font.weight: Font.DemiBold; Layout.fillWidth: true }
            Label {
                visible: Notifs.count > 0
                text: "Clear all"; color: Theme.mauve
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
            }
        }
        Label { visible: Notifs.count === 0; text: "You're all caught up"; color: Theme.faint; font.pixelSize: Theme.fs(12) }
        Repeater {
            model: Notifs.list.slice().reverse().slice(0, 8)
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                IconImage {
                    Layout.alignment: Qt.AlignTop
                    implicitSize: 28
                    source: Notifs.iconFor(modelData)
                }
                Column {
                    Layout.fillWidth: true
                    Label { width: parent.width; text: modelData.summary; font.weight: Font.DemiBold }
                    Label { width: parent.width; text: modelData.body; color: Theme.muted; font.pixelSize: Theme.fs(12); visible: text !== ""
                            textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2 }
                }
                Ico {
                    Layout.alignment: Qt.AlignTop
                    text: Theme.icon.close; color: Theme.faint; font.pixelSize: Theme.fs(14)
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: modelData.dismiss() }
                }
            }
        }
    }
}

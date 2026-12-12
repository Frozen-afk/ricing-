import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// Colour scheme picker (Super+T): one card per scheme with its wallpaper, a mock window and swatches.
ColumnLayout {
    spacing: Theme.fs(12)

    RowLayout {
        Layout.fillWidth: true
        Ico { text: "\u{f03d8}"; color: Theme.mauve; font.pixelSize: Theme.fs(20) }
        Label { text: "Colour scheme"; font.pixelSize: Theme.fs(17); font.weight: Font.Bold; Layout.fillWidth: true }
        Label { text: Theme.dark ? "Dark Style on" : "Dark Style off: light colours"; color: Theme.faint; font.pixelSize: Theme.fs(11) }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 3
        rowSpacing: Theme.fs(10); columnSpacing: Theme.fs(10)
        Repeater {
            model: Theme.themes
            ClippingRectangle {
                id: card
                required property var modelData
                readonly property var p: modelData.pal
                readonly property bool active: modelData.name === Theme.current
                Layout.preferredWidth: Theme.fs(220); Layout.preferredHeight: Theme.fs(170)
                radius: Theme.fs(16)
                color: p.base
                border.width: active ? 3 : 1
                border.color: active ? p.accent : Theme.border
                scale: hover.containsMouse ? 1.03 : 1
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                Image {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: parent.height - Theme.fs(52)
                    source: Quickshell.shellDir + "/../wallpapers/" + card.modelData.wallpaper
                    sourceSize.width: 440
                    fillMode: Image.PreserveAspectCrop; asynchronous: true
                }
                // mock window: title dots + gradient accent bar
                Rectangle {
                    x: Theme.fs(14); y: Theme.fs(14)
                    width: Theme.fs(110); height: Theme.fs(64); radius: Theme.fs(8)
                    color: Qt.alpha(card.p.base, 0.85)
                    border.width: 1.5
                    border.color: card.p.accent
                    Column {
                        anchors { fill: parent; margins: Theme.fs(8) }
                        spacing: Theme.fs(6)
                        Row { spacing: 4; Repeater { model: [card.p.red, card.p.yellow, card.p.green]; Rectangle { required property var modelData; width: 6; height: 6; radius: 3; color: modelData } } }
                        Rectangle {
                            width: parent.width * 0.8; height: Theme.fs(6); radius: 3
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: card.p.accent } GradientStop { position: 1; color: card.p.accent2 } }
                        }
                        Rectangle { width: parent.width * 0.55; height: Theme.fs(5); radius: 3; color: card.p.muted; opacity: 0.6 }
                        Rectangle { width: parent.width * 0.7; height: Theme.fs(5); radius: 3; color: card.p.faint; opacity: 0.6 }
                    }
                }
                Rectangle {
                    visible: card.active
                    anchors { right: parent.right; top: parent.top; margins: Theme.fs(10) }
                    width: Theme.fs(26); height: width; radius: width / 2; color: card.p.accent
                    Ico { anchors.centerIn: parent; text: "\u{f012c}"; color: card.p.base; font.pixelSize: Theme.fs(16) }
                }
                // footer: name + swatches
                RowLayout {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.fs(12) }
                    height: Theme.fs(28)
                    Label { text: card.modelData.label; color: card.p.text; font.weight: Font.DemiBold; font.pixelSize: Theme.fs(13); Layout.fillWidth: true; elide: Text.ElideRight }
                    Row {
                        spacing: -4
                        Repeater {
                            model: [card.p.accent, card.p.accent2, card.p.pink, card.p.green, card.p.yellow]
                            Rectangle { required property var modelData; width: Theme.fs(16); height: width; radius: width / 2; color: modelData; border.width: 2; border.color: card.p.base }
                        }
                    }
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: Theme.apply(card.modelData.name)
                }
            }
        }
    }
}

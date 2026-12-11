import QtQuick

// Quick settings toggle pill: icon, title, subtitle.
Rectangle {
    id: t
    property string icon
    property string title
    property string sub
    property bool on: false
    property bool usable: true
    signal clicked()

    height: Theme.fs(44)
    radius: height / 2
    opacity: usable ? 1 : 0.4
    border.width: 1
    border.color: on ? "transparent" : Theme.border
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: t.on ? Qt.rgba(0.796, 0.651, 0.969, 0.85) : Theme.card }
        GradientStop { position: 1; color: t.on ? Qt.rgba(0.455, 0.780, 0.925, 0.85) : Theme.card }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        x: 16; spacing: 10
        Ico { text: t.icon; font.pixelSize: Theme.fs(20); color: t.on ? Theme.base : Theme.text; anchors.verticalCenter: parent.verticalCenter }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: t.title; font.weight: Font.DemiBold; color: t.on ? Theme.base : Theme.text; width: t.width - 64 }
            Label { text: t.sub; visible: text !== ""; font.pixelSize: Theme.fs(11); color: t.on ? Theme.mantle : Theme.muted; width: t.width - 64 }
        }
    }
    MouseArea { anchors.fill: parent; enabled: t.usable; cursorShape: Qt.PointingHandCursor; onClicked: t.clicked() }
}

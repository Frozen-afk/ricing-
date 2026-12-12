import QtQuick
import QtQuick.Layouts

// Quick settings tile: icon in a circle on top, title and state below. Gradient when on.
// With `menu: true` a chevron in the corner opens its dropdown (menuClicked), like GNOME's split buttons.
Rectangle {
    id: t
    property string icon
    property string title
    property string sub
    property bool on: false
    property bool usable: true
    property bool menu: false
    property bool menuOpen: false
    signal clicked()
    signal menuClicked()

    implicitHeight: Theme.fs(92)
    radius: Theme.radiusCard + 4
    opacity: usable ? 1 : 0.45
    border.width: 1
    border.color: on ? "transparent" : ma.containsMouse ? Theme.alpha(Theme.mauve, 0.5) : Theme.border
    color: on ? "transparent" : ma.containsMouse ? Theme.hover : Theme.card
    gradient: on ? onG : null
    Gradient {
        id: onG
        GradientStop { position: 0; color: Theme.alpha(Theme.mauve, 0.9) }
        GradientStop { position: 1; color: Theme.alpha(Theme.sapphire, 0.9) }
    }
    scale: ma.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }

    ColumnLayout {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.fs(12) }
        spacing: Theme.fs(6)
        Rectangle {
            implicitWidth: Theme.fs(34); implicitHeight: implicitWidth; radius: width / 2
            color: t.on ? Theme.alpha(Theme.base, 0.25) : Theme.alpha(Theme.mauve, 0.14)
            Ico { anchors.centerIn: parent; text: t.icon; font.pixelSize: Theme.fs(18); color: t.on ? Theme.base : Theme.mauve }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Label { text: t.title; font.weight: Font.DemiBold; font.pixelSize: Theme.fs(13); color: t.on ? Theme.base : Theme.text; Layout.fillWidth: true }
            Label { text: t.sub; visible: text !== ""; font.pixelSize: Theme.fs(11); color: t.on ? Theme.alpha(Theme.base, 0.8) : Theme.muted; Layout.fillWidth: true }
        }
    }
    MouseArea { id: ma; anchors.fill: parent; enabled: t.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.clicked() }

    // dropdown chevron, top-right corner
    Rectangle {
        visible: t.menu
        anchors { top: parent.top; right: parent.right; margins: Theme.fs(8) }
        width: Theme.fs(30); height: width; radius: width / 2
        color: t.menuOpen ? (t.on ? Theme.alpha(Theme.base, 0.35) : Theme.alpha(Theme.mauve, 0.25))
             : chMa.containsMouse ? (t.on ? Theme.alpha(Theme.base, 0.25) : Theme.hover) : "transparent"
        border.width: t.on ? 0 : 1; border.color: Theme.border
        Ico {
            anchors.centerIn: parent
            text: "\u{f0140}"     // chevron-down
            rotation: t.menuOpen ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 150 } }
            color: t.on ? Theme.base : Theme.muted; font.pixelSize: Theme.fs(16)
        }
        MouseArea { id: chMa; anchors.fill: parent; enabled: t.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.menuClicked() }
    }
}

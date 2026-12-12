import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

// Quick settings split pill: icon + title + state on the left, optional chevron segment on the right
// (menuClicked) like GNOME's split buttons. When on: accent gradient with a soft coloured glow.
Item {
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

    implicitHeight: Theme.fs(66)
    implicitWidth: Theme.fs(180)
    opacity: usable ? 1 : 0.45

    // glow under the pill when on
    Rectangle {
        anchors.fill: pill; anchors.margins: 4; anchors.topMargin: 10
        radius: pill.radius
        color: Theme.mauve
        visible: t.on
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 32; opacity: 0.55 }
    }

    Rectangle {
        id: pill
        anchors.fill: parent
        radius: height / 2.6
        scale: ma.pressed || chMa.pressed ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        color: t.on ? "transparent" : ma.containsMouse ? Theme.hover : Theme.alpha(Theme.surface, 0.6)
        border.width: t.on ? 0 : 1
        border.color: ma.containsMouse ? Theme.alpha(Theme.mauve, 0.45) : Theme.border
        gradient: t.on ? onG : null
        Gradient {
            id: onG
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.mauve }
            GradientStop { position: 1; color: Theme.sapphire }
        }
        // glossy top highlight
        Rectangle {
            visible: t.on
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
            height: parent.height / 2; radius: parent.radius
            gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.22) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) } }
        }

        RowLayout {
            anchors { fill: parent; leftMargin: Theme.fs(10); rightMargin: t.menu ? 0 : Theme.fs(12) }
            spacing: Theme.fs(10)
            Rectangle {
                implicitWidth: Theme.fs(42); implicitHeight: implicitWidth; radius: width / 2
                color: t.on ? Qt.rgba(1, 1, 1, 0.28) : Theme.alpha(Theme.mauve, 0.14)
                Ico { anchors.centerIn: parent; text: t.icon; font.pixelSize: Theme.fs(20); color: t.on ? Theme.base : Theme.mauve }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { text: t.title; font.weight: Font.DemiBold; font.pixelSize: Theme.fs(13); color: t.on ? Theme.base : Theme.text; Layout.fillWidth: true }
                Label { text: t.sub; visible: text !== ""; font.pixelSize: Theme.fs(11); color: t.on ? Theme.alpha(Theme.base, 0.75) : Theme.muted; Layout.fillWidth: true }
            }
            // chevron segment
            Item {
                visible: t.menu
                Layout.fillHeight: true
                implicitWidth: Theme.fs(40)
                Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter } width: 1; height: parent.height * 0.5
                            color: t.on ? Theme.alpha(Theme.base, 0.3) : Theme.border }
                Rectangle {
                    anchors.centerIn: parent
                    width: Theme.fs(28); height: width; radius: width / 2
                    color: t.menuOpen ? (t.on ? Theme.alpha(Theme.base, 0.3) : Theme.alpha(Theme.mauve, 0.25))
                         : chMa.containsMouse ? (t.on ? Theme.alpha(Theme.base, 0.2) : Theme.hover) : "transparent"
                }
                Ico {
                    anchors.centerIn: parent
                    text: "\u{f0142}"     // chevron right, turns down when open
                    rotation: t.menuOpen ? 90 : 0
                    Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    color: t.on ? Theme.base : Theme.muted; font.pixelSize: Theme.fs(18)
                }
                MouseArea { id: chMa; anchors.fill: parent; enabled: t.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.menuClicked() }
            }
        }
        MouseArea {
            id: ma
            anchors { fill: parent; rightMargin: t.menu ? Theme.fs(40) : 0 }
            enabled: t.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.clicked()
        }
    }
}

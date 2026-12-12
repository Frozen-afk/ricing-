import QtQuick
import QtQuick.Layouts

// Tall vertical slider (control-centre style): fills from the bottom with the accent gradient,
// value on top, icon at the bottom (click the icon: iconClicked, e.g. mute). Drag or scroll.
Item {
    id: s
    property real value: 0
    property string icon
    property string label
    signal moved(real v)
    signal iconClicked()
    implicitWidth: Theme.fs(64)

    Rectangle {
        id: track
        anchors.fill: parent
        radius: Theme.fs(22)
        color: Theme.alpha(Theme.surface, 0.6)
        border.width: 1; border.color: Theme.border
        clip: true

        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: Math.max(track.radius * 2, track.height * Math.min(s.value, 1))
            radius: track.radius
            Behavior on height { enabled: !ma.pressed; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
            Rectangle {   // gloss
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 1 }
                width: parent.width / 2; radius: parent.radius
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.18) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) } }
            }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function set(y) { s.moved(Math.max(0, Math.min(1, 1 - y / track.height))) }
            onPressed: e => set(e.y)
            onPositionChanged: e => { if (pressed) set(e.y) }
            onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }

        Label {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.fs(12) }
            text: Math.round(s.value * 100); font.pixelSize: Theme.fs(15); font.weight: Font.Bold
            color: s.value > 0.88 ? Theme.base : Theme.text
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.fs(10) }
            width: Theme.fs(40); height: width; radius: width / 2
            color: icMa.containsMouse ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.12)
            Ico { anchors.centerIn: parent; text: s.icon; font.pixelSize: Theme.fs(20); color: s.value > 0.12 ? Theme.base : Theme.text }
            MouseArea { id: icMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.iconClicked() }
        }
    }
}

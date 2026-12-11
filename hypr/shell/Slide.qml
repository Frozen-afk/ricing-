import QtQuick

// Thick pill slider: gradient fill, icon inside on the left, value inside on the right. value 0-1.
Item {
    id: s
    property real value: 0
    property string icon
    signal moved(real v)
    implicitHeight: Theme.fs(38)

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Theme.hover
        clip: true
        Rectangle {
            width: Math.max(track.height, track.width * Math.min(s.value, 1)); height: parent.height; radius: height / 2
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: 150 } }
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
        }
        Ico { x: Theme.fs(12); anchors.verticalCenter: parent.verticalCenter; text: s.icon; color: Theme.base; font.pixelSize: Theme.fs(17) }
        Label {
            anchors { right: parent.right; rightMargin: Theme.fs(14); verticalCenter: parent.verticalCenter }
            text: Math.round(s.value * 100) + "%"; font.pixelSize: Theme.fs(12); font.weight: Font.DemiBold
            color: s.value > 0.85 ? Theme.base : Theme.muted
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function set(x) { s.moved(Math.max(0, Math.min(1, x / track.width))) }
            onPressed: e => set(e.x)
            onPositionChanged: e => { if (pressed) set(e.x) }
            onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
}

import QtQuick

// Gradient slider, value 0-1. Emits moved(v) while dragging.
Item {
    id: s
    property real value: 0
    property string icon
    signal moved(real v)
    height: 28

    Ico { id: ic; text: s.icon; color: Theme.muted; width: 22; anchors.verticalCenter: parent.verticalCenter }
    Rectangle {
        id: track
        anchors { left: ic.right; leftMargin: 10; right: pct.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        height: 8; radius: 4; color: Qt.rgba(1, 1, 1, 0.08)
        Rectangle {
            width: Math.max(height, parent.width * Math.min(s.value, 1)); height: parent.height; radius: 4
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
        }
        MouseArea {
            anchors.fill: parent; anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            function set(x) { s.moved(Math.max(0, Math.min(1, (x - 8) / track.width))) }
            onPressed: e => set(e.x)
            onPositionChanged: e => { if (pressed) set(e.x) }
        }
    }
    Label { id: pct; text: Math.round(s.value * 100) + "%"; color: Theme.muted; width: 38; horizontalAlignment: Text.AlignRight; anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
}

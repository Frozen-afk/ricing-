import QtQuick
import QtQuick.Shapes

// Radial gauge with label, value and a sparkline under it.
Column {
    id: g
    property string label
    property real value: 0          // 0-100
    property string text: Math.round(value) + "%"
    property var history: []
    spacing: 6

    Item {
        width: 84; height: 84
        anchors.horizontalCenter: parent.horizontalCenter
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Qt.rgba(1, 1, 1, 0.08); strokeWidth: 7; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 42; centerY: 42; radiusX: 36; radiusY: 36; startAngle: 135; sweepAngle: 270 }
            }
            ShapePath {
                strokeWidth: 7; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                strokeColor: Theme.mauve
                fillGradient: null
                PathAngleArc {
                    centerX: 42; centerY: 42; radiusX: 36; radiusY: 36; startAngle: 135
                    sweepAngle: 270 * Math.max(0.01, Math.min(g.value, 100) / 100)
                    Behavior on sweepAngle { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                }
            }
        }
        Column {
            anchors.centerIn: parent
            Label { text: g.text; font.pixelSize: Theme.fs(17); font.weight: Font.DemiBold; anchors.horizontalCenter: parent.horizontalCenter }
            Label { text: g.label; color: Theme.muted; font.pixelSize: Theme.fs(11); anchors.horizontalCenter: parent.horizontalCenter }
        }
    }
    Spark { width: 84; height: 22; values: g.history; color1: Theme.level(g.value) }
}

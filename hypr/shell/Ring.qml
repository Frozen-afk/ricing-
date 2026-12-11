import QtQuick

// Circular progress ring with the accent gradient and a soft track. value 0-100.
Canvas {
    id: r
    property real value: 0
    property real thickness: Theme.fs(6)
    property color from: Theme.mauve
    property color to: Theme.sapphire
    property real shown: value
    Behavior on shown { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    onShownChanged: requestPaint()
    onFromChanged: requestPaint()
    implicitWidth: Theme.fs(56); implicitHeight: implicitWidth

    onPaint: {
        const c = getContext("2d"); c.reset()
        const cx = width / 2, cy = height / 2, rad = (Math.min(width, height) - thickness) / 2
        c.lineWidth = thickness; c.lineCap = "round"
        c.strokeStyle = Theme.hover
        c.beginPath(); c.arc(cx, cy, rad, 0, 2 * Math.PI); c.stroke()
        const p = Math.max(0.005, Math.min(shown, 100) / 100)
        const g = c.createConicalGradient(cx, cy, Math.PI / 2)
        g.addColorStop(0, to); g.addColorStop(1, from)
        c.strokeStyle = g
        c.beginPath(); c.arc(cx, cy, rad, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * p); c.stroke()
    }
}

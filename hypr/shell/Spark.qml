import QtQuick

// Small line (or filled area) chart of the last N values.
Canvas {
    id: c
    property var values: []
    property var values2: []          // optional second series (drawn first, behind)
    property real max: 100            // 0 = auto scale
    property color color1: Theme.mauve
    property color color2: Theme.sapphire
    property bool fill: false
    property int slots: 30
    property real lineWidth: 1.8
    property real fillAlpha: 0.35

    onValuesChanged: requestPaint()
    onValues2Changed: requestPaint()
    onWidthChanged: requestPaint()

    function series(ctx, vals, col, top) {
        if (vals.length < 2) return
        const step = width / (slots - 1), x0 = width - (vals.length - 1) * step
        ctx.beginPath()
        // smooth curve through the points (midpoint quadratic curves)
        const pts = vals.map((v, i) => [x0 + i * step, height - 2 - (height - 4) * Math.min(v / top, 1)])
        ctx.moveTo(pts[0][0], pts[0][1])
        for (let i = 1; i < pts.length; i++) {
            const mx = (pts[i - 1][0] + pts[i][0]) / 2, my = (pts[i - 1][1] + pts[i][1]) / 2
            ctx.quadraticCurveTo(pts[i - 1][0], pts[i - 1][1], mx, my)
        }
        ctx.lineTo(pts[pts.length - 1][0], pts[pts.length - 1][1])
        ctx.strokeStyle = col
        ctx.lineWidth = lineWidth
        ctx.lineJoin = "round"
        ctx.stroke()
        if (!fill) return
        ctx.lineTo(width, height); ctx.lineTo(x0, height); ctx.closePath()
        const g = ctx.createLinearGradient(0, 0, 0, height)
        g.addColorStop(0, Qt.rgba(col.r, col.g, col.b, fillAlpha))
        g.addColorStop(1, Qt.rgba(col.r, col.g, col.b, 0))
        ctx.fillStyle = g
        ctx.fill()
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const top = max > 0 ? max : Math.max(1, ...values, ...values2) * 1.15
        series(ctx, values2, color2, top)
        series(ctx, values, color1, top)
    }
}

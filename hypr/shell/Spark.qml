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

    onValuesChanged: requestPaint()
    onWidthChanged: requestPaint()

    function series(ctx, vals, col, top) {
        if (vals.length < 2) return
        const step = width / (slots - 1), x0 = width - (vals.length - 1) * step
        ctx.beginPath()
        vals.forEach((v, i) => {
            const x = x0 + i * step, y = height - 2 - (height - 4) * Math.min(v / top, 1)
            i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y)
        })
        ctx.strokeStyle = col
        ctx.lineWidth = 1.6
        ctx.lineJoin = "round"
        ctx.stroke()
        if (!fill) return
        ctx.lineTo(width, height); ctx.lineTo(x0, height); ctx.closePath()
        const g = ctx.createLinearGradient(0, 0, 0, height)
        g.addColorStop(0, Qt.rgba(col.r, col.g, col.b, 0.35))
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

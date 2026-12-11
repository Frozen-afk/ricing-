import QtQuick
import QtQuick.Layouts

// System view: CPU hero (big ring, per-core bars, 60 s history), meters for memory / graphics / disk,
// mirrored network chart, and the busiest processes right now.
ColumnLayout {
    id: sys
    spacing: Theme.gap

    // processes from stats.sh, same-name entries merged (brave x5 -> one row)
    readonly property var procs: {
        const sum = {}
        for (const [name, pct] of (Sys.s.procs || [])) sum[name] = (sum[name] || 0) + pct
        return Object.entries(sum).sort((a, b) => b[1] - a[1]).slice(0, 5)
    }

    component Chip: Rectangle {
        property string icon
        property string text
        property color tint: Theme.mauve
        implicitHeight: Theme.fs(30); implicitWidth: chipRow.implicitWidth + Theme.fs(20)
        radius: height / 2
        color: Theme.alpha(tint, 0.14)
        Row {
            id: chipRow
            anchors.centerIn: parent; spacing: Theme.fs(6)
            Ico { text: parent.parent.icon; color: parent.parent.tint; font.pixelSize: Theme.fs(14) }
            Label { text: parent.parent.text; font.pixelSize: Theme.fs(12) }
        }
    }

    component Meter: Card {
        id: m
        property string icon
        property string label
        property real value
        property string detail
        property color tint: Theme.mauve
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: mCol.implicitHeight + Theme.pad * 2
        ColumnLayout {
            id: mCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.pad }
            spacing: Theme.fs(8)
            RowLayout {
                Layout.fillWidth: true
                Rectangle {
                    implicitWidth: Theme.fs(30); implicitHeight: implicitWidth; radius: Theme.radiusCard - 2
                    color: Theme.alpha(m.tint, 0.16)
                    Ico { anchors.centerIn: parent; text: m.icon; color: m.tint; font.pixelSize: Theme.fs(16) }
                }
                Label { text: m.label; color: Theme.muted; font.pixelSize: Theme.fs(12); Layout.fillWidth: true }
                Label { text: Math.round(m.value) + "%"; font.pixelSize: Theme.fs(17); font.weight: Font.DemiBold
                        color: m.value >= 85 ? Theme.red : m.value >= 60 ? Theme.yellow : Theme.text }
            }
            Rectangle {
                Layout.fillWidth: true
                height: Theme.fs(8); radius: height / 2; color: Theme.hover
                Rectangle {
                    width: Math.max(height, parent.width * Math.min(m.value, 100) / 100); height: parent.height; radius: height / 2
                    Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                }
            }
            Label { text: m.detail; color: Theme.faint; font.pixelSize: Theme.fs(11); Layout.fillWidth: true }
        }
    }

    // ---------------- header
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Label { text: "System"; font.pixelSize: Theme.fs(20); font.weight: Font.DemiBold }
            Label { text: "Up " + Sys.uptimeText(); color: Theme.muted; font.pixelSize: Theme.fs(12) }
        }
        Item { Layout.fillWidth: true }
        Chip { icon: Theme.icon.temp; text: "CPU " + Sys.s.cpuTemp + "°C"; tint: Sys.s.cpuTemp >= 85 ? Theme.red : Sys.s.cpuTemp >= 70 ? Theme.yellow : Theme.peach }
        Chip { icon: Theme.icon.temp; text: "Board " + Sys.s.sysTemp + "°C"; tint: Theme.yellow }
    }

    // ---------------- CPU hero
    Card {
        Layout.fillWidth: true
        implicitHeight: heroRow.implicitHeight + Theme.pad * 2
        RowLayout {
            id: heroRow
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.pad }
            spacing: Theme.fs(18)

            Item {
                implicitWidth: Theme.fs(132); implicitHeight: implicitWidth
                Ring { anchors.fill: parent; value: Sys.s.cpu; thickness: Theme.fs(11) }
                Column {
                    anchors.centerIn: parent
                    Label { text: Sys.s.cpu + "%"; font.pixelSize: Theme.fs(30); font.weight: Font.Bold; anchors.horizontalCenter: parent.horizontalCenter }
                    Label { text: "Processor"; color: Theme.muted; font.pixelSize: Theme.fs(12); anchors.horizontalCenter: parent.horizontalCenter }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.fs(8)
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Cores"; color: Theme.muted; font.pixelSize: Theme.fs(12); Layout.fillWidth: true }
                    Label { text: (Sys.s.cores || []).length + " threads"; color: Theme.faint; font.pixelSize: Theme.fs(11) }
                }
                // one bar per core
                Row {
                    id: coreRow
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.fs(46)
                    spacing: Theme.fs(4)
                    readonly property int n: Math.max(1, (Sys.s.cores || []).length)
                    Repeater {
                        model: Sys.s.cores || []
                        Rectangle {
                            required property int modelData
                            width: (coreRow.width - coreRow.spacing * (coreRow.n - 1)) / coreRow.n
                            height: coreRow.height
                            radius: Theme.fs(4)
                            color: Theme.hover
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width; radius: parent.radius
                                height: Math.max(3, parent.height * Math.min(modelData, 100) / 100)
                                Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                                gradient: Gradient { GradientStop { position: 0; color: modelData >= 85 ? Theme.red : Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                            }
                        }
                    }
                }
                Label { text: "Last 60 s"; color: Theme.muted; font.pixelSize: Theme.fs(12) }
                Spark {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.fs(40)
                    values: Sys.cpuHist
                    fill: true
                }
            }
        }
    }

    // ---------------- meters
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.gap
        Meter { icon: Theme.icon.ram; label: "Memory"; value: Sys.memPct; tint: Theme.mauve
                detail: Sys.gib(Sys.s.memUsed) + " / " + Sys.gib(Sys.s.memTotal) + " GiB" }
        Meter { icon: Theme.icon.gpu; label: "Graphics"; value: Sys.s.gpu; tint: Theme.sapphire
                detail: (Sys.s.gpuMhz || 0) + " / " + (Sys.s.gpuMaxMhz || 0) + " MHz" }
        Meter { icon: Theme.icon.disk; label: "Disk"; value: Sys.s.disk; tint: Theme.peach
                detail: Math.round((Sys.s.diskUsed || 0) / 1e9) + " / " + Math.round((Sys.s.diskTotal || 0) / 1e9) + " GB" }
    }

    // ---------------- network + processes
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.gap

        Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            implicitHeight: netCol.implicitHeight + Theme.pad * 2
            ColumnLayout {
                id: netCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.pad }
                spacing: Theme.fs(6)
                Label { text: "Network"; font.weight: Font.DemiBold }
                Row {
                    spacing: 6
                    Ico { text: Theme.icon.down; color: Theme.mauve; font.pixelSize: Theme.fs(14) }
                    Label { text: Sys.rate(Sys.s.down); font.weight: Font.DemiBold }
                }
                // mirrored chart: download above the line, upload below
                Canvas {
                    id: mirror
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.fs(76)
                    property var down: Sys.downHist
                    property var up: Sys.upHist
                    onDownChanged: requestPaint()
                    onPaint: {
                        const c = getContext("2d"); c.reset()
                        const mid = height / 2, top = Math.max(1, ...down, ...up) * 1.1
                        const step = width / (Sys.histLen - 1)
                        function area(vals, col, dir) {
                            if (vals.length < 2) return
                            const x0 = width - (vals.length - 1) * step
                            c.beginPath(); c.moveTo(x0, mid)
                            vals.forEach((v, i) => c.lineTo(x0 + i * step, mid - dir * (mid - 2) * v / top))
                            c.lineTo(width, mid); c.closePath()
                            c.fillStyle = Qt.rgba(col.r, col.g, col.b, 0.45); c.fill()
                        }
                        area(down, Theme.mauve, 1)
                        area(up, Theme.sapphire, -1)
                        c.fillStyle = Theme.border; c.fillRect(0, mid, width, 1)
                    }
                }
                Row {
                    spacing: 6
                    Ico { text: Theme.icon.up; color: Theme.sapphire; font.pixelSize: Theme.fs(14) }
                    Label { text: Sys.rate(Sys.s.up); font.weight: Font.DemiBold }
                }
            }
        }

        Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            implicitHeight: pCol.implicitHeight + Theme.pad * 2
            ColumnLayout {
                id: pCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.pad }
                spacing: Theme.fs(7)
                Label { text: "Busiest now"; font.weight: Font.DemiBold }
                Repeater {
                    model: sys.procs
                    ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 3
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: modelData[0]; Layout.fillWidth: true; font.pixelSize: Theme.fs(12) }
                            Label { text: modelData[1].toFixed(0) + "%"; color: Theme.muted; font.pixelSize: Theme.fs(12) }
                        }
                        Rectangle {
                            Layout.fillWidth: true; height: 4; radius: 2; color: Theme.hover
                            Rectangle {
                                height: parent.height; radius: 2
                                width: parent.width * Math.min(modelData[1], 100) / 100
                                color: Theme.mauve
                            }
                        }
                    }
                }
                Label { visible: sys.procs.length === 0; text: "Measuring…"; color: Theme.faint; font.pixelSize: Theme.fs(12) }
            }
        }
    }
}

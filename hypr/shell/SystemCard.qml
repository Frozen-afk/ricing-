import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// System view: hero header (OS, host, kernel, uptime, temperatures), four glowing ring tiles with
// a live graph behind each, a processor panel (history + per-core columns), a smooth network chart,
// and the busiest apps with their icons.
ColumnLayout {
    id: sys
    spacing: Theme.fs(12)

    // OS / host / kernel, read once
    property string osName: "Linux"
    property string host: ""
    property string kernel: ""
    Process {
        running: true
        command: ["sh", "-c", ". /etc/os-release; echo \"$NAME $VERSION_ID\"; hostname; uname -r"]
        stdout: StdioCollector {
            onStreamFinished: { const l = text.trim().split("\n"); sys.osName = l[0] || "Linux"; sys.host = l[1] || ""; sys.kernel = (l[2] || "").replace(/\.fc\d+.*$/, "") }
        }
    }

    // processes from stats.sh, same-name entries merged (brave x5 -> one row)
    readonly property var procs: {
        const sum = {}
        for (const [name, pct] of (Sys.s.procs || [])) sum[name] = (sum[name] || 0) + pct
        return Object.entries(sum).sort((a, b) => b[1] - a[1]).slice(0, 4)
    }
    function level(v) { return v >= 85 ? Theme.red : v >= 60 ? Theme.yellow : Theme.green }

    component Glass: ClippingRectangle {
        radius: Theme.fs(20)
        color: Theme.alpha(Theme.surface, 0.5)
        border.width: 1; border.color: Theme.border
    }
    component Blob: Rectangle {
        radius: width / 2; opacity: 0.3
        layer.enabled: true; layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 64 }
    }
    component Chip: Rectangle {
        property string icon
        property string text
        property color tint: Theme.mauve
        implicitHeight: Theme.fs(28); implicitWidth: chipRow.implicitWidth + Theme.fs(18)
        radius: height / 2
        color: Theme.alpha(tint, 0.16)
        border.width: 1; border.color: Theme.alpha(tint, 0.35)
        Row {
            id: chipRow
            anchors.centerIn: parent; spacing: Theme.fs(5)
            Ico { text: parent.parent.icon; color: parent.parent.tint; font.pixelSize: Theme.fs(13); anchors.verticalCenter: parent.verticalCenter }
            Label { text: parent.parent.text; font.pixelSize: Theme.fs(11); font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    // ring tile with a faint live graph behind it
    component Tile: Glass {
        id: tile
        property string icon
        property string label
        property real value
        property string detail
        property var hist: []
        property color tint: Theme.mauve
        property color tint2: Theme.sapphire
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: Theme.fs(176)

        Blob { x: -width * 0.3; y: -height * 0.4; width: tile.width * 0.9; height: width; color: tile.tint; opacity: 0.18 }
        Spark {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * 0.42
            values: tile.hist; fill: true; color1: tile.tint; lineWidth: 1.4; fillAlpha: 0.28
            opacity: 0.9
        }
        ColumnLayout {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.fs(14) }
            spacing: Theme.fs(8)
            RowLayout {
                Layout.fillWidth: true
                Ico { text: tile.icon; color: tile.tint; font.pixelSize: Theme.fs(15) }
                Label { text: tile.label; color: Theme.muted; font.pixelSize: Theme.fs(12); font.weight: Font.DemiBold; Layout.fillWidth: true }
                Rectangle { width: 7; height: 7; radius: 4; color: sys.level(tile.value) }
            }
            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Theme.fs(84); implicitHeight: implicitWidth
                Ring { anchors.fill: parent; value: tile.value; thickness: Theme.fs(8); from: tile.tint; to: tile.tint2 }
                Label { anchors.centerIn: parent; text: Math.round(tile.value) + "%"; font.pixelSize: Theme.fs(20); font.weight: Font.Bold }
            }
            Label { Layout.alignment: Qt.AlignHCenter; text: tile.detail; color: Theme.text; font.pixelSize: Theme.fs(11); opacity: 0.85 }
        }
    }

    // ---------------- hero
    Glass {
        Layout.fillWidth: true
        implicitHeight: heroRow.implicitHeight + Theme.fs(32)
        Blob { x: -width * 0.2; y: -height * 1.1; width: parent.width * 0.55; height: width; color: Theme.mauve; opacity: 0.35 }
        Blob { x: parent.width * 0.6; y: -height * 0.3; width: parent.width * 0.5; height: width; color: Theme.sapphire; opacity: 0.25 }
        RowLayout {
            id: heroRow
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.fs(16) }
            spacing: Theme.fs(14)
            Rectangle {
                implicitWidth: Theme.fs(54); implicitHeight: implicitWidth; radius: Theme.fs(16)
                gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                Ico { anchors.centerIn: parent; text: Theme.icon.fedora2; color: Theme.base; font.pixelSize: Theme.fs(28) }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Label { text: sys.osName; font.pixelSize: Theme.fs(19); font.weight: Font.Bold }
                Label { text: [sys.host, sys.kernel && "Linux " + sys.kernel, "up " + Sys.uptimeText()].filter(s => s).join("  ·  ")
                        color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.fillWidth: true }
            }
            Chip { icon: Theme.icon.temp; text: "CPU " + Sys.s.cpuTemp + "°"; tint: Sys.s.cpuTemp >= 85 ? Theme.red : Sys.s.cpuTemp >= 70 ? Theme.yellow : Theme.peach }
            Chip { icon: Theme.icon.temp; text: "Board " + Sys.s.sysTemp + "°"; tint: Theme.yellow }
        }
    }

    // ---------------- ring tiles
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.fs(10)
        Tile { icon: Theme.icon.cpu; label: "CPU"; value: Sys.s.cpu; hist: Sys.cpuHist; tint: Theme.mauve; tint2: Theme.pink
               detail: (Sys.s.cores || []).length + " threads" }
        Tile { icon: Theme.icon.ram; label: "Memory"; value: Sys.memPct; hist: Sys.memHist; tint: Theme.sapphire; tint2: Theme.teal
               detail: Sys.gib(Sys.s.memUsed) + " / " + Sys.gib(Sys.s.memTotal) + " GiB" }
        Tile { icon: Theme.icon.gpu; label: "Graphics"; value: Sys.s.gpu; hist: Sys.gpuHist; tint: Theme.peach; tint2: Theme.yellow
               detail: (Sys.s.gpuMhz || 0) + " / " + (Sys.s.gpuMaxMhz || 0) + " MHz" }
        Tile { icon: Theme.icon.disk; label: "Disk"; value: Sys.s.disk; tint: Theme.green; tint2: Theme.teal
               detail: Math.round((Sys.s.diskUsed || 0) / 1e9) + " / " + Math.round((Sys.s.diskTotal || 0) / 1e9) + " GB" }
    }

    // ---------------- processor: history + cores
    Glass {
        Layout.fillWidth: true
        implicitHeight: Theme.fs(150)
        RowLayout {
            anchors { fill: parent; margins: Theme.fs(14) }
            spacing: Theme.fs(16)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Processor"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Label { text: "last minute"; color: Theme.faint; font.pixelSize: Theme.fs(11) }
                }
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    // guide lines at 25 / 50 / 75 %
                    Repeater { model: 3; Rectangle { required property int index; width: parent.width; height: 1; y: parent.height * (index + 1) / 4; color: Theme.border; opacity: 0.6 } }
                    Spark { anchors.fill: parent; values: Sys.cpuHist; fill: true; lineWidth: 2.2; fillAlpha: 0.4 }
                }
            }
            Rectangle { Layout.fillHeight: true; width: 1; color: Theme.border }
            ColumnLayout {
                Layout.preferredWidth: Theme.fs(220)
                Layout.fillHeight: true
                spacing: 4
                Label { text: "Cores"; font.weight: Font.DemiBold }
                // columns placed by index (explicit x/width, so they are always even)
                Item {
                    id: cores
                    Layout.fillWidth: true; Layout.fillHeight: true
                    readonly property real gap: Theme.fs(5)
                    readonly property int n: Math.max(1, (Sys.s.cores || []).length)
                    readonly property real colW: (width - gap * (n - 1)) / n
                    Repeater {
                        model: cores.n
                        Rectangle {
                            required property int index
                            readonly property int modelData: (Sys.s.cores || [])[index] ?? 0
                            x: index * (cores.colW + cores.gap)
                            width: cores.colW; height: cores.height
                            radius: Math.min(width / 2, Theme.fs(6))
                            color: Theme.alpha(Theme.base, 0.6)
                            border.width: 1; border.color: Theme.border
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width; radius: parent.radius
                                height: Math.max(4, parent.height * Math.min(modelData, 100) / 100)
                                Behavior on height { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
                                gradient: Gradient { GradientStop { position: 0; color: modelData >= 85 ? Theme.red : Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------- network + busiest apps
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.fs(10)

        Glass {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            implicitHeight: Theme.fs(196)
            ColumnLayout {
                anchors { fill: parent; margins: Theme.fs(14) }
                spacing: 6
                Label { text: "Network"; font.weight: Font.DemiBold }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.fs(14)
                    Repeater {
                        model: [[Theme.icon.down, Sys.s.down, Theme.mauve, "Down"], [Theme.icon.up, Sys.s.up, Theme.sapphire, "Up"]]
                        RowLayout {
                            required property var modelData
                            spacing: 6
                            Rectangle {
                                implicitWidth: Theme.fs(28); implicitHeight: implicitWidth; radius: width / 2; color: Theme.alpha(modelData[2], 0.18)
                                Ico { anchors.centerIn: parent; text: modelData[0]; color: modelData[2]; font.pixelSize: Theme.fs(14) }
                            }
                            ColumnLayout {
                                spacing: 0
                                Label { text: Sys.rate(modelData[1]); font.weight: Font.Bold; font.pixelSize: Theme.fs(14) }
                                Label { text: modelData[3]; color: Theme.faint; font.pixelSize: Theme.fs(10) }
                            }
                        }
                    }
                }
                Spark {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    values: Sys.downHist; values2: Sys.upHist; max: 0; fill: true
                    color1: Theme.mauve; color2: Theme.sapphire; lineWidth: 2; fillAlpha: 0.35
                }
            }
        }

        Glass {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            implicitHeight: Theme.fs(196)
            ColumnLayout {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.fs(14) }
                spacing: Theme.fs(8)
                Label { text: "Busiest apps"; font.weight: Font.DemiBold }
                Repeater {
                    model: sys.procs
                    RowLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: Theme.fs(10)
                        Rectangle {
                            implicitWidth: Theme.fs(26); implicitHeight: implicitWidth; radius: Theme.fs(8)
                            readonly property string ico: Sys.appIcon(modelData[0], false)
                            color: ico ? Theme.hover : Theme.alpha([Theme.mauve, Theme.sapphire, Theme.peach, Theme.green, Theme.pink][index % 5], 0.22)
                            IconImage { visible: parent.ico !== ""; anchors.centerIn: parent; implicitSize: Theme.fs(18); source: parent.ico }
                            Label { visible: parent.ico === ""; anchors.centerIn: parent; text: modelData[0].charAt(0).toUpperCase(); font.weight: Font.Bold
                                    color: [Theme.mauve, Theme.sapphire, Theme.peach, Theme.green, Theme.pink][index % 5] }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 3
                            RowLayout {
                                Layout.fillWidth: true
                                Label { text: modelData[0]; font.pixelSize: Theme.fs(12); Layout.fillWidth: true }
                                Label { text: modelData[1].toFixed(0) + "%"; color: Theme.muted; font.pixelSize: Theme.fs(11); font.weight: Font.DemiBold }
                            }
                            Rectangle {
                                Layout.fillWidth: true; height: 4; radius: 2; color: Theme.hover
                                Rectangle {
                                    height: parent.height; radius: 2
                                    width: parent.width * Math.min(modelData[1], 100) / 100
                                    Behavior on width { NumberAnimation { duration: 400 } }
                                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                                }
                            }
                        }
                    }
                }
                Label { visible: sys.procs.length === 0; text: "Measuring…"; color: Theme.faint; font.pixelSize: Theme.fs(12) }
            }
        }
    }
}

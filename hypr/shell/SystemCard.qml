import QtQuick
import QtQuick.Layouts

// Hero card: 4 gauges with sparklines, network chart, temperatures, uptime.
Card {
    id: card
    implicitHeight: col.implicitHeight + Theme.pad * 2

    ColumnLayout {
        id: col
        anchors { fill: parent; margins: Theme.pad }
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Label { text: "System"; font.pixelSize: Theme.fs(15); font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Ico { text: Theme.icon.temp; color: Theme.peach; font.pixelSize: Theme.fs(14) }
            Label { text: "CPU " + Sys.s.cpuTemp + "°C"; color: Theme.muted }
            Label { text: "  SYS " + Sys.s.sysTemp + "°C"; color: Theme.muted }
            Ico { text: Theme.icon.timer; color: Theme.sapphire; font.pixelSize: Theme.fs(14); Layout.leftMargin: 10 }
            Label { text: Sys.uptimeText(); color: Theme.muted }
        }

        RowLayout {
            Layout.fillWidth: true
            Gauge { Layout.fillWidth: true; label: "CPU"; value: Sys.s.cpu; history: Sys.cpuHist }
            Gauge { Layout.fillWidth: true; label: "RAM"; value: Sys.memPct; history: Sys.memHist }
            Gauge { Layout.fillWidth: true; label: "GPU"; value: Sys.s.gpu; history: Sys.gpuHist }
            Gauge { Layout.fillWidth: true; label: "Disk"; value: Sys.s.disk }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

        RowLayout {
            Layout.fillWidth: true
            Label { text: "Network · last 60 s"; color: Theme.muted; font.pixelSize: Theme.fs(12) }
            Item { Layout.fillWidth: true }
            Ico { text: Theme.icon.down; color: Theme.mauve; font.pixelSize: Theme.fs(14) }
            Label { text: Sys.rate(Sys.s.down) }
            Ico { text: Theme.icon.up; color: Theme.sapphire; font.pixelSize: Theme.fs(14); Layout.leftMargin: 8 }
            Label { text: Sys.rate(Sys.s.up) }
        }
        Spark {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            values: Sys.downHist
            values2: Sys.upHist
            max: 0
            fill: true
        }
    }
}

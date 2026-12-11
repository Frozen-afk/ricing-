import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Month view + agenda. Events come from ~/.config/hypr/agenda.txt, one per line:
//   2026-12-14 14:00 Standup
Card {
    id: card
    property date today: new Date()
    property int month: today.getMonth()
    property int year: today.getFullYear()
    property var events: []

    Timer { interval: 60000; repeat: true; running: true; onTriggered: card.today = new Date() }

    FileView {
        path: Quickshell.shellDir + "/../agenda.txt"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: card.events = text().split("\n")
            .map(l => l.trim().match(/^(\d{4}-\d{2}-\d{2})\s+(\d{1,2}:\d{2})\s+(.+)$/))
            .filter(m => m)
            .map(m => ({ day: m[1], time: m[2], title: m[3] }))
            .sort((a, b) => (a.day + a.time).localeCompare(b.day + b.time))
    }

    function iso(d) { return Qt.formatDate(d, "yyyy-MM-dd") }
    readonly property var upcoming: events.filter(e => e.day >= iso(today)).slice(0, 3)
    readonly property var cells: {
        const first = new Date(year, month, 1)
        const lead = (first.getDay() + 6) % 7          // weeks start on Monday
        return Array.from({ length: 42 }, (_, i) => new Date(year, month, 1 - lead + i))
    }

    ColumnLayout {
        anchors { fill: parent; margins: Theme.pad }
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Label { text: Qt.formatDate(new Date(card.year, card.month, 1), "MMMM yyyy"); font.pixelSize: Theme.fs(14); font.weight: Font.DemiBold; Layout.fillWidth: true }
            Ico { text: "\u{f0141}"; color: Theme.muted   // chevron left
                  MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: { if (--card.month < 0) { card.month = 11; card.year-- } } } }
            Ico { text: "\u{f0142}"; color: Theme.muted
                  MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: { if (++card.month > 11) { card.month = 0; card.year++ } } } }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 7; rowSpacing: 2; columnSpacing: 0
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Label { required property string modelData; required property int index
                        text: modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Theme.fs(11); color: index >= 5 ? Theme.faint : Theme.muted }
            }
            Repeater {
                model: card.cells
                Item {
                    required property var modelData
                    readonly property bool inMonth: modelData.getMonth() === card.month
                    readonly property bool isToday: card.iso(modelData) === card.iso(card.today)
                    readonly property bool weekend: modelData.getDay() === 0 || modelData.getDay() === 6
                    readonly property bool hasEvent: card.events.some(e => e.day === card.iso(modelData))
                    Layout.fillWidth: true; Layout.preferredHeight: Theme.fs(22)
                    Rectangle {
                        anchors.centerIn: parent; width: Theme.fs(21); height: width; radius: width / 2
                        visible: isToday
                        gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    }
                    Label {
                        anchors.centerIn: parent
                        text: modelData.getDate(); font.pixelSize: Theme.fs(12)
                        font.weight: isToday ? Font.Bold : Font.Normal
                        color: isToday ? Theme.base : !inMonth ? Qt.rgba(0.424, 0.439, 0.525, 0.4) : weekend ? Theme.faint : Theme.text
                    }
                    Rectangle {
                        visible: hasEvent && !isToday
                        width: 4; height: 4; radius: 2; color: Theme.sapphire
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

        Repeater {
            model: card.upcoming
            RowLayout {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 8
                Rectangle { width: 3; Layout.fillHeight: true; radius: 2; color: [Theme.mauve, Theme.sapphire, Theme.green][index % 3] }
                Label { text: modelData.day === card.iso(card.today) ? modelData.time : Qt.formatDate(new Date(modelData.day), "MMM d"); color: Theme.muted; Layout.preferredWidth: Theme.fs(46) }
                Label { text: modelData.title; Layout.fillWidth: true }
            }
        }
        Label {
            visible: card.upcoming.length === 0
            Layout.fillWidth: true
            text: "No upcoming events"
            color: Theme.faint; font.pixelSize: Theme.fs(12)
        }
        Item { Layout.fillHeight: true }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Calendar: big date header with weather, month grid (click a day to see its events),
// and an agenda. Events come from ~/.config/hypr/agenda.txt, one per line:
//   2026-12-14 14:00 Standup
Card {
    id: card
    property var today: new Date()
    property var selected: new Date()
    property int month: today.getMonth()
    property int year: today.getFullYear()
    property var events: []

    implicitHeight: col.implicitHeight + Theme.pad * 2

    Timer { interval: 60000; repeat: true; running: true; onTriggered: card.today = new Date() }

    FileView {
        id: agendaFile
        path: Quickshell.shellDir + "/../agenda.txt"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: card.events = text().split("\n")
            .map(l => l.trim().match(/^(\d{4}-\d{2}-\d{2})\s+(\d{1,2}:\d{2})\s+(.+)$/))
            .filter(m => m)
            .map(m => ({ day: m[1], time: m[2], title: m[3], raw: m[0] }))
            .sort((a, b) => (a.day + a.time).localeCompare(b.day + b.time))
    }

    // "14:30 Standup", "2pm Gym", "9:15am Call" -> appends "YYYY-MM-DD HH:MM Title" for the selected day
    function addEvent(input) {
        const m = input.trim().match(/^(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\s+(.+)$/i)
        if (!m) return false
        let h = parseInt(m[1]); const min = m[2] ?? "00", ap = (m[3] || "").toLowerCase()
        if (ap === "pm" && h < 12) h += 12
        if (ap === "am" && h === 12) h = 0
        if (h > 23 || parseInt(min) > 59) return false
        const old = agendaFile.text()
        agendaFile.setText(old + (old && !old.endsWith("\n") ? "\n" : "") + iso(selected) + " " + String(h).padStart(2, "0") + ":" + min + " " + m[4] + "\n")
        return true
    }
    function removeEvent(raw) {
        const lines = agendaFile.text().split("\n"), i = lines.findIndex(l => l.trim() === raw)
        if (i >= 0) { lines.splice(i, 1); agendaFile.setText(lines.join("\n")) }
    }
    property bool adding: false

    function iso(d) { return Qt.formatDate(d, "yyyy-MM-dd") }
    function to12h(t) {
        const [h, m] = t.split(":").map(Number)
        return (h % 12 || 12) + ":" + String(m).padStart(2, "0") + (h < 12 ? " AM" : " PM")
    }
    function shift(n) {
        let m = month + n, y = year
        if (m < 0) { m = 11; y-- } else if (m > 11) { m = 0; y++ }
        month = m; year = y
    }
    readonly property var dayEvents: events.filter(e => e.day === iso(selected))
    readonly property var upcoming: {
        const from = iso(today), to = iso(new Date(today.getTime() + 7 * 86400000))
        return events.filter(e => e.day >= from && e.day <= to).slice(0, 5)
    }
    function dayLabel(isoDay) {
        if (isoDay === iso(today)) return "Today"
        if (isoDay === iso(new Date(today.getTime() + 86400000))) return "Tomorrow"
        const [y, m, d] = isoDay.split("-").map(Number)
        return Qt.formatDate(new Date(y, m - 1, d), "ddd, MMM d")
    }
    readonly property var cells: {
        const first = new Date(year, month, 1)
        const lead = (first.getDay() + 6) % 7          // weeks start on Monday
        return Array.from({ length: 42 }, (_, i) => new Date(year, month, 1 - lead + i))
    }

    component NavBtn: Rectangle {
        property string glyph
        property string text: ""
        signal clicked()
        implicitHeight: Theme.fs(28)
        implicitWidth: text ? navLabel.implicitWidth + Theme.fs(20) : implicitHeight
        radius: height / 2
        color: navMa.containsMouse ? Theme.hover : Theme.subtle
        border.width: 1; border.color: Theme.border
        Ico { visible: !parent.text; anchors.centerIn: parent; text: parent.glyph; color: Theme.text; font.pixelSize: Theme.fs(16) }
        Label { id: navLabel; visible: !!parent.text; anchors.centerIn: parent; text: parent.text; color: Theme.mauve; font.pixelSize: Theme.fs(12); font.weight: Font.DemiBold }
        MouseArea { id: navMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.pad }
        spacing: Theme.fs(10)

        // ---- big date header
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                spacing: 0
                Label { text: Qt.formatDate(card.today, "dddd"); color: Theme.mauve; font.pixelSize: Theme.fs(13); font.weight: Font.DemiBold }
                Label { text: Qt.formatDate(card.today, "MMMM d"); font.pixelSize: Theme.fs(26); font.weight: Font.DemiBold }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                visible: false
                implicitHeight: Theme.fs(44); implicitWidth: wRow.implicitWidth + Theme.fs(22)
                radius: Theme.radiusCard
                color: Theme.alpha(Theme.yellow, 0.12)
                Row {
                    id: wRow; anchors.centerIn: parent; spacing: Theme.fs(8)
                    Ico { text: Sys.weatherIcon; color: Theme.yellow; font.pixelSize: Theme.fs(22) }
                    Label { text: Sys.weatherText; font.pixelSize: Theme.fs(16); font.weight: Font.DemiBold }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

      RowLayout {
        Layout.fillWidth: true
        spacing: Theme.fs(18)

      ColumnLayout {
        Layout.preferredWidth: Theme.fs(300)
        Layout.alignment: Qt.AlignTop
        spacing: Theme.fs(10)

        // ---- month navigation
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Label { text: Qt.formatDate(new Date(card.year, card.month, 1), "MMMM yyyy"); font.pixelSize: Theme.fs(14); font.weight: Font.DemiBold; Layout.fillWidth: true }
            NavBtn { visible: card.month !== card.today.getMonth() || card.year !== card.today.getFullYear() || card.iso(card.selected) !== card.iso(card.today); text: "Today"
                     onClicked: { card.month = card.today.getMonth(); card.year = card.today.getFullYear(); card.selected = card.today } }
            NavBtn { glyph: "\u{f0141}"; onClicked: card.shift(-1) }
            NavBtn { glyph: "\u{f0142}"; onClicked: card.shift(1) }
        }

        // ---- grid
        GridLayout {
            Layout.fillWidth: true
            columns: 7; rowSpacing: 2; columnSpacing: 2
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Label { required property string modelData; required property int index
                        text: modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Theme.fs(11); font.weight: Font.DemiBold
                        color: index >= 5 ? Theme.alpha(Theme.sapphire, 0.8) : Theme.faint }
            }
            Repeater {
                model: card.cells
                Item {
                    id: cell
                    required property var modelData
                    readonly property bool inMonth: modelData.getMonth() === card.month
                    readonly property bool isToday: card.iso(modelData) === card.iso(card.today)
                    readonly property bool isSel: card.iso(modelData) === card.iso(card.selected)
                    readonly property bool weekend: modelData.getDay() === 0 || modelData.getDay() === 6
                    readonly property bool hasEvent: card.events.some(e => e.day === card.iso(modelData))
                    Layout.fillWidth: true; Layout.preferredHeight: Theme.fs(30)

                    Rectangle {
                        anchors.centerIn: parent
                        width: Theme.fs(28); height: width; radius: width / 2
                        color: cell.isToday ? "transparent" : dayMa.containsMouse ? Theme.hover : "transparent"
                        border.width: cell.isSel && !cell.isToday ? 1.5 : 0
                        border.color: Theme.mauve
                        gradient: cell.isToday ? todayG : null
                        Gradient { id: todayG; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    }
                    Label {
                        anchors.centerIn: parent
                        text: cell.modelData.getDate(); font.pixelSize: Theme.fs(12)
                        font.weight: cell.isToday || cell.isSel ? Font.Bold : Font.Normal
                        color: cell.isToday ? Theme.base
                             : !cell.inMonth ? Theme.alpha(Theme.faint, 0.45)
                             : cell.weekend ? Theme.alpha(Theme.sapphire, 0.85) : Theme.text
                    }
                    Rectangle {
                        visible: cell.hasEvent
                        width: 4; height: 4; radius: 2
                        color: cell.isToday ? Theme.base : Theme.peach
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.fs(2) }
                    }
                    MouseArea {
                        id: dayMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            card.selected = cell.modelData
                            if (!cell.inMonth) { card.month = cell.modelData.getMonth(); card.year = cell.modelData.getFullYear() }
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

        // ---- agenda for the selected day
        RowLayout {
            Layout.fillWidth: true
            Label {
                text: card.iso(card.selected) === card.iso(card.today) ? "Today" : Qt.formatDate(card.selected, "dddd, MMM d")
                font.weight: Font.DemiBold; Layout.fillWidth: true
            }
            Label {
                text: card.adding ? "Cancel" : "+ Add"; color: Theme.mauve; font.pixelSize: Theme.fs(12); font.weight: Font.DemiBold
                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                            onClicked: { card.adding = !card.adding; if (card.adding) newEvent.forceActiveFocus() } }
            }
        }
        // inline new event: "14:30 Standup" or "2pm Gym", Enter to save, Esc to cancel
        Rectangle {
            visible: card.adding
            Layout.fillWidth: true
            implicitHeight: Theme.fs(38)
            radius: Theme.radiusCard
            color: Theme.subtle
            border.width: 1; border.color: newEvent.bad ? Theme.red : newEvent.activeFocus ? Theme.mauve : Theme.border
            TextInput {
                id: newEvent
                property bool bad: false
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.text; selectionColor: Theme.mauve; selectedTextColor: Theme.base
                font.family: Theme.ui; font.pixelSize: Theme.fs(13)
                clip: true
                onTextChanged: bad = false
                Keys.onReturnPressed: { if (card.addEvent(text)) { text = ""; card.adding = false } else bad = true }
                Keys.onEscapePressed: { text = ""; card.adding = false }
                Text {
                    visible: !parent.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: "14:30 Standup  ·  2pm Gym"
                    color: Theme.faint; font: parent.font
                }
            }
        }
        Repeater {
            model: card.dayEvents
            Rectangle {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: Theme.fs(40)
                radius: Theme.radiusCard
                color: Theme.subtle
                Rectangle { width: 3; radius: 2; anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 8 }
                            color: [Theme.mauve, Theme.sapphire, Theme.peach, Theme.green][index % 4] }
                Row {
                    anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                    spacing: Theme.fs(10)
                    Label { text: card.to12h(modelData.time); color: Theme.muted; font.pixelSize: Theme.fs(12); width: Theme.fs(62) }
                    Label { text: modelData.title; font.weight: Font.Medium }
                }
                // hover: remove this event
                MouseArea { id: evMa; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                Ico {
                    visible: evMa.containsMouse || delMa.containsMouse
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: Theme.icon.close; color: delMa.containsMouse ? Theme.red : Theme.faint; font.pixelSize: Theme.fs(14)
                    MouseArea { id: delMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: card.removeEvent(modelData.raw) }
                }
            }
        }
        Label {
            visible: card.dayEvents.length === 0
            Layout.fillWidth: true
            text: "Nothing planned"
            color: Theme.faint; font.pixelSize: Theme.fs(12)
        }
      }

      Rectangle { Layout.fillHeight: true; width: 1; color: Theme.border }

      // ---- right column: weather + next 7 days
      ColumnLayout {
        Layout.preferredWidth: Theme.fs(240)
        Layout.alignment: Qt.AlignTop
        spacing: Theme.fs(10)

        Rectangle {
            Layout.fillWidth: true
            visible: Sys.weather !== null
            implicitHeight: wCol.implicitHeight + Theme.fs(24)
            radius: Theme.radiusCard
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.alpha(Theme.mauve, 0.22) }
                GradientStop { position: 1; color: Theme.alpha(Theme.sapphire, 0.12) }
            }
            border.width: 1; border.color: Theme.border
            ColumnLayout {
                id: wCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.fs(12) }
                spacing: Theme.fs(6)
                Label { text: Sys.weather?.area ?? ""; color: Theme.muted; font.pixelSize: Theme.fs(11); visible: text !== "" }
                RowLayout {
                    spacing: Theme.fs(10)
                    Ico { text: Sys.weatherIcon; color: Theme.yellow; font.pixelSize: Theme.fs(38) }
                    ColumnLayout {
                        spacing: 0
                        Label { text: (Sys.weather?.temp ?? "") + "°"; font.pixelSize: Theme.fs(32); font.weight: Font.DemiBold }
                        Label { text: Sys.weather?.desc ?? ""; color: Theme.muted; font.pixelSize: Theme.fs(12); Layout.maximumWidth: Theme.fs(150) }
                    }
                }
                Row {
                    id: statsRow
                    Layout.fillWidth: true
                    Repeater {
                        model: [["Feels", (Sys.weather?.feels ?? "") + "°"], ["Humidity", (Sys.weather?.humidity ?? "") + "%"], ["Wind", (Sys.weather?.wind ?? "") + " km/h"]]
                        Column {
                            required property var modelData
                            width: statsRow.width / 3
                            Label { text: modelData[0]; color: Theme.faint; font.pixelSize: Theme.fs(10) }
                            Label { text: modelData[1]; font.pixelSize: Theme.fs(12); font.weight: Font.DemiBold }
                        }
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
                Row {
                    id: fcRow
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    readonly property var days: (Sys.weather?.days ?? []).filter(d => d.date >= card.iso(card.today))
                    Repeater {
                        model: fcRow.days
                        Column {
                            required property var modelData
                            width: fcRow.width / Math.max(1, fcRow.days.length)
                            spacing: 2
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: card.dayLabel(modelData.date).split(",")[0]; color: Theme.muted; font.pixelSize: Theme.fs(11) }
                            Ico { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; color: Theme.yellow; font.pixelSize: Theme.fs(18) }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.max + "°"; font.pixelSize: Theme.fs(12); font.weight: Font.DemiBold }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.min + "°"; color: Theme.faint; font.pixelSize: Theme.fs(11) }
                        }
                    }
                }
            }
        }

        Label { text: "Next 7 days"; font.weight: Font.DemiBold; Layout.topMargin: 2 }
        Repeater {
            model: card.upcoming
            RowLayout {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: Theme.fs(10)
                Rectangle {
                    implicitWidth: Theme.fs(40); implicitHeight: implicitWidth; radius: Theme.radiusCard - 2
                    color: Theme.alpha([Theme.mauve, Theme.sapphire, Theme.peach, Theme.green][index % 4], 0.16)
                    Column {
                        anchors.centerIn: parent
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.day.slice(8); font.pixelSize: Theme.fs(14); font.weight: Font.Bold }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: card.dayLabel(modelData.day).slice(0, 3); font.pixelSize: Theme.fs(9); color: Theme.muted }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Label { text: modelData.title; font.weight: Font.Medium; Layout.fillWidth: true }
                    Label { text: card.dayLabel(modelData.day) + " · " + card.to12h(modelData.time); color: Theme.faint; font.pixelSize: Theme.fs(11) }
                }
            }
        }
        Label { visible: card.upcoming.length === 0; text: "No events this week"; color: Theme.faint; font.pixelSize: Theme.fs(12) }
      }
      }
    }
}

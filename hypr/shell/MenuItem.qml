import QtQuick
import QtQuick.Layouts

// A row in a MenuPanel: icon, title, subtitle, optional trailing text/check, hover highlight.
Rectangle {
    id: mi
    property string icon
    property string title
    property string subtitle
    property string trailing            // small text on the right (e.g. 78%)
    property bool checked: false        // current choice: tinted with a check mark
    property bool busy: false
    property color tint: Theme.mauve
    default property alias extra: tail.data   // extra buttons on the right
    readonly property bool hovered: miMa.containsMouse || tailHover
    property bool tailHover: false
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: Theme.fs(subtitle ? 48 : 40)
    radius: Theme.radiusCard
    color: checked ? Theme.alpha(tint, 0.14) : miMa.containsMouse ? Theme.hover : "transparent"

    MouseArea { id: miMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mi.clicked() }

    RowLayout {
        anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
        spacing: Theme.fs(10)
        Ico { text: mi.icon; color: mi.checked ? mi.tint : Theme.text; font.pixelSize: Theme.fs(17); Layout.preferredWidth: Theme.fs(20) }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 0
            Label { text: mi.title; Layout.fillWidth: true; font.weight: mi.checked ? Font.DemiBold : Font.Normal }
            Label { text: mi.subtitle; visible: text !== ""; color: Theme.muted; font.pixelSize: Theme.fs(11); Layout.fillWidth: true }
        }
        Label { text: mi.busy ? "…" : mi.trailing; visible: text !== ""; color: Theme.muted; font.pixelSize: Theme.fs(11) }
        Row { id: tail; spacing: 2; Layout.alignment: Qt.AlignVCenter }
        Ico { visible: mi.checked; text: "\u{f012c}"; color: mi.tint; font.pixelSize: Theme.fs(16) }
    }
}

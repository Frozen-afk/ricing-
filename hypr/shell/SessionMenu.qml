import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Full-screen session screen (Super+Shift+E or the power button): clock, big action tiles, other boot
// targets, and a confirmation card that lists the apps that will close.
// Keys: arrows + Enter, or L / S / O / R / P; Esc goes back or closes.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    readonly property bool open: Sys.panel === "session" && Sys.panelMonitor === modelData.name
    visible: false
    onOpenChanged: { visible = open; if (open) { sel = 3; root.forceActiveFocus() } else Power.pending = null }

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "rice-session"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var keys: ["lock", "suspend", "logout", "reboot", "poweroff"]
    property int sel: 3
    readonly property var pend: Power.pending
    readonly property var pendInfo: pend ? Power.info(pend.key, pend.target) : null

    function choose(key, target) {
        const i = Power.info(key, target)
        if (i.confirm) Power.pending = { key, target: target ?? null }
        else Power.perform(key, target)
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle {
        id: root
        anchors.fill: parent
        color: Theme.alpha(Theme.base, 0.72)
        focus: true
        opacity: win.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }

        Keys.onPressed: e => {
            if (win.pend) {
                if (e.key === Qt.Key_Escape) Power.pending = null
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) Power.perform(win.pend.key, win.pend.target)
                e.accepted = true; return
            }
            const letter = { [Qt.Key_L]: "lock", [Qt.Key_S]: "suspend", [Qt.Key_O]: "logout", [Qt.Key_R]: "reboot", [Qt.Key_P]: "poweroff" }[e.key]
            if (e.key === Qt.Key_Escape) Sys.panel = ""
            else if (e.key === Qt.Key_Left) win.sel = (win.sel + 4) % 5
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) win.sel = (win.sel + 1) % 5
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) win.choose(win.keys[win.sel])
            else if (letter) win.choose(letter)
            e.accepted = true
        }

        // click on empty space: back from confirmation, else close
        MouseArea { anchors.fill: parent; onClicked: win.pend ? Power.pending = null : Sys.panel = "" }

        // ---------------- main screen
        ColumnLayout {
            anchors.centerIn: parent
            spacing: Theme.fs(28)
            opacity: win.pend ? 0 : 1
            scale: win.pend ? 0.94 : 1
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 2
                Label { Layout.alignment: Qt.AlignHCenter; text: Qt.formatTime(clock.date, "h:mm AP"); font.pixelSize: Theme.fs(64); font.weight: Font.Bold }
                Label { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDate(clock.date, "dddd, MMMM d"); color: Theme.muted; font.pixelSize: Theme.fs(16) }
                Label {
                    Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 6
                    text: "Up " + Sys.uptimeText() + "  ·  " + Power.openApps().length + " apps open"
                    color: Theme.faint; font.pixelSize: Theme.fs(12)
                }
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.fs(16)
                Repeater {
                    model: win.keys
                    Rectangle {
                        id: tile
                        required property string modelData
                        required property int index
                        readonly property var inf: Power.info(modelData)
                        readonly property bool hot: win.sel === index
                        width: Theme.fs(132); height: Theme.fs(140)
                        radius: Theme.fs(26)
                        color: hot ? Theme.alpha(inf.tint, 0.18) : Theme.card
                        border.width: hot ? 2 : 1
                        border.color: hot ? inf.tint : Theme.border
                        scale: tMa.pressed ? 0.95 : hot ? 1.04 : 1
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Column {
                            anchors.centerIn: parent
                            spacing: Theme.fs(12)
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Theme.fs(58); height: width; radius: width / 2
                                color: tile.hot ? tile.inf.tint : Theme.alpha(tile.inf.tint, 0.16)
                                Ico { anchors.centerIn: parent; text: tile.inf.icon; font.pixelSize: Theme.fs(28); color: tile.hot ? Theme.base : tile.inf.tint }
                            }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: tile.inf.title; font.pixelSize: Theme.fs(14); font.weight: Font.DemiBold }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Theme.fs(22); height: width; radius: 6
                                color: Theme.hover; border.width: 1; border.color: Theme.border
                                Label { anchors.centerIn: parent; text: tile.inf.key; color: Theme.muted; font.pixelSize: Theme.fs(11); font.weight: Font.DemiBold }
                            }
                        }
                        MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onEntered: win.sel = tile.index; onClicked: win.choose(tile.modelData) }
                    }
                }
            }

            // other boot targets + firmware, as pills
            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.fs(10)
                Repeater {
                    model: [...Power.bootTargets.map(t => ({ key: "boot", target: t })), { key: "firmware", target: null }]
                    Rectangle {
                        required property var modelData
                        readonly property var inf: Power.info(modelData.key, modelData.target)
                        height: Theme.fs(38); width: pRow.implicitWidth + Theme.fs(28); radius: height / 2
                        color: pMa.containsMouse ? Theme.alpha(inf.tint, 0.18) : Theme.alpha(Theme.card, 0.6)
                        border.width: 1; border.color: pMa.containsMouse ? inf.tint : Theme.border
                        Row {
                            id: pRow; anchors.centerIn: parent; spacing: 8
                            Ico { text: parent.parent.inf.icon; color: parent.parent.inf.tint; font.pixelSize: Theme.fs(16); anchors.verticalCenter: parent.verticalCenter }
                            Label { text: modelData.key === "boot" ? "Restart to " + modelData.target.name : "Restart to firmware setup"; font.pixelSize: Theme.fs(12); anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: pMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.choose(modelData.key, modelData.target) }
                    }
                }
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: "←  →  choose   ·   Enter  select   ·   Esc  close"
                color: Theme.faint; font.pixelSize: Theme.fs(11)
            }
        }

        // ---------------- confirmation
        Rectangle {
            id: dialog
            anchors.centerIn: parent
            width: Theme.fs(440)
            height: dCol.implicitHeight + Theme.fs(56)
            radius: Theme.fs(24)
            color: Theme.panel
            border.width: 1; border.color: win.pendInfo ? Theme.alpha(win.pendInfo.tint, 0.5) : Theme.border
            opacity: win.pend ? 1 : 0
            scale: win.pend ? 1 : 1.06
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent }    // clicks inside don't close

            ColumnLayout {
                id: dCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.fs(28) }
                spacing: Theme.fs(14)

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: Theme.fs(72); height: width; radius: width / 2
                    color: Theme.alpha(win.pendInfo?.tint ?? Theme.mauve, 0.18)
                    border.width: 2; border.color: win.pendInfo?.tint ?? Theme.mauve
                    Ico { anchors.centerIn: parent; text: win.pendInfo?.icon ?? ""; color: win.pendInfo?.tint ?? Theme.mauve; font.pixelSize: Theme.fs(34) }
                }
                Label { Layout.alignment: Qt.AlignHCenter; text: win.pendInfo?.ask ?? ""; font.pixelSize: Theme.fs(22); font.weight: Font.Bold }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: win.pendInfo?.desc ?? ""
                    color: Theme.muted; wrapMode: Text.Wrap; elide: Text.ElideNone
                }

                // the apps that will close
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    visible: Power.openApps().length > 0
                    spacing: Theme.fs(8)
                    Repeater {
                        model: win.pend ? Power.openApps() : []
                        Rectangle {
                            required property string modelData
                            width: Theme.fs(40); height: width; radius: Theme.radiusCard
                            color: Theme.hover
                            IconImage { anchors.centerIn: parent; implicitSize: Theme.fs(26); source: Sys.appIcon(modelData) }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.fs(6)
                    spacing: Theme.fs(10)
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        implicitHeight: Theme.fs(46); radius: height / 2
                        color: cMa.containsMouse ? Theme.hover : "transparent"
                        border.width: 1; border.color: Theme.border
                        Label { anchors.centerIn: parent; text: "Cancel"; font.weight: Font.DemiBold }
                        MouseArea { id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Power.pending = null }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        implicitHeight: Theme.fs(46); radius: height / 2
                        color: win.pendInfo?.tint ?? Theme.mauve
                        opacity: oMa.containsMouse ? 0.85 : 1
                        Label { anchors.centerIn: parent; text: win.pendInfo?.title ?? ""; color: Theme.base; font.weight: Font.Bold; elide: Text.ElideRight; width: Math.min(implicitWidth, parent.width - 24) }
                        MouseArea { id: oMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Power.perform(win.pend.key, win.pend.target) }
                    }
                }
                Label { Layout.alignment: Qt.AlignHCenter; text: "Enter confirm  ·  Esc cancel"; color: Theme.faint; font.pixelSize: Theme.fs(11) }
            }
        }
    }
}

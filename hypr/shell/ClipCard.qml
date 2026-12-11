import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

// Clipboard popup: search, filters, pinned items on top, history with image thumbnails.
// Keys: type to search, Up/Down select, Enter copy, Shift+Enter paste, Delete remove, Esc close.
Card {
    id: card
    implicitHeight: col.implicitHeight + Theme.pad * 2

    property string filter: "all"          // all | text | images | pinned
    property int sel: 0
    property bool confirmClear: false

    readonly property var entries: {
        const q = search.text.toLowerCase()
        const match = e => !q || (e.text || e.info || "").toLowerCase().includes(q)
        const pinned = Clip.pins.map((p, i) => ({ pin: true, pinIndex: i, text: p.text || "", image: p.image ? "file://" + p.image : "", info: p.image ? "Pinned image" : "", src: p }))
        const hist = Clip.items.map(it => ({ pin: false, text: it.text, image: it.image, info: it.info, src: it }))
        let list = filter === "pinned" ? pinned : filter === "all" ? [...pinned, ...hist] : hist
        if (filter === "text") list = list.filter(e => !e.image)
        if (filter === "images") list = list.filter(e => e.image)
        return list.filter(match)
    }
    onEntriesChanged: sel = Math.min(sel, Math.max(0, entries.length - 1))

    function act(e, how) {
        if (!e) return
        if (how === "paste") Clip.paste(e.src)
        else if (how === "delete") e.pin ? Clip.unpin(e.pinIndex) : Clip.remove(e.src)
        else if (how === "pin") e.pin ? Clip.unpin(e.pinIndex) : Clip.pin(e.src)
        else { Clip.copy(e.src); Sys.panel = "" }
    }

    // refresh and focus search each time the popup opens
    Connections {
        target: Sys
        function onPanelChanged() {
            if (Sys.panel !== "clipboard") return
            Clip.refresh(); search.text = ""; card.sel = 0; card.filter = "all"; card.confirmClear = false
            search.forceActiveFocus()
        }
    }

    component IconBtn: Rectangle {
        id: ib
        property string glyph
        property color tint: Theme.mauve
        property bool active: false
        property string tip
        signal clicked()
        implicitWidth: Theme.fs(34); implicitHeight: implicitWidth; radius: width / 2
        color: active ? Theme.alpha(tint, 0.22) : ibMa.containsMouse ? Theme.hover : "transparent"
        border.width: 1; border.color: active ? Theme.alpha(tint, 0.6) : Theme.border
        Ico { anchors.centerIn: parent; text: ib.glyph; color: ib.active || ibMa.containsMouse ? ib.tint : Theme.muted; font.pixelSize: Theme.fs(16) }
        MouseArea { id: ibMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ib.clicked() }
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.pad }
        spacing: Theme.fs(10)

        // ---- header
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.fs(10)
            Rectangle {
                implicitWidth: Theme.fs(38); implicitHeight: implicitWidth; radius: Theme.radiusCard
                gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                Ico { anchors.centerIn: parent; text: Theme.icon.clipboard; color: Theme.base; font.pixelSize: Theme.fs(19) }
            }
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Label { text: "Clipboard"; font.pixelSize: Theme.fs(16); font.weight: Font.DemiBold }
                Label {
                    text: Clip.privateMode ? "Private mode: copies are not saved"
                        : Clip.items.length + " items" + (Clip.pins.length ? " · " + Clip.pins.length + " pinned" : "")
                    color: Clip.privateMode ? Theme.peach : Theme.muted; font.pixelSize: Theme.fs(11)
                }
            }
            Item { Layout.fillWidth: true }
            IconBtn { glyph: "\u{f06d1}"; tint: Theme.peach; active: Clip.privateMode; onClicked: Clip.privateMode = !Clip.privateMode }
            Rectangle {
                implicitHeight: Theme.fs(34); implicitWidth: card.confirmClear ? clearLbl.implicitWidth + Theme.fs(44) : implicitHeight
                radius: height / 2
                Behavior on implicitWidth { NumberAnimation { duration: 140 } }
                color: card.confirmClear ? Theme.alpha(Theme.red, 0.2) : clMa.containsMouse ? Theme.hover : "transparent"
                border.width: 1; border.color: card.confirmClear ? Theme.alpha(Theme.red, 0.6) : Theme.border
                clip: true
                Row {
                    anchors.centerIn: parent; spacing: 6
                    Ico { text: "\u{f00e2}"; color: card.confirmClear || clMa.containsMouse ? Theme.red : Theme.muted; font.pixelSize: Theme.fs(16); anchors.verticalCenter: parent.verticalCenter }
                    Label { id: clearLbl; visible: card.confirmClear; text: "Clear history?"; color: Theme.red; font.pixelSize: Theme.fs(12); anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    id: clMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { if (card.confirmClear) { Clip.clear(); card.confirmClear = false } else { card.confirmClear = true; clearReset.restart() } }
                }
                Timer { id: clearReset; interval: 3000; onTriggered: card.confirmClear = false }
            }
        }

        // ---- search
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.fs(40)
            radius: height / 2
            color: Theme.subtle
            border.width: 1; border.color: search.activeFocus ? Theme.alpha(Theme.mauve, 0.7) : Theme.border
            Ico { id: mag; x: Theme.fs(14); anchors.verticalCenter: parent.verticalCenter; text: "\u{f0349}"; color: Theme.muted; font.pixelSize: Theme.fs(16) }
            TextInput {
                id: search
                anchors { left: mag.right; leftMargin: Theme.fs(10); right: parent.right; rightMargin: Theme.fs(14); verticalCenter: parent.verticalCenter }
                color: Theme.text; selectionColor: Theme.alpha(Theme.mauve, 0.4)
                font.family: Theme.ui; font.pixelSize: Theme.fs(13)
                clip: true
                onTextChanged: card.sel = 0
                Label { visible: !search.text; text: "Search clipboard"; color: Theme.faint; anchors.verticalCenter: parent.verticalCenter }
                Keys.onUpPressed: card.sel = Math.max(0, card.sel - 1)
                Keys.onDownPressed: card.sel = Math.min(card.entries.length - 1, card.sel + 1)
                Keys.onReturnPressed: e => card.act(card.entries[card.sel], e.modifiers & Qt.ShiftModifier ? "paste" : "copy")
                Keys.onEnterPressed: e => card.act(card.entries[card.sel], e.modifiers & Qt.ShiftModifier ? "paste" : "copy")
                Keys.onDeletePressed: e => { if (!search.text) card.act(card.entries[card.sel], "delete"); else e.accepted = false }
                Keys.onEscapePressed: Sys.panel = ""
            }
        }

        // ---- filters
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.fs(6)
            Repeater {
                model: [["all", "All", Theme.icon.clipboard], ["text", "Text", "\u{f09a8}"], ["images", "Images", "\u{f0976}"], ["pinned", "Pinned", "\u{f0403}"]]
                Rectangle {
                    required property var modelData
                    readonly property bool on: card.filter === modelData[0]
                    implicitHeight: Theme.fs(30); implicitWidth: fRow.implicitWidth + Theme.fs(22)
                    radius: height / 2
                    color: on ? "transparent" : fMa.containsMouse ? Theme.hover : "transparent"
                    gradient: on ? fG : null
                    Gradient { id: fG; orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    border.width: on ? 0 : 1; border.color: Theme.border
                    Row {
                        id: fRow; anchors.centerIn: parent; spacing: 5
                        Ico { text: modelData[2]; color: on ? Theme.base : Theme.muted; font.pixelSize: Theme.fs(13); anchors.verticalCenter: parent.verticalCenter }
                        Label { text: modelData[1]; color: on ? Theme.base : Theme.text; font.pixelSize: Theme.fs(12); font.weight: on ? Font.DemiBold : Font.Normal; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { id: fMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { card.filter = modelData[0]; card.sel = 0 } }
                }
            }
            Item { Layout.fillWidth: true }
        }

        // ---- list
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, Theme.fs(430))
            visible: card.entries.length > 0
            clip: true
            spacing: Theme.fs(6)
            model: card.entries
            currentIndex: card.sel
            highlightFollowsCurrentItem: true
            highlightMoveDuration: 120
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool selected: index === card.sel
                readonly property bool hot: selected || rowMa.containsMouse
                width: list.width
                implicitHeight: body.implicitHeight + Theme.fs(18)
                radius: Theme.radiusCard
                color: selected ? Theme.alpha(Theme.mauve, 0.14) : rowMa.containsMouse ? Theme.hover : Theme.subtle
                border.width: 1
                border.color: selected ? Theme.alpha(Theme.mauve, 0.55) : "transparent"

                MouseArea {
                    id: rowMa
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onEntered: card.sel = row.index
                    onClicked: e => card.act(row.modelData, e.button === Qt.MiddleButton ? "paste" : "copy")
                }

                RowLayout {
                    id: body
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: Theme.fs(10); rightMargin: Theme.fs(8) }
                    spacing: Theme.fs(10)

                    // image thumbnail, or a small type tile for text
                    ClippingRectangle {
                        visible: row.modelData.image !== ""
                        implicitWidth: Theme.fs(120); implicitHeight: Theme.fs(76)
                        radius: Theme.radiusCard - 2
                        color: Theme.hover
                        Image {
                            anchors.fill: parent
                            source: row.modelData.image
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; cache: false
                            sourceSize: Qt.size(240, 152)
                        }
                    }
                    Rectangle {
                        visible: row.modelData.image === ""
                        Layout.alignment: Qt.AlignTop
                        implicitWidth: Theme.fs(30); implicitHeight: implicitWidth; radius: Theme.radiusCard - 3
                        color: Theme.alpha(row.modelData.pin ? Theme.peach : Theme.mauve, 0.15)
                        Ico { anchors.centerIn: parent; text: row.modelData.pin ? "\u{f0403}" : "\u{f09a8}"; color: row.modelData.pin ? Theme.peach : Theme.mauve; font.pixelSize: Theme.fs(15) }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label {
                            Layout.fillWidth: true
                            visible: row.modelData.image === ""
                            text: row.modelData.text.replace(/\s+/g, " ").trim()
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                            font.pixelSize: Theme.fs(13)
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            visible: row.modelData.image !== "" || row.modelData.pin
                            Ico { visible: row.modelData.pin; text: "\u{f0403}"; color: Theme.peach; font.pixelSize: Theme.fs(12) }
                            Label { Layout.fillWidth: true; text: row.modelData.image ? row.modelData.info : "Pinned"; color: Theme.muted; font.pixelSize: Theme.fs(11) }
                        }
                    }

                    // actions, on hover or keyboard selection
                    Row {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2
                        opacity: row.hot ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 100 } }
                        Repeater {
                            model: [["pin", row.modelData.pin ? "\u{f0403}" : "\u{f0931}", Theme.peach],
                                    ["paste", "\u{f0192}", Theme.sapphire],
                                    ["delete", "\u{f09e7}", Theme.red]]
                            Rectangle {
                                required property var modelData
                                width: Theme.fs(28); height: width; radius: width / 2
                                color: aMa.containsMouse ? Theme.alpha(modelData[2], 0.2) : "transparent"
                                Ico { anchors.centerIn: parent; text: modelData[1]; color: aMa.containsMouse || (modelData[0] === "pin" && row.modelData.pin) ? modelData[2] : Theme.muted; font.pixelSize: Theme.fs(15) }
                                MouseArea { id: aMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.act(row.modelData, modelData[0]) }
                            }
                        }
                    }
                }
            }
        }

        // ---- empty state
        ColumnLayout {
            visible: card.entries.length === 0
            Layout.fillWidth: true
            Layout.topMargin: Theme.fs(18); Layout.bottomMargin: Theme.fs(18)
            spacing: 6
            Ico { Layout.alignment: Qt.AlignHCenter; text: Clip.privateMode ? "\u{f06d1}" : Theme.icon.clipboard; color: Theme.faint; font.pixelSize: Theme.fs(40) }
            Label {
                Layout.alignment: Qt.AlignHCenter
                text: !Clip.available ? "Install cliphist to keep a clipboard history"
                    : search.text ? "No matches" : card.filter === "pinned" ? "Pin items to keep them here" : "Nothing copied yet"
                color: Theme.muted
            }
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Enter copy  ·  Shift+Enter or middle-click paste  ·  Del remove"
            color: Theme.faint; font.pixelSize: Theme.fs(10)
        }
    }
}

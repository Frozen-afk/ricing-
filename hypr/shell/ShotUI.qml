import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Full-screen screenshot UI over a frozen image of the monitor, like GNOME's:
// Selection (drag a new area, drag inside to move, drag handles to resize), Screen, or Window (click one).
// Nothing is taken on mouse release; press the capture button, Enter or Space. Esc closes.
// Keys: S / C / W switch mode, P toggles the pointer, T copies the text in the area (OCR), arrows move the selection (Shift = 10 px),
// Ctrl+arrows resize it.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    readonly property bool open: Sys.panel === "screenshot" && Sys.panelMonitor === modelData.name
    visible: false
    onOpenChanged: { visible = open; if (open) { winSel = 0; keys.forceActiveFocus() } }

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "black"
    WlrLayershell.namespace: "rice-shot"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property int winSel: 0        // chosen window in window mode
    property int winHover: -1
    readonly property var target: Shot.mode === "screen" ? Qt.rect(0, 0, width, height)
        : Shot.mode === "window" ? (Shot.wins[winSel] ? Qt.rect(Shot.wins[winSel].x, Shot.wins[winSel].y, Shot.wins[winSel].w, Shot.wins[winSel].h) : null)
        : Shot.sel

    function capture(text) {
        if (!target) return
        if (Shot.mode === "screen") return Shot.capture(null, text)
        // clamp to the screen
        const x = Math.max(0, target.x), y = Math.max(0, target.y)
        const r = Qt.rect(x, y, Math.min(width, target.x + target.width) - x, Math.min(height, target.y + target.height) - y)
        if (r.width >= 1 && r.height >= 1) Shot.capture(r, text)
    }
    function setSel(x, y, w, h) {
        w = Math.max(1, Math.min(w, width)); h = Math.max(1, Math.min(h, height))
        Shot.sel = Qt.rect(Math.max(0, Math.min(x, width - w)), Math.max(0, Math.min(y, height - h)), w, h)
    }

    // frozen screen
    Image {
        anchors.fill: parent
        source: win.open ? "file://" + Shot.dir + (Shot.pointer ? "/cursor.png" : "/plain.png") + "?" + Shot.stamp : ""
        cache: false
        smooth: true
    }

    // dim everything outside the target (four rectangles around the hole)
    Item {
        id: dim
        anchors.fill: parent
        readonly property var r: win.target ?? Qt.rect(0, 0, 0, 0)
        readonly property color c: Qt.rgba(0, 0, 0, Shot.mode === "screen" ? 0 : 0.5)
        Rectangle { color: dim.c; x: 0; y: 0; width: parent.width; height: dim.r.y }
        Rectangle { color: dim.c; x: 0; y: dim.r.y + dim.r.height; width: parent.width; height: parent.height - y }
        Rectangle { color: dim.c; x: 0; y: dim.r.y; width: dim.r.x; height: dim.r.height }
        Rectangle { color: dim.c; x: dim.r.x + dim.r.width; y: dim.r.y; width: parent.width - x; height: dim.r.height }
    }

    // window mode: outline every window, hover highlight
    Repeater {
        model: Shot.mode === "window" ? Shot.wins : []
        Rectangle {
            required property var modelData
            required property int index
            x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
            color: index === win.winHover && index !== win.winSel ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
            radius: 12
            border.width: index === win.winSel ? 3 : 1
            border.color: index === win.winSel ? Theme.mauve : Qt.rgba(1, 1, 1, 0.35)
        }
    }

    // ---------------- mouse
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Shot.mode !== "selection" ? Qt.PointingHandCursor
            : drag === "move" || (!drag && inside(mouseX, mouseY)) ? Qt.SizeAllCursor : Qt.CrossCursor
        property string drag: ""          // "" | new | move | handle edges like "tl", "r", "b"
        property point start
        property rect orig

        function inside(x, y) { const r = Shot.sel; return x >= r.x && x <= r.x + r.width && y >= r.y && y <= r.y + r.height }
        function windowAt(x, y) {
            // wins are newest-focus first; floating ones sit on top
            const hits = Shot.wins.map((w, i) => ({ w, i })).filter(o => x >= o.w.x && x < o.w.x + o.w.w && y >= o.w.y && y < o.w.y + o.w.h)
            const f = hits.find(o => o.w.floating) ?? hits[0]
            return f ? f.i : -1
        }

        onPositionChanged: e => {
            if (Shot.mode === "window") { win.winHover = windowAt(e.x, e.y); return }
            if (Shot.mode !== "selection" || !pressed) return
            const dx = e.x - start.x, dy = e.y - start.y, o = orig
            if (drag === "new") win.setSel(Math.min(start.x, e.x), Math.min(start.y, e.y), Math.abs(dx), Math.abs(dy))
            else if (drag === "move") win.setSel(o.x + dx, o.y + dy, o.width, o.height)
            else if (drag) {
                let x1 = o.x, y1 = o.y, x2 = o.x + o.width, y2 = o.y + o.height
                if (drag.includes("l")) x1 += dx
                if (drag.includes("r")) x2 += dx
                if (drag.includes("t")) y1 += dy
                if (drag.includes("b")) y2 += dy
                win.setSel(Math.min(x1, x2), Math.min(y1, y2), Math.abs(x2 - x1), Math.abs(y2 - y1))
            }
        }
        onPressed: e => {
            start = Qt.point(e.x, e.y); orig = Shot.sel
            if (Shot.mode === "selection") drag = inside(e.x, e.y) ? "move" : "new"
        }
        onReleased: drag = ""
        onClicked: e => {
            if (Shot.mode === "window") { const i = windowAt(e.x, e.y); if (i >= 0) win.winSel = i }
        }
        onDoubleClicked: win.capture()        // double-click: capture straight away
    }

    // ---------------- selection frame, handles, size
    Item {
        visible: Shot.mode === "selection" && win.target !== null
        x: Shot.sel.x; y: Shot.sel.y; width: Shot.sel.width; height: Shot.sel.height

        Rectangle { anchors.fill: parent; color: "transparent"; border.width: 2; border.color: "white"; opacity: 0.95 }

        Repeater {
            model: ["tl", "t", "tr", "r", "br", "b", "bl", "l"]
            Rectangle {
                required property string modelData
                readonly property real fx: modelData.includes("l") ? 0 : modelData.includes("r") ? 1 : 0.5
                readonly property real fy: modelData.includes("t") ? 0 : modelData.includes("b") ? 1 : 0.5
                readonly property bool corner: modelData.length === 2
                width: corner ? 16 : 12; height: width; radius: width / 2
                x: parent.width * fx - width / 2; y: parent.height * fy - height / 2
                color: "white"
                border.width: 2; border.color: Theme.mauve
                visible: corner || (parent.width > 60 && parent.height > 60)
                MouseArea {
                    anchors.fill: parent; anchors.margins: -8
                    cursorShape: ({ tl: Qt.SizeFDiagCursor, br: Qt.SizeFDiagCursor, tr: Qt.SizeBDiagCursor, bl: Qt.SizeBDiagCursor,
                                    t: Qt.SizeVerCursor, b: Qt.SizeVerCursor, l: Qt.SizeHorCursor, r: Qt.SizeHorCursor })[parent.modelData]
                    property point p0
                    property rect o
                    onPressed: e => { p0 = mapToItem(null, e.x, e.y); o = Shot.sel }
                    onPositionChanged: e => {
                        if (!pressed) return
                        const p = mapToItem(null, e.x, e.y), dx = p.x - p0.x, dy = p.y - p0.y, d = parent.modelData
                        let x1 = o.x, y1 = o.y, x2 = o.x + o.width, y2 = o.y + o.height
                        if (d.includes("l")) x1 += dx
                        if (d.includes("r")) x2 += dx
                        if (d.includes("t")) y1 += dy
                        if (d.includes("b")) y2 += dy
                        win.setSel(Math.min(x1, x2), Math.min(y1, y2), Math.abs(x2 - x1), Math.abs(y2 - y1))
                    }
                }
            }
        }

        // size readout, above the selection (inside it when there is no room)
        Rectangle {
            readonly property real s: Shot.mon?.scale ?? 1
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.y > 44 ? -height - 10 : 10
            width: sizeLbl.implicitWidth + 20; height: 26; radius: 13
            color: Qt.rgba(0, 0, 0, 0.7)
            Label { id: sizeLbl; anchors.centerIn: parent; color: "white"; font.pixelSize: Theme.fs(12); font.weight: Font.DemiBold
                    text: Math.round(Shot.sel.width * parent.s) + " × " + Math.round(Shot.sel.height * parent.s) }
        }
    }

    // ---------------- bottom panel
    Rectangle {
        id: panel
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.fs(40) }
        width: pRow.implicitWidth + Theme.fs(28); height: Theme.fs(84)
        radius: Theme.fs(28)
        color: Theme.alpha(Theme.base, 0.92)
        border.width: 1; border.color: Theme.border
        MouseArea { anchors.fill: parent }       // clicks on the panel don't touch the selection

        component ModeBtn: Rectangle {
            id: mb
            property string mode
            property string glyph
            property string label
            readonly property bool on: Shot.mode === mode
            width: Theme.fs(76); height: Theme.fs(60); radius: Theme.fs(16)
            color: on ? Theme.alpha(Theme.mauve, 0.22) : mbMa.containsMouse ? Theme.hover : "transparent"
            border.width: on ? 1 : 0; border.color: Theme.alpha(Theme.mauve, 0.6)
            Column {
                anchors.centerIn: parent; spacing: 4
                Ico { anchors.horizontalCenter: parent.horizontalCenter; text: mb.glyph; font.pixelSize: Theme.fs(22); color: mb.on ? Theme.mauve : Theme.text }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: mb.label; font.pixelSize: Theme.fs(11); color: mb.on ? Theme.mauve : Theme.muted }
            }
            MouseArea { id: mbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shot.mode = mb.mode }
        }

        RowLayout {
            id: pRow
            anchors.centerIn: parent
            spacing: Theme.fs(8)
            ModeBtn { mode: "selection"; glyph: "\u{f0a6d}"; label: "Selection" }
            ModeBtn { mode: "screen"; glyph: "\u{f0379}"; label: "Screen" }
            ModeBtn { mode: "window"; glyph: "\u{f05b2}"; label: "Window" }

            Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: Theme.fs(44); Layout.leftMargin: 6; Layout.rightMargin: 6; color: Theme.border }

            // capture: white ring like GNOME, gradient core on hover
            Rectangle {
                Layout.preferredWidth: Theme.fs(62); Layout.preferredHeight: Theme.fs(62)
                radius: width / 2
                color: "transparent"; border.width: 4; border.color: "white"
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width - 14; height: width; radius: width / 2
                    scale: capMa.pressed ? 0.9 : 1
                    Behavior on scale { NumberAnimation { duration: 80 } }
                    gradient: Gradient {
                        GradientStop { position: 0; color: capMa.containsMouse ? Theme.mauve : "white" }
                        GradientStop { position: 1; color: capMa.containsMouse ? Theme.sapphire : "#e6e6f0" }
                    }
                }
                MouseArea { id: capMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.capture() }
            }

            Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: Theme.fs(44); Layout.leftMargin: 6; Layout.rightMargin: 6; color: Theme.border }

            // copy the text in the area instead of an image (tesseract)
            Rectangle {
                Layout.preferredWidth: Theme.fs(48); Layout.preferredHeight: Theme.fs(48); radius: width / 2
                color: txMa.containsMouse ? Theme.alpha(Theme.sapphire, 0.22) : "transparent"
                border.width: 1; border.color: txMa.containsMouse ? Theme.alpha(Theme.sapphire, 0.6) : Theme.border
                Ico { anchors.centerIn: parent; text: "\u{f0284}"; font.pixelSize: Theme.fs(20); color: txMa.containsMouse ? Theme.sapphire : Theme.muted }
                MouseArea { id: txMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.capture(true) }
            }
            // show pointer
            Rectangle {
                Layout.preferredWidth: Theme.fs(48); Layout.preferredHeight: Theme.fs(48); radius: width / 2
                color: Shot.pointer ? Theme.alpha(Theme.mauve, 0.22) : ptMa.containsMouse ? Theme.hover : "transparent"
                border.width: 1; border.color: Shot.pointer ? Theme.alpha(Theme.mauve, 0.6) : Theme.border
                Ico { anchors.centerIn: parent; text: Shot.pointer ? "\u{f01c0}" : "\u{f01bf}"; font.pixelSize: Theme.fs(20); color: Shot.pointer ? Theme.mauve : Theme.muted }
                MouseArea { id: ptMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shot.pointer = !Shot.pointer }
            }
        }

        // close, top-right corner like GNOME
        Rectangle {
            anchors { right: parent.right; top: parent.top; margins: -10 }
            width: Theme.fs(30); height: width; radius: width / 2
            color: clMa.containsMouse ? Theme.red : Theme.surface
            border.width: 1; border.color: Theme.border
            Ico { anchors.centerIn: parent; text: Theme.icon.close; font.pixelSize: Theme.fs(14); color: clMa.containsMouse ? Theme.base : Theme.text }
            MouseArea { id: clMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Sys.panel = "" }
        }
    }

    // hint above the panel
    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: panel.top; bottomMargin: 12 }
        width: hint.implicitWidth + 24; height: 28; radius: 14
        color: Qt.rgba(0, 0, 0, 0.6)
        Label {
            id: hint; anchors.centerIn: parent; color: "white"; font.pixelSize: Theme.fs(11)
            text: Shot.mode === "selection" ? "Drag to select · drag inside to move · Enter to capture · T copies text"
                : Shot.mode === "window" ? "Click a window · Enter to capture · T copies text" : "Enter to capture the whole screen · T copies text"
        }
    }

    // ---------------- keyboard
    Item {
        id: keys
        focus: true
        Keys.onPressed: e => {
            const step = e.modifiers & Qt.ShiftModifier ? 10 : 1, r = Shot.sel
            const k = e.key
            if (k === Qt.Key_Escape) Sys.panel = ""
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) win.capture()
            else if (k === Qt.Key_S) Shot.mode = "selection"
            else if (k === Qt.Key_C) Shot.mode = "screen"
            else if (k === Qt.Key_W) Shot.mode = "window"
            else if (k === Qt.Key_P) Shot.pointer = !Shot.pointer
            else if (k === Qt.Key_T) win.capture(true)
            else if (Shot.mode === "window" && (k === Qt.Key_Tab || k === Qt.Key_Right || k === Qt.Key_Down))
                win.winSel = (win.winSel + 1) % Math.max(1, Shot.wins.length)
            else if (Shot.mode === "window" && (k === Qt.Key_Left || k === Qt.Key_Up))
                win.winSel = (win.winSel + Shot.wins.length - 1) % Math.max(1, Shot.wins.length)
            else if (Shot.mode === "selection" && [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(k)) {
                const dx = k === Qt.Key_Left ? -step : k === Qt.Key_Right ? step : 0
                const dy = k === Qt.Key_Up ? -step : k === Qt.Key_Down ? step : 0
                if (e.modifiers & Qt.ControlModifier) win.setSel(r.x, r.y, r.width + dx, r.height + dy)
                else win.setSel(r.x + dx, r.y + dy, r.width, r.height)
            }
            e.accepted = true
        }
    }
}

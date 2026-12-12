import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Wi-Fi dropdown (NetworkManager via nmcli): nearby networks by signal, saved ones marked,
// click to connect (password asked inline for new secured networks), disconnect / forget on hover.
MenuPanel {
    id: wm
    icon: Theme.icon.wifi
    title: "Wi-Fi"
    subtitle: !Sys.s.wifi ? "Off" : Sys.s.ssid ? "Connected to " + Sys.s.ssid : "Not connected"
    actionIcon: "\u{f0450}"
    actionBusy: scan.running
    settingsPage: "wifi"
    onAction: rescan()

    property var nets: []          // [{ ssid, signal, secure, freq, active, saved }]
    property var saved: ({})
    property string asking: ""     // ssid waiting for a password
    property string busy: ""       // ssid being connected
    property string error: ""

    function rescan() { scan.command = ["sh", "-c", "nmcli -t -f NAME,TYPE con show; echo ---; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY,FREQ dev wifi list --rescan yes"]; scan.running = true }
    Component.onCompleted: { scan.command = ["sh", "-c", "nmcli -t -f NAME,TYPE con show; echo ---; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY,FREQ dev wifi list --rescan auto"]; scan.running = true }
    Timer { interval: 8000; repeat: true; running: wm.visible && Sys.s.wifi; onTriggered: if (!scan.running) wm.rescan() }

    // nmcli -t escapes ":" inside fields as "\:"
    function fields(l) { return l.replace(/\\:/g, "\u0001").split(":").map(f => f.replace(/\u0001/g, ":")) }
    Process {
        id: scan
        stdout: StdioCollector {
            onStreamFinished: {
                const [cons, list] = text.split("---\n")
                const saved = {}
                for (const l of (cons || "").split("\n")) { const f = wm.fields(l); if (f[1] === "802-11-wireless") saved[f[0]] = true }
                const best = {}
                for (const l of (list || "").split("\n")) {
                    const f = wm.fields(l)
                    if (f.length < 5 || !f[1]) continue
                    const n = { ssid: f[1], signal: parseInt(f[2]) || 0, secure: f[3] !== "" && f[3] !== "--", freq: f[4], active: f[0] === "*", saved: !!saved[f[1]] }
                    const o = best[n.ssid]
                    if (!o || n.active || (!o.active && n.signal > o.signal)) best[n.ssid] = n
                }
                wm.saved = saved
                wm.nets = Object.values(best).sort((a, b) => b.active - a.active || b.saved - a.saved || b.signal - a.signal).slice(0, 7)
            }
        }
    }

    Process {
        id: act
        property string ssid
        stderr: StdioCollector { id: actErr }
        onExited: code => {
            wm.busy = ""
            if (code !== 0) wm.error = (actErr.text.trim().split("\n").pop() || "Could not connect").replace(/^Error: /, "")
            wm.rescan()
        }
    }
    function run(ssid, cmd) { error = ""; busy = ssid; act.ssid = ssid; act.command = cmd; act.running = true }

    function connect(n) {
        if (n.active) return
        if (n.saved) run(n.ssid, ["nmcli", "con", "up", "id", n.ssid])
        else if (!n.secure) run(n.ssid, ["nmcli", "dev", "wifi", "connect", n.ssid])
        else { asking = n.ssid; error = ""; pw.text = ""; pw.forceActiveFocus() }
    }
    function strength(s) { return s >= 75 ? "\u{f0928}" : s >= 50 ? "\u{f0925}" : s >= 25 ? "\u{f0922}" : "\u{f091f}" }

    MenuItem {
        visible: !Sys.s.wifi
        icon: Theme.icon.wifiOff; title: "Wi-Fi is off"; subtitle: "Turn it on to see networks"
        onClicked: Quickshell.execDetached(["nmcli", "radio", "wifi", "on"])
    }

    Repeater {
        model: Sys.s.wifi ? wm.nets : []
        ColumnLayout {
            required property var modelData
            Layout.fillWidth: true
            spacing: 4
            MenuItem {
                id: row
                icon: wm.strength(modelData.signal)
                title: modelData.ssid
                subtitle: modelData.active ? "Connected" : wm.busy === modelData.ssid ? "Connecting…"
                        : [modelData.saved ? "Saved" : "", modelData.freq.startsWith("5") || modelData.freq.startsWith("6") ? "5 GHz" : "2.4 GHz"].filter(s => s).join(" · ")
                trailing: (modelData.secure ? "\u{f033e} " : "") + modelData.signal + "%"
                checked: modelData.active
                onClicked: wm.connect(modelData)
                // disconnect (current) / forget (saved), on hover
                Rectangle {
                    visible: (modelData.active || modelData.saved) && row.hovered
                    width: Theme.fs(28); height: width; radius: width / 2
                    color: fgMa.containsMouse ? Theme.alpha(Theme.red, 0.2) : "transparent"
                    Ico { anchors.centerIn: parent; text: modelData.active ? "\u{f0338}" : "\u{f09e7}"; color: fgMa.containsMouse ? Theme.red : Theme.muted; font.pixelSize: Theme.fs(15) }
                    MouseArea {
                        id: fgMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: row.tailHover = true; onExited: row.tailHover = false
                        onClicked: wm.run(modelData.ssid, modelData.active ? ["nmcli", "con", "down", "id", modelData.ssid] : ["nmcli", "con", "delete", "id", modelData.ssid])
                    }
                }
            }
            // inline password prompt
            RowLayout {
                visible: wm.asking === modelData.ssid
                Layout.fillWidth: true
                Layout.leftMargin: 8; Layout.rightMargin: 4
                spacing: 6
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: Theme.fs(36); radius: height / 2
                    color: Theme.subtle; border.width: 1; border.color: pw.activeFocus ? Theme.mauve : Theme.border
                    TextInput {
                        id: pw
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: showPw.on ? TextInput.Normal : TextInput.Password
                        color: Theme.text; font.family: Theme.ui; font.pixelSize: Theme.fs(13); clip: true
                        Label { visible: !pw.text; text: "Password"; color: Theme.faint; anchors.verticalCenter: parent.verticalCenter }
                        Keys.onReturnPressed: go.clicked()
                        Keys.onEscapePressed: wm.asking = ""
                    }
                }
                Rectangle {
                    id: showPw
                    property bool on: false
                    implicitWidth: Theme.fs(36); implicitHeight: implicitWidth; radius: width / 2
                    color: on ? Theme.alpha(Theme.mauve, 0.2) : "transparent"; border.width: 1; border.color: Theme.border
                    Ico { anchors.centerIn: parent; text: showPw.on ? "\u{f06d0}" : "\u{f06d1}"; color: Theme.muted; font.pixelSize: Theme.fs(15) }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: showPw.on = !showPw.on }
                }
                Rectangle {
                    id: go
                    signal clicked()
                    onClicked: if (pw.text) { wm.run(wm.asking, ["nmcli", "dev", "wifi", "connect", wm.asking, "password", pw.text]); wm.asking = "" }
                    implicitWidth: goLbl.implicitWidth + 28; implicitHeight: Theme.fs(36); radius: height / 2
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    Label { id: goLbl; anchors.centerIn: parent; text: "Connect"; color: Theme.base; font.weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: go.clicked() }
                }
            }
        }
    }

    Label { visible: wm.error !== ""; text: wm.error; color: Theme.red; font.pixelSize: Theme.fs(11); wrapMode: Text.Wrap; Layout.fillWidth: true; Layout.leftMargin: 10 }
    Label { visible: Sys.s.wifi && wm.nets.length === 0; text: scan.running ? "Searching…" : "No networks found"; color: Theme.faint; Layout.leftMargin: 10 }
}

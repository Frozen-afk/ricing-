import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// Now playing, wide layout: art (with a blurred glow taken from it) on the left; title, source,
// level visualizer, seek bar and controls on the right. Hidden when nothing is playing.
Card {
    id: card
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool has: player !== null
    visible: has
    implicitHeight: row.implicitHeight + Theme.pad * 2
    clip: true

    function fmt(sec) {
        sec = Math.max(0, Math.floor(sec))
        return Math.floor(sec / 60) + ":" + String(sec % 60).padStart(2, "0")
    }

    // live output level of the default speaker, as a short history
    property var levels: Array(32).fill(0)
    PwNodePeakMonitor {
        id: peak
        node: Pipewire.defaultAudioSink
        enabled: card.visible && (card.player?.isPlaying ?? false)
    }
    Timer {
        interval: 60; repeat: true
        running: peak.enabled
        onTriggered: card.levels = [...card.levels.slice(1), Math.min(1, peak.peak * 1.6)]
        onRunningChanged: if (!running) card.levels = Array(32).fill(0)
    }
    Timer {
        running: card.player?.isPlaying ?? false
        interval: 1000; repeat: true
        onTriggered: card.player.positionChanged()
    }

    // soft glow from the art across the whole card
    Image { id: glowSrc; anchors.fill: parent; source: art.source; visible: false; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64) }
    MultiEffect {
        anchors.fill: parent
        source: glowSrc
        visible: art.status === Image.Ready
        blurEnabled: true; blur: 1.0; blurMax: 64; opacity: 0.16; saturation: 0.4
    }

    RowLayout {
        id: row
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.pad }
        spacing: Theme.fs(16)

        Item {
            implicitWidth: Theme.fs(116); implicitHeight: implicitWidth
            Rectangle {
                anchors.fill: parent; radius: Theme.radiusCard
                gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                Ico { anchors.centerIn: parent; visible: art.status !== Image.Ready; text: Theme.icon.music; font.pixelSize: Theme.fs(40); color: Theme.base }
            }
            ClippingRectangle {
                anchors.fill: parent; radius: Theme.radiusCard; color: "transparent"
                Image { id: art; anchors.fill: parent; source: card.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(240, 240) }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.fs(4)
            RowLayout {
                Layout.fillWidth: true
                Label { text: "Now playing"; color: Theme.mauve; font.pixelSize: Theme.fs(11); font.weight: Font.DemiBold; Layout.fillWidth: true }
                Label { text: card.player?.identity ?? ""; color: Theme.faint; font.pixelSize: Theme.fs(11) }
            }
            Label { Layout.fillWidth: true; text: card.player?.trackTitle || "Unknown title"; font.pixelSize: Theme.fs(16); font.weight: Font.DemiBold }
            Label { Layout.fillWidth: true; text: card.player?.trackArtist || "Unknown artist"; color: Theme.muted }

            Row {
                Layout.topMargin: 4
                Layout.preferredHeight: Theme.fs(22)
                spacing: 3
                Repeater {
                    model: card.levels
                    Rectangle {
                        required property real modelData
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3; radius: 1.5
                        height: 2 + Theme.fs(20) * modelData
                        Behavior on height { NumberAnimation { duration: 60 } }
                        gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.fs(8)
                Label { text: card.fmt(card.player?.position ?? 0); font.pixelSize: Theme.fs(11); color: Theme.muted }
                Rectangle {
                    Layout.fillWidth: true; height: 4; radius: 2; color: Theme.hover
                    Rectangle {
                        height: parent.height; radius: 2
                        width: parent.width * (card.has && card.player.length > 0 ? Math.min(1, card.player.position / card.player.length) : 0)
                        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    }
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -6
                        enabled: card.has && card.player.canSeek
                        cursorShape: Qt.PointingHandCursor
                        onClicked: e => card.player.position = card.player.length * Math.max(0, Math.min(1, e.x / width))
                    }
                }
                Label { text: card.fmt(card.player?.length ?? 0); font.pixelSize: Theme.fs(11); color: Theme.muted }
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.fs(16)
                component Btn: Ico {
                    property bool active: false
                    signal clicked()
                    font.pixelSize: Theme.fs(18)
                    color: active ? Theme.mauve : Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
                }
                Btn { text: Theme.icon.shuffle; active: card.player?.shuffle ?? false
                      onClicked: if (card.player?.shuffleSupported) card.player.shuffle = !card.player.shuffle }
                Btn { text: Theme.icon.prev; onClicked: card.player?.previous() }
                Rectangle {
                    width: Theme.fs(40); height: width; radius: width / 2
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                    Ico { anchors.centerIn: parent; color: Theme.base; font.pixelSize: Theme.fs(20); text: card.player?.isPlaying ? Theme.icon.pause : Theme.icon.play }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.player?.togglePlaying() }
                }
                Btn { text: Theme.icon.next; onClicked: card.player?.next() }
                Btn { text: Theme.icon.repeat; active: card.has && card.player.loopState !== MprisLoopState.None
                      onClicked: if (card.player?.loopSupported) card.player.loopState = card.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : MprisLoopState.None }
            }
        }
    }
}

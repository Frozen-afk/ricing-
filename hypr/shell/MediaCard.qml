import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// Now playing: art with glow, title/artist/source, seek bar, controls, level visualizer.
Card {
    id: card
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool has: player !== null

    function fmt(sec) {
        sec = Math.max(0, Math.floor(sec))
        return String(Math.floor(sec / 60)).padStart(2, "0") + ":" + String(sec % 60).padStart(2, "0")
    }

    // Live output level of the default speaker, kept as a short history = mirrored bars.
    property var levels: Array(28).fill(0)
    PwNodePeakMonitor {
        id: peak
        node: Pipewire.defaultAudioSink
        enabled: card.visible && (card.player?.isPlaying ?? false)
    }
    Timer {
        interval: 60; repeat: true
        running: peak.enabled
        onTriggered: card.levels = [...card.levels.slice(1), Math.min(1, peak.peak * 1.6)]
        onRunningChanged: if (!running) card.levels = Array(28).fill(0)
    }
    Timer {
        running: card.player?.isPlaying ?? false
        interval: 1000; repeat: true
        onTriggered: card.player.positionChanged()
    }

    ColumnLayout {
        anchors { fill: parent; margins: Theme.pad }
        spacing: 10

        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 110; Layout.preferredHeight: 110

            // blurred glow behind the art, colours taken from the art itself
            Image {
                id: glowSrc
                anchors.fill: parent; anchors.margins: -10
                source: art.source; visible: false; fillMode: Image.PreserveAspectCrop
            }
            MultiEffect {
                anchors.fill: glowSrc
                source: glowSrc
                visible: card.has && art.status === Image.Ready
                blurEnabled: true; blur: 1.0; blurMax: 48; opacity: 0.6; saturation: 0.3
            }
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusCard
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.mauve }
                    GradientStop { position: 1; color: Theme.sapphire }
                }
            }
            ClippingRectangle {
                anchors.fill: parent
                radius: Theme.radiusCard
                color: "transparent"
                Image {
                    id: art
                    anchors.fill: parent
                    source: card.player?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(220, 220)
                }
                Ico {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: Theme.icon.music; font.pixelSize: Theme.fs(40); color: Theme.base
                }
            }
        }

        Column {
            Layout.fillWidth: true
            spacing: 2
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Theme.fs(14); font.weight: Font.DemiBold
                    text: card.has ? (card.player.trackTitle || "Unknown title") : "Nothing playing" }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.muted
                    text: card.has ? (card.player.trackArtist || "Unknown artist") : "Start music in any player" }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.faint; font.pixelSize: Theme.fs(11)
                    text: card.has ? card.player.identity : ""; visible: text !== "" }
        }

        // mirrored level bars
        Row {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: 30
            spacing: 3
            Repeater {
                model: card.levels
                Rectangle {
                    required property real modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 4; radius: 2
                    height: 3 + 27 * modelData
                    Behavior on height { NumberAnimation { duration: 60 } }
                    gradient: Gradient { GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                }
            }
        }

        // seek bar
        Column {
            Layout.fillWidth: true
            spacing: 4
            Rectangle {
                width: parent.width; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.08)
                Rectangle {
                    height: parent.height; radius: 2
                    width: parent.width * (card.has && card.player.length > 0 ? Math.min(1, card.player.position / card.player.length) : 0)
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -6
                    enabled: card.has && card.player.canSeek
                    onClicked: e => card.player.position = card.player.length * Math.max(0, Math.min(1, e.x / width))
                }
            }
            Item {
                width: parent.width; height: 14
                Label { text: card.fmt(card.player?.position ?? 0); font.pixelSize: Theme.fs(11); color: Theme.muted }
                Label { anchors.right: parent.right; text: card.fmt(card.player?.length ?? 0); font.pixelSize: Theme.fs(11); color: Theme.muted }
            }
        }

        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14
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
                width: 40; height: 40; radius: 20
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.sapphire } }
                Ico { anchors.centerIn: parent; color: Theme.base; font.pixelSize: Theme.fs(20)
                      text: card.player?.isPlaying ? Theme.icon.pause : Theme.icon.play }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.player?.togglePlaying() }
            }
            Btn { text: Theme.icon.next; onClicked: card.player?.next() }
            Btn { text: Theme.icon.repeat; active: card.has && card.player.loopState !== MprisLoopState.None
                  onClicked: if (card.player?.loopSupported) card.player.loopState = card.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : MprisLoopState.None }
        }
    }
}

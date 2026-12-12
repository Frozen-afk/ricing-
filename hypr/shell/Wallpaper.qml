import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "wallpaper"
    color: Theme.base

    // two images: the new wallpaper loads in the hidden one, then fades in over the old (scheme switch)
    id: wall
    property bool useA: true
    readonly property string want: Theme.wallpaper
    onWantChanged: (useA ? b : a).source = "file://" + want
    Component.onCompleted: a.source = "file://" + want
    Image { id: a; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true
            opacity: wall.useA ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
            onStatusChanged: if (status === Image.Ready && !wall.useA) wall.useA = true }
    Image { id: b; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true
            opacity: wall.useA ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
            onStatusChanged: if (status === Image.Ready && wall.useA) wall.useA = false }
}

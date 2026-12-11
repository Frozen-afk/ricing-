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

    Image {
        anchors.fill: parent
        source: Quickshell.shellDir + "/../wallpapers/night.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
    }
}

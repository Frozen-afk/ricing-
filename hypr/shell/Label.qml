import QtQuick

Text {
    color: Theme.text
    font.family: Theme.ui
    font.weight: Theme.uiWeight
    font.pixelSize: Theme.fs(13)
    font.features: { "tnum": 1 }
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
}

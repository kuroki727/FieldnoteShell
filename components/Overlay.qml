import QtQuick
import Quickshell
import Quickshell.Wayland
import "../themes"

PanelWindow {
    id: window
    default property alias panelContent: paper.data
    property bool keyboard: true
    property real surfaceOpacity: 1
    property real surfaceRadius: Theme.radius
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "fieldnote-panel"
    WlrLayershell.keyboardFocus: keyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: 54
    color: "transparent"

    Rectangle {
        id: paper
        anchors.fill: parent
        radius: window.surfaceRadius
        color: Theme.surface
        opacity: window.surfaceOpacity
        border.width: Theme.stroke
        border.color: Theme.border
    }
}

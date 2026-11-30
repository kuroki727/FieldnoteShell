import QtQuick
import Quickshell
import Quickshell.Wayland
import "../themes"

PanelWindow {
    id: window
    default property alias panelContent: paper.data
    property bool keyboard: true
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
        radius: Theme.radius
        color: Theme.surface
        border.color: Theme.border
    }
}

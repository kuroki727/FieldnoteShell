import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../components" as C
import "../../services" as Services
import "../../themes"

PanelWindow {
    color: "transparent"
    anchors.bottom: true
    margins.bottom: 52
    implicitWidth: 260
    implicitHeight: 62
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "fieldnote-osd"
    mask: Region {}
    Rectangle {
        anchors.fill: parent
        color: Theme.surface
        radius: Theme.radius
        border.color: Theme.border
        ColumnLayout {
            anchors { fill: parent; margins: Theme.inset }
            RowLayout {
                Layout.fillWidth: true
                C.Label { Layout.fillWidth: true; text: Services.System.osd }
                C.Label {
                    visible: Services.System.osdValue >= 0
                    text: Math.round(Services.System.osdValue * 100) + "%"
                    font.family: Theme.mono
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Theme.border
                visible: Services.System.osdValue >= 0
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, Services.System.osdValue))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.progress
                }
            }
        }
    }
}

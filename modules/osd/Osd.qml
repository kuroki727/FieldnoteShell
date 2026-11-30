import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../components" as C
import "../../services"
import "../../themes"

PanelWindow {
    color: "transparent"
    anchors.bottom: true
    margins.bottom: 52
    implicitWidth: 260
    implicitHeight: 62
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "fieldnote-osd"
    mask: Region {}
    Rectangle {
        anchors.fill: parent
        color: Theme.surface
        radius: Theme.radius
        border.color: Theme.border
        ColumnLayout {
            anchors { fill: parent; margins: 12 }
            C.Label {
                Layout.fillWidth: true
                text: System.osd + (System.osdValue >= 0 ? "  " + Math.round(System.osdValue * 100) + "%" : "")
                font.family: Theme.mono
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Theme.border
                visible: System.osdValue >= 0
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, System.osdValue))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.moss
                }
            }
        }
    }
}

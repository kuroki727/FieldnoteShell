import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../components" as C
import "../../services" as Services
import "../../themes"

PanelWindow {
    id: osd
    property string label: ""
    property real level: -1
    property bool mapped: false
    visible: mapped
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

    function update() {
        const name = Services.System.osd;
        if (name) {
            label = name;
            level = Services.System.osdValue;
            mapped = true;
        }
        fade.to = name ? 1 : 0;
        fade.restart();
    }

    Connections {
        target: Services.System
        function onOsdChanged() { osd.update(); }
        function onOsdValueChanged() {
            if (Services.System.osd) osd.level = Services.System.osdValue;
        }
    }

    Rectangle {
        id: paper
        anchors.fill: parent
        opacity: 0
        color: Theme.surface
        radius: Theme.radius
        border.color: Theme.border
        NumberAnimation {
            id: fade
            target: paper
            property: "opacity"
            duration: Theme.reducedMotion ? 0 : 160
            easing.type: Easing.OutCubic
            onFinished: if (!Services.System.osd) osd.mapped = false
        }
        ColumnLayout {
            anchors { fill: parent; margins: 12 }
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                C.Symbol {
                    name: osd.label === "Brightness" ? "display-brightness-symbolic"
                        : osd.label.startsWith("Microphone") ? "audio-input-microphone-symbolic"
                        : osd.level < 0 ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                    tint: Theme.moss
                }
                C.Label { Layout.fillWidth: true; text: osd.label }
                C.Label {
                    visible: osd.level >= 0
                    text: Math.round(osd.level * 100) + "%"
                    font.weight: Theme.headingWeight
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Theme.border
                visible: osd.level >= 0
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, osd.level))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.progress
                    Behavior on width { enabled: !Theme.reducedMotion; NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}

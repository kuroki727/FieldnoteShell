import QtQuick
import QtQuick.Layouts
import "../../components" as C
import "../../themes"

C.Overlay {
    id: window
    required property var bus
    keyboard: false
    anchors.right: true
    margins.right: 12
    implicitWidth: Math.min(380, screen?.width ?? 380)
    implicitHeight: cards.implicitHeight + 16
    ColumnLayout {
        id: cards
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: Theme.gap
        Repeater {
            model: window.bus.toasts
            Note {
                required property var modelData
                Layout.fillWidth: true
                entry: modelData
                onDismiss: {
                    if (entry.ref) entry.ref.dismiss();
                }
            }
        }
    }
}

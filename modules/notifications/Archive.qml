import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.ManagedPopup {
    id: window
    required property var bus
    implicitWidth: Math.min(425, screen?.width ?? 425)
    implicitHeight: Math.min(530, (screen?.height ?? 700) - 70)
    anchors.right: anchorX < 0
    margins.right: 12

    ColumnLayout {
        anchors { fill: parent; margins: 13 }
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: window.closePopup()
        RowLayout {
            Layout.fillWidth: true
            C.Label { Layout.fillWidth: true; text: "Notifications"; font.family: Theme.prose; font.pixelSize: Theme.headingSize }
            C.Action { text: "Clear"; enabled: window.bus.history.length > 0; onClicked: window.bus.clear() }
            C.Action { text: "×"; Accessible.name: "Close"; onClicked: window.closePopup() }
        }
        C.Action {
            text: Services.State.dnd ? qsTr("Do Not Disturb · On") : qsTr("Do Not Disturb · Off")
            selected: Services.State.dnd
            onClicked: Services.State.dnd = !Services.State.dnd
        }
        C.Label { text: window.bus.available ? "No notifications" : "Another service owns desktop notifications"; visible: !window.bus.history.length; color: Theme.secondary }
        ListView {
            id: archive
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Theme.gap
            model: [...window.bus.history].sort((a, b) => a.application.localeCompare(b.application))
            delegate: ColumnLayout {
                required property int index
                required property var modelData
                width: archive.width
                C.Label {
                    text: parent.modelData.application
                    visible: parent.index === 0 || archive.model[parent.index - 1].application !== text
                    color: Theme.secondary
                }
                Note {
                    Layout.fillWidth: true
                    entry: parent.modelData
                    onDismiss: window.bus.dismiss(entry)
                }
            }
        }
    }
}

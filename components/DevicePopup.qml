import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

ManagedPopup {
    id: popup
    default property alias body: content.data
    property int preferredWidth: 350
    anchors.right: anchorX < 0
    margins.right: Theme.gap
    implicitWidth: Math.min(preferredWidth, (screen?.width ?? preferredWidth + 16) - 16)
    implicitHeight: Math.min(content.implicitHeight + Theme.inset * 2, (screen?.height ?? 768) - 80)

    ScrollView {
        anchors { fill: parent; margins: Theme.inset }
        contentWidth: availableWidth
        clip: true
        focus: true
        Keys.onEscapePressed: popup.closePopup()
        Keys.onPressed: event => popup.activity()
        Component.onCompleted: forceActiveFocus()

        ColumnLayout {
            id: content
            width: parent.width
            spacing: Theme.gap
        }
    }
}

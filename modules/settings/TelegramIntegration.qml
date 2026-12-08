pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components" as C
import "../../themes"

ColumnLayout {
    id: integration

    required property bool available
    required property bool busy
    required property bool selected
    required property bool wallpaperSelected
    property string unavailableReason: ""
    readonly property bool expanded: available && selected

    signal toggleRequested(bool enabled)
    signal wallpaperToggleRequested(bool enabled)
    signal copyRequested()

    spacing: 0

    C.Action {
        objectName: "telegramToggle"
        selected: integration.selected
        enabled: integration.available && !integration.busy
        text: !integration.available ? qsTr("Telegram Desktop · Unavailable")
            : selected ? qsTr("Telegram Desktop · On") : qsTr("Telegram Desktop · Off")
        Accessible.name: qsTr("Sync Telegram Desktop theme")
        ToolTip.text: integration.unavailableReason || qsTr("Telegram Desktop is unavailable")
        ToolTip.visible: hovered && !integration.available
        onClicked: integration.toggleRequested(!selected)
    }

    Item {
        id: details
        objectName: "telegramDetails"

        property real progress: integration.expanded ? 1 : 0
        Layout.fillWidth: true
        implicitHeight: progress * (actions.implicitHeight + actions.anchors.topMargin)
        clip: true

        Behavior on progress {
            enabled: !Theme.reducedMotion
            NumberAnimation { duration: 200; easing.type: Easing.InOutCubic }
        }

        Flow {
            id: actions
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Theme.inset
            anchors.topMargin: spacing
            spacing: 5
            opacity: details.progress
            visible: opacity > 0
            enabled: integration.expanded && !integration.busy

            C.Action {
                objectName: "telegramWallpaperToggle"
                selected: integration.wallpaperSelected
                text: selected ? qsTr("Sync chat wallpaper · On") : qsTr("Sync chat wallpaper · Off")
                onClicked: integration.wallpaperToggleRequested(!selected)
            }

            C.Action {
                objectName: "telegramCopyPath"
                text: qsTr("Copy Telegram theme path")
                onClicked: integration.copyRequested()
            }
        }
    }
}

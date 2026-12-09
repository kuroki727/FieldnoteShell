import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../components" as C
import "../../themes"

C.Action {
    id: row
    required property string title
    property url iconSource
    property bool symbolic: false
    property bool available: true
    readonly property string stateLabel: available ? (selected ? qsTr("On") : qsTr("Off")) : qsTr("Unavailable")
    Layout.fillWidth: true
    implicitHeight: 34
    padding: 8
    text: title
    Accessible.name: title + " · " + stateLabel

    contentItem: RowLayout {
        spacing: 8
        opacity: row.available ? 1 : Theme.disabledOpacity
        Image {
            Layout.preferredWidth: Theme.iconSize
            Layout.preferredHeight: Theme.iconSize
            source: row.iconSource
            sourceSize: Qt.size(Theme.iconSize, Theme.iconSize)
            fillMode: Image.PreserveAspectFit
            layer.enabled: row.symbolic && GraphicsInfo.api !== GraphicsInfo.Software
            layer.effect: MultiEffect {
                brightness: 0.85
                colorization: 1
                colorizationColor: row.selected ? Theme.moss : Theme.secondary
            }
        }
        C.Label { Layout.fillWidth: true; text: row.title }
        Rectangle {
            implicitWidth: Math.max(40, status.implicitWidth + 16)
            implicitHeight: 22
            radius: Theme.radius
            color: row.selected && row.available ? Theme.activeSurface : Theme.ground
            border.color: row.selected && row.available ? Theme.moss : Theme.panelBorder
            C.Label {
                id: status
                anchors.centerIn: parent
                text: row.stateLabel
                color: row.selected && row.available ? Theme.selectionForeground : Qt.tint(Theme.secondary, Qt.alpha(Theme.ink, 0.25))
                font.pixelSize: Theme.secondarySize
            }
        }
    }

    background: Rectangle {
        radius: Theme.radius
        color: row.down ? Theme.pressedSurface : row.hovered ? Theme.hoverSurface : "transparent"
        border.width: row.visualFocus ? Theme.stroke : 0
        border.color: Theme.moss
        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: Theme.duration; easing.type: Theme.enterEasing } }
    }
}

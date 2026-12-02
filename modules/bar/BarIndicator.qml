import QtQuick
import Quickshell
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.Action {
    id: indicator
    required property string glyph
    required property string description
    property color tint: Theme.ink
    implicitHeight: 26
    leftPadding: 7
    rightPadding: 7
    Accessible.name: description
    property bool tooltipReady: false
    readonly property bool tooltipHovered: hovered && visible && Services.State.view === ""
    onTooltipHoveredChanged: if (!tooltipHovered) tooltipReady = false

    Timer {
        interval: 500
        running: indicator.tooltipHovered
        onTriggered: indicator.tooltipReady = true
    }
    Loader {
        active: indicator.tooltipReady
        sourceComponent: PopupWindow {
            anchor.item: indicator
            anchor.edges: Edges.Bottom
            anchor.gravity: Edges.Bottom
            anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.FlipY
            visible: true
            color: "transparent"
            implicitWidth: tip.implicitWidth + Theme.inset
            implicitHeight: tip.implicitHeight + Theme.gap
            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: Theme.surface
                border.width: Theme.stroke
                border.color: Theme.border
                C.Label {
                    id: tip
                    anchors.centerIn: parent
                    text: indicator.description
                    font.pixelSize: Theme.secondarySize
                }
            }
        }
    }
    contentItem: Item {
        implicitWidth: metrics.implicitWidth
        implicitHeight: metrics.implicitHeight
        Row {
            id: metrics
            anchors.centerIn: parent
            spacing: 5
            C.Symbol { name: indicator.glyph; tint: indicator.tint }
            C.Label {
                visible: text !== ""
                text: indicator.text
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.mono
                font.pixelSize: Theme.barSize
            }
        }
    }
}

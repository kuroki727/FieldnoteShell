import QtQuick
import QtQuick.Controls
import "../themes"

Button {
    id: control
    property bool selected: false
    flat: true
    font.family: Theme.prose
    font.pixelSize: Theme.buttonSize
    font.weight: Theme.mediumWeight
    hoverEnabled: true
    leftPadding: 9
    rightPadding: 9
    topPadding: 4
    bottomPadding: 4
    implicitHeight: 28
    contentItem: Label {
        text: control.text
        font: control.font
        color: control.selected ? Theme.moss : Theme.ink
        opacity: control.enabled ? 1 : Theme.disabledOpacity
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: Theme.radius
        border.width: control.visualFocus || control.selected ? Theme.stroke : 0
        border.color: Theme.moss
        color: control.down ? Theme.pressedSurface : control.hovered || control.selected ? Theme.hoverSurface : "transparent"
        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: Theme.duration; easing.type: Theme.enterEasing } }
    }
}

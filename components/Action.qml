import QtQuick
import QtQuick.Controls
import "../themes"

Button {
    id: control
    property bool selected: false
    flat: true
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
        opacity: control.enabled ? 1 : 0.45
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: Theme.radius
        border.width: control.visualFocus || control.selected ? 1 : 0
        border.color: Theme.moss
        color: control.down ? Theme.border : control.hovered || control.selected ? Theme.raised : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.duration } }
    }
}

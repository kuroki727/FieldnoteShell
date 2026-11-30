import QtQuick
import QtQuick.Controls
import "../themes"

Slider {
    id: slider
    implicitHeight: 24
    background: Rectangle {
        x: slider.leftPadding
        y: slider.topPadding + (slider.availableHeight - height) / 2
        width: slider.availableWidth
        height: 4
        radius: 2
        color: Theme.border
        Rectangle {
            width: slider.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: Theme.moss
        }
    }
    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: slider.topPadding + (slider.availableHeight - height) / 2
        implicitWidth: 13
        implicitHeight: 13
        radius: 7
        color: slider.activeFocus || slider.pressed ? Theme.copper : Theme.moss
    }
}

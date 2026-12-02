import QtQuick
import QtQuick.Controls
import "../themes"

Slider {
    id: slider
    implicitHeight: 24
    padding: 0
    stepSize: 0.01
    readonly property real thumbWidth: 12

    background: Rectangle {
        x: slider.leftPadding
        y: slider.topPadding + (slider.availableHeight - height) / 2
        width: slider.availableWidth
        height: 6
        radius: 3
        color: Theme.ground
        border.color: Theme.panelBorder

        Rectangle {
            x: 1
            y: 1
            width: Math.max(0, slider.visualPosition * (parent.width - slider.thumbWidth) + slider.thumbWidth / 2 - 1)
            height: parent.height - 2
            radius: 2
            color: slider.enabled ? Theme.slider : Theme.secondary
        }
    }
    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: slider.topPadding + (slider.availableHeight - height) / 2
        implicitWidth: slider.thumbWidth
        implicitHeight: 16
        radius: 3
        border.color: slider.visualFocus ? Theme.copper : Theme.ground
        color: slider.pressed ? Theme.copper : slider.enabled ? Theme.ink : Theme.secondary
        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: Theme.duration } }
    }
}

import QtQuick
import QtQuick.Controls
import "../themes"

TextField {
    id: field
    color: Theme.ink
    selectionColor: Theme.moss
    selectedTextColor: Theme.ground
    placeholderTextColor: Theme.secondary
    font.family: Theme.prose
    font.pixelSize: Theme.bodySize
    font.weight: Theme.regularWeight
    padding: Theme.gap
    background: Rectangle {
        radius: Theme.radius
        color: Theme.raised
        border.width: Theme.stroke
        border.color: field.activeFocus ? Theme.moss : Theme.border
    }
}

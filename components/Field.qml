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
    padding: 8
    background: Rectangle {
        radius: Theme.radius
        color: Theme.raised
        border.color: field.activeFocus ? Theme.moss : Theme.border
    }
}

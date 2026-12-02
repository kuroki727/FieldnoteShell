import QtQuick
import QtQuick.Layouts
import "../themes"

Action {
    id: row
    property string glyph: ""
    property string subtitle: ""
    property string detail: ""
    Layout.fillWidth: true
    opacity: enabled ? 1 : Theme.disabledOpacity
    implicitHeight: subtitle ? 46 : 34
    Accessible.name: text
    Accessible.description: [subtitle, detail].filter(Boolean).join(" · ")

    contentItem: RowLayout {
        spacing: Theme.gap

        Symbol {
            visible: !!row.glyph
            name: row.glyph || "dialog-information-symbolic"
            tint: row.selected ? Theme.moss : Theme.secondary
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Label { Layout.fillWidth: true; text: row.text; font.weight: row.selected ? Theme.headingWeight : Theme.regularWeight }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: row.subtitle
                color: Theme.secondary
                font.pixelSize: Theme.secondarySize
            }
        }
        Label { text: row.detail; color: row.selected ? Theme.moss : Theme.secondary; font.pixelSize: Theme.secondarySize }
    }
    background: Rectangle {
        radius: Theme.radius
        color: row.down ? Theme.pressedSurface : row.selected ? Theme.activeSurface : row.hovered ? Theme.hoverSurface : Theme.ground
        border.width: Theme.stroke
        border.color: row.visualFocus ? Theme.moss : Theme.border
        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: Theme.duration; easing.type: Theme.enterEasing } }
    }
}

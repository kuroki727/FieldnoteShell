import QtQuick
import QtQuick.Layouts
import "../themes"

RowLayout {
    id: header
    required property string title
    required property string glyph
    property string status: ""
    Layout.fillWidth: true
    spacing: 8
    Symbol { name: header.glyph; tint: Theme.moss }
    Label {
        Layout.fillWidth: true
        text: header.title
        font.pixelSize: Theme.menuHeadingSize
        font.weight: Theme.headingWeight
    }
    Label {
        visible: text !== ""
        text: header.status
        color: Theme.secondary
        font.pixelSize: Theme.secondarySize
    }
}

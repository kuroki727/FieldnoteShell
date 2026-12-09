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

    Symbol {
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 2
        name: header.glyph
        tint: Theme.moss
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Label {
            Layout.fillWidth: true
            text: header.title
            font.pixelSize: Theme.menuHeadingSize
            font.weight: Theme.headingWeight
            wrapMode: Text.Wrap
        }
        Label {
            Layout.fillWidth: true
            visible: text !== ""
            text: header.status
            color: Theme.secondary
            font.pixelSize: Theme.secondarySize
            wrapMode: Text.Wrap
        }
    }
}

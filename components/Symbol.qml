import QtQuick
import QtQuick.Effects
import Quickshell
import "../themes"
import "../themes/Icons.js" as Icons

Item {
    id: glyph
    required property string name
    property color tint: Theme.ink
    property int size: Theme.iconSize
    implicitWidth: size
    implicitHeight: size

    Image {
        anchors.fill: parent
        visible: glyph.name !== "sliders"
        source: visible ? (Quickshell.iconPath(glyph.name, true) || Icons.path(glyph.name)) : ""
        sourceSize: Qt.size(glyph.size, glyph.size)
        fillMode: Image.PreserveAspectFit
        layer.enabled: visible && GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect {
            brightness: 0.85
            colorization: 1
            colorizationColor: glyph.tint
        }
    }

    Row {
        anchors.centerIn: parent
        visible: glyph.name === "sliders"
        spacing: 2

        Repeater {
            model: [3, 8, 5]
            Item {
                required property int modelData
                width: 3
                height: 13

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 1
                    height: parent.height
                    color: glyph.tint
                }
                Rectangle {
                    y: parent.modelData
                    width: parent.width
                    height: 2
                    color: glyph.tint
                }
            }
        }
    }
}

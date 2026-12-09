import QtQuick
import QtQuick.Layouts
import "../themes"

Label {
    Layout.fillWidth: true
    Layout.topMargin: 4
    font.pixelSize: Theme.secondarySize
    font.weight: Theme.headingWeight
    color: Theme.secondary
    wrapMode: Text.Wrap
}

import QtQuick
import "../themes"

Text {
    color: Theme.ink
    font.family: Theme.prose
    font.pixelSize: Theme.bodySize
    font.weight: Theme.regularWeight
    lineHeight: Theme.bodyLeading
    textFormat: Text.PlainText
    elide: Text.ElideRight
}

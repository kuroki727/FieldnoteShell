import QtQuick
import QtQuick.Layouts
import "../../components" as C
import "../../themes"

ColumnLayout {
    id: channel
    required property var node
    required property string title
    required property string glyph
    required property string mutedGlyph
    property bool showTitle: true
    readonly property alias dragging: slider.pressed
    readonly property var audio: node?.audio ?? null
    signal activity()
    Layout.fillWidth: true
    spacing: 2

    C.Label { Layout.fillWidth: true; visible: channel.showTitle; text: channel.title; color: Theme.secondary; font.pixelSize: Theme.secondarySize }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        C.Action {
            id: mute
            Layout.preferredWidth: 29
            padding: 0
            enabled: channel.audio !== null
            selected: channel.audio?.muted ?? false
            Accessible.name: selected ? qsTr("Unmute %1").arg(channel.title) : qsTr("Mute %1").arg(channel.title)
            contentItem: Item {
                C.Symbol {
                    anchors.centerIn: parent
                    name: mute.selected ? channel.mutedGlyph : channel.glyph
                    tint: mute.selected ? Theme.copper : Theme.ink
                }
            }
            onClicked: {
                channel.activity();
                channel.audio.muted = !channel.audio.muted;
            }
        }
        C.Level {
            id: slider
            Layout.fillWidth: true
            Accessible.name: channel.title
            enabled: channel.audio !== null
            value: channel.audio?.volume ?? 0
            onMoved: {
                channel.activity();
                channel.audio.volume = value;
            }
        }
        C.Label {
            Layout.preferredWidth: 41
            horizontalAlignment: Text.AlignRight
            text: !channel.audio ? "—" : Math.round(channel.audio.volume * 100) + "%"
            color: channel.audio?.muted ? Theme.copper : Theme.secondary
            font.family: Theme.mono
            font.pixelSize: channel.showTitle ? Theme.captionSize : Theme.bodySize
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "../../components" as C
import "../../themes"

ColumnLayout {
    id: group
    required property string direction
    required property var controller
    Layout.fillWidth: true
    spacing: Theme.gapSmall
    readonly property bool profileGroup: direction === "profiles"
    readonly property bool output: direction === "output"
    readonly property var choices: profileGroup ? group.controller.profiles : output ? group.controller.outputs : group.controller.inputs
    readonly property bool expanded: group.controller.chooser === direction
    readonly property var currentNode: output ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
    readonly property var currentChoice: choices.find(row => row.kind === "endpoint" && row.name === currentNode?.name)

    C.MenuRow {
        text: group.profileGroup ? qsTr("Hardware profiles")
            : group.expanded ? (group.output ? qsTr("Output devices") : qsTr("Input devices"))
            : group.currentChoice?.label || group.controller.nodeName(group.currentNode)
        subtitle: group.profileGroup || group.expanded ? ""
            : group.output ? qsTr("Output device") : qsTr("Input device")
        detail: group.expanded ? qsTr("Close") : qsTr("Choose")
        glyph: group.profileGroup ? "preferences-system-symbolic" : group.currentChoice?.glyph
            || (group.output ? "audio-speakers-symbolic" : "audio-input-microphone-symbolic")
        enabled: group.choices.length > 0
        selected: group.expanded
        onClicked: {
            group.controller.activity();
            group.controller.routeStream = null;
            group.controller.chooser = group.expanded ? "" : group.direction;
        }
    }

    Repeater {
        model: group.expanded ? group.choices : []
        C.MenuRow {
            required property var modelData
            text: modelData.label
            subtitle: modelData.subtitle
            glyph: modelData.glyph
            selected: modelData.selected
            enabled: !group.controller.routing
            detail: modelData.selected ? qsTr("Active") : modelData.needsProfile ? qsTr("Enable") : qsTr("Select")
            onClicked: {
                if (selected) return;
                if (group.profileGroup) group.controller.run(["pactl", "set-card-profile", modelData.card, modelData.name]);
                else group.controller.route(modelData, group.direction);
            }
        }
    }
}

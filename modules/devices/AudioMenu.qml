import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../../components" as C
import "../../themes"
import "../../services" as Services
import "AudioRoutes.js" as Routes

C.DevicePopup {
    id: menu
    preferredWidth: 384
    property string chooser: ""
    property var routeStream: null
    property bool snapshotNeeded: false
    property int draggingStreams: 0
    readonly property var audioNodes: Pipewire.nodes.values.filter(node => node.audio !== null)
    readonly property var streams: audioNodes.filter(node => node.isStream)
    property var hardware: ({})
    property string problem: ""
    readonly property bool routing: Services.System.audioRouteBusy
    readonly property var outputs: choices("output")
    readonly property var inputs: choices("input")
    readonly property var profiles: Routes.hardwareProfiles(hardware.cards)
    readonly property bool dragging: volume.dragging || mic.dragging || draggingStreams > 0
    holdOpen: dragging || chooser !== "" || routeStream !== null || menu.routing

    function choices(direction) {
        const output = direction === "output";
        const selected = output ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource;
        const nodes = audioNodes.filter(node => !node.isStream && (node.isSink === output));
        const rows = Routes.choices(hardware, direction);
        for (const node of nodes) {
            if (node.name.endsWith(".monitor")) continue;
            if (!rows.some(row => row.kind === "endpoint" && row.name === node.name))
                rows.push({kind: "endpoint", name: node.name, label: nodeName(node), subtitle: "",
                    glyph: Routes.glyph(node, direction), selected: node === selected});
        }
        return rows;
    }

    function requestSnapshot() {
        snapshotNeeded = true;
        if (!query.running && !dragging && !routing && !refresh.running)
            refresh.start();
    }

    function run(command) {
        if (routing) return;
        problem = "";
        Services.System.changeAudioRoute(command);
        activity();
    }

    function route(choice, direction) {
        if (choice.selected || menu.routing) return;
        const output = direction === "output";
        const type = output ? "sink" : "source";
        if (choice.kind === "port") {
            run([Quickshell.shellPath("scripts/audio-routing"), "port", type, choice.card, choice.port, choice.profile]);
            return;
        }
        const target = audioNodes.find(node => !node.isStream && node.isSink === output && node.name === choice.name);
        if (!target) {
            run(["pactl", "set-default-" + type, choice.name]);
            return;
        }
        problem = "";
        Services.System.audioRouteError = "";
        if (output) Pipewire.preferredDefaultAudioSink = target;
        else Pipewire.preferredDefaultAudioSource = target;
        activity();
        requestSnapshot();
    }

    function moveStream(stream, target) {
        const serial = String(target.properties?.["object.serial"] ?? "");
        if (!/^\d+$/.test(serial)) return;
        run(["pw-metadata", "-n", "default", String(stream.id), "target.object", serial, "Spa:Id"]);
    }

    function nodeName(node) {
        return node?.nickname || node?.description || node?.name || qsTr("Unavailable");
    }

    onDraggingChanged: if (!dragging && snapshotNeeded) requestSnapshot()
    onStreamsChanged: if (routeStream && !streams.includes(routeStream)) routeStream = null
    Component.onCompleted: requestSnapshot()

    Timer {
        id: refresh
        interval: 120
        onTriggered: {
            if (!menu.snapshotNeeded || menu.dragging || query.running || menu.routing) return;
            menu.snapshotNeeded = false;
            query.running = true;
        }
    }
    Process {
        id: query
        command: [Quickshell.shellPath("scripts/audio-routing"), "snapshot"]
        stdout: StdioCollector { id: report }
        onExited: code => {
            if (code === 0) {
                try { menu.hardware = JSON.parse(report.text); }
                catch (_) { menu.problem = qsTr("Could not read audio devices"); }
            } else {
                menu.hardware = ({});
                menu.problem = qsTr("Audio profiles and ports are unavailable");
            }
            if (menu.snapshotNeeded) Qt.callLater(menu.requestSnapshot);
        }
    }
    Process {
        running: true
        command: ["env", "LC_ALL=C", "pactl", "subscribe"]
        stdout: SplitParser {
            onRead: line => {
                if (/ on (card|sink|source|server)( |$)/.test(line)) menu.requestSnapshot();
            }
        }
        onStarted: menu.requestSnapshot()
    }
    Connections {
        target: Services.System
        function onAudioRouteBusyChanged() { if (!menu.routing) menu.requestSnapshot(); }
    }

    PwObjectTracker { objects: menu.audioNodes }

    C.MenuHeader {
        title: qsTr("Audio")
        glyph: "audio-volume-high-symbolic"
        status: Pipewire.ready ? "" : qsTr("Unavailable")
    }

    AudioLevel {
        id: volume
        node: Pipewire.defaultAudioSink
        title: qsTr("Output volume")
        glyph: "audio-volume-high-symbolic"
        mutedGlyph: "audio-volume-muted-symbolic"
        onActivity: menu.activity()
    }
    AudioLevel {
        id: mic
        node: Pipewire.defaultAudioSource
        title: qsTr("Microphone")
        glyph: "audio-input-microphone-symbolic"
        mutedGlyph: "microphone-sensitivity-muted-symbolic"
        onActivity: menu.activity()
    }

    Repeater {
        model: ["output", "input", "profiles"]
        ColumnLayout {
            id: group
            required property string modelData
            Layout.fillWidth: true
            spacing: Theme.gapSmall
            readonly property bool profileGroup: modelData === "profiles"
            readonly property bool output: modelData === "output"
            readonly property var choices: profileGroup ? menu.profiles : output ? menu.outputs : menu.inputs
            readonly property bool expanded: menu.chooser === modelData
            readonly property var currentNode: output ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
            readonly property var currentChoice: choices.find(row => row.kind === "endpoint" && row.name === currentNode?.name)

            C.MenuRow {
                text: group.profileGroup ? qsTr("Hardware profiles")
                    : group.expanded ? (group.output ? qsTr("Output devices") : qsTr("Input devices"))
                    : group.currentChoice?.label || menu.nodeName(group.currentNode)
                subtitle: group.profileGroup || group.expanded ? ""
                    : group.output ? qsTr("Output device") : qsTr("Input device")
                detail: group.expanded ? qsTr("Close") : qsTr("Choose")
                glyph: group.profileGroup ? "preferences-system-symbolic" : group.currentChoice?.glyph
                    || (group.output ? "audio-speakers-symbolic" : "audio-input-microphone-symbolic")
                enabled: group.choices.length > 0
                selected: group.expanded
                onClicked: {
                    menu.activity();
                    menu.routeStream = null;
                    menu.chooser = group.expanded ? "" : group.modelData;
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
                    enabled: !menu.routing
                    detail: modelData.selected ? qsTr("Active") : modelData.needsProfile ? qsTr("Enable") : qsTr("Select")
                    onClicked: {
                        if (selected) return;
                        if (group.profileGroup) menu.run(["pactl", "set-card-profile", modelData.card, modelData.name]);
                        else menu.route(modelData, group.modelData);
                    }
                }
            }
        }
    }

    C.Label {
        Layout.fillWidth: true
        visible: text !== ""
        text: Services.System.audioRouteError || menu.problem
        color: Theme.error
        wrapMode: Text.Wrap
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: Theme.stroke; color: Theme.border; visible: menu.streams.length > 0 }
    C.Label {
        visible: menu.streams.length > 0
        text: qsTr("Applications")
        color: Theme.secondary
        font.pixelSize: Theme.secondarySize
    }
    Repeater {
        model: menu.streams
        ColumnLayout {
            id: stream
            required property var modelData
            readonly property bool recording: modelData?.type === PwNodeType.AudioInStream
            readonly property bool expanded: menu.routeStream === modelData
            readonly property var devices: menu.audioNodes.filter(node => !node.isStream && node.isSink !== recording
                && !node.name.endsWith(".monitor"))
            readonly property var linkedDevice: links.linkGroups.map(link => recording ? link.source : link.target)
                .find(node => devices.includes(node))
            Layout.fillWidth: true
            spacing: Theme.gapSmall

            PwNodeLinkTracker { id: links; node: stream.expanded ? stream.modelData : null }
            RowLayout {
                Layout.fillWidth: true
                AudioLevel {
                    node: stream.modelData
                    title: node?.properties?.["application.name"] || menu.nodeName(node)
                    glyph: stream.recording ? "audio-input-microphone-symbolic" : "audio-volume-high-symbolic"
                    mutedGlyph: stream.recording ? "microphone-sensitivity-muted-symbolic" : "audio-volume-muted-symbolic"
                    onActivity: menu.activity()
                    onDraggingChanged: menu.draggingStreams += dragging ? 1 : -1
                    Component.onDestruction: if (dragging) menu.draggingStreams -= 1
                }
                C.Action {
                    Layout.alignment: Qt.AlignBottom
                    text: qsTr("Route")
                    selected: stream.expanded
                    enabled: stream.devices.length > 0
                    onClicked: {
                        menu.activity();
                        menu.chooser = "";
                        menu.routeStream = stream.expanded ? null : stream.modelData;
                    }
                }
            }
            Repeater {
                model: stream.expanded ? stream.devices : []
                C.MenuRow {
                    required property var modelData
                    text: menu.nodeName(modelData)
                    glyph: Routes.glyph(modelData, stream.recording ? "input" : "output")
                    selected: modelData === stream.linkedDevice
                    enabled: !menu.routing && /^\d+$/.test(String(modelData?.properties?.["object.serial"] ?? ""))
                    detail: selected ? qsTr("Active") : qsTr("Move")
                    onClicked: if (!selected) menu.moveStream(stream.modelData, modelData)
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Networking
import "../../components" as C
import "../../services" as Services
import "../../themes"

ColumnLayout {
    id: port
    required property var device
    property var addresses: []
    property string errorText: ""
    readonly property bool busy: change.running
    spacing: 6

    function refresh() {
        if (!readAddresses.running && device.connected) readAddresses.running = true;
        else if (!device.connected) addresses = [];
    }

    Process {
        id: readAddresses
        command: ["nmcli", "--escape", "no", "-g", "IP4.ADDRESS,IP6.ADDRESS", "device", "show", port.device.name]
        stdout: StdioCollector { id: reply }
        onExited: code => port.addresses = code === 0 && port.device.connected
            ? reply.text.trim().split("\n").filter(Boolean).map(address => address.split("/")[0]) : []
    }
    Process {
        id: change
        stderr: StdioCollector { id: failure }
        onExited: code => {
            if (code !== 0) port.errorText = failure.text.trim() || qsTr("Connection change failed");
            port.refresh();
        }
    }
    Connections {
        target: port.device
        function onConnectedChanged() { port.refresh(); }
    }
    Component.onCompleted: refresh()

    RowLayout {
        Layout.fillWidth: true
        C.Label { Layout.fillWidth: true; text: port.device.name; font.family: Theme.mono }
        C.Label {
            text: !port.device.hasLink ? qsTr("Cable unplugged")
                : port.device.linkSpeed > 0 ? qsTr("%1 Mb/s").arg(port.device.linkSpeed) : ConnectionState.toString(port.device.state)
            color: Theme.secondary
            font.pixelSize: Theme.secondarySize
        }
        C.Action {
            text: port.busy ? qsTr("Working…") : port.device.connected ? qsTr("Disconnect") : qsTr("Connect")
            enabled: port.device.nmManaged && (port.device.connected || port.device.hasLink) && !port.busy
            onClicked: {
                port.errorText = "";
                change.command = ["nmcli", "--wait", "15", "device",
                    port.device.connected ? "disconnect" : "connect", port.device.name];
                change.running = true;
            }
        }
    }
    Repeater {
        model: port.addresses
        C.MenuRow {
            required property string modelData
            text: modelData
            font.family: Theme.mono
            glyph: "edit-copy-symbolic"
            detail: qsTr("Copy IP")
            onClicked: Services.System.command(["wl-copy", "--", modelData])
        }
    }
    C.Label {
        Layout.fillWidth: true
        visible: (port.device.connected && !port.addresses.length && !readAddresses.running) || port.errorText !== "" || !port.device.nmManaged
        text: port.errorText || (!port.device.nmManaged ? qsTr("Managed outside NetworkManager") : qsTr("No local IP reported"))
        color: port.errorText ? Theme.error : Theme.secondary
        wrapMode: Text.Wrap
        font.pixelSize: Theme.secondarySize
    }
}

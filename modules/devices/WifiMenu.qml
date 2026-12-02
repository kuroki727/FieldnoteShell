import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Networking
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.DevicePopup {
    id: menu
    readonly property var adapters: Services.System.wifiDevices
    readonly property var networks: adapters.reduce((all, adapter) => all.concat(adapter.networks.values), [])
        .sort((a, b) => Number(b.connected) - Number(a.connected) || b.signalStrength - a.signalStrength)
    readonly property var connectedNetwork: networks.find(network => network.connected) ?? null
    readonly property bool available: adapters.length > 0 && Services.System.wifiAllowed
    property var pending: null
    property var requested: null
    property string problem: ""
    holdOpen: pending !== null || (requested?.stateChanging ?? false) || refresh.running

    function usesPassword(network) {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(network.security);
    }

    function choose(network) {
        activity();
        problem = "";
        requested = network;
        if (network.connected) network.disconnect();
        else if (!network.known && usesPassword(network)) pending = network;
        else if (network.known || [WifiSecurityType.Open, WifiSecurityType.Owe].includes(network.security)) network.connect();
        else problem = qsTr("Create a connection profile for this security type in NetworkManager first.");
    }

    function dismissSecret() {
        password.clear();
        pending = null;
    }

    function submitSecret() {
        if (!pending || password.length === 0) return;
        const network = pending;
        const secret = password.text;
        dismissSecret();
        network.connectWithPsk(secret);
    }

    Connections {
        target: menu.requested
        function onConnectionFailed(reason) {
            menu.problem = reason === ConnectionFailReason.NoSecrets ? qsTr("Password missing or rejected")
                : qsTr("Connection failed: %1").arg(ConnectionFailReason.toString(reason));
            if (reason === ConnectionFailReason.NoSecrets && menu.usesPassword(menu.requested))
                menu.pending = menu.requested;
        }
    }

    Process {
        id: refresh
        stderr: StdioCollector { id: refreshError }
        onExited: code => { if (code !== 0) menu.problem = refreshError.text.trim() || qsTr("Scan failed"); }
    }

    C.MenuHeader {
        title: qsTr("Wi-Fi")
        glyph: "network-wireless-symbolic"
        status: menu.connectedNetwork?.name || (!menu.available ? qsTr("Unavailable")
            : Services.System.wifiConnected ? qsTr("Connected") : Services.System.wifi ? qsTr("On") : qsTr("Off"))
    }
    C.Label {
        Layout.fillWidth: true
        visible: Services.System.ethernetDevices.length > 0
        text: Services.System.ethernetConnected ? qsTr("Ethernet connected")
            : Services.System.ethernetConnecting ? qsTr("Ethernet connecting") : qsTr("Ethernet disconnected")
        color: Theme.secondary
        font.pixelSize: Theme.secondarySize
    }
    RowLayout {
        Layout.fillWidth: true
        C.MenuRow {
            text: Services.System.wifi ? qsTr("Turn off Wi-Fi") : qsTr("Turn on Wi-Fi")
            glyph: "network-wireless-symbolic"
            selected: Services.System.wifi && menu.available
            enabled: menu.available && menu.pending === null
            onClicked: { menu.activity(); Services.System.toggleWifi(); }
        }
        C.Action {
            text: refresh.running ? qsTr("Scanning…") : qsTr("Refresh")
            enabled: menu.available && Services.System.wifi && !refresh.running && menu.pending === null
            onClicked: {
                menu.activity();
                menu.problem = "";
                refresh.command = ["nmcli", "--wait", "12", "device", "wifi", "rescan"];
                refresh.running = true;
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: menu.pending !== null
        C.Label { Layout.fillWidth: true; text: qsTr("Password for %1").arg(menu.pending?.name ?? "") }
        RowLayout {
            Layout.fillWidth: true
            C.Field {
                id: password
                Layout.fillWidth: true
                echoMode: TextInput.Password
                passwordMaskDelay: 0
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                Accessible.name: qsTr("Wi-Fi password")
                onVisibleChanged: if (visible) forceActiveFocus()
                onAccepted: menu.submitSecret()
                Keys.onEscapePressed: {
                    menu.dismissSecret();
                    menu.closePopup();
                }
            }
            C.Action { text: qsTr("Cancel"); onClicked: menu.dismissSecret() }
            C.Action { text: qsTr("Connect"); enabled: password.length > 0; onClicked: menu.submitSecret() }
        }
    }

    ListView {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(count, 5) * 46
        visible: count > 0
        clip: true
        reuseItems: true
        boundsBehavior: Flickable.StopAtBounds
        model: menu.available && Services.System.wifi ? menu.networks : []
        delegate: C.MenuRow {
            required property var modelData
            width: ListView.view.width
            text: modelData.name || qsTr("Hidden network")
            glyph: modelData.connected ? "network-wireless-connected-symbolic" : "network-wireless-symbolic"
            subtitle: [WifiSecurityType.toString(modelData.security), Math.round(modelData.signalStrength * 100) + "%"].join(" · ")
            detail: modelData.stateChanging ? ConnectionState.toString(modelData.state) : modelData.connected ? qsTr("Disconnect") : qsTr("Connect")
            selected: modelData.connected
            enabled: !modelData.stateChanging && menu.pending === null && !!modelData.name
            onClicked: menu.choose(modelData)
        }
    }

    C.Label {
        Layout.fillWidth: true
        visible: !menu.available || (Services.System.wifi && !menu.networks.length)
        text: !menu.available ? qsTr("Wi-Fi adapter unavailable or blocked") : qsTr("No networks found")
        color: Theme.secondary
        font.pixelSize: Theme.secondarySize
    }
    C.Label {
        Layout.fillWidth: true
        visible: menu.problem !== ""
        text: menu.problem
        color: Theme.error
        wrapMode: Text.Wrap
        font.pixelSize: Theme.secondarySize
    }
}

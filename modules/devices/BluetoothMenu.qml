import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.DevicePopup {
    id: menu
    readonly property var adapter: Services.System.bluetooth
    readonly property var devices: (adapter?.devices.values ?? []).slice().sort((a, b) =>
        Number(b.connected) - Number(a.connected) || Number(b.paired) - Number(a.paired) || a.name.localeCompare(b.name))
    property var forgetting: null
    property var scanAdapter: null
    holdOpen: forgetting !== null || devices.some(device => device.pairing || device.state === BluetoothDeviceState.Connecting)

    function setScan() {
        activity();
        if (adapter.discovering) {
            adapter.discovering = false;
            scanAdapter = null;
        } else {
            scanAdapter = adapter;
            adapter.discovering = true;
        }
    }

    Component.onDestruction: if (scanAdapter?.discovering) scanAdapter.discovering = false

    C.MenuHeader {
        title: qsTr("Bluetooth")
        glyph: "bluetooth-active-symbolic"
        status: menu.adapter ? BluetoothAdapterState.toString(menu.adapter.state) : qsTr("Unavailable")
    }
    RowLayout {
        Layout.fillWidth: true
        C.MenuRow {
            text: menu.adapter?.enabled ? qsTr("Turn off Bluetooth") : qsTr("Turn on Bluetooth")
            glyph: "bluetooth-active-symbolic"
            selected: menu.adapter?.enabled ?? false
            enabled: !!menu.adapter && !menu.forgetting
                && ![BluetoothAdapterState.Blocked, BluetoothAdapterState.Enabling, BluetoothAdapterState.Disabling].includes(menu.adapter.state)
            onClicked: { menu.activity(); Services.System.toggleBluetooth(); }
        }
        C.Action {
            text: menu.adapter?.discovering ? qsTr("Stop scan") : qsTr("Scan")
            enabled: (menu.adapter?.enabled ?? false) && !menu.forgetting
            onClicked: menu.setScan()
        }
    }

    ListView {
        id: deviceList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(count, 5) * 46
        visible: count > 0
        clip: true
        reuseItems: true
        boundsBehavior: Flickable.StopAtBounds
        model: menu.adapter ? menu.devices.filter(device => device.paired || menu.adapter.enabled) : []
        delegate: RowLayout {
            required property var modelData
            id: item
            width: ListView.view.width
            spacing: 5

            C.MenuRow {
                text: item.modelData.name || item.modelData.address
                glyph: "bluetooth-active-symbolic"
                subtitle: [item.modelData.pairing ? qsTr("Pairing…") : item.modelData.paired
                           ? BluetoothDeviceState.toString(item.modelData.state) : qsTr("Available"),
                           item.modelData.connected && item.modelData.batteryAvailable ? Math.round(item.modelData.battery * 100) + "%" : ""]
                    .filter(Boolean).join(" · ")
                detail: item.modelData.pairing ? qsTr("Cancel") : item.modelData.connected ? qsTr("Disconnect")
                    : item.modelData.paired ? qsTr("Connect") : qsTr("Pair")
                selected: item.modelData.connected
                enabled: (menu.adapter?.enabled ?? false) && !menu.forgetting
                    && ![BluetoothDeviceState.Connecting, BluetoothDeviceState.Disconnecting].includes(item.modelData.state)
                onClicked: {
                    menu.activity();
                    if (item.modelData.pairing) item.modelData.cancelPair();
                    else if (item.modelData.connected) item.modelData.disconnect();
                    else if (item.modelData.paired) item.modelData.connect();
                    else item.modelData.pair();
                }
            }
            C.Action {
                visible: item.modelData.paired
                enabled: (menu.adapter?.enabled ?? false) && !menu.forgetting
                text: qsTr("Forget")
                onClicked: menu.forgetting = item.modelData
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: menu.forgetting !== null
        C.Label { Layout.fillWidth: true; text: qsTr("Forget %1?").arg(menu.forgetting?.name ?? "") }
        C.Action { text: qsTr("Cancel"); onClicked: menu.forgetting = null }
        C.Action {
            text: qsTr("Forget")
            onClicked: {
                const device = menu.forgetting;
                menu.forgetting = null;
                if (device) device.forget();
            }
        }
    }

    C.Label {
        Layout.fillWidth: true
        visible: deviceList.count === 0
        text: !menu.adapter ? qsTr("No Bluetooth adapter found")
            : menu.adapter.discovering ? qsTr("Searching for devices…") : qsTr("No devices found")
        color: Theme.secondary
        font.pixelSize: Theme.secondarySize
    }
}

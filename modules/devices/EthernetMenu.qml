import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.DevicePopup {
    id: menu
    property int busyPorts: 0
    holdOpen: busyPorts > 0

    C.MenuHeader {
        title: qsTr("Ethernet")
        glyph: "network-wired-symbolic"
        status: Services.System.ethernetConnected ? qsTr("Connected")
            : Services.System.ethernetConnecting ? qsTr("Connecting…")
            : Services.System.ethernetDevices.length ? qsTr("Disconnected") : qsTr("Unavailable")
    }
    Repeater {
        model: Services.System.ethernetDevices
        EthernetPort {
            required property var modelData
            Layout.fillWidth: true
            device: modelData
            onBusyChanged: menu.busyPorts += busy ? 1 : -1
            Component.onDestruction: if (busy) menu.busyPorts -= 1
        }
    }
    C.Label {
        visible: !Services.System.ethernetDevices.length
        text: qsTr("No wired interface found")
        color: Theme.secondary
        font.pixelSize: Theme.secondarySize
    }
}

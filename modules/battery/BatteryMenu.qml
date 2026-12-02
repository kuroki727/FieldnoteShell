import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import Quickshell.Services.UPower
import "../../components" as C
import "../../themes"

C.ManagedPopup {
    id: menu
    anchors.right: anchorX < 0
    margins.right: 8
    implicitWidth: Math.min(358, (screen?.width ?? 374) - 16)
    implicitHeight: Math.min(body.implicitHeight + 24, (screen?.height ?? 768) - 80)
    readonly property var batteries: UPower.devices.values.filter(device => device.isLaptopBattery && device.isPresent)
    property bool tlpActive: false
    property bool probeDone: false
    property var availableProfiles: []
    property string profileError: ""
    readonly property var profileOptions: [
        {label: qsTr("Power Saver"), key: "power-saver", icon: "power-profile-power-saver-symbolic", value: PowerProfile.PowerSaver},
        {label: qsTr("Balanced"), key: "balanced", icon: "power-profile-balanced-symbolic", value: PowerProfile.Balanced},
        {label: qsTr("Performance"), key: "performance", icon: "power-profile-performance-symbolic", value: PowerProfile.Performance}
    ]
    property int editingCount: 0
    property int writingCount: 0
    holdOpen: editingCount > 0 || writingCount > 0 || profileChange.running
    externalDialog: writingCount > 0 || profileChange.running

    Process {
        running: true
        command: ["sh", "-c", "if systemctl is-active --quiet tlp.service; then exit 42; fi; LC_ALL=C powerprofilesctl list"]
        stdout: StdioCollector { id: profileList }
        onExited: code => {
            menu.tlpActive = code === 42;
            if (code === 0)
                menu.availableProfiles = profileList.text.split("\n")
                    .map(line => /^\s*\*?\s*(power-saver|balanced|performance):/.exec(line))
                    .filter(Boolean).map(match => match[1]);
            menu.probeDone = true;
        }
    }
    Process {
        id: profileChange
        stderr: StdioCollector { id: profileReply }
        onExited: code => menu.profileError = code === 0 ? "" : (profileReply.text.trim() || qsTr("Could not change profile"))
    }

    ScrollView {
        anchors { fill: parent; margins: 12 }
        contentWidth: availableWidth
        clip: true
        focus: true
        Component.onCompleted: forceActiveFocus()

        ColumnLayout {
            id: body
            width: parent.width
            spacing: 8
            Keys.onPressed: event => menu.activity()
            Keys.onEscapePressed: menu.closePopup()

            RowLayout {
                Layout.fillWidth: true
                spacing: 7

                C.Symbol { name: UPower.onBattery ? "battery-symbolic" : "ac-adapter-symbolic"; tint: Theme.moss }
                C.Label { Layout.fillWidth: true; text: qsTr("Battery"); font.pixelSize: Theme.headingSize; font.weight: Theme.headingWeight }
                C.Label {
                    text: UPower.onBattery ? qsTr("On battery") : qsTr("AC connected")
                    color: Theme.secondary
                    font.pixelSize: Theme.secondarySize
                }
            }

            Repeater {
                model: menu.batteries
                delegate: BatteryPack {
                    required property var modelData
                    Layout.fillWidth: true
                    device: modelData
                    tlpActive: !menu.probeDone || menu.tlpActive
                    onEditingChanged: menu.editingCount += editing ? 1 : -1
                    onWritingChanged: menu.writingCount += writing ? 1 : -1
                    Component.onDestruction: {
                        if (editing) menu.editingCount -= 1;
                        if (writing) menu.writingCount -= 1;
                    }
                }
            }
            C.Label {
                visible: !menu.batteries.length
                text: qsTr("Battery information unavailable")
                color: Theme.secondary
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }
            C.Label { text: qsTr("Power profile"); color: Theme.secondary; font.pixelSize: Theme.secondarySize }
            RowLayout {
                Layout.fillWidth: true
                visible: menu.availableProfiles.length > 0
                spacing: 4

                Repeater {
                    model: menu.profileOptions.filter(option => menu.availableProfiles.includes(option.key))
                    C.Action {
                        required property var modelData
                        Layout.fillWidth: true
                        id: profile
                        text: modelData.label
                        implicitHeight: 44
                        Accessible.name: text
                        contentItem: Item {
                            Column {
                                anchors.centerIn: parent
                                spacing: 3
                                C.Symbol {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    name: profile.modelData.icon
                                    tint: profile.selected ? Theme.moss : Theme.secondary
                                }
                                C.Label {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: profile.text
                                    font.pixelSize: Theme.secondarySize
                                    color: profile.selected ? Theme.ink : Theme.secondary
                                }
                            }
                        }
                        background: Rectangle {
                            radius: Theme.radius
                            color: profile.selected ? Theme.activeSurface : profile.hovered ? Theme.raised : Theme.ground
                            border.color: profile.visualFocus ? Theme.moss : Theme.border
                            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: Theme.duration } }
                        }
                        selected: PowerProfiles.profile === modelData.value
                        enabled: !profileChange.running
                        onClicked: {
                            menu.activity();
                            if (selected) return;
                            menu.profileError = "";
                            profileChange.command = ["sh", "-c",
                                'if systemctl is-active --quiet tlp.service; then echo "Power settings are managed by TLP" >&2; exit 1; fi; exec powerprofilesctl set "$1"',
                                "fieldnote", modelData.key];
                            profileChange.running = true;
                        }
                    }
                }
            }
            C.Label {
                Layout.fillWidth: true
                visible: menu.probeDone && (!menu.availableProfiles.length || menu.profileError !== "")
                text: menu.profileError || (menu.tlpActive ? qsTr("Power settings are managed by TLP") : qsTr("No compatible profile backend"))
                color: menu.profileError ? Theme.error : Theme.secondary
                wrapMode: Text.Wrap
                font.pixelSize: Theme.secondarySize
            }
        }
        Keys.onEscapePressed: menu.closePopup()
    }
}

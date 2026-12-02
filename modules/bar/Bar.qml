import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import "../../components" as C
import "../../services" as Services
import "../../themes"

PanelWindow {
    id: panel
    required property var modelData
    property int unreadNotifications: 0
    signal dismissPowerMenu()
    screen: modelData
    visible: !Services.System.fullscreenOn(modelData)
    readonly property var monitor: Services.System.monitorFor(modelData)
    readonly property var activeWindow: Services.System.activeWindowFor(monitor)
    anchors { top: true; left: true; right: true }
    margins { top: 8; left: 8; right: 8 }
    implicitHeight: 32
    exclusiveZone: 38
    color: "transparent"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "fieldnote-bar"
    Component.onCompleted: Services.State.registerPanel(panel)
    Component.onDestruction: Services.State.unregisterPanel(panel)

    readonly property var occupiedWorkspaces: Hyprland.workspaces.values
        .filter(workspace => workspace.toplevels.values.length > 0).map(workspace => workspace.id)

    function openFrom(view, indicator) {
        Services.State.toggle(view, screen,
            indicator.mapToItem(contentItem, indicator.width / 2, 0).x + margins.left);
    }

    // Pass input through the gaps between blocks.
    mask: Region {
        Region { item: workspaces }
        Region { item: timeBlock }
        Region { item: systemBlock }
    }

    BarBlock {
        id: workspaces
        anchors.left: parent.left
        width: workspaceRow.width + windowSlot.width + 12

        Row {
            id: workspaceRow
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Repeater {
                model: 9
                C.Action {
                    id: workspace
                    required property int index
                    readonly property int number: index + 1
                    readonly property bool occupied: panel.occupiedWorkspaces.includes(number)
                    visible: selected || occupied
                    text: String(number)
                    Accessible.name: qsTr("Workspace %1").arg(number)
                    implicitWidth: 28
                    implicitHeight: 26
                    padding: 0
                    selected: panel.monitor?.activeWorkspace?.id === number
                    onClicked: Services.System.switchWorkspace(number)

                    contentItem: C.Label {
                        text: workspace.text
                        font.family: Theme.mono
                        font.pixelSize: Theme.barSize
                        font.weight: workspace.selected ? Theme.headingWeight : Theme.regularWeight
                        color: workspace.selected ? Theme.accentForeground : Theme.workspaceInactive
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: Theme.radius - 1
                        color: workspace.selected ? Theme.workspaceActive : workspace.hovered || workspace.down ? Theme.raised : "transparent"
                        border.width: workspace.visualFocus ? 1 : 0
                        border.color: workspace.selected ? Theme.ground : Theme.moss
                    }
                }
            }
        }

        Item {
            id: windowSlot
            anchors { left: workspaceRow.right; verticalCenter: parent.verticalCenter }
            height: parent.height
            clip: true
            readonly property real available: timeBlock.x - 232 - 18
            readonly property bool showTitle: windowTitle.text !== "" && available >= 100
            width: showTitle ? 3 + Math.min(290, titleMetrics.advanceWidth + windowTitle.leftPadding
                + windowTitle.rightPadding, available) : 0
            Behavior on width { NumberAnimation { duration: Theme.duration; easing.type: Theme.enterEasing } }

            Rectangle {
                visible: windowSlot.showTitle
                x: 1
                width: 1
                height: 14
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.border
            }
            C.Label {
                id: windowTitle
                text: panel.activeWindow?.title ?? ""
                visible: windowSlot.showTitle
                x: 3
                width: Math.max(0, windowSlot.width - x)
                leftPadding: 8
                rightPadding: 6
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: Theme.barSize
                color: Theme.secondary
                TextMetrics {
                    id: titleMetrics
                    text: windowTitle.text
                    font: windowTitle.font
                }
            }
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    BarBlock {
        id: timeBlock
        anchors.horizontalCenter: parent.horizontalCenter
        width: clockButton.implicitWidth + 10

        C.Action {
            id: clockButton
            anchors.centerIn: parent
            implicitHeight: 26
            Accessible.name: qsTr("Calendar")
            selected: panel.showing("calendar")
            onClicked: panel.openFrom("calendar", clockButton)
            contentItem: Item {
                implicitWidth: clockRow.implicitWidth
                implicitHeight: clockRow.implicitHeight
                Row {
                    id: clockRow
                    anchors.centerIn: parent
                    spacing: 11
                    C.Label {
                        text: Qt.formatTime(clock.date, "HH:mm")
                        font.family: Theme.mono
                        font.pixelSize: Theme.bodySize
                        font.weight: Theme.headingWeight
                    }
                    Rectangle {
                        width: 1
                        height: 12
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.border
                    }
                    C.Label {
                        text: Qt.formatDate(clock.date, "ddd d MMM")
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Theme.mono
                        font.pixelSize: Theme.barSize
                        color: Theme.ink
                    }
                }
            }
        }
    }

    function showing(view) {
        return Services.State.view === view && Services.State.screen === screen;
    }

    BarBlock {
        id: systemBlock
        anchors.right: parent.right
        width: systemRow.width + 12
        RowLayout {
            id: systemRow
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: SystemTray.items
                delegate: Image {
                    id: tray
                    required property var modelData
                    source: modelData.icon
                    sourceSize: Qt.size(16, 16)
                    fillMode: Image.PreserveAspectFit
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 17
                    layer.enabled: true
                    layer.effect: MultiEffect { saturation: -1 }
                    Accessible.name: modelData.title
                    opacity: trayHover.hovered ? 1 : 0.84
                    Behavior on opacity { NumberAnimation { duration: Theme.duration } }
                    HoverHandler { id: trayHover }
                    WheelHandler {
                        target: null
                        onWheel: event => {
                            if (event.angleDelta.y) tray.modelData.scroll(event.angleDelta.y, false);
                        }
                    }
                    WheelHandler {
                        target: null
                        orientation: Qt.Horizontal
                        onWheel: event => {
                            if (event.angleDelta.x) tray.modelData.scroll(event.angleDelta.x, true);
                        }
                    }
                    TapHandler {
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onTapped: (point, button) => {
                            if ((button === Qt.RightButton || tray.modelData.onlyMenu) && tray.modelData.hasMenu)
                                tray.modelData.display(panel, tray.mapToItem(panel.contentItem, 0, 0).x, panel.height);
                            else if (button === Qt.MiddleButton) tray.modelData.secondaryActivate();
                            else if (button === Qt.LeftButton) tray.modelData.activate();
                        }
                    }
                }
            }

            BarIndicator {
                id: ethernet
                visible: Services.System.ethernetDevices.length > 0
                description: Services.System.ethernetConnected ? qsTr("Ethernet connected")
                    : Services.System.ethernetConnecting ? qsTr("Ethernet connecting")
                    : Services.System.ethernetDevices.length ? qsTr("Ethernet disconnected") : qsTr("Ethernet unavailable")
                glyph: Services.System.ethernetConnected ? "network-wired-symbolic"
                    : Services.System.ethernetConnecting ? "network-wired-acquiring-symbolic" : "network-wired-disconnected-symbolic"
                tint: Services.System.ethernetConnected ? Theme.ink : Theme.secondary
                selected: panel.showing("ethernet")
                onClicked: panel.openFrom("ethernet", ethernet)
            }
            BarIndicator {
                id: wifiIndicator
                visible: Services.System.wifiDevices.length > 0
                readonly property bool available: Services.System.wifiAllowed
                description: !available ? qsTr("Wi-Fi unavailable") : Services.System.wifiConnecting ? qsTr("Wi-Fi connecting")
                    : Services.System.wifiConnected ? qsTr("Wi-Fi connected") : Services.System.wifi ? qsTr("Wi-Fi disconnected") : qsTr("Wi-Fi off")
                glyph: !available || !Services.System.wifi ? "network-wireless-disabled-symbolic"
                    : Services.System.wifiConnecting ? "network-wireless-acquiring-symbolic"
                    : Services.System.wifiConnected ? "network-wireless-connected-symbolic" : "network-wireless-offline-symbolic"
                tint: Services.System.wifiConnected ? Theme.ink : Theme.secondary
                selected: panel.showing("wifi")
                onClicked: panel.openFrom("wifi", wifiIndicator)
            }
            BarIndicator {
                id: bluetoothIndicator
                readonly property var adapter: Services.System.bluetooth
                visible: !!adapter
                readonly property bool connected: adapter?.devices.values.some(device => device.connected) ?? false
                readonly property bool connecting: adapter?.devices.values.some(device => device.pairing || device.state === BluetoothDeviceState.Connecting) ?? false
                description: !adapter ? qsTr("Bluetooth unavailable") : connecting ? qsTr("Bluetooth connecting")
                    : connected ? qsTr("Bluetooth connected") : BluetoothAdapterState.toString(adapter.state)
                glyph: adapter?.enabled ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
                tint: connecting ? Theme.copper : connected ? Theme.moss : adapter?.enabled ? Theme.ink : Theme.secondary
                selected: panel.showing("bluetooth")
                onClicked: panel.openFrom("bluetooth", bluetoothIndicator)
            }
            BarIndicator {
                id: brightnessIndicator
                visible: Services.System.backlightAvailable
                description: qsTr("Built-in display brightness %1%").arg(Services.System.brightnessPercent)
                glyph: "display-brightness-symbolic"
                text: Services.System.brightnessPercent + "%"
                selected: panel.showing("brightness")
                onClicked: panel.openFrom("brightness", brightnessIndicator)
                WheelHandler {
                    target: null
                    onWheel: event => Services.System.stepBrightness(event.angleDelta.y / 120 * 5)
                }
            }
            BarIndicator {
                visible: Services.System.nightAvailable
                enabled: !Services.System.nightBusy
                description: Services.System.nightError || (Services.System.nightLight ? qsTr("Night Light · On") : qsTr("Night Light · Off"))
                glyph: "night-light-symbolic"
                tint: Services.System.nightLight ? Theme.copper : Theme.secondary
                selected: Services.System.nightLight
                onHoveredChanged: if (hovered) Services.System.refreshNight()
                onClicked: {
                    Services.State.view = "";
                    Services.System.toggleNight();
                }
            }
            BarIndicator {
                id: volume
                readonly property var output: Services.System.output
                visible: output !== null || Services.System.microphone !== null
                readonly property int percent: Math.round((output?.volume ?? 0) * 100)
                description: !output ? qsTr("Audio unavailable") : output.muted ? qsTr("Sound muted") : qsTr("Volume %1%").arg(percent)
                glyph: !output || output.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                text: output ? percent + "%" : ""
                selected: panel.showing("audio")
                onClicked: panel.openFrom("audio", volume)
                TapHandler {
                    acceptedButtons: Qt.MiddleButton
                    enabled: volume.output !== null
                    onTapped: volume.output.muted = !volume.output.muted
                }

                WheelHandler {
                    target: null
                    enabled: volume.output !== null
                    onWheel: event => {
                        const current = volume.output.volume;
                        const step = event.angleDelta.y / 120 * 0.05;
                        if (step)
                            volume.output.volume = Math.max(0, Math.min(Math.max(1, current), current + step));
                    }
                }
            }
            BarIndicator {
                id: batteryIndicator
                readonly property int percent: Math.round((Services.System.battery?.percentage ?? 0) * 100)
                visible: Services.System.battery?.isPresent ?? false
                glyph: "battery-symbolic"
                text: percent + "%"
                description: Services.System.battery?.state === UPowerDeviceState.Charging
                    ? qsTr("Battery %1% · Charging").arg(percent) : qsTr("Battery %1%").arg(percent)
                tint: Services.System.battery?.state === UPowerDeviceState.Charging ? Theme.moss : Theme.ink
                selected: panel.showing("battery")
                onClicked: panel.openFrom("battery", batteryIndicator)
            }
            C.Action {
                id: keyboardIndicator
                text: Services.System.layout
                font.family: Theme.mono
                font.pixelSize: Theme.barSize
                implicitHeight: 26
                leftPadding: 6
                rightPadding: 6
                Accessible.name: qsTr("Keyboard layout %1").arg(text)
                enabled: Services.System.layout !== "—"
                onClicked: {
                    Services.State.view = "";
                    Services.System.command(["hyprctl", "switchxkblayout", "current", "next"]);
                }
            }
            BarIndicator {
                id: notificationsIndicator
                description: (Services.State.dnd ? qsTr("Notifications · Do Not Disturb") : qsTr("Notifications"))
                    + (panel.unreadNotifications > 0 ? qsTr(" · %1 unread").arg(panel.unreadNotifications) : "")
                text: panel.unreadNotifications > 0 ? String(panel.unreadNotifications) : ""
                glyph: Services.State.dnd ? "notifications-disabled-symbolic" : "preferences-system-notifications-symbolic"
                tint: Services.State.dnd ? Theme.copper : panel.unreadNotifications > 0 ? Theme.notificationUnread : Theme.ink
                selected: panel.showing("notifications")
                onClicked: panel.openFrom("notifications", notificationsIndicator)
            }
            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 14
                color: Theme.border
            }
            BarIndicator {
                id: powerIndicator
                description: qsTr("Power menu")
                glyph: "system-shutdown-symbolic"
                selected: panel.showing("power")
                onClicked: {
                    if (powerIndicator.selected) panel.dismissPowerMenu();
                    else panel.openFrom("power", powerIndicator);
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import "../../components" as C
import "../../services" as Services
import "../../themes"

PanelWindow {
    id: panel
    required property var modelData
    screen: modelData
    readonly property var monitor: Hyprland.monitorFor(screen)
    anchors { top: true; left: true; right: true }
    margins { top: 7; left: 8; right: 8 }
    implicitHeight: 34
    exclusiveZone: 40
    color: "transparent"
    WlrLayershell.namespace: "fieldnote-bar"

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.surface
        border.color: Theme.border
    }
    RowLayout {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 8 }
        spacing: 2
        C.Action {
            implicitWidth: 27
            icon.source: "../../assets/fieldnote.svg"
            Accessible.name: "Fieldnote Launcher"
            contentItem: Image {
                source: "../../assets/fieldnote.svg"
                fillMode: Image.PreserveAspectFit
            }
            onClicked: Services.State.toggle("launcher", panel.screen)
        }
        Repeater {
            model: 9
            C.Action {
                required property int index
                readonly property int number: index + 1
                readonly property bool occupied: Hyprland.workspaces.values.some(workspace => workspace.id === number)
                text: String(number)
                implicitWidth: 25
                selected: panel.monitor?.activeWorkspace?.id === number
                opacity: occupied || selected ? 1 : 0.55
                onClicked: Services.System.switchWorkspace(number)
            }
        }
        C.Label {
            Layout.leftMargin: 9
            Layout.preferredWidth: Math.max(0, panel.width / 2 - 410)
            text: panel.monitor?.focused ? (Hyprland.activeToplevel?.title ?? "") : ""
            color: Theme.secondary
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    C.Action {
        anchors.centerIn: parent
        text: Qt.formatDateTime(clock.date, "HH:mm  ·  ddd d MMM")
        font.family: Theme.mono
        onClicked: Services.State.toggle("calendar", panel.screen)
    }
    RowLayout {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 7 }
        spacing: 2
        Repeater {
            model: SystemTray.items
            delegate: Image {
                id: tray
                required property var modelData
                source: modelData.icon
                sourceSize.width: 17
                sourceSize.height: 17
                fillMode: Image.PreserveAspectFit
                Layout.preferredWidth: 23
                Layout.preferredHeight: 19
                TapHandler {
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onTapped: (point, button) => {
                        if ((button === Qt.RightButton || tray.modelData.onlyMenu) && tray.modelData.hasMenu)
                            tray.modelData.display(panel, tray.mapToItem(panel.contentItem, 0, 0).x, 29);
                        else if (button === Qt.MiddleButton) tray.modelData.secondaryActivate();
                        else if (button === Qt.LeftButton) tray.modelData.activate();
                    }
                }
            }
        }
        C.Action { text: Services.System.network; onClicked: Services.State.toggle("dashboard", panel.screen) }
        C.Action {
            visible: Services.System.bluetooth !== null
            text: Services.System.bluetooth?.enabled ? "BT" : "BT off"
            onClicked: Services.State.toggle("dashboard", panel.screen)
        }
        C.Action {
            text: Services.System.output ? (Services.System.output.muted ? "Muted" : Math.round(Services.System.output.volume * 100) + "%") : "Audio"
            onClicked: Services.State.toggle("dashboard", panel.screen)
        }
        C.Action {
            visible: Services.System.battery?.isPresent ?? false
            text: visible ? Math.round(Services.System.battery.percentage * 100) + "%" : ""
            onClicked: Services.State.toggle("dashboard", panel.screen)
        }
        C.Label { text: Services.System.layout; font.family: Theme.mono }
        C.Action { text: Services.State.dnd ? "DND" : "Notes"; onClicked: Services.State.toggle("notifications", panel.screen) }
        C.Action { text: "Controls"; onClicked: Services.State.toggle("dashboard", panel.screen) }
    }
}

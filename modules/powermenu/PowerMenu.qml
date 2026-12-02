import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.Overlay {
    id: window
    objectName: "fieldnotePowerMenu"
    readonly property real anchorX: Services.State.popupAnchor
    anchors.top: anchorX >= 0
    anchors.left: anchorX >= 0
    margins.top: anchorX >= 0 ? 54 : 0
    margins.left: Math.max(8, Math.min((screen?.width ?? implicitWidth + 16) - implicitWidth - 8,
                                       anchorX - implicitWidth / 2))
    implicitWidth: Math.min(424, (screen?.width ?? 440) - 16)
    implicitHeight: content.implicitHeight + 20
    keyboard: !closing
    surfaceOpacity: 0
    surfaceRadius: 6
    mask: closing ? emptyMask : null
    property Region emptyMask: Region {}

    property int selected: 0
    property int confirming: -1
    property bool acceptSelected: false
    property bool closing: false
    property int actionOnClose: -1
    readonly property var actions: [
        {label: qsTr("Lock"), icon: "system-lock-screen-symbolic", command: ["lock", "hyprlock"], fieldnote: true},
        {label: qsTr("Suspend"), icon: "weather-clear-night-symbolic", command: ["systemctl", "suspend"],
            question: qsTr("Suspend this computer?")},
        {label: qsTr("Logout"), icon: "system-log-out-symbolic", command: ["logout"], fieldnote: true,
            question: qsTr("Log out of this session?")},
        {label: qsTr("Reboot"), icon: "system-reboot-symbolic", command: ["systemctl", "reboot"],
            question: qsTr("Restart this computer?")},
        {label: qsTr("Shutdown"), icon: "system-shutdown-symbolic", command: ["systemctl", "poweroff"],
            question: qsTr("Shut down this computer?"), destructive: true}
    ]

    function closeMenu(action = -1) {
        if (closing) return;
        actionOnClose = action;
        closing = true;
        opening.stop();
        exitAnimation.restart();
    }

    function choose(index) {
        if (closing) return;
        touch();
        selected = index;
        if (!actions[index].question) {
            closeMenu(index);
        } else {
            confirming = index;
            acceptSelected = false;
        }
    }

    function touch() {
        if (idle.running) idle.restart();
    }

    function navigate(event) {
        if (closing) return;
        if (![Qt.Key_Left, Qt.Key_Right, Qt.Key_Return, Qt.Key_Enter, Qt.Key_Escape].includes(event.key)) return;
        event.accepted = true;
        touch();

        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            const direction = event.key === Qt.Key_Left ? -1 : 1;
            if (confirming >= 0) acceptSelected = direction > 0;
            else selected = (selected + direction + actions.length) % actions.length;
        } else if (!event.isAutoRepeat) {
            if (event.key === Qt.Key_Escape) {
                closeMenu();
            } else if (confirming < 0) {
                choose(selected);
            } else if (acceptSelected) {
                closeMenu(confirming);
            } else {
                confirming = -1;
            }
        }
    }

    HyprlandFocusGrab {
        windows: [window]
        active: !window.closing
        onCleared: window.closeMenu()
    }
    Timer {
        id: idle
        interval: Math.max(1000, Services.State.popupTimeoutMs)
        running: !window.closing && !pointer.hovered
        onTriggered: window.closeMenu()
    }
    NumberAnimation {
        id: opening
        target: window
        property: "surfaceOpacity"
        to: 1
        duration: Theme.enterDuration
        easing.type: Theme.enterEasing
    }
    NumberAnimation {
        id: exitAnimation
        target: window
        property: "surfaceOpacity"
        to: 0
        duration: Theme.exitDuration
        easing.type: Theme.exitEasing
        onFinished: {
            const action = window.actions[window.actionOnClose];
            Services.State.view = "";
            if (action) {
                if (action.fieldnote) Services.System.action(...action.command);
                else Services.System.command(action.command);
            }
        }
    }

    Item {
        anchors.fill: parent
        opacity: window.surfaceOpacity
        focus: true
        Keys.onPressed: event => window.navigate(event)
        Component.onCompleted: {
            forceActiveFocus();
            opening.start();
        }
        HoverHandler { id: pointer }

        ColumnLayout {
            id: content
            anchors { fill: parent; margins: 10 }
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: window.actions

                    C.Action {
                        id: tile
                        required property int index
                        required property var modelData
                        readonly property color accent: modelData.destructive ? Theme.error : Theme.moss
                        Layout.fillWidth: true
                        Layout.preferredWidth: 76
                        Layout.preferredHeight: 84
                        selected: window.selected === index
                        enabled: window.confirming < 0 && !window.closing
                        focusPolicy: Qt.NoFocus
                        padding: 5
                        Accessible.name: modelData.label
                        Accessible.description: selected ? qsTr("Selected") : ""
                        onClicked: window.choose(index)

                        background: Rectangle {
                            radius: 6
                            border.color: tile.selected ? tile.accent : Theme.panelBorder
                            color: tile.selected ? Qt.tint(Theme.surface, Qt.rgba(tile.accent.r, tile.accent.g, tile.accent.b, 0.19))
                                : tile.hovered ? Theme.raised : Theme.ground
                            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: Theme.duration } }
                            Behavior on border.color { ColorAnimation { duration: Theme.duration } }
                        }
                        contentItem: Item {
                            Column {
                                anchors.centerIn: parent
                                spacing: 7

                                C.Symbol {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    name: tile.modelData.icon
                                    tint: tile.selected || tile.modelData.destructive ? tile.accent : Theme.ink
                                    size: 26
                                }
                                C.Label {
                                    text: tile.modelData.label
                                    font.pixelSize: Theme.secondarySize
                                    color: tile.modelData.destructive ? Theme.error : Theme.ink
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: window.confirming >= 0
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.border
            }

            RowLayout {
                visible: window.confirming >= 0
                Layout.fillWidth: true
                spacing: 5

                C.Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: 3
                    text: window.actions[window.confirming]?.question ?? ""
                    font.pixelSize: Theme.buttonSize
                }
                C.Action {
                    text: qsTr("Cancel")
                    selected: !window.acceptSelected
                    focusPolicy: Qt.NoFocus
                    onClicked: {
                        window.touch();
                        window.confirming = -1;
                    }
                }
                C.Action {
                    text: window.actions[window.confirming]?.label ?? ""
                    selected: window.acceptSelected
                    focusPolicy: Qt.NoFocus
                    onClicked: window.closeMenu(window.confirming)
                }
            }
        }
    }
}

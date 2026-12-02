import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower

Scope {
    id: status
    property string layout: "—"
    property bool capsLock: false
    readonly property var battery: UPower.displayDevice
    readonly property bool onBattery: UPower.onBattery

    function setKeymap(keymap) {
        layout = /russian/i.test(keymap) ? "RU" : /english/i.test(keymap) ? "EN" : keymap || "—";
    }

    property string keyboardName: ""
    property int layoutRevision: 0
    property bool keyboardRefreshPending: false
    function refresh(preferMain = false) {
        if (preferMain) keyboardName = "";
        if (query.running) keyboardRefreshPending = true;
        else {
            query.layoutRevision = layoutRevision;
            query.running = true;
        }
    }

    Process {
        id: query
        property int layoutRevision: 0
        Component.onCompleted: if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")) status.refresh()
        command: ["hyprctl", "-j", "devices"]
        onExited: {
            if (status.keyboardRefreshPending) {
                status.keyboardRefreshPending = false;
                Qt.callLater(status.refresh);
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const devices = JSON.parse(text).keyboards;
                    const keyboard = devices.find(item => item.name === status.keyboardName)
                        ?? devices.find(item => item.main) ?? devices[0];
                    const keymap = keyboard?.active_keymap ?? "";
                    if (query.layoutRevision === status.layoutRevision) status.setKeymap(keymap);
                    status.capsLock = keyboard?.capsLock ?? false;
                } catch (_) {
                    // Keep the last event-driven state if the IPC request fails.
                }
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activelayout") return;
            const [device, keymap] = event.parse(2);
            status.keyboardName = device;
            ++status.layoutRevision;
            status.setKeymap(keymap ?? "");
            status.refresh();
        }
    }
}

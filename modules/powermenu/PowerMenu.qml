import QtQuick
import QtQuick.Layouts
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.Overlay {
    id: window
    implicitWidth: 360
    implicitHeight: 220
    property string pending: ""
    readonly property var actions: ({
        "Lock": ["lock"], "Suspend": ["systemctl", "suspend"], "Logout": ["logout"],
        "Reboot": ["systemctl", "reboot"], "Shutdown": ["systemctl", "poweroff"]
    })
    function perform(name) {
        if (name === "Lock" || name === "Logout") Services.System.action(actions[name][0]);
        else Services.System.command(actions[name]);
        Services.State.view = "";
    }

    ColumnLayout {
        anchors { fill: parent; margins: 16 }
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: if (window.pending) window.pending = ""; else Services.State.view = ""
        RowLayout {
            C.Label { Layout.fillWidth: true; text: "Power"; font.family: Theme.serif; font.pixelSize: 26 }
            C.Action { text: "×"; Accessible.name: "Close"; onClicked: Services.State.view = "" }
        }
        Flow {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !window.pending
            spacing: Theme.gap
            Repeater {
                model: Object.keys(window.actions)
                C.Action {
                    required property string modelData
                    text: modelData
                    onClicked: if (modelData === "Lock") window.perform(modelData); else window.pending = modelData
                }
            }
        }
        C.Label {
            visible: !!window.pending
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: window.pending + " this computer?"
            color: Theme.copper
        }
        RowLayout {
            visible: !!window.pending
            C.Action { text: "Cancel"; onClicked: window.pending = "" }
            C.Action { text: "Confirm"; onClicked: window.perform(window.pending) }
        }
    }
}
